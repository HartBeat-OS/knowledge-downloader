#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Check source wiring; actual mouse/keyboard behavior is a native runtime acceptance test.
if grep -nE 'DisclosureGroup\(|@AppStorage\(CreatorPolicy\.modeKey\)' main.swift CreatorLibraryView.swift VisualKnowledgeView.swift; then
    echo 'Unexpected native small-arrow disclosure or persisted batch mode.' >&2
    exit 1
fi
grep -Fq '@Published var batchMode = false' main.swift
grep -Fq 'isOn: $presentation.batchMode' main.swift
grep -Fq 'PanelDisclosure(number: 1, tint: .blue, isExpanded: $presentation.destinationExpanded)' main.swift
grep -Fq 'PanelDisclosure(number: 2, tint: .green, isExpanded: $presentation.setupExpanded)' main.swift
grep -Fq 'PanelDisclosure(number: 2, tint: .green, isExpanded: $batch.expanded)' CreatorLibraryView.swift
grep -Fq 'PanelDisclosure(tint: .green, isExpanded: $batch.previewExpanded)' CreatorLibraryView.swift
grep -Fq 'PanelDisclosure(number: 3, tint: .purple, isExpanded: $expanded)' VisualKnowledgeView.swift
grep -Fq 'PanelDisclosure(number: 4, tint: .orange, isExpanded: $presentation.donationExpanded)' main.swift
grep -Fq 'isExpanded.toggle()' main.swift
grep -Fq '.contentShape(Rectangle())' main.swift
grep -Fq 'model.refreshWhisperOnLaunch()' main.swift
echo 'Compact interface source checks passed (default Single Mode, full-width headers, section order/colors, startup check).'
