#!/usr/bin/env python3
"""Smoke test — Python re-implementation of the cipher 2 positive control
and the Gillogly anomaly check.

This script exists so CI can verify the scientific claims of the repo
without needing MATLAB. It loads the same input files the MATLAB
pipeline uses and reproduces:

  1. cipher 2 × Declaration → ≥ 81 % match against canonical plaintext.
  2. cipher 1 × Declaration → monotonic letter run of length ≥ 14.

Exits 0 on pass, non-zero on regression. Intended for GitHub Actions.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path


REPO = Path(__file__).resolve().parent.parent
DATA = REPO / "data"
KEYS = REPO / "keys"

CANONICAL_HEAD = (
    "IHAVEDEPOSITEDINTHECOUNTYOFBEDFORDABOUTFOURMILESFROMBUFORDS"
    "INANEXCAVATIONORVAULTSIXFEETBELOWTHESURFACEOFTHEGROUND"
)


def tokenize_key(path: Path) -> str:
    """Whitespace + hyphen split. Returns a string of first letters
    (uppercase A–Z) per token, with ' ' for tokens lacking a leading
    letter."""
    raw = path.read_text(encoding="utf-8", errors="replace")
    raw = re.sub(r"\s+", " ", raw)
    raw = raw.replace("-", " ")
    raw = re.sub(r"\s+", " ", raw).strip()
    tokens = raw.split(" ")
    out = []
    for tok in tokens:
        m = re.search(r"[A-Za-z]", tok)
        out.append(m.group(0).upper() if m else " ")
    return "".join(out)


def decode_cipher(cipher_nums: list[int], first_letters: str) -> str:
    return "".join(
        first_letters[n - 1] if 1 <= n <= len(first_letters) else "?"
        for n in cipher_nums
    )


def max_monotonic_run(letters: str) -> int:
    """Longest run of letters where each step is non-decreasing and
    advances by 0 or 1 in the alphabet."""
    if len(letters) < 2:
        return len(letters)
    best = cur = 1
    for prev, curch in zip(letters, letters[1:]):
        if 0 <= (ord(curch) - ord(prev)) <= 1:
            cur += 1
            if cur > best:
                best = cur
        else:
            cur = 1
    return best


def main() -> int:
    print(f"Repo root: {REPO}")
    fl = tokenize_key(KEYS / "declaration_body.txt")
    print(f"Declaration tokens (hyphen-split): {len(fl)}")
    assert 1320 <= len(fl) <= 1330, f"Declaration tokens unexpected: {len(fl)}"

    failures: list[str] = []

    # --- Test 1: cipher 2 positive control ---
    c2 = json.loads((DATA / "cipher2.json").read_text())
    assert len(c2) == 762 and max(c2) == 1005, \
        f"cipher 2 array shape regressed: n={len(c2)}, max={max(c2)}"
    pt2 = decode_cipher(c2, fl)
    L = min(len(CANONICAL_HEAD), len(pt2))
    matches = sum(a == b for a, b in zip(pt2[:L], CANONICAL_HEAD[:L]))
    pct = matches / L
    print(f"Cipher 2 head match: {matches}/{L} = {pct*100:.1f} %")
    if pct < 0.81:
        failures.append(f"cipher 2 decode regressed: {pct*100:.1f} % < 81 %")

    # --- Test 2: Gillogly anomaly ---
    c1 = json.loads((DATA / "cipher1.json").read_text())
    assert len(c1) == 520 and max(c1) == 2906, \
        f"cipher 1 array shape regressed: n={len(c1)}, max={max(c1)}"
    pt1 = decode_cipher(c1, fl)
    letters = "".join(ch for ch in pt1 if "A" <= ch <= "Z")
    run = max_monotonic_run(letters)
    print(f"Cipher 1 in-range letters: {len(letters)}  max monotonic run: {run}")
    if run < 14:
        failures.append(f"Gillogly anomaly regressed: max-run = {run} < 14")

    # --- Test 3: cipher 3 length sanity ---
    c3 = json.loads((DATA / "cipher3.json").read_text())
    assert len(c3) == 618 and max(c3) == 975, \
        f"cipher 3 array shape regressed: n={len(c3)}, max={max(c3)}"

    if failures:
        print("\nFAIL:")
        for f in failures:
            print(f"  - {f}")
        return 1
    print("\nAll smoke tests passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
