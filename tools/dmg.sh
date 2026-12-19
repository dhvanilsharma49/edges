#!/bin/sh
# Makes build/Edges.dmg, without touching build/Edges.app.
set -e
cd "$(dirname "$0")/.."
rm -rf build/dist
OUT=build/dist UNIVERSAL=1 ./build.sh
mkdir -p build/dist/dmg
cp -R build/dist/Edges.app build/dist/dmg/
ln -s /Applications build/dist/dmg/Applications
hdiutil create -quiet -ov -volname Edges -srcfolder build/dist/dmg -format UDZO build/Edges.dmg
