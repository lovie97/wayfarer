#!/bin/zsh
set -euo pipefail
SCRIPT_DIR="${0:A:h}"
PROJECT_ROOT="${SCRIPT_DIR:h}"
PACKAGE_DIR="${PROJECT_ROOT}/Native/RoamPairingFFI"
BUILD_DIR="${PROJECT_ROOT}/.build/native"
OUTPUT_DIR="${PROJECT_ROOT}/Frameworks/RoamPairingFFI.xcframework"
STAGING_DIR="${BUILD_DIR}/RoamPairingFFI.xcframework"
CARGO_BIN="${WAYFARER_CARGO:-$(command -v cargo)}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-$(xcode-select -p)}"
export CARGO_TARGET_DIR="${BUILD_DIR}/target"
mkdir -p "${BUILD_DIR}" "${PROJECT_ROOT}/Frameworks"
"${CARGO_BIN}" build --locked --manifest-path "${PACKAGE_DIR}/Cargo.toml" --release --target aarch64-apple-ios
"${CARGO_BIN}" build --locked --manifest-path "${PACKAGE_DIR}/Cargo.toml" --release --target aarch64-apple-ios-sim
# Only replace generated artifacts after both source builds have succeeded.
if [[ -e "${STAGING_DIR}" ]]; then
  mv "${STAGING_DIR}" "${BUILD_DIR}/staging-$(date +%s)"
fi
"${DEVELOPER_DIR}/usr/bin/xcodebuild" -create-xcframework \
    -library "${CARGO_TARGET_DIR}/aarch64-apple-ios/release/libroam_pairing_ffi.a" \
    -headers "${PACKAGE_DIR}/include" \
    -library "${CARGO_TARGET_DIR}/aarch64-apple-ios-sim/release/libroam_pairing_ffi.a" \
    -headers "${PACKAGE_DIR}/include" \
    -output "${STAGING_DIR}"
if [[ -e "${OUTPUT_DIR}" ]]; then
  mv "${OUTPUT_DIR}" "${BUILD_DIR}/previous-$(date +%s).xcframework"
fi
mv "${STAGING_DIR}" "${OUTPUT_DIR}"
print "Built ${OUTPUT_DIR} from the pinned Rust sources."
