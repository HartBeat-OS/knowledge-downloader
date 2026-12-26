#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
APP="$PWD/build/HartBeat OS Knowledge Harvester.app"
DEST="/Applications/HartBeat OS Knowledge Harvester.app"
PREVIOUS="/Applications/HartBeat OS Knowledge Downloader.app"
OLD="/Applications/HartBeat OS Video Downloader.app"
USER_NEW="$HOME/Applications/HartBeat OS Knowledge Harvester.app"
USER_PREVIOUS="$HOME/Applications/HartBeat OS Knowledge Downloader.app"
USER_OLD="$HOME/Applications/HartBeat OS Video Downloader.app"
ROOT="$HOME/Library/Application Support/HartBeatOS/Knowledge Harvester/Backups"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
[[ "${1:-}" == "--install" && "$#" -eq 1 ]] || { echo "Run bash install-mac.sh --install after building." >&2; exit 1; }
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 && "$EUID" -ne 0 ]] || { echo "Requires an Apple Silicon Mac; run as your logged-in user, not sudo." >&2; exit 1; }
[[ -w /Applications ]] || { echo "STOP: No write access to /Applications. Ask your Mac administrator to assist with installing the locally built app." >&2; exit 1; }
source ./ScreenPermissionPolicy.sh
plist() { /usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist"; }
die() { printf 'STOP: %s\n' "$*" >&2; exit 1; }
verify_candidate() {
    [[ -d "$1" && ! -L "$1" ]] &&
    [[ "$(plist "$1" CFBundleIdentifier)" == com.hartbeatos.videodownloader ]] &&
    [[ "$(plist "$1" CFBundleDisplayName)" == "HartBeat OS Knowledge Harvester" ]] &&
    [[ "$(plist "$1" CFBundleName)" == "HartBeat OS Knowledge Harvester" ]] &&
    [[ "$(plist "$1" CFBundleShortVersionString)" == 1.8.4 ]] &&
    [[ "$(plist "$1" CFBundleVersion)" == 10882 ]] &&
    [[ "$(plist "$1" HartBeatReleaseCandidate)" == RC8 ]] || return 1
    for document in LICENSE.txt USER_GUIDE.md INSTALL_MAC.md ThirdPartyNotices.txt HartBeatOS-Header.png HartBeatOS-KnowledgeMultitool.png HartBeatOS-CrowdBuild-Invitation.jpg HartBeatOS-Genie.webp HartBeatOS-Maestro.webp HartBeatOS-Beats-Army.webp HartBeatOS-In-Action.webp; do
        [[ -s "$1/Contents/Resources/$document" ]] || return 1
    done
    for sample in "Test.mp3" "Test.aiff" "Expected Transcript.txt" "README.md"; do
        [[ -s "$1/Contents/Resources/Test Media/$sample" ]] || return 1
    done
    printf '%s  %s\n' 'b0bb564df41eaf60c50d987823653d4e621613264aac249fc2369cd964afd998' "$1/Contents/Resources/Test Media/Test.mp3" | /usr/bin/shasum -a 256 -c - || return 1
    printf '%s  %s\n' '9665a9e546022641cb6518179d5aa8662e8bd8e1239ddd1454ad0346486a2c80' "$1/Contents/Resources/Test Media/Test.aiff" | /usr/bin/shasum -a 256 -c - || return 1
    printf '%s  %s\n' 'a14e3ac1ce8275f1c2cc70ba6de7cf81cb05dcdfdc7faad94d65ad513cb02e1b' "$1/Contents/Resources/HartBeatOS-KnowledgeMultitool.png" | /usr/bin/shasum -a 256 -c - || return 1
    printf '%s  %s\n' '660cbcd9e0056ce95aef3a34dfc2078906afd08fe6f9863e8b8a4d5930aeee7a' "$1/Contents/Resources/HartBeatOS-CrowdBuild-Invitation.jpg" | /usr/bin/shasum -a 256 -c - || return 1
    printf '%s  %s\n' '195f725eb5b41d1961c353739a26149b20fae030e43579e23affa1fac78234f1' "$1/Contents/Resources/HartBeatOS-Genie.webp" | /usr/bin/shasum -a 256 -c - || return 1
    printf '%s  %s\n' '6d221bdbfca03a20c5a06a18b68c35b84dc1f59865ae3fd167f14c98f7993a16' "$1/Contents/Resources/HartBeatOS-Maestro.webp" | /usr/bin/shasum -a 256 -c - || return 1
    printf '%s  %s\n' 'c7f266a97738fa1ab14956d78f5e941baae4e8a8c52b9272d84776ba9848d42d' "$1/Contents/Resources/HartBeatOS-Beats-Army.webp" | /usr/bin/shasum -a 256 -c - || return 1
    printf '%s  %s\n' 'd485ffed9252c8d89dffb44eff61094d9c7547a0b4148c9c39a85e76b20bd990' "$1/Contents/Resources/HartBeatOS-In-Action.webp" | /usr/bin/shasum -a 256 -c - || return 1
    /usr/bin/codesign --verify --strict --verbose=2 "$1" || return 1
    printf '%s  %s\n' 7efe65198aa9ec3cf6b90472660fadec08794f791194194963a0227e61efdc81 "$1/Contents/Resources/HartBeatOS-KnowledgeHarvester.icns" | /usr/bin/shasum -a 256 -c -
}
echo "=== Verify exact v1.8.4 RC8 source build ==="
verify_candidate "$APP" || die "Build missing, wrong version, or invalid. Run bash build-mac.sh in a fresh extracted source folder."
if /usr/bin/pgrep -x HartBeatVideo >/dev/null; then die "Quit any running previous or current version with Command-Q first."; fi
paths=("$DEST" "$PREVIOUS" "$OLD" "$USER_NEW" "$USER_PREVIOUS" "$USER_OLD")
labels=("system-harvester" "system-knowledge" "system-video" "user-harvester" "user-knowledge" "user-video")
previous_details=""
for existing in "${paths[@]}"; do
    if [[ -e "$existing" || -L "$existing" ]]; then
        [[ -d "$existing" && ! -L "$existing" ]] || die "Unexpected application path: $existing"
        [[ "$(plist "$existing" CFBundleIdentifier)" == com.hartbeatos.videodownloader ]] || die "Unexpected bundle ID: $existing"
        case "$(plist "$existing" CFBundleShortVersionString)" in
            1.7.4|1.7.8|1.7.9) ;;
            1.8.0)
                case "$(plist "$existing" CFBundleVersion)" in
                    10800|10801|10802|10803|10804|10805|10806|10807|10808|10809|10810|10811|10812|10813|10814|10815|10816|10817|10818) ;;
                    *) die "Unexpected installed build: $existing";;
                esac ;;
            1.8.1)
                case "$(plist "$existing" CFBundleVersion):$(plist "$existing" HartBeatReleaseCandidate 2>/dev/null || true)" in
                    10819:RC1|10820:RC2|10821:RC3|10822:RC4|10823:RC5|10824:RC6|10825:RC7|10826:RC8|10827:RC9|10828:RC10|10829:RC11|10830:RC12|10831:RC13|10832:RC14|10833:RC15|10834:RC16|10835:RC17|10836:RC18|10837:RC19|10838:RC20|10839:RC21|10840:RC22|10841:RC23|10842:RC24|10843:RC25|10844:RC26|10845:RC27|10846:RC28|10847:RC29|10848:RC30|10849:) ;;
                    *) die "Unexpected installed candidate: $existing";;
                esac;;
            1.8.2)
                case "$(plist "$existing" CFBundleVersion):$(plist "$existing" HartBeatReleaseCandidate 2>/dev/null || true)" in
                    10850:RC1|10851:RC2|10852:RC3|10853:) ;;
                    *) die "Unexpected installed candidate: $existing";;
                esac;;
            1.8.3)
                case "$(plist "$existing" CFBundleVersion):$(plist "$existing" HartBeatReleaseCandidate 2>/dev/null || true)" in
                    10854:RC1|10855:RC2|10856:RC3|10857:RC4|10858:RC5|10859:RC6|10860:RC7|10861:RC8|10862:RC9|10863:RC10|10864:RC11|10865:RC12|10866:RC13|10867:RC14|10868:RC15|10869:RC16|10870:RC17|10871:RC18|10872:RC19|10873:RC20|10874:) ;;
                    *) die "Unexpected installed candidate: $existing";;
                esac;;
            1.8.4)
                case "$(plist "$existing" CFBundleVersion):$(plist "$existing" HartBeatReleaseCandidate 2>/dev/null || true)" in
                    10875:RC1|10876:RC2|10877:RC3|10878:RC4|10879:RC5|10880:RC6|10881:RC7|10882:RC8) ;;
                    *) die "Unexpected installed candidate: $existing";;
                esac;;
            *) die "Refusing to replace an unexpected version: $existing";;
        esac
        [[ -w "$(dirname "$existing")" ]] || die "No write access to existing application's parent."
        if [[ -z "$previous_details" ]]; then
            previous_details=$(/usr/bin/codesign -d --verbose=4 "$existing" 2>&1) || previous_details=""
        fi
    fi
