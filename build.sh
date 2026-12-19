#!/bin/sh
# Builds build/Edges.app. Run tests first.
set -e
cd "$(dirname "$0")"
mkdir -p build/Edges.app/Contents/MacOS
swiftc Sources/Recognizer.swift Tests/main.swift -o build/tests
build/tests
swiftc -O Sources/*.swift -o build/Edges.app/Contents/MacOS/Edges
mkdir -p build/Edges.app/Contents/Resources build/Edges.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s docs/icon.png --out build/Edges.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s * 2)) $((s * 2)) docs/icon.png --out build/Edges.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns build/Edges.iconset -o build/Edges.app/Contents/Resources/Edges.icns
cat > build/Edges.app/Contents/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.edges</string>
<key>CFBundleName</key><string>Edges</string>
<key>CFBundleExecutable</key><string>Edges</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>CFBundleIconFile</key><string>Edges</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
</dict></plist>
PLIST
codesign --force -s - build/Edges.app
