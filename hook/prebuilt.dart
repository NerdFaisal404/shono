// Written by tool/pin_binaries.sh.

/// The GitHub release with the native libraries.
const release = 'native-v0.1.0';

/// SHA-256 by Rust target. Targets that are missing here are built from source.
const checksums = <String, String>{
  'aarch64-apple-darwin':
      'c55679d43bc1ec606bb0175a4ae10ac43772b28ca0b0915184a4ae05546ffc9a',
  'aarch64-apple-ios-sim':
      '34711c1d97a2966b8d442f912aeb5801c27983b4a4294fd1ea31ae3c0738c3a9',
  'aarch64-apple-ios':
      'ac86e2a7c0836050b59f695bf9abe3cea00b28a5037e806e859dfa447328c8a5',
  'aarch64-linux-android':
      '983c8d5d43f855750d3d8b0fb791fb231a2fb44fed3898561faa0b50374a0adc',
  'armv7-linux-androideabi':
      '212c28d90ce8477dcde8fe8c302855b7c5f0f248b16759f4fde3569a6e0c5755',
  'x86_64-apple-darwin':
      'df10ba58ce84e4bfed3cd8df06977c263821066f5870fe9fbf02fc519cd761d5',
  'x86_64-apple-ios':
      'bc564ed1a2f028d35137e4e54a3be430f7e8b86b34b4325f76d19cc0b8a70cfd',
  'x86_64-linux-android':
      'da631cd8ea30dac4f5e6bc14612f5c03df314900655dc7cbeaf6deaef2a4decc',
};
