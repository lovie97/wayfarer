#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
BUILD_ROOT="${WAYFARER_BUILD_ROOT:-$PWD/build}"
DESTINATION="${1:-simulator}"
command -v xcodegen >/dev/null || { print -u2 'Install XcodeGen before generating the project.'; exit 1; }
python3 scripts/build-localizations.py
xcodegen generate
BUILD_STAMP="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
case "$DESTINATION" in
  simulator)
    xcodebuild -project Wayfarer.xcodeproj -scheme Wayfarer -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath "$BUILD_ROOT/DerivedData" CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- WAYFARER_BUILD_TIMESTAMP="$BUILD_STAMP" build
    ;;
  device)
    xcodebuild -project Wayfarer.xcodeproj -scheme Wayfarer -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -archivePath "$BUILD_ROOT/Wayfarer.xcarchive" -derivedDataPath "$BUILD_ROOT/DeviceDerivedData" CODE_SIGNING_ALLOWED=NO WAYFARER_BUILD_TIMESTAMP="$BUILD_STAMP" archive
    STAGING_DIR="$(mktemp -d "$BUILD_ROOT/package.XXXXXX")"
    trap 'rm -rf "$STAGING_DIR"' EXIT
    mkdir -p "$STAGING_DIR/Payload"
    ditto "$BUILD_ROOT/Wayfarer.xcarchive/Products/Applications/Wayfarer.app" "$STAGING_DIR/Payload/Wayfarer.app"
    /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$STAGING_DIR/Payload/Wayfarer.app/Info.plist"
    ditto -c -k --sequesterRsrc --keepParent "$STAGING_DIR/Payload" "$BUILD_ROOT/Wayfarer-0.1.0-unsigned.ipa"
    shasum -a 256 "$BUILD_ROOT/Wayfarer-0.1.0-unsigned.ipa" > "$BUILD_ROOT/Wayfarer-0.1.0-unsigned.ipa.sha256"
    print "Unsigned package: $BUILD_ROOT/Wayfarer-0.1.0-unsigned.ipa"
    ;;
  *) print -u2 'Usage: scripts/build.sh simulator|device'; exit 2 ;;
esac
