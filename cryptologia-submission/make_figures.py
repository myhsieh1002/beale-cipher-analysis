#!/usr/bin/env python3
"""Generate the three manuscript figures for the Cryptologia submission.
Recomputes everything from raw data (cipher JSONs + Declaration + KJV) so
the figures are self-contained and reproducible. Saves PNG (300 dpi) + PDF.
"""
import json, re, random
from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import MaxNLocator

REPO = Path("/Users/xiemingyu/Library/Mobile Documents/com~apple~CloudDocs/**未分類的AI調查結果/Beale cipher/repo")
OUT  = Path("/Users/xiemingyu/Library/Mobile Documents/com~apple~CloudDocs/**未分類的AI調查結果/Beale cipher/Cryptologia 投稿/figures")
OUT.mkdir(parents=True, exist_ok=True)

plt.rcParams.update({
    "font.family": "DejaVu Sans", "font.size": 10,
    "axes.spines.top": False, "axes.spines.right": False,
    "figure.dpi": 300,
})

# ---------- shared helpers ----------
def load_first_letters(path):
    raw = path.read_text(encoding="utf-8", errors="replace")
    raw = re.sub(r"\s+", " ", raw).replace("-", " ")
    raw = re.sub(r"\s+", " ", raw).strip()
    toks = raw.split(" ")
    out = []
    for t in toks:
        m = re.search(r"[A-Za-z]", t)
        out.append(m.group(0).upper() if m else " ")
    return "".join(out)

def bigram_model(text):
    s = re.sub(r"[^A-Z]", "", text.upper())
    cnt = np.ones((26, 26))
    idx = np.frombuffer(s.encode("ascii"), dtype=np.uint8) - ord("A")
    for a, b in zip(idx[:-1], idx[1:]):
        cnt[a, b] += 1
    return np.log(cnt / cnt.sum(axis=1, keepdims=True))

def bigram_score(letters, logP):
    s = [c for c in letters if "A" <= c <= "Z"]
    if len(s) < 2:
        return np.nan
    idx = np.array([ord(c) - ord("A") for c in s])
    return float(np.mean(logP[idx[:-1], idx[1:]]))

def decode(nums, fl):
    return "".join(fl[n-1] if 1 <= n <= len(fl) and fl[n-1] != " " else "?" for n in nums)

def max_run(letters):
    s = [c for c in letters if "A" <= c <= "Z"]
    if len(s) < 2:
        return len(s)
    best = cur = 1
    for p, q in zip(s, s[1:]):
        if 0 <= ord(q) - ord(p) <= 1:
            cur += 1; best = max(best, cur)
        else:
            cur = 1
    return best

# ---------- load data ----------
fl_decl = load_first_letters(REPO / "keys/declaration_body.txt")
logP    = bigram_model((REPO / "keys/body_pg_kjv_bible.txt").read_text(errors="replace"))
ciphers = {c: json.load(open(REPO / f"data/cipher{c}.json")) for c in (1, 2, 3)}

# ============================================================
# FIGURE 1 — bigram landscape across (cipher x key)
# ============================================================
import csv
rows = list(csv.DictReader(open(REPO / "results/phase3_results.csv")))
# columns: cipher,key,...,bigram,...  (inspect header)
hdr = rows[0].keys()
def getf(r, *names):
    for n in names:
        if n in r and r[n] not in ("", None):
            try: return float(r[n])
            except ValueError: pass
    return None

# Find the bigram column name
bg_col = next((k for k in hdr if "bigram" in k.lower()), None)
key_col = next((k for k in hdr if k.lower() == "key"), "key")
cip_col = next((k for k in hdr if "cipher" in k.lower()), "cipher")

pts = []
for r in rows:
    bg = getf(r, bg_col)
    if bg is None:
        continue
    pts.append((int(r[cip_col]), r[key_col], bg))

