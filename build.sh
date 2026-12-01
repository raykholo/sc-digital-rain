#!/bin/sh
# Make dist/digital-rain.zip: one folder named after the plugin id, as Install expects.
set -e
cd "$(dirname "$0")"
tmp=$(mktemp -d)
mkdir "$tmp/digital-rain"
cp plugin.json rain.wgsl digital-rain.json "$tmp/digital-rain/"
mkdir -p dist
rm -f dist/digital-rain.zip
(cd "$tmp" && zip -qr "$OLDPWD/dist/digital-rain.zip" digital-rain)
rm -rf "$tmp"
echo dist/digital-rain.zip
