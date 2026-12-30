import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'bindings.dart' as native;

typedef Json = Map<String, dynamic>;

/// Something went wrong while loading a model or transcribing.
class ShonoException implements Exception {
  const ShonoException(this.message);

  final String message;

  @override
  String toString() => 'ShonoException: $message';
}

/// A native engine: a thread with the models loaded, taking JSON commands and
/// answering on a port.
class Engine implements Finalizable {
  Engine._(Json files) {
    _port.listen(_onMessage);
    _handle = _withString(
      jsonEncode(files),
      (config) => native.open(
        NativeApi.postCObject.cast(),
        _port.sendPort.nativePort,
        config,
      ),
    );
    // Frees the model on hot restart too.
    _finalizer.attach(this, _handle, detach: this);
  }

  /// Loads the unpacked model [files]: `vad`, and `recognizer` or `detector`.
  static Future<Engine> open(Map<String, String> files) async {
    final engine = Engine._(files);
    try {
      await engine._loaded.future;
      return engine;
    } catch (_) {
      engine.close();
      rethrow;
    }
  }

  static final _finalizer = NativeFinalizer(
    Native.addressOf<NativeFunction<Void Function(Pointer<Void>)>>(
      native.close,
    ),
  );

  final _port = ReceivePort('shono');
  final _loaded = Completer<void>();
  final _jobs = <int, StreamController<Json>>{};
  late final Pointer<Void> _handle;
  var _lastId = 0;
  var _closed = false;

  /// Starts a job when the stream is listened to, feeds it [audio] if given
  /// (16 kHz mono PCM16), and cancels it with the subscription.
  Stream<Json> run(Json command, {Stream<Uint8List>? audio}) {
    final id = ++_lastId;
    final job = StreamController<Json>();
    StreamSubscription<Uint8List>? input;

    job.onListen = () {
      if (_closed) {
        job.addError(StateError('Used after dispose()'));
        unawaited(job.close());
        return;
      }
      _jobs[id] = job;
      _send({...command, 'id': id});
      input = audio?.listen(
        (pcm) {
          if (!_closed) native.push(_handle, id, pcm.address, pcm.length);
        },
        onError: (Object error, StackTrace stack) {
          _fail(id, error, stack);
          _send({'do': 'cancel', 'id': id});
        },
        onDone: () => _send({'do': 'finish', 'id': id}),
        cancelOnError: true,
      );
    };
    job.onCancel = () {
      if (_jobs.remove(id) != null) _send({'do': 'cancel', 'id': id});
      return input?.cancel();
    };
    return job.stream;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _finalizer.detach(this);
    native.close(_handle);
    _port.close();
    for (final job in [..._jobs.values]) {
      unawaited(job.close());
    }
    _jobs.clear();
  }

  void _send(Json command) {
    if (_closed) return;
    _withString(jsonEncode(command), (json) => native.send(_handle, json));
  }

  void _onMessage(dynamic text) {
    final message = jsonDecode(text as String) as Json;
    final id = message['id'] as int;
    final error = message['error'] as String?;

    if (id == 0) {
      if (error == null) {
        _loaded.complete();
      } else if (!_loaded.isCompleted) {
        _loaded.completeError(ShonoException(error));
      } else {
        for (final id in [..._jobs.keys]) {
          _fail(id, ShonoException(error));
        }
      }
    } else if (error != null) {
      _fail(id, ShonoException(error));
    } else {
      _jobs[id]?.add(message);
      if (message['done'] == true) unawaited(_jobs.remove(id)?.close());
    }
  }

  void _fail(int id, Object error, [StackTrace? stack]) {
    final job = _jobs.remove(id);
    job?.addError(error, stack);
    unawaited(job?.close());
  }

  static T _withString<T>(String text, T Function(Pointer<Utf8>) body) =>
      using((arena) => body(text.toNativeUtf8(allocator: arena)));
}
