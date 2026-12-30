#!/usr/bin/env bash
# Records the checksums of a release's libraries in hook/prebuilt.dart, so apps
# download them instead of needing Rust. Usage: tool/pin_binaries.sh native-v0.1.0
set -euo pipefail
cd "$(dirname "$0")/.."

release=$1
files=$(mktemp -d)
gh release download "$release" --dir "$files"

{
  cat <<DART
// Written by tool/pin_binaries.sh.

/// The GitHub release with the native libraries.
const release = '$release';

/// SHA-256 by Rust target. Targets that are missing here are built from source.
const checksums = <String, String>{
DART
  for file in "$files"/*; do
    name=$(basename "$file")
    echo "  '${name%.*}': '$(shasum -a 256 "$file" | cut -d' ' -f1)',"
  done
  echo '};'
} > hook/prebuilt.dart
dart format hook/prebuilt.dart
