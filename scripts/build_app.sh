#!/bin/zsh
# 建置 Hourglass.app 到 build/ 資料夾
set -euo pipefail
cd "$(dirname "$0")/.."

APP=build/Hourglass.app
swift build -c release --product Hourglass

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Hourglass "$APP/Contents/MacOS/Hourglass"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# 圖示
if [[ ! -f build/AppIcon.icns ]]; then
  ICONSET=build/AppIcon.iconset
  rm -rf "$ICONSET"; mkdir -p "$ICONSET"
  swift scripts/make_icon.swift build/icon_1024.png 1024
  for sz in 16 32 128 256 512; do
    sips -z $sz $sz build/icon_1024.png --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null
    sips -z $((sz*2)) $((sz*2)) build/icon_1024.png --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o build/AppIcon.icns
fi
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

codesign --force --sign - "$APP" >/dev/null
echo "✅ 已建置：$PWD/$APP"