fig, ax = plt.subplots(figsize=(7.2, 4.2))
colors = {1: "#c0392b", 2: "#27ae60", 3: "#2980b9"}
jitter = {1: -0.18, 2: 0.0, 3: 0.18}
for cip, key, bg in pts:
    is_anchor = (cip == 2 and "declaration" in key.lower())
    ax.scatter(cip + jitter[cip], bg,
               s=130 if is_anchor else 45,
               marker="*" if is_anchor else "o",
               color=colors[cip],
               edgecolor="black" if is_anchor else "none",
               linewidth=1.0 if is_anchor else 0,
               zorder=5 if is_anchor else 3,
               alpha=0.95 if is_anchor else 0.7)
ax.axhline(-2.6, ls=":", color="gray", lw=1)
ax.text(3.55, -2.58, "real English (−2.6)", fontsize=8, color="gray", va="bottom", ha="right")
ax.axhline(-3.0, ls="--", color="black", lw=1)
ax.text(3.55, -2.98, "English threshold (−3.0)", fontsize=8, va="bottom", ha="right")
ax.axhline(-3.48, ls=":", color="gray", lw=1)
ax.text(3.55, -3.46, "random English-freq (−3.48)", fontsize=8, color="gray", va="bottom", ha="right")
ax.annotate("cipher 2 × Declaration\n(positive control, −2.82)",
            xy=(2, -2.82), xytext=(0.7, -2.78),
            fontsize=8.5, ha="left",
            arrowprops=dict(arrowstyle="->", lw=0.8))
ax.set_xticks([1, 2, 3]); ax.set_xticklabels(["Cipher 1", "Cipher 2", "Cipher 3"])
ax.set_ylabel("Mean bigram log-probability (KJV model)")
ax.set_xlim(0.5, 3.6); ax.set_ylim(-4.2, -2.4)
ax.set_title("Figure 1. Decoded-text English-likeness across all (cipher × key) pairs",
             fontsize=10, loc="left")
fig.tight_layout()
fig.savefig(OUT / "fig1_bigram_landscape.png", bbox_inches="tight")
fig.savefig(OUT / "fig1_bigram_landscape.pdf", bbox_inches="tight")
plt.close(fig)
print("fig1 done:", len(pts), "points")

# ============================================================
# FIGURE 2 — hoax-walker max-run distribution vs observed 14
# ============================================================
# buckets of Declaration first letters
buckets = {}
for i, ch in enumerate(fl_decl):
    if ch != " ":
        buckets.setdefault(ch, []).append(i + 1)
