#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -s) == Darwin ]] || { echo 'Run on macOS'; exit 1; }
arch=$(uname -m)
case "$arch" in
 arm64) triplet=arm64-osx; sdk=3.44.9; export MACOSX_DEPLOYMENT_TARGET=12.3; extra=(--screencapturekit);;
 x86_64) triplet=x64-osx; sdk=3.24.5; export MACOSX_DEPLOYMENT_TARGET=10.14; extra=();;
 *) exit 1;;
esac
for cmd in flutter cargo rustup python3 git pod brew cmake pkg-config nasm; do command -v "$cmd" >/dev/null || { echo "Missing: $cmd"; exit 1; }; done
xcodebuild -version
flutter --version | head -1 | grep -F "Flutter $sdk " || { echo "Required Flutter $sdk"; exit 1; }
export VCPKG_ROOT="${VCPKG_ROOT:-$HOME/vcpkg}"
[[ -x "$VCPKG_ROOT/vcpkg" ]] || { echo 'Set VCPKG_ROOT to bootstrapped vcpkg'; exit 1; }
export VCPKG_DEFAULT_TRIPLET="$triplet" VCPKG_DEFAULT_HOST_TRIPLET="$triplet"
export PATH="$(brew --prefix llvm)/bin:$PATH"
export LIBCLANG_PATH="$(brew --prefix llvm)/lib"
if [[ $arch == arm64 ]]; then
  export PATH="$(brew --prefix gnu-sed)/libexec/gnubin:$PATH"
  flutter config --no-enable-swift-package-manager
  bash .github/patches/apply_flutter_3.44_source_patches.sh
  python3 - <<'PY'
from pathlib import Path
for name in ['flutter/macos/Podfile','flutter/macos/Runner.xcodeproj/project.pbxproj','Cargo.toml']:
 p=Path(name); s=p.read_text(); s=s.replace("platform :osx, '10.14'", "platform :osx, '12.3'").replace('MACOSX_DEPLOYMENT_TARGET = 10.14;', 'MACOSX_DEPLOYMENT_TARGET = 12.3;').replace('osx_minimum_system_version = "10.14"','osx_minimum_system_version = "12.3"'); p.write_text(s)
PY
fi
"$VCPKG_ROOT/vcpkg" install --triplet "$triplet" --x-install-root="$VCPKG_ROOT/installed"
(cd flutter && flutter pub get --enforce-lockfile)
if [[ $arch == arm64 ]]; then
  command -v flutter_rust_bridge_codegen >/dev/null || { echo 'Install flutter_rust_bridge_codegen 1.80.1 and cargo-expand 1.0.95 (see README-macOS.md)'; exit 1; }
  flutter_rust_bridge_codegen --rust-input ./src/flutter_ffi.rs --dart-output ./flutter/lib/generated_bridge.dart --c-output ./flutter/macos/Runner/bridge_generated.h
fi
python3 build.py --flutter --hwcodec --unix-file-copy-paste "${extra[@]}"
app=flutter/build/macos/Build/Products/Release/Dttch.app
[[ -x "$app/Contents/MacOS/Dttch" && -x "$app/Contents/MacOS/service" ]]
file "$app/Contents/MacOS/Dttch"
echo "Built $app. Test locally before distribution."
