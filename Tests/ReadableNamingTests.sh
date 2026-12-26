#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
grep -Fq 'Darwin.mkdir' LibraryDestination.swift
grep -Fq 'EEXIST' LibraryDestination.swift
grep -Fq 'nextImageStem' ScreenshotOutput.swift
grep -Fq '.withoutOverwriting' ScreenshotOutput.swift
grep -Fq 'let stem = "Screenshot_" + formatter.string(from: Date())' StillCapture.swift
grep -Fq 'createNumberedDirectory' main.swift
grep -Fq 'appendingPathComponent("source-id.txt")' main.swift
grep -Fq 'Show Test Media in Finder' main.swift
grep -Fq '<!-- test-media -->' INSTALL_MAC.md
grep -Fq '## Test Your Installation' INSTALL_MAC.md
for sample in Test.mp3 Test.aiff 'Expected Transcript.txt' README.md; do
    test -s "Resources/Test Media/$sample"
done
echo "Readable naming and bundled test guide source checks passed."
