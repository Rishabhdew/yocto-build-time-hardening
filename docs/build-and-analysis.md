# Build and QEMU validation notes

## 1. Generate a local SHA-512crypt root password hash

The research image disables `debug-tweaks`. Do not embed a reusable password hash in the layer or commit it to Git.

On an Ubuntu build host, install the `whois` package if `mkpasswd` is not already available:

```bash
sudo apt-get install whois
mkpasswd --method=sha-512 --rounds=100000
```

Enter a new lab password at the prompt. The resulting hash should begin with `$6$rounds=100000$`. Supply the hash only in the untracked build configuration:

```bitbake
EXTRA_USERS_PARAMS:pn-core-image-minimal-hardened = "usermod -p '<SHA-512-CRYPT-HASH>' root;"
```

Replace the placeholder with the generated hash. Never commit `build/conf/local.conf`, the generated hash, or the corresponding plaintext password. Protect the VM and rotate any lab password whose hash was previously embedded in a shared source archive.

The layer's `login.defs` sets `SHA_CRYPT_MIN_ROUNDS` and `SHA_CRYPT_MAX_ROUNDS` to 100000. These values configure the default rounds for applicable Shadow password-generation paths; the root hash supplied above explicitly encodes 100000 rounds. The hardened image recipe also updates the existing root entry in `/etc/shadow` to minimum age 1 day, maximum age 90 days, and warning age 7 days, rather than relying only on `login.defs` defaults. Confirm the values with `chage -l root` and confirm the actual root hash prefix inside the built image.

The 100000-round setting increases password-verification CPU cost relative to the 5000-round default. Measure console-login delay on the target and record it if relevant to the evaluation.

## 2. Build the image

From the initialized Yocto build environment:

```bash
bitbake-layers add-layer /path/to/yocto-build-time-hardening/meta-hardening
bitbake core-image-minimal-hardened
```

Start QEMU using the machine and image artifacts produced by the build. For the project target this was `qemuarm64`.

## 3. Analyze the extracted root filesystem

```bash
python3 /path/to/yocto-build-time-hardening/elf-security-analyzer/src/elf_security_analysis.py /path/to/rootfs
python3 /path/to/yocto-build-time-hardening/elf-security-analyzer/scripts/summarize_by_elf_class.py elf_security_report_v2.csv
```

Preserve the generated CSV for auditability. Record the exact rootfs path, build configuration, source revisions, tool versions, and command line alongside each result set.

## 4. Integrity-checker tamper test

Run this test only in a disposable QEMU guest or a snapshot that can be reverted. The checker monitors `/etc/passwd`, `/etc/group`, `/bin/busybox`, and `/sbin/init`.

First initialize the reference database and verify the unmodified image:

```sh
integrity-check
echo "initial_status=$?"
```

The expected initial status is 0. Then modify one monitored file while preserving a backup. This example adds a comment to `/etc/group`:

```sh
cp -a /etc/group /tmp/group.integrity-test.backup
printf '\n# integrity-test\n' >> /etc/group
integrity-check
echo "tamper_status=$?"
```

Expected result: a warning for `/etc/group`, an integrity-failure message, and exit status 1. Restore the file and verify recovery:

```sh
cp -a /tmp/group.integrity-test.backup /etc/group
integrity-check
echo "restored_status=$?"
rm -f /tmp/group.integrity-test.backup
```

Expected restored status: 0. Save the full terminal output as experiment evidence.

## 5. Boot-wrapper exit-status test

After rebuilding with the updated `boot-integrity` wrapper, repeat the tamper test and invoke the init wrapper while the monitored file is modified:

```sh
/etc/init.d/boot-integrity
echo "wrapper_status=$?"
```

Expected result during tampering: wrapper status 1. With the file restored, the wrapper status should be 0. The wrapper propagates the checker result; this does not make the init script a trusted boot-enforcement mechanism.

## 6. Console-login tests

For each image, record whether a console login as `root` succeeds, whether a password is requested, and whether authentication succeeds with the configured credentials. Do not infer a successful passwordless login solely from an empty password field or `debug-tweaks` setting.

For the hardened image, also record:

```sh
chage -l root
awk -F: '$1=="root" { split($2,a,"\\$"); print "hash_id=" a[2], "rounds=" a[3] }' /etc/shadow
```

