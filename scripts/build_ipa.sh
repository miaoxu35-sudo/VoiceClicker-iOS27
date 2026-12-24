#!/usr/bin/env bash
set -euo pipefail

# Cross-compiles standalone VoiceClicker.ipa (arm64, iOS 15.0+ with native iOS 26/27 Liquid Glass)
# using Clang + ld64.lld + Theos iOS SDK + Procursus ldid.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${ROOT_DIR}"

OUT_DIR="${1:-build}"
SDK_PATH="${IOS_SDK_PATH:-/tmp/ios-toolchain/sdk/iPhoneOS16.5.sdk}"
LDID_BIN="${LDID_BIN:-/tmp/ios-toolchain/ldid_linux_x86_64}"
CLANG_BIN="${CLANG_BIN:-clang}"
TARGET_TRIPLE="arm64-apple-ios15.0"

APP_NAME="VoiceClicker"
PAYLOAD_DIR="${OUT_DIR}/Payload"
APP_DIR="${PAYLOAD_DIR}/${APP_NAME}.app"
IPA_PATH="${OUT_DIR}/${APP_NAME}.ipa"

if [ ! -d "${SDK_PATH}" ]; then
    echo "Error: iOS SDK not found at ${SDK_PATH}" >&2
    exit 1
fi
if [ ! -x "${LDID_BIN}" ]; then
    echo "Error: ldid not found at ${LDID_BIN}" >&2
    exit 1
fi

rm -rf "${OUT_DIR}/obj" "${PAYLOAD_DIR}" "${IPA_PATH}"
mkdir -p "${OUT_DIR}/obj" "${APP_DIR}"

COMPILE_FLAGS=(
    -target "${TARGET_TRIPLE}"
    -isysroot "${SDK_PATH}"
    -fobjc-arc
    -O2
    -Wall
    -Wno-deprecated-declarations
    -I src
)

SOURCES=(
    "src/VCGlassKit.m"
    "src/VCModels.m"
    "src/VCVoiceEngine.m"
    "src/VCPiPHUDController.m"
    "src/VCOnboardingViewController.m"
    "src/VCMainViewController.m"
    "src/main.m"
)

OBJS=()
echo "[1/4] Compiling VoiceClicker for ${TARGET_TRIPLE}..."
for src in "${SOURCES[@]}"; do
    base="$(basename "${src}" .m)"
    obj="${OUT_DIR}/obj/${base}.o"
    "${CLANG_BIN}" "${COMPILE_FLAGS[@]}" -c "${src}" -o "${obj}"
    OBJS+=("${obj}")
done

echo "[2/4] Linking ${APP_NAME}..."
"${CLANG_BIN}" \
    -target "${TARGET_TRIPLE}" \
    -isysroot "${SDK_PATH}" \
    -fuse-ld=lld \
    -Wl,-platform_version,ios,16.2,26.0 \
    -ObjC \
    -framework Foundation \
    -framework UIKit \
    -framework AVFoundation \
    -framework AVKit \
    -framework CoreGraphics \
    -framework QuartzCore \
    -framework CoreMedia \
    -framework CoreVideo \
    "${OBJS[@]}" \
    -o "${APP_DIR}/${APP_NAME}"

echo "[3/4] Generating Liquid Glass icons, copying Info.plist & signing..."
python3 "${SCRIPT_DIR}/generate_icons.py" "${APP_DIR}"
cp Info.plist "${APP_DIR}/Info.plist"
"${LDID_BIN}" -S "${APP_DIR}/${APP_NAME}"

echo "[4/4] Packaging ${IPA_PATH}..."
(cd "${OUT_DIR}" && zip -qr "${APP_NAME}.ipa" Payload)

file "${APP_DIR}/${APP_NAME}"
ls -lh "${IPA_PATH}"
echo "SUCCESS!"
