"""Beale cipher Phase 1 + 2: clean numeric arrays + descriptive statistics.

Reads beale_cipher{1,2,3}.txt, parses comma-separated integers, and emits:
  - work/cipher{1,2,3}.json     clean integer arrays
  - work/stats_report.txt       human-readable stats summary
  - work/stats_summary.csv      machine-readable summary table
"""
import json
import math
import os
import re
import sys
from collections import Counter
from pathlib import Path

import numpy as np

BASE = Path(__file__).resolve().parent.parent
WORK = BASE / "work"
WORK.mkdir(exist_ok=True)


def parse_cipher(path: Path) -> list[int]:
    raw = path.read_text(encoding="utf-8")
    tokens = re.findall(r"-?\d+", raw)
    return [int(t) for t in tokens]


def shannon_entropy(values: list[int]) -> float:
    counts = Counter(values)
    n = len(values)
    return -sum((c / n) * math.log2(c / n) for c in counts.values())


def describe(name: str, arr: list[int]) -> dict:
    n = len(arr)
    a = np.array(arr)
    counts = Counter(arr)
    uniq = len(counts)
    duplicates = n - uniq
    top = counts.most_common(15)
    bins_edges = [1, 50, 100, 200, 400, 800, 1600, 3200]
    bins = [0] * (len(bins_edges))
    for v in arr:
        placed = False
        for i, edge in enumerate(bins_edges[1:], start=1):
            if v < edge:
                bins[i - 1] += 1
                placed = True
                break
        if not placed:
            bins[-1] += 1
    return {
        "name": name,
        "length": n,
        "min": int(a.min()),
        "max": int(a.max()),
        "mean": float(a.mean()),
        "median": float(np.median(a)),
        "std": float(a.std(ddof=1)),
        "unique": uniq,
        "duplicate_ratio": duplicates / n,
        "entropy_bits": shannon_entropy(arr),
        "entropy_max_bits": math.log2(uniq),
        "entropy_ratio": shannon_entropy(arr) / math.log2(uniq),
        "top_repeated": top,
        "bin_edges": bins_edges + ["inf"],
        "bin_counts": bins,
    }


def fmt_report(stats: list[dict]) -> str:
    lines = []
    header = ["metric"] + [s["name"] for s in stats]
    rows = [
        ("length",            "{length}"),
        ("min",               "{min}"),
        ("max",               "{max}"),
        ("mean",              "{mean:.2f}"),
        ("median",            "{median:.2f}"),
        ("std",               "{std:.2f}"),
        ("unique count",      "{unique}"),
        ("duplicate ratio",   "{duplicate_ratio:.4f}"),
        ("entropy (bits)",    "{entropy_bits:.4f}"),
        ("max entropy (bits)","{entropy_max_bits:.4f}"),
        ("entropy ratio",     "{entropy_ratio:.4f}"),
    ]
    widths = [16] + [max(len(s["name"]), 14) for s in stats]
    def row(cells):
        return " | ".join(c.ljust(w) for c, w in zip(cells, widths))
    lines.append(row(header))
    lines.append("-+-".join("-" * w for w in widths))
    for label, fmt in rows:
        cells = [label] + [fmt.format(**s) for s in stats]
        lines.append(row(cells))
    lines.append("")
    lines.append("Top 15 repeated numbers per cipher:")
    for s in stats:
        lines.append(f"  {s['name']}:")
        for v, c in s["top_repeated"]:
            lines.append(f"    {v:6d}  x{c}")
    lines.append("")
    lines.append("Index range bins (lower-bound inclusive):")
    edges = stats[0]["bin_edges"]
    lines.append(f"  bins: {edges}")
    for s in stats:
        lines.append(f"  {s['name']:9s}: {s['bin_counts']}")
    lines.append("")
    return "\n".join(lines)


def fmt_csv(stats: list[dict]) -> str:
    keys = ["length", "min", "max", "mean", "median", "std",
            "unique", "duplicate_ratio", "entropy_bits",
            "entropy_max_bits", "entropy_ratio"]
    out = ["cipher," + ",".join(keys)]
    for s in stats:
        out.append(s["name"] + "," + ",".join(f"{s[k]:.6f}" if isinstance(s[k], float) else str(s[k]) for k in keys))
    return "\n".join(out) + "\n"


def main():
    inputs = [
        ("cipher1", BASE / "beale_cipher1.txt"),
        ("cipher2", BASE / "beale_cipher2.txt"),
        ("cipher3", BASE / "beale_cipher3.txt"),
    ]
    arrays = {}
    stats = []
    for name, path in inputs:
        arr = parse_cipher(path)
        arrays[name] = arr
        (WORK / f"{name}.json").write_text(json.dumps(arr))
        stats.append(describe(name, arr))

    report = fmt_report(stats)
    (WORK / "stats_report.txt").write_text(report, encoding="utf-8")
    (WORK / "stats_summary.csv").write_text(fmt_csv(stats), encoding="utf-8")
    print(report)


if __name__ == "__main__":
    main()
