use std::fs::File;
use std::path::Path;

use symphonia::core::audio::SampleBuffer;
use symphonia::core::codecs::{CODEC_TYPE_NULL, Decoder};
use symphonia::core::errors::Error;
use symphonia::core::formats::FormatReader;
use symphonia::core::io::MediaSourceStream;
use symphonia::core::probe::Hint;
use tinyasr::{SAMPLE_RATE, lid::resample};

/// An audio file (or the first audio track of a video), read as 16 kHz mono in pieces of about a second.
pub struct AudioFile {
    format: Box<dyn FormatReader>,
    decoder: Box<dyn Decoder>,
    track: u32,
    resampler: Option<Resampler>,
    /// Length, when the file says so.
    pub seconds: Option<f32>,
    /// Set by the owner once `read` has returned None.
    pub finished: bool,
}

impl AudioFile {
    pub fn open(path: &str) -> Result<AudioFile, String> {
        let fail = |e: &dyn std::fmt::Display| format!("{path}: {e}");
        let file = File::open(path).map_err(|e| fail(&e))?;
        let mut hint = Hint::new();
        if let Some(extension) = Path::new(path).extension().and_then(|e| e.to_str()) {
            hint.with_extension(extension);
        }
        let stream = MediaSourceStream::new(Box::new(file), Default::default());
        let format = symphonia::default::get_probe()
            .format(&hint, stream, &Default::default(), &Default::default())
            .map_err(|e| fail(&e))?
            .format;
        let (decoder, track) = format
            .tracks()
            .iter()
            .filter(|t| t.codec_params.codec != CODEC_TYPE_NULL)
            .find_map(|t| Some((symphonia::default::get_codecs().make(&t.codec_params, &Default::default()).ok()?, t)))
            .ok_or_else(|| fail(&"no audio track in a supported format"))?;
        let params = &track.codec_params;
        let seconds = params.n_frames.zip(params.time_base).map(|(n, base)| {
            let t = base.calc_time(n);
            t.seconds as f32 + t.frac as f32
        });
        let track = track.id;
        Ok(AudioFile { format, decoder, track, resampler: None, seconds, finished: false })
    }

    /// The next piece, or None at the end.
    pub fn read(&mut self) -> Result<Option<Vec<f32>>, String> {
        loop {
            let packet = match self.format.next_packet() {
                Ok(packet) if packet.track_id() == self.track => packet,
                Ok(_) => continue,
                Err(Error::IoError(e)) if e.kind() == std::io::ErrorKind::UnexpectedEof => {
                    return Ok(self.resampler.take().map(Resampler::finish));
                }
                Err(e) => return Err(e.to_string()),
            };
            let decoded = match self.decoder.decode(&packet) {
                Ok(decoded) => decoded,
                Err(Error::DecodeError(_)) => continue, // a damaged packet is not worth giving up the file
                Err(e) => return Err(e.to_string()),
            };
            // The real rate and channels: containers can disagree with the codec (HE-AAC does).
            let spec = *decoded.spec();
            let mut buffer = SampleBuffer::<f32>::new(decoded.capacity() as u64, spec);
            buffer.copy_interleaved_ref(decoded);
            let channels = spec.channels.count();
            let mono = buffer.samples().chunks_exact(channels).map(|c| c.iter().sum::<f32>() / channels as f32);

            let resampler = self.resampler.get_or_insert_with(|| Resampler::new(spec.rate));
            resampler.input.extend(mono);
            if let Some(samples) = resampler.next() {
                return Ok(Some(samples));
            }
        }
    }
}

/// Resamples a stream block by block. Each block is converted with some audio on both sides, which is then cut off,
/// so the result is the same as converting everything at once.
struct Resampler {
    rate: u32,
    input: Vec<f32>,
    /// Input samples of context before the block (none for the first).
    before: usize,
    margin: usize,
    block: usize,
}

impl Resampler {
    fn new(rate: u32) -> Resampler {
        // The shortest run of input samples that maps to a whole number of output samples.
        let step = (rate / gcd(rate, SAMPLE_RATE)) as usize;
        let margin = step * 256usize.div_ceil(step);
        let block = step * (rate as usize).div_ceil(step);
        Resampler { rate, input: Vec::new(), before: 0, margin, block }
    }

    fn next(&mut self) -> Option<Vec<f32>> {
        let end = self.before + self.block;
        if self.input.len() < end + self.margin {
            return None;
        }
        let mut out = resample(&self.input[..end + self.margin], self.rate, SAMPLE_RATE);
        out.truncate(self.output(end));
        out.drain(..self.output(self.before));
        self.input.drain(..end - self.margin);
        self.before = self.margin;
        Some(out)
    }

    fn finish(self) -> Vec<f32> {
        let mut out = resample(&self.input, self.rate, SAMPLE_RATE);
        out.drain(..self.output(self.before).min(out.len()));
        out
    }

    fn output(&self, input: usize) -> usize {
        (input as u64 * SAMPLE_RATE as u64 / self.rate as u64) as usize
    }
}

fn gcd(a: u32, b: u32) -> u32 {
    if b == 0 { a } else { gcd(b, a % b) }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn blocks_match_converting_everything_at_once() {
        for rate in [8_000, 11_025, 16_000, 22_050, 44_100, 48_000] {
            let audio: Vec<f32> = (0..rate * 5 / 2).map(|i| (i as f32 * 0.05).sin()).collect();
            let mut resampler = Resampler::new(rate);
            let mut out = Vec::new();
            for piece in audio.chunks(1000) {
                resampler.input.extend(piece);
                out.extend(resampler.next().unwrap_or_default());
            }
            out.extend(resampler.finish());

            let whole = resample(&audio, rate, SAMPLE_RATE);
            assert_eq!(out.len(), whole.len(), "{rate}");
            assert!(out.iter().zip(&whole).all(|(a, b)| (a - b).abs() < 1e-5), "{rate}");
        }
    }
}
