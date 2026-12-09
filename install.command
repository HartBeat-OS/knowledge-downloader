#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

echo "HartBeat OS Knowledge Downloader 1.7.9"
echo "Building development candidate only."
echo "Existing installed application will not be modified."

bash build-mac.sh

echo "Candidate built. Complete acceptance testing before installation."
echo "See INSTALL_MAC.md for instructions."
