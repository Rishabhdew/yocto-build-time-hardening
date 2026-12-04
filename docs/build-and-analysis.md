# Build and analysis notes

## 1. Configure a local root password

The research image disables `debug-tweaks`. The original project recipe contained a lab root-password hash; that value has intentionally been removed from the published source. Supply a newly generated hash through the local build configuration instead.

Generate a SHA-512-crypt hash on the build host, for example:

```bash
openssl passwd -6
```

Enter the new hash in the untracked Yocto build file `build/conf/local.conf`:

```bitbake
EXTRA_USERS_PARAMS:pn-core-image-minimal-hardened = "usermod -p '<SHA-512-CRYPT-HASH>' root;"
```

This scopes the lab credential to the hardened image recipe rather than applying it globally to every image built from this configuration. Replace the placeholder with the newly generated hash. Never commit `build/conf/local.conf`, the generated hash, or the corresponding plaintext password. Protect the VM and rotate any lab password whose hash was previously embedded in a shared source archive.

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

## 4. Cross-check and interpretation

Use checksec or equivalent independent inspection on a selected corpus. Resolve disagreements at object level. The analyzer's RELRO field records `GNU_RELRO` segment presence; use dynamic-section flags (e.g. `BIND_NOW`/`NOW`) as well when making a Full RELRO claim. Do not equate an absent symbol with proof that a protection was not enabled.

## 5. Integrity-checker limitations

The checker monitors `/etc/passwd`, `/etc/group`, `/bin/busybox`, and `/sbin/init`. Its SHA-256 database is initialized on first invocation and stored under `/etc/security/integrity.db` on the same root filesystem. A privileged attacker able to modify both the files and database may be able to defeat this check. The boot wrapper reports the result but exits successfully, so the mechanism is not boot enforcement or authenticated verified boot.

## 6. Excluded material

The staging source archive included older prototype scripts with hard-coded paths, early metrics, duplicate configuration files, and placeholder example metadata. Those are not included in the primary source tree because they are not the maintained image-layer path or the selected analyzer workflow. Keep historical experiment artifacts separately if they are needed for the research audit trail.
