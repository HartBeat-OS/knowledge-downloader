#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$PWD"
SRC="$ROOT/build/HartBeat OS Knowledge Downloader.app"
DEST="/Applications/HartBeat OS Knowledge Downloader.app"
LEGACY="/Applications/HartBeat OS Video Downloader.app"
CURRENT="$DEST"
if [[ -d "$LEGACY" && ! -e "$DEST" ]]; then CURRENT="$LEGACY"; fi
if [[ -e "$LEGACY" && -e "$DEST" ]]; then echo "Both app names exist; resolve manually before upgrade." >&2; exit 1; fi
BACKUP="$HOME/Library/Application Support/HartBeatOS/VideoDownloader/Backups/$(date +%Y%m%d-%H%M%S)-pre-1.7.9"
[[ -d "$SRC" && -d "$CURRENT" ]] || { echo 'Built candidate and current installed app must both exist.' >&2; exit 1; }
/usr/bin/codesign --verify --strict "$SRC"
[[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$SRC/Contents/Info.plist")" == 1.7.9 ]]
if /usr/bin/pgrep -x HartBeatVideo >/dev/null; then echo 'Quit all Knowledge Downloader and Video Downloader windows first.' >&2; exit 1; fi
mkdir -p "$BACKUP"
/usr/bin/ditto "$CURRENT" "$BACKUP/$(basename "$CURRENT")"
SUPPORT="$HOME/Library/Application Support/HartBeatOS/VideoDownloader"
for name in main.swift README.md INSTALL_MAC.md; do
  if [[ -f "$SUPPORT/$name" ]]; then cp "$SUPPORT/$name" "$BACKUP/$name"; fi
done
/usr/bin/codesign --verify --strict "$SRC"
# Stage replacement on same filesystem; leave original intact until staged copy verifies.
STAGE=$(sudo /usr/bin/mktemp -d /Applications/.hartbeat-upgrade.XXXXXX)
OLD="$STAGE/previous.app"
NEW="$STAGE/new.app"
sudo /usr/bin/ditto "$SRC" "$NEW"
sudo /usr/bin/codesign --verify --strict "$NEW"
sudo mv "$CURRENT" "$OLD"
if ! sudo mv "$NEW" "$DEST"; then sudo mv "$OLD" "$CURRENT"; exit 1; fi
if ! /usr/bin/codesign --verify --strict "$DEST"; then
  sudo mv "$DEST" "$NEW"; sudo mv "$OLD" "$CURRENT"; exit 1
fi
# Keep original in the backup folder; remove only the uniquely created staging folder.
sudo rm -rf "$STAGE"
mkdir -p "$SUPPORT"
cp "$ROOT/main.swift" "$ROOT/README.md" "$ROOT/INSTALL_MAC.md" "$SUPPORT/"
echo "Installed 1.7.9. Previous version backup: $BACKUP"
/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$DEST/Contents/Info.plist"
