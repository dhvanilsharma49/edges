#!/bin/sh
# Runs the tests, then builds build/Edges.app. OUT=dir and UNIVERSAL=1 are used by tools/dmg.sh.
set -e
cd "$(dirname "$0")"
OUT=${OUT:-build}
APP=$OUT/Edges.app
mkdir -p $APP/Contents/MacOS build
swiftc Sources/Recognizer.swift Tests/main.swift -o build/tests
build/tests
compile() { swiftc -O -file-prefix-map "$PWD=." Sources/*.swift "$@"; }
if [ -n "$UNIVERSAL" ]; then
  for arch in arm64 x86_64; do compile -target $arch-apple-macos26.0 -o $OUT/Edges-$arch; done
  lipo -create $OUT/Edges-arm64 $OUT/Edges-x86_64 -output $APP/Contents/MacOS/Edges
else
  compile -o $APP/Contents/MacOS/Edges
fi
mkdir -p $APP/Contents/Resources $OUT/Edges.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s docs/icon.png --out $OUT/Edges.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s * 2)) $((s * 2)) docs/icon.png --out $OUT/Edges.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $OUT/Edges.iconset -o $APP/Contents/Resources/Edges.icns
cat > $APP/Contents/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.edges</string>
<key>CFBundleName</key><string>Edges</string>
<key>CFBundleExecutable</key><string>Edges</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>CFBundleIconFile</key><string>Edges</string>
<key>CFBundleShortVersionString</key><string>1.1.1</string>
<key>CFBundleVersion</key><string>3</string>
</dict></plist>
PLIST
codesign --force -s - $APP
