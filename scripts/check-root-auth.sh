#!/bin/sh
# Print root-authentication configuration without revealing the password hash.
set -u

[ "$(id -u)" -eq 0 ] || {
    echo "Run as root." >&2
    exit 1
}
[ -r /etc/shadow ] || {
    echo "/etc/shadow is not readable." >&2
    exit 1
}

echo "=== Root account password state ==="
if command -v chage >/dev/null 2>&1; then
    chage -l root
else
    echo "[WARN] chage is not installed; inspect /etc/shadow aging fields."
fi

echo
echo "=== Root password status (hash not printed) ==="
awk -F: '
$1 == "root" {
    hash = $2
    if (hash == "" || hash ~ /^[!*]/) {
        print "root_password_state=locked_or_empty"
    } else {
        print "root_password_state=unlocked_hash_present"
    }
    n = split(hash, parts, /\\$/)
    if (parts[2] == "6") {
        print "hash_scheme=SHA-512crypt"
        if (parts[3] ~ /^rounds=/) {
            sub(/^rounds=/, "", parts[3])
            print "hash_rounds=" parts[3]
        } else {
            print "hash_rounds=crypt_default (not explicitly encoded)"
        }
    } else if (parts[2] != "") {
        print "hash_scheme_id=" parts[2]
    } else {
        print "hash_scheme=unavailable"
    }
    found = 1
}
END {
    if (!found) {
        print "root_entry=missing"
        exit 1
    }
}' /etc/shadow

echo
echo "=== login.defs SHA-crypt settings ==="
grep -E '^[[:space:]]*SHA_CRYPT_(MIN|MAX)_ROUNDS' /etc/login.defs 2>/dev/null || true

echo
echo "Expected research configuration: SHA-512crypt rounds=100000; root min age=1 day, max age=90 days, warning=7 days."
echo "Do not copy /etc/shadow or disclose the password/hash in shared logs."