done
candidate_details=$(/usr/bin/codesign -d --verbose=4 "$APP" 2>&1) || candidate_details=""
RESET_SCREEN_PERMISSION=0
if hartbeat_should_reset_screen_permission "$candidate_details" "$previous_details"; then
    RESET_SCREEN_PERMISSION=1
    echo "Screen permission refresh scheduled for this locally ad-hoc-signed upgrade. macOS will request fresh consent."
fi
mkdir -p "$ROOT"
BACKUP=$(mktemp -d "$ROOT/install.XXXXXX")
STAGE=$(mktemp -d "/Applications/.hartbeat-install.XXXXXX")
STAGED="$STAGE/HartBeat OS Knowledge Harvester.app"
echo "BACKUP_PATH=$BACKUP"
echo "=== Stage and verify before replacing any existing copies ==="
/usr/bin/ditto "$APP" "$STAGED"
verify_candidate "$STAGED" || die "Staging verification failed. Previous application untouched."
if /usr/bin/pgrep -x HartBeatVideo >/dev/null; then die "Quit the running app before installation."; fi
installed=0
rollback() {
    trap - ERR
    set +e
    echo "Installation interrupted. Preserve this backup directory: $BACKUP" >&2
    if [[ "$installed" == 1 && -d "$DEST" && ! -L "$DEST" && ! -e "$STAGED" ]]; then
        mv "$DEST" "$STAGED" || echo "Could not preserve new app; restore manually from backup." >&2
    fi
    for ((i=0;i<${#paths[@]};i++)); do
        existing="${paths[$i]}"
        saved="$BACKUP/${labels[$i]}.app.backup"
        if [[ -d "$saved" && ! -e "$existing" && ! -L "$existing" ]]; then
            mv "$saved" "$existing" && "$LSREGISTER" -f "$existing" || echo "Manual restore needed: $saved" >&2
        fi
    done
    exit 1
}
trap rollback ERR
for ((i=0;i<${#paths[@]};i++)); do
    existing="${paths[$i]}"
    if [[ -e "$existing" ]]; then
        "$LSREGISTER" -u "$existing" || true
        mv "$existing" "$BACKUP/${labels[$i]}.app.backup"
    fi
done
[[ ! -e "$DEST" && ! -L "$DEST" ]]
mv "$STAGED" "$DEST"
installed=1
verify_candidate "$DEST"
"$LSREGISTER" -f "$DEST"
trap - ERR
rmdir "$STAGE"
"$LSREGISTER" -u "$APP" || true
echo "=== Installed v1.8.4 RC8 build 10882 ==="
echo "BACKUP_PATH=$BACKUP"
if [[ "$RESET_SCREEN_PERMISSION" == 1 ]]; then
    installed_details=$(/usr/bin/codesign -d --verbose=4 "$DEST" 2>&1) || installed_details=""
    built_hash=$(hartbeat_cdhash "$candidate_details" || true)
    installed_hash=$(hartbeat_cdhash "$installed_details" || true)
    if [[ -z "$built_hash" || "$built_hash" != "$installed_hash" || "$(/usr/bin/pgrep -x HartBeatVideo || true)" != "" ]]; then
        echo "SCREEN_PERMISSION_RESET=SKIPPED (identity/process preflight did not pass)"
    elif /usr/bin/tccutil reset ScreenCapture com.hartbeatos.videodownloader; then
        echo "SCREEN_PERMISSION_RESET=SUCCESS"
        echo "Approve Screen & System Audio Recording when macOS asks. No other app grants changed."
    else
        echo "SCREEN_PERMISSION_RESET=FAILED. Installation succeeded; reopen the app and follow macOS permission prompts. No automatic retries."
    fi
else
    echo "SCREEN_PERMISSION_RESET=SKIPPED (no qualifying identity change)"
fi
/usr/bin/open "$DEST"
