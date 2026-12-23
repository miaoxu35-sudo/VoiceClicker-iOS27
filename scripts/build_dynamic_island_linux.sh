#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SDK="${IOS_SDK:-/tmp/ios-toolchain/sdk/iPhoneOS16.5.sdk}"
LDID="${LDID_BIN:-/tmp/ios-toolchain/ldid_linux_x86_64}"
SWIFTC="${SWIFTC_BIN:-$(command -v swiftc || echo /usr/share/swift/usr/bin/swiftc)}"
OUT_DIR="${1:-$ROOT_DIR/dist_island}"
OBJ_DIR="$OUT_DIR/obj"
MOD_CACHE="$OUT_DIR/modcache"
APP_DIR="$OUT_DIR/Payload/VoiceClicker.app"
EXT_DIR="$APP_DIR/PlugIns/VoiceClickerWidget.appex"

rm -rf "$OUT_DIR"
mkdir -p "$OBJ_DIR" "$MOD_CACHE" "$APP_DIR" "$EXT_DIR"

echo "[1/7] Checking toolchain & preparing clean iOS Swift resource-dir..."
"$SWIFTC" --version
clang --version | head -n 1
test -d "$SDK" || { echo "Missing SDK at $SDK"; exit 1; }

SWIFT_REAL="$(readlink -f "$SWIFTC")"
SWIFT_BASE_RES="$(dirname "$SWIFT_REAL")/../lib/swift"
SWIFT_RES_DIR="$OUT_DIR/swift-resource-dir"
mkdir -p "$SWIFT_RES_DIR"
for item in clang shims _InternalSwiftScanDependencies; do
  if [ -e "$SWIFT_BASE_RES/$item" ]; then
    ln -s "$SWIFT_BASE_RES/$item" "$SWIFT_RES_DIR/$item"
  fi
done
ln -s "$SDK/usr/lib/swift" "$SWIFT_RES_DIR/iphoneos"
if [ -d "/tmp/ios-toolchain/apinotes" ]; then
  ln -s "/tmp/ios-toolchain/apinotes" "$SWIFT_RES_DIR/apinotes"
  cp -f /tmp/ios-toolchain/apinotes/Dispatch.apinotes "$SDK/usr/include/dispatch/Dispatch.apinotes"
  cp -f /tmp/ios-toolchain/apinotes/os.apinotes "$SDK/usr/include/os/os.apinotes"
fi
SWIFTUI_IFACE="$SDK/System/Library/Frameworks/SwiftUI.framework/Modules/SwiftUI.swiftmodule/arm64-apple-ios.swiftinterface"
if [ -f "$SWIFTUI_IFACE" ]; then
  sed -i 's/Accessing Environment<\\(Value.self)>'\''s value/Accessing Environment'\''s value/g' "$SWIFTUI_IFACE"
fi

TARGET="arm64-apple-ios16.2"

echo "[2/7] Cross-compiling shared ActivityAttributes module (VCShared)..."
"$SWIFTC" \
  -target "$TARGET" \
  -sdk "$SDK" \
  -resource-dir "$SWIFT_RES_DIR" \
  -swift-version 5 \
  -wmo \
  -module-cache-path "$MOD_CACHE" \
  -parse-as-library \
  -application-extension \
  -module-name VCShared \
  -O \
  -emit-module -emit-module-path "$OBJ_DIR/VCShared.swiftmodule" \
  -emit-object -o "$OBJ_DIR/VCShared.o" \
  "$ROOT_DIR/shared/VCLiveActivityAttributes.swift"

echo "[3/7] Cross-compiling main app Swift bridge (VCLiveActivityManager)..."
"$SWIFTC" \
  -target "$TARGET" \
  -sdk "$SDK" \
  -resource-dir "$SWIFT_RES_DIR" \
  -swift-version 5 \
  -wmo \
  -module-cache-path "$MOD_CACHE" \
  -parse-as-library \
  -I "$OBJ_DIR" \
  -module-name VoiceClicker \
  -O \
  -emit-object -o "$OBJ_DIR/VCAppSwift.o" \
  -emit-objc-header -emit-objc-header-path "$OBJ_DIR/VoiceClicker-Swift.h" \
  "$ROOT_DIR/src/VCLiveActivityManager.swift"

