# meta-hardening

Project-specific Yocto layer for integrating the hardening configuration used in the minimal-image study.

## Compatibility

- Yocto Project: Scarthgap
- Layer collection: `meta-hardening`
- Dependency: `core`

Add it to a build with:

```bash
bitbake-layers add-layer /path/to/yocto-build-time-hardening/meta-hardening
```

The image target is `core-image-minimal-hardened`.

## Implemented components

- `base-files_%.bbappend`: login banner, limits configuration, and sysctl configuration installation.
- `shadow_%.bbappend`: password-aging configuration and removal of SUID permissions from seven Shadow utilities (`chage`, `chfn`, `chsh`, `expiry`, `newuidmap`, `newgidmap`, and `newgrp`).
- `hardening-scripts`: startup application of selected kernel, network, and core-dump parameters.
- `integrity-check` and `boot-integrity`: a SHA-256 file checker and SysV init registration.
- `core-image-minimal-hardened.bb`: image composition and final rootfs account adjustments.

Root credentials must be supplied through the local build configuration. Do not add password hashes to this layer or commit `conf/local.conf`. The hardened image recipe sets the existing root account's password-aging fields to minimum 1 day, maximum 90 days, and warning 7 days; `login.defs` configures SHA-512crypt rounds to 100000 for applicable Shadow paths.

## License

The layer includes `COPYING.MIT`; recipe metadata declares MIT as shown in the individual recipes.
