#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
expected=$'<!-- illustration:overview -->\n<!-- illustration:capture -->\n<!-- illustration:library -->\n<!-- illustration:files -->\n<!-- illustration:package -->'
[[ "$(grep '^<!-- illustration:' USER_GUIDE.md)" == "$expected" ]]
if grep -q '^```' USER_GUIDE.md; then
  echo "Unexpected monospaced tree in Instructions" >&2; exit 1
fi
grep -Fq 'IllustratedGuidePanel(illustration: illustration).id(illustration.anchor)' main.swift
grep -Fq 'proxy.scrollTo(illustration.anchor, anchor: .top)' main.swift
grep -Fq 'LibraryDestination.library(in: master).path' IllustratedInstructions.swift
grep -Fq 'folder(LibraryDestination.name, 0)' IllustratedInstructions.swift
grep -Fq 'GuideFolder(LibraryDestination.screenShotsName' IllustratedInstructions.swift
grep -Fq 'presentation.expanded.toggle()' IllustratedInstructions.swift
grep -Fq '.contentShape(Rectangle())' IllustratedInstructions.swift
grep -Fq 'GuideFolder("Local",' IllustratedInstructions.swift
grep -Fq 'GuideFolder("Local Media",' IllustratedInstructions.swift
grep -Fq 'folder("Video Title - source ID"' IllustratedInstructions.swift
grep -Fq 'folder("Example Creator"' IllustratedInstructions.swift
grep -Fq 'folder("AI Knowledge Package"' IllustratedInstructions.swift
grep -Fq 'No MP3, MP4, raw JSON or SRT in the ZIP' IllustratedInstructions.swift
grep -Fq 'AI-Knowledge-Feed-Package.zip' IllustratedInstructions.swift
grep -Fq '"$ROOT/IllustratedInstructions.swift"' build-mac.sh
grep -Fq 'optional original clipboard copy' IllustratedInstructions.swift
echo 'Illustrated Instructions checks passed (five ordered illustrations, jump targets, configured path, expandable examples, single/batch/visual paths, ZIP exclusions).'
