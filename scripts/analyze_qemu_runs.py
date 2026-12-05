#!/usr/bin/env python3
"""Analyze raw ten-run baseline/hardened QEMU measurements using Welch tests.

CSV columns:
image,run,kernel_to_init_s,launch_to_login_s,estimated_used_memory_mib
image must be 'baseline' or 'hardened'. Exactly ten valid runs are required
for each image. This script requires scipy.
"""
import argparse
import csv
import math
import sys
from pathlib import Path

try:
    from scipy import stats
except ImportError:
    print("Missing dependency: scipy. Install with: python3 -m pip install scipy", file=sys.stderr)
    sys.exit(2)

METRICS = {
    "kernel_to_init_s": "Kernel-to-init handoff (s)",
    "launch_to_login_s": "Host launch-to-login prompt (s)",
    "estimated_used_memory_mib": "Estimated used memory (MiB)",
}

def load_data(path: Path):
    data = {"baseline": {k: [] for k in METRICS}, "hardened": {k: [] for k in METRICS}}
    seen = {"baseline": set(), "hardened": set()}
    with path.open(newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        required = {"image", "run", *METRICS}
        if not reader.fieldnames or not required.issubset(reader.fieldnames):
            raise ValueError(f"CSV must have columns: {', '.join(sorted(required))}")
        for line, row in enumerate(reader, start=2):
            image = (row.get("image") or "").strip().lower()
            if image not in data:
                raise ValueError(f"Line {line}: image must be baseline or hardened")
            run = int(row["run"])
            if run in seen[image]:
                raise ValueError(f"Line {line}: duplicate {image} run {run}")
            seen[image].add(run)
            for metric in METRICS:
                value = float(row[metric])
                if not math.isfinite(value):
                    raise ValueError(f"Line {line}: non-finite value for {metric}")
                data[image][metric].append(value)
    for image in data:
        if len(seen[image]) != 10:
            raise ValueError(f"Expected exactly 10 {image} runs; found {len(seen[image])}")
    return data

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("csv_file", type=Path)
    args = p.parse_args()
    data = load_data(args.csv_file)

    print("Metric | Baseline mean ± SD | Hardened mean ± SD | Difference | Welch t | df | p-value | 95% CI")
    for key, label in METRICS.items():
        b = data["baseline"][key]
        h = data["hardened"][key]
        bm, hm = sum(b) / 10, sum(h) / 10
        bs, hs = __import__("statistics").stdev(b), __import__("statistics").stdev(h)
        test = stats.ttest_ind(h, b, equal_var=False)
        se = math.sqrt(bs * bs / 10 + hs * hs / 10)
        df = test.df
        q = stats.t.ppf(0.975, df)
        diff = hm - bm
        lo, hi = diff - q * se, diff + q * se
        print(f"{label} | {bm:.4f} ± {bs:.4f} | {hm:.4f} ± {hs:.4f} | {diff:+.4f} | {test.statistic:.3f} | {df:.2f} | {test.pvalue:.6g} | [{lo:.4f}, {hi:.4f}]")
        if key == "launch_to_login_s":
            print(f"Launch-to-login relative change: {diff / bm * 100:.2f}%")

if __name__ == "__main__":
    main()
