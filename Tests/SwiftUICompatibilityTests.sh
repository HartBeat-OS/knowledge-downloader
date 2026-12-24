#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Avoid the SDK-dependent State macro when building with standalone Command Line Tools.
# StateObject and AppStorage are not matched by this pattern.
if grep -nE '@(SwiftUI\.)?State([^[:alnum:]_]|$)' ./*.swift; then
    echo 'Unsupported State declaration: use the existing observed presentation model.' >&2
    exit 1
fi
grep -Fq '@Published var visualExpanded = false' main.swift
grep -Fq 'presentation.visualExpanded = false' main.swift
grep -Fq 'expanded: $presentation.visualExpanded, showHowItWorks: presentation.batchMode || activeAction != .localVisual, onHowItWorks:' main.swift
echo 'SwiftUI source compatibility check passed (observed visual panel state, binding and collapse).'
