#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP="$PWD/build/HartBeat OS Knowledge Downloader.app"
DEST="/Applications/HartBeat OS Knowledge Downloader.app"
OLD="/Applications/HartBeat OS Video Downloader.app"
ROOT="$HOME/Developer/HartBeatOS"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
[[ "${1:-}" == "--install-for-test" ]] || { echo "Candidate only. Use --install-for-test to explicitly install locally."; exit 1; }
[[ "$EUID" -ne 0 ]] || { echo "STOP: Run the test installer as your logged-in user, without sudo."; exit 1; }
source ./ScreenPermissionPolicy.sh


plist() { /usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist"; }
verify_candidate() {
    [[ -d "$1" && ! -L "$1" ]]
    [[ "$(plist "$1" CFBundleIdentifier)" == com.hartbeatos.videodownloader ]]
    [[ "$(plist "$1" CFBundleShortVersionString)" == 1.8.0 ]]
    [[ "$(plist "$1" CFBundleVersion)" == 10817 ]]
    [[ "$(plist "$1" HartBeatReleaseCandidate)" == RC17 ]]
    for document in LICENSE.txt USER_GUIDE.md INSTALL_MAC.md ThirdPartyNotices.txt HartBeatOS-Header.png; do
        [[ -s "$1/Contents/Resources/$document" ]]
    done
    /usr/bin/codesign --verify --strict --verbose=2 "$1"
    printf '%s  %s\n' 7efe65198aa9ec3cf6b90472660fadec08794f791194194963a0227e61efdc81 "$1/Contents/Resources/HartBeatOS-KnowledgeDownloader.icns" | /usr/bin/shasum -a 256 -c -
}
echo "=== Verify exact RC17 build ==="
verify_candidate "$APP"
if /usr/bin/pgrep -x HartBeatVideo >/dev/null; then echo "STOP: Quit Knowledge Downloader with Command-Q."; exit 1; fi
# Preflight exact application names, identities and version before moving anything.
for existing in "$OLD" "$DEST"; do
    if [[ -e "$existing" || -L "$existing" ]]; then
        [[ -d "$existing" && ! -L "$existing" ]] || { echo "STOP: unexpected application path $existing"; exit 1; }
        [[ "$(plist "$existing" CFBundleIdentifier)" == com.hartbeatos.videodownloader ]] || { echo "STOP: unexpected bundle ID at $existing"; exit 1; }
        case "$(plist "$existing" CFBundleShortVersionString)" in
            1.7.8|1.7.9) ;;
            1.8.0)
                case "$(plist "$existing" CFBundleVersion)" in
                    10800|10801|10802|10803|10804|10805|10806|10807|10808|10809|10810|10811|10812|10813|10814|10815|10816|10817) ;;
                    *) echo "STOP: unexpected installed build at $existing"; exit 1;;
                esac ;;
            *) echo "STOP: refusing to replace an unexpected version at $existing"; exit 1 ;;
        esac
    fi
done
# Decide before moving the prior app. Prefer the canonical installed app.
# Fresh installations, unreadable identities and stable certificate-signed
# candidates are never automatically reset. Explicit --install-for-test is
# the consent to this development-only per-upgrade action.
RESET_SCREEN_PERMISSION=0
candidate_details=$(/usr/bin/codesign -d --verbose=4 "$APP" 2>&1) || candidate_details=""
previous_details=""
if [[ -d "$DEST" ]]; then
    previous_details=$(/usr/bin/codesign -d --verbose=4 "$DEST" 2>&1) || previous_details=""
elif [[ -d "$OLD" ]]; then
    previous_details=$(/usr/bin/codesign -d --verbose=4 "$OLD" 2>&1) || previous_details=""
fi
if hartbeat_should_reset_screen_permission "$candidate_details" "$previous_details"; then
    RESET_SCREEN_PERMISSION=1
    echo "Screen permission refresh scheduled after this verified ad-hoc upgrade."
