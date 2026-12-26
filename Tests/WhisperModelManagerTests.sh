#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
file=WhisperModelManager.swift
grep -Fxq "import CoreGraphics" WhisperWindowLayout.swift
grep -Fxq "import CoreGraphics" Tests/WhisperWindowLayoutTests.swift
grep -Fq '@Published var advancedExpanded = false' "$file"
grep -Fq '.onAppear { manager.advancedExpanded = false; manager.scan() }' "$file"
grep -A14 -F 'DisclosureGroup("Advanced Options", isExpanded: $manager.advancedExpanded)' "$file" | grep -Fq 'Button("Automatically Select Installed Model") { manager.useAutomatic(model: model) }'
grep -A14 -F 'DisclosureGroup("Advanced Options", isExpanded: $manager.advancedExpanded)' "$file" | grep -Fq 'Button("Use an Existing Model File…") { manager.selectManual(model: model) }'
grep -Fq '}.disabled(manager.running || model.busy)' "$file"
grep -Fq 'Button("Close") { model.refreshWhisper(); onClose() }' "$file"
grep -Fq 'manager.useOrInstall(model: model, onVerified: { onClose() })' "$file"
grep -Fq 'final class WhisperModelWindowPresenter: NSObject, ObservableObject, NSWindowDelegate' "$file"
grep -Fq 'styleMask: [.titled, .closable, .miniaturizable, .resizable]' "$file"
grep -Fq 'panel.isMovable = true' "$file"
grep -Fq 'hosting.sizingOptions = []' "$file"
grep -Fq 'WhisperWindowLayout.fit(panel.frame, in: limit)' "$file"
grep -Fq 'NSApplication.didChangeScreenParametersNotification' "$file"
grep -Fq 'func windowShouldClose(_ sender: NSWindow) -> Bool { manager?.running != true }' "$file"
grep -Fq 'ownerCloseWasEnabled = closeButton.isEnabled' "$file"
grep -Fq 'parent?.standardWindowButton(.closeButton)?.isEnabled = wasEnabled' "$file"
grep -Fq '.keyboardShortcut(.cancelAction).disabled(manager.running)' "$file"
# Scroll content contains Advanced Options; action and Close are in the pinned footer.
view=$(sed -n '/struct WhisperModelManagerView: View/,$p' "$file")
scroll=$(grep -nF 'ScrollView {' <<< "$view" | cut -d: -f1)
advanced=$(grep -nF 'DisclosureGroup("Advanced Options"' <<< "$view" | cut -d: -f1)
fixed=$(grep -nF '.frame(maxWidth: .infinity, maxHeight: .infinity)' <<< "$view" | head -1 | cut -d: -f1)
action=$(grep -nF 'manager.useOrInstall(model: model, onVerified: { onClose() })' <<< "$view" | cut -d: -f1)
close=$(grep -nF 'Button("Close")' <<< "$view" | cut -d: -f1)
[[ "$scroll" -lt "$advanced" && "$advanced" -lt "$fixed" && "$fixed" -lt "$action" && "$action" -lt "$close" ]]
! grep -Fq '.frame(width: 540)' <<< "$view"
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
