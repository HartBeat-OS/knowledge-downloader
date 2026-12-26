#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
file=WhisperModelManager.swift
grep -Fq '@Published var advancedExpanded = false' "$file"
grep -Fq '.onAppear { manager.advancedExpanded = false; manager.scan() }' "$file"
grep -A14 -F 'DisclosureGroup("Advanced Options", isExpanded: $manager.advancedExpanded)' "$file" | grep -Fq 'Button("Automatically Select Installed Model") { manager.useAutomatic(model: model) }'
grep -A14 -F 'DisclosureGroup("Advanced Options", isExpanded: $manager.advancedExpanded)' "$file" | grep -Fq 'Button("Use an Existing Model File…") { manager.selectManual(model: model) }'
grep -Fq '}.disabled(manager.running || model.busy)' "$file"
grep -Fq 'Button("Close") { model.refreshWhisper(); dismiss() }' "$file"
grep -Fq 'manager.useOrInstall(model: model, onVerified: { dismiss() })' "$file"
grep -Fq '.interactiveDismissDisabled(manager.running)' "$file"
test "$(grep -c 'onVerified()' "$file")" -eq 1
actual=$(sed -n '/case .success(let verified):/,/case .failure(let error):/p' "$file")
expected=$(printf '%s\n' 'case .success(let verified):' 'activate(verified, spec: spec, model: model)' 'running = false' 'onVerified()' 'case .failure(let error):')
test "$(printf '%s\n' "$actual" | sed 's/^[[:space:]]*//')" = "$expected"
grep -Fq 'if let model { self.activate(path, spec: spec, model: model) }' "$file"
if grep -Eq 'Button\("(Done|Use Auto|Choose Existing File…)"' "$file"; then
  echo 'Old model-manager control label present' >&2; exit 1
fi
for doc in INSTALL_MAC.md USER_GUIDE.md; do
  grep -Fq '**Advanced Options**' "$doc"
  grep -Fq '**Verify & Use Model**' "$doc"
  grep -Fq '**Close**' "$doc"
  grep -Fq '**Automatically Select Installed Model**' "$doc"
  grep -Fq '**Use an Existing Model File…**' "$doc"
done
echo 'Whisper Model Manager source wiring and version-matched help checks passed.'
