# Contributing

You need Flutter 3.44 or newer and [Rust](https://rustup.rs). With no checksums in `hook/prebuilt.dart`, or with
`build_from_source: true`, the build hook compiles `native/` for you.

```
lib/src/shono.dart      the public API
lib/src/engine.dart     talks to the native thread
native/src/engine.rs    that thread: jobs, and the tinyasr models
native/src/audio.rs     decodes and resamples files
hook/build.dart         downloads or builds the native library
```

Before opening a pull request:

```sh
dart format . && flutter analyze && flutter test
cd native && cargo fmt && cargo clippy --all-targets && cargo test --release
cd ../example && flutter test integration_test   # on a device or simulator
```

## Releasing

1. If `native/` changed, tag `native-vX.Y.Z`, wait for the `binaries` workflow, then run
   `tool/pin_binaries.sh native-vX.Y.Z` and commit.
2. Update `CHANGELOG.md` and the version in `pubspec.yaml`.
3. `flutter pub publish`

## Updating the models

They are pinned to one tinyasr commit in three places that must agree: `rev` in `native/Cargo.toml`, the URL in
`lib/src/model_store.dart`, and `lib/src/checksums.dart`. Check the licence at the new commit first.
