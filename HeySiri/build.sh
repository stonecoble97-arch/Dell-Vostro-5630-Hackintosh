#!/bin/bash
# Build HeySiri.app into ~/Applications (or $HEYSIRI_APP).
# Needs the Xcode Command Line Tools: xcode-select --install
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="${HEYSIRI_APP:-$HOME/Applications/HeySiri.app}"

if ! command -v swiftc >/dev/null 2>&1; then
    echo "swiftc not found. Install the Xcode Command Line Tools first: xcode-select --install" >&2
    exit 1
fi

mkdir -p "$APP/Contents/MacOS"
cp "$DIR/Info.plist" "$APP/Contents/Info.plist"
swiftc -O -o "$APP/Contents/MacOS/HeySiri" "$DIR/HeySiri.swift" \
    -framework Foundation -framework CoreGraphics -framework ApplicationServices
codesign --force --sign - "$APP"
echo "Built $APP"
