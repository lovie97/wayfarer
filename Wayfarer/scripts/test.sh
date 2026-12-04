#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
python3 scripts/build-localizations.py
xcodegen generate
TEST_DEVICE="${WAYFARER_TEST_DEVICE:-platform=iOS Simulator,name=Wayfarer QA}"
TEST_RESULT="build/Tests-$(date -u +%Y%m%dT%H%M%SZ).xcresult"
xcodebuild -project Wayfarer.xcodeproj -scheme Wayfarer -destination "$TEST_DEVICE" -derivedDataPath build/DerivedData -resultBundlePath "$TEST_RESULT" CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- test
