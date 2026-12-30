#!/usr/bin/env bash
# Generates the example's Android and iOS projects. Run once, on a Mac, and
# commit the result.
set -euo pipefail
cd "$(dirname "$0")/../example"

flutter create --platforms android,ios --org dev.shono --project-name shono_example .
rm -f test/widget_test.dart
rmdir test 2>/dev/null || true

manifest=android/app/src/main/AndroidManifest.xml
grep -q android.permission.INTERNET "$manifest" || perl -0pi -e \
  's|(<manifest[^>]*>)|$1\n    <uses-permission android:name="android.permission.INTERNET" />|' "$manifest"

plutil -replace NSMicrophoneUsageDescription \
  -string 'To write down what you say. Audio stays on this device.' ios/Runner/Info.plist
# file_picker needs iOS 14.
perl -pi -e 's/(IPHONEOS_DEPLOYMENT_TARGET = )1[0-3]\.\d/${1}14.0/' ios/Runner.xcodeproj/project.pbxproj
