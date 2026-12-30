//! C interface used by the Dart side. Everything returns immediately: the work happens on the engine's own thread,
//! and results come back as JSON strings posted to a Dart port.

mod audio;
mod cpu;
mod engine;

use std::ffi::{CStr, CString, c_char};
use std::panic::{AssertUnwindSafe, catch_unwind};
use std::sync::mpsc::{Sender, channel};
use std::thread;

use engine::{Command, Config};
use serde_json::{Value, json};

/// `Dart_CObject` holding a string (dart_native_api.h); padded to the size of its largest variant.
#[repr(C)]
struct DartString {
    kind: i32,
    value: *const c_char,
    _rest: [usize; 4],
}

const DART_STRING: i32 = 5;

type PostCObject = unsafe extern "C" fn(port: i64, message: *mut DartString) -> bool;

/// Posting to a closed port, or to an isolate that is gone after a hot restart, is a no-op.
#[derive(Clone, Copy)]
pub struct Port {
    post: PostCObject,
    port: i64,
}

impl Port {
    pub fn send(&self, message: Value) {
        let text = CString::new(message.to_string()).expect("JSON escapes NUL");
        let mut object = DartString { kind: DART_STRING, value: text.as_ptr(), _rest: [0; 4] };
        unsafe { (self.post)(self.port, &mut object) };
    }

    pub fn fail(&self, id: i64, error: impl ToString) {
        self.send(json!({ "id": id, "error": error.to_string() }));
    }
}

/// Starts an engine. `config` is JSON, see [`Config`]. Posts `{"id":0,"languages":[..]}` once loaded, or an error.
#[unsafe(no_mangle)]
unsafe extern "C" fn shono_open(post: PostCObject, port: i64, config: *const c_char) -> *mut Sender<Command> {
    let config = unsafe { CStr::from_ptr(config) }.to_bytes();
    let config = serde_json::from_slice::<Config>(config);
    let port = Port { post, port };
    let (sender, commands) = channel();
    thread::spawn(move || {
        let config = config.map_err(|e| e.to_string());
        let run = AssertUnwindSafe(|| config.and_then(|c| engine::run(c, commands, port)));
        // A damaged media file must not take the app down with it.
        if let Err(e) = catch_unwind(run).unwrap_or_else(|_| Err("the engine crashed".into())) {
            port.fail(0, e);
        }
    });
    Box::into_raw(Box::new(sender))
}

/// Queues a JSON command, see [`Command`].
#[unsafe(no_mangle)]
unsafe extern "C" fn shono_send(engine: &Sender<Command>, command: *const c_char) {
    let command = unsafe { CStr::from_ptr(command) }.to_bytes();
    let command = serde_json::from_slice(command).expect("commands come from our own Dart code");
    let _ = engine.send(command);
}

/// Queues 16 kHz mono little-endian PCM16 for a running job.
#[unsafe(no_mangle)]
unsafe extern "C" fn shono_push(engine: &Sender<Command>, id: i64, pcm: *const u8, bytes: usize) {
    let pcm = unsafe { std::slice::from_raw_parts(pcm, bytes) };
    let samples = pcm.as_chunks().0.iter().map(|&b| i16::from_le_bytes(b) as f32 / 32768.0).collect();
    let _ = engine.send(Command::Push { id, samples });
}

/// Drops the engine. Its thread exits, and frees the model, as soon as the current step is done.
#[unsafe(no_mangle)]
unsafe extern "C" fn shono_close(engine: *mut Sender<Command>) {
    drop(unsafe { Box::from_raw(engine) });
}
