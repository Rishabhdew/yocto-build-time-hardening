#!/bin/sh

DB="/etc/security/integrity.db"

FILES="
/etc/passwd
/etc/group
/bin/busybox
/sbin/init
"

mkdir -p /etc/security

# First boot: create database
if [ ! -f "$DB" ]; then
    echo "Creating integrity database..."
    > "$DB"

    for file in $FILES
    do
        if [ -f "$file" ]; then
            sha256sum "$file" >> "$DB"
        fi
    done

    echo "Integrity database created."
    exit 0
fi

echo "=============================="
echo " Runtime Integrity Check"
echo "=============================="

STATUS=0

for file in $FILES
do
    if [ -f "$file" ]; then

        OLD=$(grep " $file$" "$DB" | awk '{print $1}')
        NEW=$(sha256sum "$file" | awk '{print $1}')

        if [ "$OLD" != "$NEW" ]; then
            echo "[WARNING] $file has been modified!"
            STATUS=1
        fi
    fi
done

if [ $STATUS -eq 0 ]; then
    echo "[PASS] System integrity verified."
else
    echo "[FAIL] Integrity violation detected."
fi

exit $STATUS
