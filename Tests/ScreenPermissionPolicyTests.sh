#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source ./ScreenPermissionPolicy.sh
a="0123456789abcdef0123456789abcdef01234567"
b="abcdef0123456789abcdef0123456789abcdef01"
adhoc_a=$(printf 'Identifier=com.hartbeatos.videodownloader\nCDHash=%s\nSignature=adhoc\nTeamIdentifier=not set\n' "$a")
adhoc_b=$(printf 'Identifier=com.hartbeatos.videodownloader\nCDHash=%s\nSignature=adhoc\nTeamIdentifier=not set\n' "$b")
signed_b=$(printf 'Identifier=com.hartbeatos.videodownloader\nCDHash=%s\nAuthority=Developer ID Application: Fixture\nTeamIdentifier=TESTTEAM\n' "$b")
checks=0
check() {
    local label="$1" expected="$2" candidate="$3" old="$4" actual=skip
    if hartbeat_should_reset_screen_permission "$candidate" "$old"; then actual=reset; fi
    [[ "$actual" == "$expected" ]] || { printf 'FAIL: %s: expected %s got %s\n' "$label" "$expected" "$actual" >&2; exit 1; }
    printf 'PASS: %s\n' "$label"
    checks=$((checks + 1))
}
check "Different verified ad-hoc hash" reset "$adhoc_b" "$adhoc_a"
check "Same code hash" skip "$adhoc_a" "$adhoc_a"
check "Fresh install" skip "$adhoc_b" ""
check "Certificate-signed candidate" skip "$signed_b" "$adhoc_a"
check "Readable previous certificate identity, changed ad-hoc candidate" reset "$adhoc_a" "$signed_b"
check "Unknown candidate" skip "" "$adhoc_a"
check "Missing candidate hash" skip "Signature=adhoc" "$adhoc_a"
check "Missing previous hash" skip "$adhoc_a" "Signature=adhoc"
check "Malformed previous hash" skip "$adhoc_a" "CDHash=not-a-hash"
check "Multiple previous hashes" skip "$adhoc_b" "$adhoc_a"$'\n'"CDHash=$b"
check "Unrecognized signature" skip "$(printf 'CDHash=%s\nSignature=unknown' "$b")" "$adhoc_a"
check "Case-insensitive hash comparison" skip "$adhoc_a" "$(printf 'CDHash=%s\nSignature=adhoc' "$(printf '%s' "$a" | /usr/bin/tr '[:lower:]' '[:upper:]')")"
printf 'SCREEN_PERMISSION_POLICY_TESTS_PASSED (%s cases; no real permission changes)\n' "$checks"
