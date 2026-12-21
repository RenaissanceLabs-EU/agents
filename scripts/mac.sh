#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app="$work/Renaissance Studio.app"
bin="$app/Contents/MacOS"
icons="$work/Studio.iconset"
mkdir -p "$bin" "$icons" "$app/Contents/Resources" dist
cp mac/Info.plist "$app/Contents/"
bash scripts/frameworks.sh "$1" "$app"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" docs/assets/mark.png --out "$icons/icon_${size}x${size}.png" >/dev/null
  sips -z "$((size*2))" "$((size*2))" docs/assets/mark.png --out "$icons/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/Studio.icns"
xcrun swiftc -parse-as-library -target arm64-apple-macosx14.0 -module-cache-path "$work/cache" mac/*.swift -o "$bin/Studio"
codesign --force --sign - "$bin/renaissance"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" dist/Renaissance-Studio-macOS-arm64.zip
