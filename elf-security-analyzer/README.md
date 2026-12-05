# ELF Security Analyzer

The analyzer walks an extracted Yocto root filesystem, identifies ELF files, classifies them using the host `file` utility, and records indicators for PIE, GNU_RELRO segment presence, stack-canary symbols, and FORTIFY-related symbols.

## Run

```bash
python3 src/elf_security_analysis.py /path/to/rootfs
python3 scripts/summarize_by_elf_class.py elf_security_report_v2.csv
```

Dependencies: Python 3, `file`, and GNU binutils (`readelf`, `objdump`). No third-party Python packages are required.

The analyzer writes `elf_security_report_v2.csv` in the current working directory. It records each object's relative path and detected ELF class/indicators. The summary script calculates class-specific coverage from those rows.

## Indicator semantics and limitations

- `PIE`: determined from the `file` description for executable files; shared objects are marked `N/A`.
- `RELRO`: indicates the presence of a `GNU_RELRO` program header. It does not independently distinguish partial from full RELRO.
- `Canary`: detected through `__stack_chk_fail` or `__stack_chk_guard` symbol evidence.
- `FORTIFY`: detected through a defined list of `_chk`-family symbols.

These are static indicators, not formal proof of per-function protection. Symbol stripping and static linking can affect detection. Compare selected results with an independent tool such as checksec and inspect exceptions manually.

## License

The analyzer is distributed under the MIT License in the repository-root `LICENSE` file.
