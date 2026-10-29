#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
APP="$HOME/Applications/HartBeat OS Video Downloader.app"
BIN="$APP/Contents/MacOS/HartBeatVideo"
RES="$APP/Contents/Resources"
SOURCE_DIR="$HOME/Library/Application Support/HartBeatOS/VideoDownloader"
for f in main.swift logo-dark.png logo-light.png LICENSE.txt repository-url.txt; do
  if [ ! -s "$HERE/$f" ]; then echo "ERROR: Missing $f" >&2; exit 1; fi
done
if [ ! -f "$BIN" ]; then echo "ERROR: Existing app not found at $APP" >&2; exit 1; fi
if pgrep -f '/HartBeat OS Video Downloader.app/Contents/MacOS/HartBeatVideo' >/dev/null; then
  echo 'Please quit HartBeat OS Video Downloader before updating.' >&2
  exit 1
fi
TMP="$(mktemp "${TMPDIR:-/tmp}/hbvideo.XXXXXX")"
trap 'rm -f "$TMP"' EXIT
xcrun swiftc -parse-as-library -framework SwiftUI -framework AppKit "$HERE/main.swift" -o "$TMP"
chmod 755 "$TMP"
mkdir -p "$RES" "$SOURCE_DIR/backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
cp -p "$BIN" "$SOURCE_DIR/backups/HartBeatVideo-$STAMP"
# Bundle the resources before replacing the working executable.
cp "$HERE/logo-light.png" "$RES/logo-light.png"
cp "$HERE/logo-dark.png" "$RES/logo-dark.png"
cp "$HERE/LICENSE.txt" "$RES/LICENSE.txt"
cp "$HERE/repository-url.txt" "$RES/repository-url.txt"
for f in logo-light.png logo-dark.png LICENSE.txt repository-url.txt; do
  if [ ! -s "$RES/$f" ]; then echo "ERROR: Could not install resource: $f" >&2; exit 1; fi
done
cp -p "$TMP" "$BIN"
chmod 755 "$BIN"
cp "$HERE/main.swift" "$SOURCE_DIR/main.swift"
echo "Installed HartBeat OS Video Downloader v1.7.4 at $APP"
open "$APP"
