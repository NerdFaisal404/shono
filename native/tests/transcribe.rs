//! Drives the C interface the way Dart does. Needs unpacked models:
//! `SHONO_MODELS=/path/to/models cargo test --release -- --ignored`

use std::ffi::{CStr, CString, c_char, c_void};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::time::Duration;

use serde_json::{Value, json};

// Links the library whose C functions are declared below.
use shono as _;

#[repr(C)]
struct DartObject {
    kind: i32,
    value: *const c_char,
}

type Post = extern "C" fn(i64, *const DartObject) -> bool;

unsafe extern "C" {
    fn shono_open(post: Post, port: i64, config: *const c_char) -> *mut c_void;
    fn shono_send(engine: *mut c_void, command: *const c_char);
    fn shono_close(engine: *mut c_void);
}

/// The port is the address of the test's channel.
extern "C" fn post(port: i64, message: *const DartObject) -> bool {
    let (sender, text) = unsafe { (&*(port as *const Sender<Value>), CStr::from_ptr((*message).value)) };
    sender.send(serde_json::from_slice(text.to_bytes()).unwrap()).is_ok()
}

fn next(messages: &Receiver<Value>) -> Value {
    messages.recv_timeout(Duration::from_secs(60)).unwrap()
}

#[test]
#[ignore = "needs models"]
fn transcribes_a_file() {
    let models = std::env::var("SHONO_MODELS").unwrap();
    let (sender, messages) = channel::<Value>();
    let port = Box::into_raw(Box::new(sender)) as i64;
    let send = |value: Value| CString::new(value.to_string()).unwrap();

    let config = send(json!({
        "vad": format!("{models}/silero_vad.onnx"),
        "recognizer": format!("{models}/en-ru-uk.tzf"),
    }));
    let engine = unsafe { shono_open(post, port, config.as_ptr()) };
    assert_eq!(next(&messages)["languages"], json!(["en", "ru", "uk"]));

    let sample = concat!(env!("CARGO_MANIFEST_DIR"), "/../example/assets/jfk.m4a");
    let command = send(json!({ "do": "file", "id": 1, "language": "en", "hints": [], "path": sample }));
    unsafe { shono_send(engine, command.as_ptr()) };
    let mut text = String::new();
    loop {
        let message = next(&messages);
        for word in message["words"].as_array().into_iter().flatten() {
            text = text + word[0].as_str().unwrap() + " ";
        }
        if message["done"] == true {
            break;
        }
    }
    assert!(text.contains("what your country can do for you"), "{text}");
    unsafe { shono_close(engine) };
}
