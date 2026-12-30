use std::collections::BTreeMap;
use std::sync::mpsc::{Receiver, TryRecvError};
use std::time::Instant;

use serde::Deserialize;
use serde_json::{Value, json};
use tinyasr::{DEFAULT_BEAM, Event, Models, Options, Session, Transcription, Word, lid};

use crate::audio::AudioFile;
use crate::{Port, cpu};

/// Language identification only looks at the first 30 s of speech, so there is no point in keeping much more.
const DETECT_SAMPLES: usize = 60 * tinyasr::SAMPLE_RATE as usize;

/// Paths of the unpacked model files.
#[derive(Deserialize)]
pub struct Config {
    vad: String,
    recognizer: Option<String>,
    detector: Option<String>,
}

#[derive(Deserialize)]
#[serde(tag = "do", rename_all = "lowercase")]
pub enum Command {
    /// Transcribe audio as it is pushed.
    Listen {
        id: i64,
        language: String,
        hints: Vec<String>,
    },
    /// Transcribe a file.
    File {
        id: i64,
        language: String,
        hints: Vec<String>,
        path: String,
    },
    /// Find the spoken language, in a file or in the audio pushed until `Finish`.
    Detect {
        id: i64,
        among: Vec<String>,
        path: Option<String>,
    },
    Finish {
        id: i64,
    },
    Cancel {
        id: i64,
    },
    #[serde(skip)]
    Push {
        id: i64,
        samples: Vec<f32>,
    },
}

enum Job<'m> {
    Listen(Box<Session<'m>>),
    File(Box<Transcription<'m>>, AudioFile),
    Detect(Vec<String>, Vec<f32>),
}

pub fn run(config: Config, commands: Receiver<Command>, port: Port) -> Result<(), String> {
    let threads = cpu::claim_fast_cores();
    let vad = std::fs::read(&config.vad).map_err(|e| format!("{}: {e}", config.vad))?;

    let mut models = None;
    if let Some(path) = &config.recognizer {
        let mut m = Models::load_file(path, &config.vad)?;
        m.set_threads(threads);
        models = Some(m);
    }
    let mut detector = None;
    if let Some(path) = &config.detector {
        let mut d = lid::Model::from_file(path)?;
        d.set_vad(&vad)?;
        d.set_threads(threads);
        detector = Some(d);
    }

    let languages = models.as_ref().map(Models::langs).unwrap_or_default();
    port.send(json!({ "id": 0, "languages": languages }));

    let mut engine = Engine { models: models.as_ref(), detector: detector.as_ref(), jobs: BTreeMap::new(), port };
    engine.serve(commands);
    Ok(())
}

struct Engine<'m> {
    models: Option<&'m Models>,
    detector: Option<&'m lid::Model>,
    jobs: BTreeMap<i64, Job<'m>>,
    port: Port,
}

impl<'m> Engine<'m> {
    /// Commands go first, so live audio stays responsive while a long file is transcribed in between.
    fn serve(&mut self, commands: Receiver<Command>) {
        loop {
            let file = self.jobs.iter().find_map(|(&id, job)| matches!(job, Job::File(..)).then_some(id));
            let command = match file {
                Some(_) => commands.try_recv(),
                None => commands.recv().map_err(|_| TryRecvError::Disconnected),
            };
            match (command, file) {
                (Ok(command), _) => self.handle(command),
                (Err(TryRecvError::Empty), Some(id)) => self.step_file(id),
                _ => return,
            }
        }
    }

