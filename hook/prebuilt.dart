// Written by tool/pin_binaries.sh.

/// The GitHub release with the native libraries.
const release = 'native-v0.1.0';

/// SHA-256 by Rust target. Targets that are missing here are built from source.
const checksums = <String, String>{
  'aarch64-linux-android':
      '983c8d5d43f855750d3d8b0fb791fb231a2fb44fed3898561faa0b50374a0adc',
  'armv7-linux-androideabi':
      '212c28d90ce8477dcde8fe8c302855b7c5f0f248b16759f4fde3569a6e0c5755',
  'x86_64-linux-android':
      'da631cd8ea30dac4f5e6bc14612f5c03df314900655dc7cbeaf6deaef2a4decc',
};
