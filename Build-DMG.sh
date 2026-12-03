#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -s) == Darwin ]]
app=flutter/build/macos/Build/Products/Release/Dttch.app
[[ -x "$app/Contents/MacOS/Dttch" ]] || { echo 'Build app first'; exit 1; }
arch=$(uname -m); [[ $arch == arm64 ]] && suffix=ARM64 || suffix=x64
stage=$(mktemp -d); trap 'rm -rf "$stage"' EXIT
/usr/bin/ditto "$app" "$stage/Dttch.app"
ln -s /Applications "$stage/Applications"
mkdir -p dist
out="dist/DTTCH-macOS-$suffix.dmg"
[[ ! -e "$out" ]] || { echo "Move existing $out first"; exit 1; }
hdiutil create -volname DTTCH -srcfolder "$stage" -format UDZO "$out"
shasum -a 256 "$out"
echo 'Development DMG: Developer ID signing and notarization required before public release.'
