#!/bin/sh
# Run as root inside a disposable QEMU guest after the integrity manifest exists.
# This test temporarily appends a harmless comment to /etc/group and restores it.
set -u

CHECKER=/usr/bin/integrity-check
WRAPPER=/etc/init.d/boot-integrity
DB=/etc/security/integrity.db
TARGET=/etc/group

fail() {
    echo "[FAIL] $*"
    exit 1
}

pass() {
    echo "[PASS] $*"
}

[ "$(id -u)" -eq 0 ] || fail "Run this script as root."
[ -x "$CHECKER" ] || fail "$CHECKER is missing or not executable."
[ -x "$WRAPPER" ] || fail "$WRAPPER is missing or not executable."
[ -f "$TARGET" ] || fail "$TARGET is missing."

echo "=== Integrity-check acceptance test ==="
echo "Target: $TARGET"
echo "Database: $DB"

# First invocation may initialize the manifest. Invoke once more to ensure
# the freshly initialized state passes before starting the tamper checks.
if [ ! -f "$DB" ]; then
    echo "[INFO] No manifest exists; initializing it with the checker."
    "$CHECKER" || fail "Manifest initialization returned non-zero."
fi
"$CHECKER"
baseline_rc=$?
[ "$baseline_rc" -eq 0 ] || fail "Untampered checker status was $baseline_rc, expected 0."
grep -Fq " $TARGET" "$DB" || fail "$TARGET is not recorded in the manifest."
pass "Untampered checker returns 0 and /etc/group is in the manifest."

TMPDIR_TEST=$(mktemp -d /tmp/yocto-integrity-test.XXXXXX) || fail "Cannot create temporary directory."
BACKUP="$TMPDIR_TEST/group.backup"
cp -p "$TARGET" "$BACKUP" || fail "Could not back up $TARGET."

cleanup() {
    if [ -f "$BACKUP" ]; then
        cp -p "$BACKUP" "$TARGET"
    fi
    rm -rf "$TMPDIR_TEST"
}
trap cleanup 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# Test direct checker failure.
printf '\n# YOCTO-INTEGRITY-TAMPER-TEST\n' >> "$TARGET" || fail "Could not modify $TARGET."
"$CHECKER"
direct_rc=$?
[ "$direct_rc" -eq 1 ] || fail "Tampered direct-check status was $direct_rc, expected 1."
pass "Direct checker detects the modified file and returns 1."

cp -p "$BACKUP" "$TARGET" || fail "Could not restore $TARGET after direct-check test."
"$CHECKER"
restored_direct_rc=$?
[ "$restored_direct_rc" -eq 0 ] || fail "Restored direct-check status was $restored_direct_rc, expected 0."
pass "Restored file passes the direct checker with status 0."

# Test that the SysV init wrapper propagates the checker failure.
printf '\n# YOCTO-INTEGRITY-WRAPPER-TEST\n' >> "$TARGET" || fail "Could not modify $TARGET for wrapper test."
"$WRAPPER"
wrapper_rc=$?
[ "$wrapper_rc" -eq 1 ] || fail "Tampered wrapper status was $wrapper_rc, expected 1."
pass "Boot wrapper propagates the checker failure (status 1)."

cp -p "$BACKUP" "$TARGET" || fail "Could not restore $TARGET after wrapper test."
"$WRAPPER"
restored_wrapper_rc=$?
[ "$restored_wrapper_rc" -eq 0 ] || fail "Restored wrapper status was $restored_wrapper_rc, expected 0."
pass "Restored file passes through the boot wrapper (status 0)."

pass "All integrity tests passed. Original /etc/group will be restored by the exit trap."