else
    echo "Screen permission refresh not required or identity could not be determined safely."
fi
BACKUP=$(mktemp -d "$ROOT/knowledge-downloader-app-backup.XXXXXX")
STAGE=$(mktemp -d "/Applications/.hartbeat-install.XXXXXX")
STAGED="$STAGE/HartBeat OS Knowledge Downloader.app"
echo "=== Stage and verify RC17 before changes ==="
/usr/bin/ditto "$APP" "$STAGED"
verify_candidate "$STAGED"
echo "=== Preserve previous installed apps ==="
echo "BACKUP_PATH=$BACKUP"
# Explicit, reversible renames of known bundle paths only.
rollback() {
    echo "Install interrupted. Backups are retained at $BACKUP."
    if [[ ! -e "$DEST" && ! -L "$DEST" && -e "$BACKUP/HartBeat OS Knowledge Downloader.app.backup" ]]; then
        mv "$BACKUP/HartBeat OS Knowledge Downloader.app.backup" "$DEST" && "$LSREGISTER" -f "$DEST" || true
    fi
    if [[ ! -e "$OLD" && ! -L "$OLD" && -e "$BACKUP/HartBeat OS Video Downloader.app.backup" ]]; then
        mv "$BACKUP/HartBeat OS Video Downloader.app.backup" "$OLD" && "$LSREGISTER" -f "$OLD" || true
    fi
}
if /usr/bin/pgrep -x HartBeatVideo >/dev/null; then
    echo "STOP: Quit Knowledge Downloader before replacing the installed app. Staged copy retained at $STAGE."
    exit 1
fi
trap rollback ERR
for existing in "$OLD" "$DEST"; do
    if [[ -e "$existing" ]]; then
        "$LSREGISTER" -u "$existing" || true
        mv "$existing" "$BACKUP/$(basename "$existing").backup"
    fi
done
[[ ! -e "$DEST" && ! -L "$DEST" ]]
mv "$STAGED" "$DEST"
rmdir "$STAGE"
verify_candidate "$DEST"
trap - ERR
"$LSREGISTER" -u "$APP" || true
"$LSREGISTER" -f "$DEST"
killall Dock || true
echo "=== Installed v$(plist "$DEST" CFBundleShortVersionString) build $(plist "$DEST" CFBundleVersion) ==="
echo "BACKUP_PATH=$BACKUP"
echo "GitHub unchanged."
# AT MOST ONE reset, scoped to the project's exact ID and screen recording.
# Runs only after install, signature verification and registration succeed.
# A reset removes old consent; macOS must obtain new consent from the user.
if [[ "$RESET_SCREEN_PERMISSION" == 1 ]]; then
    installed_details=$(/usr/bin/codesign -d --verbose=4 "$DEST" 2>&1) || installed_details=""
    built_hash=$(hartbeat_cdhash "$candidate_details" || true)
    installed_hash=$(hartbeat_cdhash "$installed_details" || true)
    if [[ -z "$built_hash" || "$built_hash" != "$installed_hash" ]]; then
        echo "SCREEN_PERMISSION_RESET=SKIPPED (installed identity could not be confirmed)"
    elif /usr/bin/pgrep -x HartBeatVideo >/dev/null; then
        echo "SCREEN_PERMISSION_RESET=SKIPPED (app is running)"
    elif /usr/bin/tccutil reset ScreenCapture com.hartbeatos.videodownloader; then
        echo "SCREEN_PERMISSION_RESET=SUCCESS"
        echo "Approve Screen & System Audio Recording when macOS asks. No other app grants changed."
    else
        echo "SCREEN_PERMISSION_RESET=FAILED"
        echo "Install succeeded. Use HartBeat Screen Permission Reset manually if needed; no retries."
    fi
else
    echo "SCREEN_PERMISSION_RESET=SKIPPED (no qualifying identity change)"
fi
/usr/bin/open "$DEST"
