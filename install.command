#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
echo "HartBeat OS Knowledge Harvester v1.8.4 RC6 — local candidate source build"
echo "Quit any running copy first. This builds locally, then backs up and installs supported prior copies in /Applications."
echo "No Homebrew packages are installed or upgraded by this script."
if [[ -t 0 ]]; then
    read -r -p "Build and install? Type YES: " answer
    [[ "$answer" == YES ]] || { echo "Cancelled."; exit 0; }
else
    echo "Run this command interactively in Terminal."; exit 1
fi
bash build-mac.sh
bash install-mac.sh --install
