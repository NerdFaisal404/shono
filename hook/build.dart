import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:crypto/crypto.dart';
import 'package:hooks/hooks.dart';

import 'prebuilt.dart';

/// Bundles the native library: a prebuilt one from GitHub, checked against the
/// checksums in this package, or one built with the local Rust toolchain.
void main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) return;
  final code = input.config.code;
  final target = _rustTarget(code);
  final fromSource = input.userDefines['build_from_source'] == true;
  final checksum = fromSource ? null : checksums[target];

  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: 'src/bindings.dart',
      linkMode: DynamicLoadingBundled(),
      file: checksum != null
          ? await _download(target, checksum, code.targetOS, input)
          : await _compile(target, code, input, output),
    ),
  );
});

String _rustTarget(CodeConfig code) {
  final cpu = switch (code.targetArchitecture) {
    Architecture.arm64 => 'aarch64',
    Architecture.x64 => 'x86_64',
    Architecture.arm => 'armv7',
    final other => throw UnsupportedError('Shono does not support $other'),
  };
  return switch (code.targetOS) {
    OS.android when cpu == 'armv7' => 'armv7-linux-androideabi',
    OS.android => '$cpu-linux-android',
    OS.iOS when code.iOS.targetSdk == IOSSdk.iPhoneOS => '$cpu-apple-ios',
    OS.iOS when cpu == 'aarch64' => 'aarch64-apple-ios-sim',
    OS.iOS => '$cpu-apple-ios',
    OS.macOS => '$cpu-apple-darwin',
    OS.linux => '$cpu-unknown-linux-gnu',
    final other => throw UnsupportedError('Shono does not support $other'),
  };
}

Future<Uri> _download(
  String target,
  String checksum,
  OS os,
  BuildInput input,
) async {
  final name = os.dylibFileName('shono');
  final file = File.fromUri(
    input.outputDirectoryShared.resolve('$checksum/$name'),
  );
  if (await file.exists()) return file.uri;

  final extension = name.split('.').last;
  final url = Uri.parse(
    'https://github.com/NerdFaisal404/shono/releases/download/'
    '$release/$target.$extension',
  );
  final client = HttpClient()..findProxy = HttpClient.findProxyFromEnvironment;
  try {
    final response = await (await client.getUrl(url)).close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    final bytes = [await for (final chunk in response) ...chunk];
    if ('${sha256.convert(bytes)}' != checksum) {
      throw StateError('$url does not match its checksum');
    }
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
  } finally {
    client.close();
  }
  return file.uri;
}

Future<Uri> _compile(
  String target,
  CodeConfig code,
  BuildInput input,
  BuildOutputBuilder output,
) async {
  final crate = input.packageRoot.resolve('native/');
  final sources = Directory.fromUri(crate.resolve('src/')).listSync();
  output.dependencies.addAll([
    crate.resolve('Cargo.toml'),
    crate.resolve('Cargo.lock'),
    for (final source in sources) source.uri,
  ]);

  final env = <String, String>{};
  switch (code.targetOS) {
    case OS.android:
      final triple = target.replaceFirst('armv7-', 'armv7a-');
      final linker = 'CARGO_TARGET_${target.toUpperCase()}_LINKER';
      env[linker.replaceAll('-', '_')] = code.cCompiler!.compiler.toFilePath();
      env['RUSTFLAGS'] =
          '-Clink-arg=--target=$triple${code.android.targetNdkApi} '
          '-Clink-arg=-Wl,-z,max-page-size=16384'
          '${target.startsWith('armv7') ? ' -Ctarget-feature=+neon' : ''}';
    case OS.iOS || OS.macOS:
      final (variable, version) = code.targetOS == OS.iOS
          ? ('IPHONEOS_DEPLOYMENT_TARGET', code.iOS.deploymentVersion)
          : ('MACOSX_DEPLOYMENT_TARGET', code.macOS.deploymentVersion);
      env[variable] = '${version.major}.${version.minor}';
      // Flutter rewrites the install name, which needs room in the header.
      env['RUSTFLAGS'] = '-Clink-arg=-Wl,-headerpad_max_install_names';
  }

  final build = input.outputDirectoryShared.resolve('cargo/');
  await _run('rustup', ['target', 'add', target], crate, const {});
  await _run(
    'cargo',
    [
      ...['rustc', '--release', '--locked', '--lib', '--crate-type', 'cdylib'],
      ...['--target', target, '--target-dir', build.toFilePath()],
    ],
    crate,
    env,
  );
  final name = code.targetOS.dylibFileName('shono');
  return build.resolve('$target/release/$name');
}

Future<void> _run(
  String tool,
  List<String> args,
  Uri folder,
  Map<String, String> env,
) async {
  // Xcode and Android Studio do not have the shell's PATH.
  final home = Platform.environment['HOME'];
  final installed = File('$home/.cargo/bin/$tool');
  final result = await Process.run(
    installed.existsSync() ? installed.path : tool,
    args,
    workingDirectory: folder.toFilePath(),
    environment: env,
  );
  if (result.exitCode != 0) {
    throw ProcessException(tool, args, '${result.stderr}', result.exitCode);
  }
}
