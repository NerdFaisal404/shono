/// The C interface of `native/src/lib.rs`.
@DefaultAsset('package:shono/src/bindings.dart')
library;

import 'dart:ffi';

import 'package:ffi/ffi.dart';

@Native<Pointer<Void> Function(Pointer<Void>, Int64, Pointer<Utf8>)>(
  symbol: 'shono_open',
)
external Pointer<Void> open(Pointer<Void> post, int port, Pointer<Utf8> config);

@Native<Void Function(Pointer<Void>, Pointer<Utf8>)>(symbol: 'shono_send')
external void send(Pointer<Void> engine, Pointer<Utf8> command);

/// A leaf call, so it can read a Dart list in place. The native side only
/// copies the samples into a queue.
@Native<Void Function(Pointer<Void>, Int64, Pointer<Uint8>, Size)>(
  symbol: 'shono_push',
  isLeaf: true,
)
external void push(Pointer<Void> engine, int id, Pointer<Uint8> pcm, int bytes);

@Native<Void Function(Pointer<Void>)>(symbol: 'shono_close')
external void close(Pointer<Void> engine);
