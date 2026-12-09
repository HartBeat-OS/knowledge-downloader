#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$PWD"
APP="$ROOT/build/HartBeat OS Knowledge Downloader.app"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
  echo 'Requires an Apple Silicon Mac.' >&2; exit 1
fi
mkdir -p "$ROOT/build"
STAGE=$(mktemp -d "$ROOT/build/.candidate.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT
BUNDLE="$STAGE/HartBeat OS Knowledge Downloader.app"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"
/usr/bin/ditto "$ROOT/Resources" "$BUNDLE/Contents/Resources"
cp "$ROOT/Info.plist" "$BUNDLE/Contents/Info.plist"
/usr/bin/plutil -lint "$BUNDLE/Contents/Info.plist"
/usr/bin/xcrun swiftc -O -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/main.swift" -o "$BUNDLE/Contents/MacOS/HartBeatVideo"
/usr/bin/codesign --force --sign - "$BUNDLE"
/usr/bin/codesign --verify --strict "$BUNDLE"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$BUNDLE/Contents/Info.plist")
[[ "$VERSION" == 1.7.9 ]]
if [[ -e "$APP" ]]; then
  echo "Build already exists at $APP; move it aside before rebuilding." >&2; exit 1
fi
mv "$BUNDLE" "$APP"
echo "Built v$VERSION at $APP. Existing installed app was not modified."
/usr/bin/file "$APP/Contents/MacOS/HartBeatVideo"
