#!/usr/bin/env python3
"""Summarize ELF protection indicators by executable/shared-object class.

Input is the CSV produced by src/elf_security_analysis.py. The summary
deliberately treats PIE as not applicable to shared objects and reports
GNU_RELRO-segment presence as RELRO (not a proof of Full RELRO).
"""

import argparse
import csv
from collections import defaultdict
from pathlib import Path

INDICATORS = ("PIE", "RELRO", "Canary", "FORTIFY")
CLASSES = ("Executable", "Shared Object", "Other ELF")

def load_rows(path: Path):
    with path.open(newline="", encoding="utf-8") as stream:
        reader = csv.DictReader(stream)
        required = {"Binary", "ELF_Type", *INDICATORS}
        if not reader.fieldnames or not required.issubset(reader.fieldnames):
            missing = sorted(required - set(reader.fieldnames or []))
            raise ValueError(f"Input CSV is missing columns: {', '.join(missing)}")
        return list(reader)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_file", type=Path, help="ELF analyzer CSV output")
    args = parser.parse_args()
    rows = load_rows(args.csv_file)

    grouped = defaultdict(list)
    for row in rows:
        grouped[row["ELF_Type"]].append(row)

    print(f"ELF protection summary: {args.csv_file}")
    print(f"Total ELF objects: {len(rows)}")
    for elf_class in CLASSES:
        members = grouped.get(elf_class, [])
        if not members:
            continue
        print(f"\n{elf_class}: {len(members)} objects")
        for indicator in INDICATORS:
            applicable = [r for r in members if r[indicator] in ("Yes", "No")]
            if not applicable:
                print(f"  {indicator:8s}: N/A")
                continue
            enabled = sum(r[indicator] == "Yes" for r in applicable)
            percentage = 100.0 * enabled / len(applicable)
            print(f"  {indicator:8s}: {enabled}/{len(applicable)} ({percentage:.1f}%)")

if __name__ == "__main__":
    main()
