import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import 'checksums.dart';
import 'engine.dart';
import 'languages.dart';

/// Downloads models once and keeps them on the device.
class ModelStore {
  /// [source] is a folder URL ending in `/` that has the `.gz` model files. Host
  /// them yourself for a large audience. [directory] defaults to a folder in the
  /// app's support directory.
  ModelStore({Uri? source, this.directory}) : source = source ?? _upstream;

  static final _upstream = Uri.parse(
    'https://raw.githubusercontent.com/dkaraush/tinyasr/'
    'c2e03f26442ab2e4b9e14c3919a85eede2f86d84/models/',
  );

  final Uri source;
  final Directory? directory;

  static final _downloads = <String, Future<void>>{};

  /// Whether [language] works without a connection.
  Future<bool> has(Language language) async =>
      await (await _file('${language.model}.tzf')).exists() &&
      await (await _file('silero_vad.onnx')).exists();

  /// Deletes the model of [language], and with it the languages sharing it.
  Future<void> delete(Language language) async {
    final file = await _file('${language.model}.tzf');
    if (await file.exists()) await file.delete();
  }

  /// The path of a model file, downloading it first if needed.
  Future<String> fetch(
    String name, {
    void Function(double progress)? onProgress,
  }) async {
    final file = await _file(name);
    if (!await file.exists()) {
      try {
        await (_downloads[file.path] ??= _download(name, file, onProgress));
      } finally {
        unawaited(_downloads.remove(file.path));
      }
    }
    onProgress?.call(1);
    return file.path;
  }

  Future<File> _file(String name) async {
    final folder =
        directory ??
        Directory('${(await getApplicationSupportDirectory()).path}/shono');
    return File('${folder.path}/$name');
  }

  Future<void> _download(
    String name,
    File target,
    void Function(double progress)? onProgress,
  ) async {
    final url = source.resolve('$name.gz');
    final archive = File('${target.path}.gz');
    await archive.parent.create(recursive: true);

    final client = HttpClient();
    try {
      final request = await client.getUrl(url);
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw ShonoException('$url: HTTP ${response.statusCode}');
      }
      var received = 0;
      await response
          .map((chunk) {
            received += chunk.length;
            if (response.contentLength > 0) {
              onProgress?.call(received / response.contentLength);
            }
            return chunk;
          })
          .pipe(archive.openWrite());
    } finally {
      client.close(force: true);
    }
    await _unpack(archive.path, target.path, checksums[name]!);
  }

  static Future<void> _unpack(String archive, String target, String checksum) =>
      Isolate.run(() async {
        final file = File(archive);
        try {
          final actual = await sha256.bind(file.openRead()).first;
          if ('$actual' != checksum) {
            throw ShonoException('$archive is damaged, try again');
          }
          // Renamed at the end, so a file that exists is always complete.
          final part = File('$target.part');
          await file.openRead().transform(gzip.decoder).pipe(part.openWrite());
          await part.rename(target);
        } finally {
          await file.delete();
        }
      });
}
