#!/bin/sh
# Run on the Yocto build host against the extracted hardened rootfs.
# Example: ./scripts/disassemble-canary-exceptions.sh build/tmp/.../rootfs
set -eu

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <hardened-rootfs-directory>" >&2
    exit 2
fi

ROOTFS=$(cd "$1" && pwd)
OUT="${PWD}/canary-exception-review"
mkdir -p "$OUT"

if command -v aarch64-poky-linux-objdump >/dev/null 2>&1; then
    OBJDUMP=$(command -v aarch64-poky-linux-objdump)
elif command -v aarch64-linux-gnu-objdump >/dev/null 2>&1; then
    OBJDUMP=$(command -v aarch64-linux-gnu-objdump)
else
    OBJDUMP=$(command -v objdump || true)
fi

if [ -z "$OBJDUMP" ]; then
    echo "No objdump found. Install host binutils or an AArch64 cross-binutils package." >&2
    exit 1
fi

READELF=$(command -v readelf || true)
FILE=$(command -v file || true)
[ -n "$READELF" ] || { echo "readelf not found." >&2; exit 1; }
[ -n "$FILE" ] || { echo "file command not found." >&2; exit 1; }

FILES="
sbin/fstab-decode
sbin/ldconfig
sbin/nologin.shadow
usr/bin/groups.shadow
"

printf 'Rootfs: %s\nobjdump: %s\n' "$ROOTFS" "$OBJDUMP" > "$OUT/tool-info.txt"

for rel in $FILES; do
    bin="$ROOTFS/$rel"
    name=$(printf '%s' "$rel" | tr '/' '_')
    [ -e "$bin" ] || {
        echo "Missing: $rel" | tee -a "$OUT/missing-files.txt"
        continue
    }

    "$FILE" "$bin" > "$OUT/$name.file.txt" 2>&1 || true
    "$OBJDUMP" -f "$bin" > "$OUT/$name.objdump-file-header.txt" 2>&1 || true
    "$OBJDUMP" -h "$bin" > "$OUT/$name.sections.txt" 2>&1 || true
    "$OBJDUMP" -d -r "$bin" > "$OUT/$name.disassembly.txt" 2> "$OUT/$name.objdump-errors.txt" || true
    "$READELF" -h -l -d -Ws "$bin" > "$OUT/$name.readelf.txt" 2>&1 || true

    {
        echo "===== $rel ====="
        echo "--- file ---"
        cat "$OUT/$name.file.txt"
        echo "--- canary symbol evidence ---"
        grep -E '__stack_chk_(fail|guard)' "$OUT/$name.readelf.txt" || echo "No named stack-canary symbol found."
        echo "--- relevant section names ---"
        grep -E '\.symtab|\.dynsym|\.rela?\.plt|\.got' "$OUT/$name.sections.txt" || true
        echo "--- undefined/defined symbol evidence ---"
        grep -E 'stack_chk|__stack_chk' "$OUT/$name.readelf.txt" || true
        echo
    } >> "$OUT/summary.txt"
done

tar -czf "$OUT.tar.gz" -C "$(dirname "$OUT")" "$(basename "$OUT")"
echo "Review output: $OUT"
echo "Archive: $OUT.tar.gz"
echo "IMPORTANT: The disassembly must be manually examined before assigning a reason for each exception."
