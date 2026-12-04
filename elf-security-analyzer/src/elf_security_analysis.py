#!/usr/bin/env python3

import csv
import os
import re
import subprocess
import sys

ROOTFS = sys.argv[1] if len(sys.argv) > 1 else None

if not ROOTFS or not os.path.isdir(ROOTFS):
    print("Usage: python3 elf_security_analysis_v2.py <rootfs-path>")
    sys.exit(1)


def run(cmd):
    try:
        result = subprocess.run(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            check=False
        )
        return result.stdout
    except Exception:
        return ""


rows = []

for root, dirs, files in os.walk(ROOTFS):
    for name in files:
        path = os.path.join(root, name)

        file_type = run(["file", "-b", path])

        if "ELF" not in file_type:
            continue

        rel_path = os.path.relpath(path, ROOTFS)

        header = run(["readelf", "-h", path])
        program_headers = run(["readelf", "-l", path])
        symbols = run(["objdump", "-T", path])

        if not symbols:
            symbols = run(["readelf", "-sW", path])

        # -------------------------------------------------
        # ELF classification
        # -------------------------------------------------

        if "shared object" in file_type:
            elf_type = "Shared Object"
        elif (
            "pie executable" in file_type
            or "static-pie linked" in file_type
            or re.search(r"\bexecutable\b", file_type)
        ):
            elf_type = "Executable"
        else:
            elf_type = "Other ELF"

        # ------------------------------------------------
        # PIE
        # --------------------------------------------------

        if elf_type == "Shared Object":
            pie = "N/A"
        elif elf_type == "Executable":
            if (
                "pie executable" in file_type
                or "static-pie linked" in file_type
            ):
                pie = "Yes"
            else:
                pie = "No"
        else:
            pie = "N/A"

        # ------------------------------------------------
        # RELRO
        # ------------------------------------------------

        relro = "Yes" if "GNU_RELRO" in program_headers else "No"

        # -------------------------------------------------
        # Stack Canary
        # ------------------------------------------------

        canary = (
            "Yes"
            if (
                "__stack_chk_fail" in symbols
                or "__stack_chk_guard" in symbols
            )
            else "No"
        )

        # -------------------------------------------------
        # FORTIFY
        # -------------------------------------------------

        fortify_patterns = [
            "__memcpy_chk",
            "__memmove_chk",
            "__memset_chk",
            "__strcpy_chk",
            "__strncpy_chk",
            "__strlen_chk",
            "__strcmp_chk",
            "__strcat_chk",
            "__strncat_chk",
            "__sprintf_chk",
            "__snprintf_chk",
            "__vsprintf_chk",
            "__vsnprintf_chk",
            "__fprintf_chk",
            "__vfprintf_chk",
            "__printf_chk",
            "__syslog_chk",
            "__poll_chk",
        ]

        fortify = (
            "Yes"
            if any(pattern in symbols for pattern in fortify_patterns)
            else "No"
        )

        rows.append([
            rel_path,
            elf_type,
            pie,
            relro,
            canary,
            fortify
        ])


output = "elf_security_report_v2.csv"

with open(output, "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow([
        "Binary",
        "ELF_Type",
        "PIE",
        "RELRO",
        "Canary",
        "FORTIFY"
    ])
    writer.writerows(sorted(rows))


# ---------------------------------------------------------
# Summary
# ---------------------------------------------------------

total = len(rows)

executables = [
    r for r in rows
    if r[1] == "Executable"
]

shared_objects = [
    r for r in rows
    if r[1] == "Shared Object"
]

other = [
    r for r in rows
    if r[1] == "Other ELF"
]

pie_exec = [
    r for r in executables
    if r[2] == "Yes"
]

nonpie_exec = [
    r for r in executables
    if r[2] == "No"
]

relro_yes = sum(r[3] == "Yes" for r in rows)
canary_yes = sum(r[4] == "Yes" for r in rows)
fortify_yes = sum(r[5] == "Yes" for r in rows)

print()
print("==============================================")
print("     ELF SECURITY ANALYSIS V2")
print("==============================================")
print(f"Rootfs              : {ROOTFS}")
print(f"Total ELF objects   : {total}")
print(f"Executables         : {len(executables)}")
print(f"Shared objects      : {len(shared_objects)}")
print(f"Other ELF           : {len(other)}")
print("----------------------------------------------")
print(
    f"PIE executables     : {len(pie_exec)}/{len(executables)}"
)
print(
    f"Non-PIE executables : {len(nonpie_execi}/{len(executables)}"
)
print(
    f"PIE/all ELF         : {len(pie_exec)}/{total}"
)
print("----------------------------------------------")
print(
    f"RELRO               : {relro_yes}/{total}"
)
print(
    f"Canary              : {canary_yes}/{total}"
)
print(
    f"FORTIFY             : {fortify_yes}/{total}"
)
print("----------------------------------------------")

if executables:
    pie_percentage = len(pie_exec) / len(executables) * 100
    print(f"PIE executable coverage : {pie_percentage:.1f}%")

all_elf_pie_percentage = len(pie_exec) / total * 100
print(f"PIE/all ELF coverage   : {all_elf_pie_percentage:.1f}%")

print("----------------------------------------------")
print(f"CSV report            : {output}")
print("==============================================")
