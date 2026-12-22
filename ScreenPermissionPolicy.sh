# HartBeat Screen Permission Reset — test-installer decision only.
# No privileged operations, no TCC mutations, no app launch in this module.
# Accept the output of successful codesign -d --verbose=4 calls.

hartbeat_cdhash() {
    local hash
    hash=$(printf '%s\n' "$1" | /usr/bin/sed -n 's/^CDHash=//p')
    # Reject unknown/malformed/multiple hashes rather than guessing.
    if [[ "$hash" =~ ^[[:xdigit:]]{40}$ || "$hash" =~ ^[[:xdigit:]]{64}$ ]]; then
        printf '%s\n' "$hash" | /usr/bin/tr '[:upper:]' '[:lower:]'
        return 0
    fi
    return 1
}

hartbeat_should_reset_screen_permission() {
    local candidate="$1" previous="$2" candidate_hash previous_hash
    # Never automatically reset for certificate-signed or unknown new identities.
    [[ "$(printf '%s\n' "$candidate" | /usr/bin/sed -n 's/^Signature=//p')" == "adhoc" ]] || return 1
    # A previous installation with a readable code hash is required.
    candidate_hash=$(hartbeat_cdhash "$candidate") || return 1
    previous_hash=$(hartbeat_cdhash "$previous") || return 1
    [[ "$candidate_hash" != "$previous_hash" ]]
}