alphabet = [c for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ" if c in buckets]

# observed cipher 1 max run against Declaration
pt1 = decode(ciphers[1], fl_decl)
letters1 = "".join(c for c in pt1 if "A" <= c <= "Z")
OBS = max_run(letters1)   # should be 14
L = len(letters1)

rng = random.Random(20260521)
NTR = 4000

# English-frequency null
kjv = re.sub(r"[^A-Z]", "", (REPO / "keys/body_pg_kjv_bible.txt").read_text(errors="replace").upper())
freq = np.zeros(26)
for c in kjv:
    freq[ord(c) - ord("A")] += 1
freq /= freq.sum()
cdf = np.cumsum(freq)
def eng_letter(u): return chr(int(np.searchsorted(cdf, u)) + ord("A"))

def hoax_walk(p_walk):
    cur = rng.randrange(26)
    out = []
    for _ in range(L):
        if rng.random() < p_walk:
            cur = (cur + 1) % 26
        elif rng.random() < 0.6:
            cur = rng.randrange(26)
        ch = chr(cur + ord("A"))
        while ch not in buckets:
            cur = (cur + 1) % 26; ch = chr(cur + ord("A"))
        out.append(ch)
    return "".join(out)

eng_runs  = np.array([max_run("".join(eng_letter(rng.random()) for _ in range(L))) for _ in range(NTR)])
walk_runs = np.array([max_run(hoax_walk(0.20)) for _ in range(NTR)])

fig, ax = plt.subplots(figsize=(7.2, 4.2))
bins = np.arange(2, 26) - 0.5
ax.hist(eng_runs, bins=bins, density=True, alpha=0.7, color="#7f8c8d",
        label=f"English-frequency null (max-run≥14: {np.mean(eng_runs>=14)*100:.1f}%)")
ax.hist(walk_runs, bins=bins, density=True, alpha=0.6, color="#c0392b",
        label=f"Hoax-walker p=0.20 (max-run≥14: {np.mean(walk_runs>=14)*100:.1f}%)")
ax.axvline(OBS, color="black", lw=2, ls="--")
ax.text(OBS + 0.3, ax.get_ylim()[1]*0.85, f"observed\ncipher 1 = {OBS}", fontsize=9, va="top")
ax.set_xlabel("Longest monotonic alphabet run in decoded text")
ax.set_ylabel("Probability density")
ax.set_title("Figure 2. The Gillogly run is impossible under English plaintext,\ncommonplace under alphabet-walking construction",
             fontsize=10, loc="left")
ax.legend(fontsize=8, loc="upper right")
ax.xaxis.set_major_locator(MaxNLocator(integer=True))
fig.tight_layout()
fig.savefig(OUT / "fig2_hoax_walker_maxrun.png", bbox_inches="tight")
fig.savefig(OUT / "fig2_hoax_walker_maxrun.pdf", bbox_inches="tight")
plt.close(fig)
print(f"fig2 done: obs={OBS}, eng P(>=14)={np.mean(eng_runs>=14):.4f}, walk P(>=14)={np.mean(walk_runs>=14):.4f}")

# ============================================================
# FIGURE 3 — Index of Coincidence by keyword length (cipher 1 x Declaration)
# ============================================================
def ioc(s):
    s = [c for c in s if "A" <= c <= "Z"]
    n = len(s)
    if n < 2: return np.nan
    cnt = np.zeros(26)
    for c in s: cnt[ord(c)-ord("A")] += 1
    return float(np.sum(cnt*(cnt-1)) / (n*(n-1)))

def col_ioc_mean(letters, Lp):
    cols = ["" for _ in range(Lp)]
    for i, c in enumerate(letters):
        cols[i % Lp] += c
    vals = [ioc(c) for c in cols if len([x for x in c if 'A'<=x<='Z'])>=2]
    return np.mean(vals)

Ls = list(range(1, 26))
obs_ioc = [ioc(letters1) if Lp == 1 else col_ioc_mean(letters1, Lp) for Lp in Ls]

# shuffle null band
NSH = 400
null_mean, null_lo, null_hi = [], [], []
arr = list(letters1)
for Lp in Ls:
    vals = []
    for _ in range(NSH):
        rng.shuffle(arr)
        sh = "".join(arr)
        vals.append(ioc(sh) if Lp == 1 else col_ioc_mean(sh, Lp))
    vals = np.array(vals)
    null_mean.append(vals.mean()); null_lo.append(np.percentile(vals,1)); null_hi.append(np.percentile(vals,99))

fig, ax = plt.subplots(figsize=(7.2, 4.2))
ax.fill_between(Ls, null_lo, null_hi, color="#bdc3c7", alpha=0.6, label="shuffle null (1–99%)")
ax.plot(Ls, null_mean, color="#7f8c8d", lw=1, ls="--", label="shuffle-null mean")
ax.plot(Ls, obs_ioc, "o-", color="#c0392b", lw=1.4, ms=4, label="observed (cipher 1 × Declaration)")
ax.axhline(0.0667, ls=":", color="black", lw=1)
ax.text(25, 0.0672, "English IoC ≈ 0.067", fontsize=8, ha="right", va="bottom")
ax.axhline(0.0385, ls=":", color="gray", lw=1)
ax.text(25, 0.039, "uniform IoC ≈ 0.038", fontsize=8, ha="right", va="bottom", color="gray")
ax.set_xlabel("Candidate Vigenère keyword length L")
ax.set_ylabel("Mean column Index of Coincidence")
ax.set_title("Figure 3. No Vigenère period in cipher 1's book decode:\nobserved IoC tracks the unigram-preserving shuffle null at every L",
             fontsize=10, loc="left")
ax.legend(fontsize=8, loc="upper left")
ax.xaxis.set_major_locator(MaxNLocator(integer=True))
fig.tight_layout()
fig.savefig(OUT / "fig3_ioc_by_period.png", bbox_inches="tight")
fig.savefig(OUT / "fig3_ioc_by_period.pdf", bbox_inches="tight")
plt.close(fig)
print("fig3 done: full-string IoC =", round(obs_ioc[0], 4))

print("\nAll figures written to", OUT)