    fn handle(&mut self, command: Command) {
        match command {
            Command::Listen { id, language, hints } => {
                let job = self.models().and_then(|models| {
                    let clock = Instant::now();
                    let options =
                        Options { clock: Some(Box::new(move || clock.elapsed().as_secs_f64())), ..Default::default() };
                    let mut session = Session::new(models, &language, options)?;
                    session.set_context_phrases(&as_strs(&hints), 0.0);
                    Ok(Job::Listen(Box::new(session)))
                });
                self.start(id, job);
            }
            Command::File { id, language, hints, path } => {
                let job = self.models().and_then(|models| {
                    let mut transcription = Transcription::new(models, &language, DEFAULT_BEAM)?;
                    transcription.set_context_phrases(&as_strs(&hints), 0.0);
                    Ok(Job::File(Box::new(transcription), AudioFile::open(&path)?))
                });
                self.start(id, job);
            }
            Command::Detect { id, among, path: None } => self.start(id, Ok(Job::Detect(among, Vec::new()))),
            Command::Detect { id, among, path: Some(path) } => match read_start(&path) {
                Ok(audio) => self.detect(id, &among, &audio),
                Err(e) => self.port.fail(id, e),
            },
            Command::Push { id, samples } => match self.jobs.get_mut(&id) {
                Some(Job::Listen(session)) => {
                    let events = session.push(&samples);
                    self.report(id, events, false);
                }
                Some(Job::Detect(_, audio)) if audio.len() < DETECT_SAMPLES => audio.extend(samples),
                _ => {}
            },
            Command::Finish { id } => match self.jobs.remove(&id) {
                Some(Job::Listen(mut session)) => {
                    let events = session.finish();
                    self.report(id, events, true);
                }
                Some(Job::Detect(among, audio)) => self.detect(id, &among, &audio),
                _ => {}
            },
            Command::Cancel { id } => {
                self.jobs.remove(&id);
            }
        }
    }

    fn models(&self) -> Result<&'m Models, String> {
        self.models.ok_or_else(|| "no speech model loaded".into())
    }

    fn start(&mut self, id: i64, job: Result<Job<'m>, String>) {
        match job {
            Ok(job) => {
                self.jobs.insert(id, job);
            }
            Err(e) => self.port.fail(id, e),
        }
    }

    /// Decodes the next sentence of a file, reading as much audio as that takes.
    fn step_file(&mut self, id: i64) {
        let Some(Job::File(transcription, file)) = self.jobs.get_mut(&id) else { return };
        if let Some(words) = transcription.next() {
            let progress = (Transcription::position(transcription) / file.seconds.unwrap_or(f32::INFINITY)).min(1.0);
            self.port.send(json!({ "id": id, "words": to_json(&words), "progress": progress }));
            return;
        }
        match file.read() {
            Ok(Some(samples)) => transcription.push(&samples),
            Ok(None) if file.finished => {
                self.jobs.remove(&id);
                self.port.send(json!({ "id": id, "progress": 1.0, "done": true }));
            }
            Ok(None) => {
                file.finished = true;
                transcription.finish();
            }
            Err(e) => {
                self.jobs.remove(&id);
                self.port.fail(id, e);
            }
        }
    }

    fn detect(&self, id: i64, among: &[String], audio: &[f32]) {
        let Some(detector) = self.detector else {
            return self.port.fail(id, "no language detector loaded");
        };
        let found = detector.detect(audio, &as_strs(among));
        let (language, confidence) = found.unzip();
        self.port.send(json!({ "id": id, "language": language, "confidence": confidence, "done": true }));
    }

    fn report(&self, id: i64, events: Vec<Event>, done: bool) {
        let mut words = Vec::new();
        let mut guess = None;
        for event in events {
            match event {
                Event::Commit(w) => words.extend(w),
                Event::Partial { open, tail } => guess = Some([open, tail].concat()),
                // Replace needs a paragraph model, which we do not load.
                Event::Replace(_) | Event::Eou { .. } => {}
            }
        }
        if done || guess.is_some() || !words.is_empty() {
            let guess = guess.map(|g| to_json(&g));
            self.port.send(json!({ "id": id, "words": to_json(&words), "guess": guess, "done": done }));
        }
    }
}

fn read_start(path: &str) -> Result<Vec<f32>, String> {
    let mut file = AudioFile::open(path)?;
    let mut audio = Vec::new();
    while audio.len() < DETECT_SAMPLES
        && let Some(samples) = file.read()?
    {
        audio.extend(samples);
    }
    Ok(audio)
}

fn as_strs(strings: &[String]) -> Vec<&str> {
    strings.iter().map(String::as_str).collect()
}

/// `[text, start, end, joined]` per word.
fn to_json(words: &[Word]) -> Value {
    words.iter().map(|w| json!([w.text, w.start, w.end, w.join])).collect()
}
