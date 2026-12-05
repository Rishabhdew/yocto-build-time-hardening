# Build-Time Security Hardening and ELF-Level Evaluation of Minimal Yocto Linux Images

This repository contains the project-specific Yocto Scarthgap hardening layer and ELF image-analysis utility prepared for the research study.

## Source code locations

- [Custom Yocto hardening layer (`meta-hardening/`)](meta-hardening/)
- [ELF Security Analysis Tool (`elf-security-analyzer/`)](elf-security-analyzer/)

The repository is publicly accessible at [github.com/Rishabhdew/yocto-build-time-hardening](https://github.com/Rishabhdew/yocto-build-time-hardening). The two research artifacts are linked above.

## Project components

- **meta-hardening** — Yocto layer with the hardened image recipe, account and password-aging configuration, kernel/network settings, core-dump restrictions, targeted Shadow SUID changes, and runtime/boot-registered integrity checking.
- **elf-security-analyzer** — image-rootfs ELF inventory, executable/shared-object classification, and PIE, RELRO-segment, stack-canary, and FORTIFY symbol indicators.
- **docs** — build and analysis guidance, including security limitations and local credential setup.

## Target environment

The project targets Yocto Project Scarthgap and QEMU ARM64 (`qemuarm64`). The paper describes the experimental environment and results, including QEMU 8.2.2, Cortex-A57, four vCPUs, and 256 MiB guest memory for the performance runs.

## Build outline

1. Initialize a Yocto Scarthgap/Poky build environment.
2. Add the layer:
   ```bash
   bitbake-layers add-layer /path/to/yocto-build-time-hardening/meta-hardening
   ```
3. Generate a fresh SHA-512crypt hash with the rounds value required by the project; supply it only through the local, untracked build configuration. Never commit `conf/local.conf` or the hash.
4. Build:
   ```bash
   bitbake core-image-minimal-hardened
   ```
5. Boot the resulting image with the QEMU workflow used by your Yocto build.

## ELF analysis

After extracting the image root filesystem, run the analyzer and class-aware summary utility:

```bash
python3 elf-security-analyzer/src/elf_security_analysis.py /path/to/rootfs
python3 elf-security-analyzer/scripts/summarize_by_elf_class.py elf_security_report_v2.csv
```

The analyzer requires Python 3, `file`, and GNU binutils (`readelf`, `objdump`). It writes an object-level CSV in the current directory.


## Validation helpers

- `scripts/qemu-integrity-acceptance.sh` — guest-side tamper, restore, and init-wrapper status test. Run only inside a disposable QEMU guest as root.
- `scripts/check-root-auth.sh` — guest-side check of root password state, SHA-512crypt rounds, and password-aging settings without printing the hash.
- `scripts/disassemble-canary-exceptions.sh` — host-side AArch64 ELF metadata and disassembly collection for the four reported canary exceptions.
- `scripts/analyze_qemu_runs.py` — Welch analysis of raw ten-run baseline/hardened measurements; requires SciPy.

See [QEMU and validation instructions](docs/build-and-analysis.md), [console-login record](docs/console-login-test-record.md), and the [raw measurement template](docs/performance-runs-template.csv). These scripts support validation; their expected outcomes are not represented as measured results until executed against the rebuilt images.

## Important interpretation notes

- PIE is reported for executable files; shared objects are marked not applicable.
- The RELRO indicator is based on GNU_RELRO program-header presence. That alone does not establish Full RELRO; the appropriate immediate-binding (NOW) setting must also be checked.
- Stack-canary and FORTIFY indicators use symbol evidence. Stripped or statically linked binaries can limit symbol visibility, so a missing indicator is not proof that a compiler flag was absent.
- The analyzer is an image-level inventory and heuristic reporting tool, not proof of exploit resistance, memory safety, or absence of vulnerabilities.
- The integrity checker stores its reference database on the same root filesystem as monitored files. It is a lightweight change-detection mechanism, not authenticated verified boot.
- Whole-image SUID counts must be distinguished from the seven Shadow utilities whose SUID bits are removed. The measured whole-image count rose from 3 to 6 because additional authentication functionality was present.

## Licensing

The repository and ELF analyzer are released under the MIT License. The Yocto layer also includes `meta-hardening/COPYING.MIT`. Check the license notices of any third-party material before redistributing it.

## Reproducibility

The research paper reports the experimental setup, measurements, and limitations. A fresh build is not claimed to be bit-for-bit identical unless layer/source revisions, configuration, downloads, and build environment are pinned. Build caches, generated filesystem images, VM disks, and local credential material do not belong in this repository.
