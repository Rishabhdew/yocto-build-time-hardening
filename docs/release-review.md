# Source snapshot review

This note records the review performed on the uploaded `yocto-project-source-review.zip` and the corresponding checked-in repository contents.

## Included in the repository

- The custom `meta-hardening` Scarthgap layer and its active image, base-files, Shadow, hardening-script, and integrity-check recipes.
- The ELF analyzer iteration that classifies executable files, shared objects, and other ELF objects.
- The class-aware report utility that computes coverage from the object-level CSV.
- Build, analysis, and limitation documentation.

## Excluded from the primary source tree

- The fixed root password hash found in the uploaded staging archive. The checked-in image recipe contains no fixed hash; a lab-only credential is supplied through the untracked build configuration.
- The v1 analyzer prototype, which did not classify shared objects separately for PIE.
- Older shell scripts with hard-coded build paths and an aggregate security-score helper with heuristic weighting.
- Disabled/example recipe material, duplicate unused sysctl configuration, and an orphaned network script.
- Older interim result snapshots that do not represent the final measurements.
- Yocto build directories, caches, VM disks, generated root filesystem images, and local configuration files.

## Checks performed

- Python syntax compilation passed for the selected analyzer and summary helper.
- A smoke test of the analyzer/summary workflow on a host ELF executable produced an object-level CSV and class-specific output.
- The checked-in hardened-image recipe was inspected and does not contain the fixed password hash from the uploaded archive.
- The repository's existing commit history was inspected; the fixed hash was not present in the commits that introduced the checked-in source layer.

## Checks still required

- A full BitBake build was not run as part of this source review.
- The analyzer smoke test used a host ELF executable, not the research QEMU ARM64 root filesystem.
- Regenerate baseline and hardened reports from the exact research rootfs trees and compare every class-specific count with the manuscript tables.
- Pin the Poky revision, layer revision, build configuration, kernel, QEMU arguments, and analyzer tool versions for a reproducibility release.
- Select a repository-wide license before making the repository public. The Yocto layer includes MIT license text and its recipes declare MIT, but the analyzer's license was not specified in the uploaded source.

This review is not a claim that a fresh Yocto image build or all paper measurements have been independently reproduced.