The hash check should report SHA-512crypt and `rounds=100000`; it must not print the hash or plaintext password in the evidence shared publicly.

## 7. Canary-exception inspection

On the hardened QEMU guest or extracted rootfs, disassemble the four executables without a detected stack-canary indicator:

```sh
for f in sbin/fstab-decode sbin/ldconfig sbin/nologin.shadow usr/bin/groups.shadow; do
    echo "===== $f ====="
    objdump -d "$f" > "/tmp/$(basename "$f").disassembly.txt"
    objdump -T "$f" 2>/dev/null | grep -E '__stack_chk_(fail|guard)' || true
    readelf -sW "$f" 2>/dev/null | grep -E '__stack_chk_(fail|guard)' || true
    file "$f"
done
```

Inspect the disassembly and symbol tables for each binary. Record whether a canary check is present under a different mechanism, whether the binary is statically linked or stripped, and whether protected functions actually contain stack checks. Do not infer the reason solely from a missing dynamic symbol.

## 8. Cross-check and interpretation

Use checksec or equivalent independent inspection on the full 134-object corpus. Preserve the row-level comparison file. For canary comparison, explicitly identify the 20 objects excluded from the comparable denominator and the reason checksec did not produce a directly comparable state for each. Do not guess this reason from totals alone.

The analyzer's RELRO field records `GNU_RELRO` segment presence; use dynamic-section flags (e.g. `BIND_NOW`/`NOW`) as well when making a Full RELRO claim. Do not equate an absent symbol with proof that a protection was not enabled.

## 9. Integrity-checker limitations

The checker stores its SHA-256 database at `/etc/security/integrity.db`, on the same root filesystem as monitored files. A privileged attacker able to modify both files and database may be able to defeat this check. The mechanism is change detection, not authenticated verified boot. A mismatch is now propagated as a nonzero init-script result, but no claim is made that this alone prevents the system from continuing its boot sequence.

## 10. Excluded material

The source archive included older prototype scripts with hard-coded paths, early metrics, duplicate configuration files, and placeholder example metadata. They are not included in the primary source tree because they are not the maintained image-layer path or the selected analyzer workflow. Keep historical experiment artifacts separately if they are needed for the research audit trail.


## 11. Reproducibility helper scripts

The repository includes scripts for the requested validation steps:

- \`scripts/qemu-integrity-acceptance.sh\`: run as root inside a disposable QEMU guest after the manifest exists. It backs up \`/etc/group\`, checks direct tamper detection and init-wrapper status propagation, and restores the file on exit.
- \`scripts/check-root-auth.sh\`: run as root inside the rebuilt hardened guest. It reports the root password state, hash scheme and encoded rounds without printing the hash.
- \`scripts/disassemble-canary-exceptions.sh\`: run on the Yocto build host against the extracted hardened root filesystem. It collects headers, symbols, sections and disassembly for the four binaries named in the paper.
- \`scripts/analyze_qemu_runs.py\`: analyze the raw observations after the new ten-run experiment. It requires SciPy and exactly ten numbered runs per image.

For the integrity test, the script must be executed inside the guest. When the guest cannot access GitHub, paste the script into the guest or use the manual commands in Sections 4 and 5 above. Do not run the guest script against the host's \`/etc/group\`.

For the four disassembly targets, locate the active hardened rootfs on the build host and run:

\`\`\`bash
find tmp/work -type d -path '*/core-image-minimal-hardened/*/rootfs' -print
sh scripts/disassemble-canary-exceptions.sh /absolute/path/to/hardened/rootfs
\`\`\`

Use an AArch64-capable \`objdump\` (for example, the Yocto cross-binutils \`aarch64-poky-linux-objdump\`). Review the generated \`canary-exception-review/summary.txt\` and each \`.disassembly.txt\` file before assigning a reason to an exception.

For the new resource experiment, rebuild the hardened image after applying the 100000-round root-password configuration. Repeat the same ten-run procedure and alternate baseline/hardened run order. Record every raw observation in \`docs/performance-runs-template.csv\`, then run:

\`\`\`bash
python3 -m pip install scipy
python3 scripts/analyze_qemu_runs.py docs/performance-runs-template.csv
\`\`\`

Do not reuse the old 5000-round hardened measurements as if they came from the new image. Preserve the exact raw observations and the analysis output as experiment evidence.