echo "[4/7] Cross-compiling main app Objective-C sources..."
OBJC_FILES=(
  "$ROOT_DIR/src/VCGlassKit.m"
  "$ROOT_DIR/src/VCModels.m"
  "$ROOT_DIR/src/VCVoiceEngine.m"
  "$ROOT_DIR/src/VCPiPHUDController.m"
  "$ROOT_DIR/src/VCMainViewController.m"
  "$ROOT_DIR/src/main.m"
)

OBJ_LIST=("$OBJ_DIR/VCShared.o" "$OBJ_DIR/VCAppSwift.o")
for f in "${OBJC_FILES[@]}"; do
  base="$(basename "$f" .m)"
  clang \
    -target "$TARGET" \
    -isysroot "$SDK" \
    -fobjc-arc \
    -fmodules \
    -fmodules-cache-path="$MOD_CACHE" \
    -O2 -Wall -Wno-unused-function \
    -I"$ROOT_DIR/src" \
    -I"$OBJ_DIR" \
    -c "$f" \
    -o "$OBJ_DIR/$base.o"
  OBJ_LIST+=("$OBJ_DIR/$base.o")
done

echo "[5/7] Linking main app arm64 binary (SDK 26.0 Liquid Glass flag)..."
clang \
  -target "$TARGET" \
  -isysroot "$SDK" \
  -fuse-ld=lld \
  -Wl,-platform_version,ios,16.2,26.0 \
  -L"$SDK/usr/lib/swift" \
  -F"$SDK/System/Library/Frameworks" \
  -Wl,-rpath,/usr/lib/swift \
  -Wl,-rpath,@executable_path/Frameworks \
  -framework UIKit \
  -framework Foundation \
  -framework AVFoundation \
  -framework AVKit \
  -framework CoreMedia \
  -framework CoreVideo \
  -framework CoreGraphics \
  -framework QuartzCore \
  -framework ActivityKit \
  -framework SwiftUI \
  "${OBJ_LIST[@]}" \
  -o "$APP_DIR/VoiceClicker"

echo "[6/7] Cross-compiling & linking VoiceClickerWidget.appex (-e _NSExtensionMain -u _main)..."
"$SWIFTC" \
  -target "$TARGET" \
  -sdk "$SDK" \
  -resource-dir "$SWIFT_RES_DIR" \
  -swift-version 5 \
  -wmo \
  -module-cache-path "$MOD_CACHE" \
  -parse-as-library \
  -application-extension \
  -I "$OBJ_DIR" \
  -module-name VoiceClickerWidget \
  -O \
  -emit-object -o "$OBJ_DIR/VCWidgetSwift.o" \
  "$ROOT_DIR/widget/VoiceClickerWidget.swift"

clang \
  -target "$TARGET" \
  -isysroot "$SDK" \
  -fuse-ld=lld \
  -fapplication-extension \
  -Wl,-platform_version,ios,16.2,26.0 \
  -Wl,-e,_NSExtensionMain \
  -Wl,-u,_main \
  -L"$SDK/usr/lib/swift" \
  -F"$SDK/System/Library/Frameworks" \
  -Wl,-rpath,/usr/lib/swift \
  -Wl,-rpath,@executable_path/Frameworks \
  -Wl,-rpath,@executable_path/../../Frameworks \
  -framework WidgetKit \
  -framework SwiftUI \
  -framework ActivityKit \
  -framework Foundation \
  -framework UIKit \
  "$OBJ_DIR/VCShared.o" \
  "$OBJ_DIR/VCWidgetSwift.o" \
  -o "$EXT_DIR/VoiceClickerWidget"

echo "[7/7] Generating icons, copying Info.plists, ad-hoc signing & packaging IPA..."
python3 "$ROOT_DIR/scripts/generate_icons.py" "$APP_DIR"
cp "$ROOT_DIR/Info.plist" "$APP_DIR/Info.plist"
cp "$ROOT_DIR/widget/Info.plist" "$EXT_DIR/Info.plist"

if [ -x "$LDID" ]; then
  "$LDID" -S "$EXT_DIR/VoiceClickerWidget"
  "$LDID" -S "$APP_DIR/VoiceClicker"
fi

file "$APP_DIR/VoiceClicker"
file "$EXT_DIR/VoiceClickerWidget"

(cd "$OUT_DIR" && zip -qr "VoiceClicker-DynamicIsland.ipa" Payload)
cp "$OUT_DIR/VoiceClicker-DynamicIsland.ipa" "$OUT_DIR/VoiceClicker.ipa"
ls -lh "$OUT_DIR/VoiceClicker-DynamicIsland.ipa"
echo "DYNAMIC ISLAND LINUX BUILD SUCCESS!"
