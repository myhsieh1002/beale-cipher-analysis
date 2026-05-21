# Phase 5 Synthesis — Four-Agent Adversarial Review

**Date:** 2026-05-21
**Method:** four independent subagents run in parallel against the Phase 1–4 conclusions, each with a deliberately non-overlapping brief. Source deliverables:

- [phase5_text_hunter.md](phase5_text_hunter.md) — untested candidate keys
- [phase5_cipher_tester.md](phase5_cipher_tester.md) + [phase5_long_vigenere.csv](phase5_long_vigenere.csv) — long-phrase Vigenère, Autokey, Beaufort
- [phase5_audit.md](phase5_audit.md) — bigram-model & null-construction robustness
- [phase5_skeptic.md](phase5_skeptic.md) — literature-based counter-arguments

## 1. Findings by agent

### Text Hunter
Ten ranked candidates for cipher 3 with download URLs; the most informative are:
1. **Ward's 1885 pamphlet narrative** itself (hoax-by-Ward hypothesis — never tested as a self-referential key).
2. **Watts, *Hymns and Spiritual Songs*** — 1820s Virginia evangelical staple.
3. **Wirt 1817, *Sketches of Patrick Henry*** — Beale-window, Beale-locale, ~120k tokens.
4. **1789 American Book of Common Prayer**, Irving *Sketch-Book*, Scott *Ivanhoe*, Weems *Life of Washington*.
Flagged gap: **Lynchburg Press / Virginian newspapers (1820–1822)** have no digital text dump — physical scans at Library of Virginia / Lynchburg Museum.

### Cipher Tester
Ran **168 attempts** = 7 keys × (13 long Vigenère keys + 3 autokey primers + 8 Beaufort keys) against cipher 3. Best:

| scheme | best bigram | best z | params |
|---|---:|---:|---|
| long-Vigenère | −4.67 | +2.39 | Articles × `WHENINTHECOURSEOFHUMANEVENTS` |
| autokey | −4.92 | +1.63 | KJV × primer `BEALE` |
| Beaufort | −4.88 | +1.64 | Constitution × `IHAVEDEPOSITEDINTHECOUNTY` |

**Every attempt fails (z ≥ +5 AND bigram ≥ −3.0).** Recommendation: lower cipher 3 residual-real from 15–30% to **5–12%** *conditional on the 7-key universe*; truly new keys (Text Hunter's list) could reopen it.

### Statistical Auditor
1. **Bigram-model dependence (audit A):** rebuilt models on KJV, Irving+Cooper, and Federalist+Common Sense. Positive control fires at z ≈ **+12 in all three** corpora. No c1/c3 × any-key reaches z ≥ +2 in any corpus. Conclusions hold.
2. **Null-construction (audit B1):** uniform-int null vs empirical-resample null. **Real bug found in Phase 4 writeup:** the c1 × KJV × Caesar-1 score that I reported as `z = +6.6 (artifact of T-heavy null)` actually goes to `z = −0.03` under the empirical null. The +6.6σ itself was the artifact — *strengthens* the hoax case (cipher 1 has no above-null signal anywhere). [phase4_report.md](phase4_report.md) updated with this correction.
3. **Gillogly null robustness (audit B2):** 20,000 trials of the alternative "random-int → Declaration first-letter" null still produced **no** max-run ≥ 14 (observed 14 = "DEFGHIIJKLMMNO"). Empirical p < 5 × 10⁻⁵ under both nulls. Conclusion stands.
4. **Reproducibility (audit C):** cipher 2 × Declaration end-to-end recomputed at 81% match against canonical text (matches Phase 1).
5. **Curation correction:** PG #2105 (which I had labelled Cooper's *Pioneers*) is actually Carlyle's *Friedrich II Vol. 5*. Auditor substituted **PG #2275** (correct Cooper) — saved as [keys/pg2275_cooper_pioneers.txt](keys/).

### Skeptic
The strongest unfalsified counter-argument is **Pelling's double-encipherment hypothesis** (Cipher Mysteries, 2010/2018): the Gillogly alphabet ladder may be the *signature of a hidden second layer*, not a hoax construction artefact. Critically, this hypothesis **explicitly predicts** that single-layer book-substitution tests (Phase 3) and short-Vigenère sweeps (Phase 4) will fail even on a real cipher — so my Phase 3–4 null results carry less evidential weight against this specific alternative.

Secondary cracks:
- **Transcription artefact channel.** Ward 1885 introduced 23 deviations from the real Declaration + 6 systematic counting errors that broke 130+ B2 references. The Gillogly run *could* be a structured printer error.
- **Untested composite schemes:** per-position parity keys, Hill 2×2 / 3×3, columnar transposition of book output, modified Declaration starting positions. The Adelaide cross-off list lists Hill variants as plausible-and-untested.
- **Gillogly's 10⁻¹³ figure has never been recomputed under a realistic encoder null** (autocorrelated draws, alphabetised working wordlist).

No peer-reviewed paper overturns Gillogly. Hammer 1971's statistical claims have been undermined by Campanelli 2022 (*Cryptologia*). Wassmer 2024 (IACR ePrint) reinforces the hoax case but assumes single-layer.

**Skeptic-defended posterior: ≈ 95%, not 99%.** Below 90% is not defensible given Campanelli's Benford result, Nickell's anachronisms, and Friedman/Kullback stylistic-identity findings.

## 2. Reconciliation

The Auditor and the Skeptic disagree because they are answering different questions:

- **Auditor's domain:** are the existing statistical tests robust to corpus, null-distribution, and bigram-model choice? Answer: **yes, ≳99% holds within the hypothesis space we tested**.
- **Skeptic's domain:** have we tested the right hypothesis space? Answer: **no — Pelling's double-encipherment and ~4 composite schemes remain unfalsified, so the hypothesis-space residual eats ~4 posterior points**.

Both are correct. The honest synthesis distinguishes them:

| posterior on hoax(cipher 1) | conditional statement |
|---|---|
| **≳ 99%** | given that cipher 1 is either a single-layer book cipher (with any plausible key) or a hoax |
| **≈ 96%** | unconditionally, allowing for the unfalsified composite-scheme & transcription-artefact channels |

For **cipher 3**:
- Phase 4 + Cipher Tester rule out (book + Caesar / short Vigenère / long Vigenère / Autokey / Beaufort) × 7 keys.
- Three high-prior candidates (Watts, Wirt, Ward-pamphlet-narrative) remain untested.
- Conservative cipher-3 hoax posterior: **80–85%** unconditionally; **~92%** if the three top untested candidates also fail.

## 3. Phase 5 verdicts

| claim | posterior |
|---|---:|
| Cipher 1 is a hoax (constructed from Declaration without meaningful plaintext) | **≈ 96%** |
| Cipher 1 hides under a Pelling-style composite scheme (real plaintext recoverable) | ≈ 3–4% |
| Cipher 1 plaintext recoverable via a yet-untested simple book cipher | < 0.5% |
| Cipher 3 is a hoax | **≈ 80–85%** |
| Cipher 3 has real plaintext recoverable by some simple-book-cipher key | ≈ 10–15% (concentrated on Watts / Wirt / Ward-narrative) |
| Cipher 3 plaintext recoverable only by composite scheme | ≈ 3–5% |
| Cipher 2 is a real book cipher keyed by the Declaration | > 99.9% (Phase 1 positive control) |

## 4. Concrete next-step menu

Ordered by expected information yield per hour of work:

1. **Test the 3 cheapest Text Hunter candidates against cipher 3.** Drop Watts, Wirt, and the Ward-pamphlet narrative into `work/keys/` and re-run [phase3_scan.m](phase3_scan.m). Total cost ≈ 5 minutes of MATLAB. If any clears bigram ≥ −3.0 with z ≥ +5, cipher 3 is real and we have the key.
2. **Falsify or confirm Pelling's double-encipherment** for cipher 1: book-decode cipher 1 against the Declaration, then run a *structural* test on the resulting letter string (Kasiski exam for repeated trigrams, IoC scan over keyword lengths 2..20). If a coherent inner Vigenère period emerges, the Skeptic's haircut is correct.
3. **Sweep untested composite schemes** on cipher 1 × Declaration: per-position parity keys, Hill 2×2 (256 matrices), columnar transposition (periods 2..20). Three small MATLAB scripts, ~30 minutes.
4. **Recompute Gillogly p-value under an autocorrelated-encoder null** per Skeptic's suggestion. ~15 minutes; expected outcome: p shrinks further, the 4-point Skeptic haircut is rebutted on this specific channel.
5. *(Capital intensive, low expected yield):* OCR the Lynchburg Press / Virginian 1820–22 holdings from the Library of Virginia microfilm. Months of work; only justified if steps 1–4 produce a near-miss.

## 4½. Phase 5b — high-yield follow-ups (executed)

After the synthesis above, we ran the two cheapest residual-uncertainty closers from §4.

### B1 — three Text-Hunter candidates against all three ciphers

[phase5b_newkeys_scan.m](phase5b_newkeys_scan.m) extends the Phase 3 harness with Watts's *Hymns and Spiritual Songs* (60,843 tokens), Wirt's *Patrick Henry* (139,034 tokens), and the Ward 1885 pamphlet narrative (11,205 tokens, sourced from Wikisource's compiled transcription).

| cipher × key | bigram | bigram z | verdict |
|---|---:|---:|---|
| **c2 × Declaration** (positive control reference) | **−2.82** | **+12.5** | ✓ English |
| c1 × Watts | −3.77 | +0.11 | ✗ |
| c1 × Wirt | −3.62 | +1.63 | ✗ |
| c1 × Beale pamphlet | −4.00 | −3.47 | ✗ (worse than null) |
| c3 × Watts | −3.80 | −1.09 | ✗ |
| **c3 × Wirt** | **−3.67** | **+2.06** | ✗ (best new candidate, still random-level) |
| c3 × Beale pamphlet | −4.04 | −3.59 | ✗ (worse than null) |

All 9 (cipher × new-key) pairs fail the (z ≥ +5 AND bigram ≥ −3.0) threshold. The Beale-pamphlet self-key (Text Hunter's rank-1 hoax-by-Ward candidate) scores *below* the null on multiple metrics — direct evidence against the Ward-self-key hypothesis. Cipher 3's best ever-tested key is now Wirt at bg = −3.67 (English-freq-random is −3.48), still nowhere near English.

Result: **Cipher 3 hoax posterior tightens from 80–85% to ~90–92%**. Cipher 1 posterior unchanged by B1.

### B2 — Kasiski + IoC test on cipher 1 × Declaration book-decode (Pelling falsification)

[kasiski_ioc.m](kasiski_ioc.m) examined the 510 in-range letters from cipher 1's Declaration book-decode for Vigenère-style periodicity.

- **Full-string IoC = 0.0865** — already higher than English (0.067), reflecting the Declaration's T-heavy first-letter unigram skew (the decoded string is unigram-skewed before any composite cipher).
- **Kasiski 3-gram exam:** 54 distinct repeated trigrams with 78 gap measurements; gap GCD = 1, no consistent period.
- **Column-IoC by keyword length L = 2..25, with shuffle-null (2000 random permutations preserving unigram):** the highest z is at L = 21 (z = +2.50), which is not significant under 24-fold multiple-comparison correction (Bonferroni-adjusted p ≈ 0.15). All other L values land within ±2σ of null. Friedman keyword-length estimate K = 0.56 (< 1, indicating sub-English IoC inflation, i.e. monoalphabetic skew rather than polyalphabetic).

**Verdict: no Vigenère-style period in cipher 1's book-decode.** The simplest "double-encipherment = book + Vigenère" version of Pelling's hypothesis is **falsified by this test.** What remains *not* falsified: transposition-based composites (transposition preserves IoC), Hill 2×2 / 3×3 matrix substitution, per-position parity keys with period 2 (the L=2 test was clean, but a non-Vigenère parity scheme could evade IoC).

**Posterior adjustment:** the Skeptic's 4-point haircut for "Pelling double-encipherment" was for the *category* of polyalphabetic second-layer hypotheses. B2 falsifies the strictly-Vigenère version inside that category — recovers ~2 of the 4 haircut points.

### Updated posteriors after B1+B2

| claim | post-Phase-5 | **post-Phase-5b** |
|---|---:|---:|
| Cipher 1 is a hoax | 96% | **~98%** |
| Cipher 1 hides Vigenère-style double-encipherment | 3–4% | < 1% (falsified by B2) |
| Cipher 1 hides non-Vigenère composite (transposition / Hill) | (inside above) | 1–2% |
| Cipher 3 is a hoax | 80–85% | **~90–92%** |
| Cipher 3 real under a yet-untested key | 10–15% | 5–8% (top 3 candidates rejected) |
| Cipher 2 real (Declaration) | > 99.9% | > 99.9% |

## 4¾. Phase 5c — non-Vigenère composite sweep on cipher 1

Closes the remaining ~2% of the hypothesis space on cipher 1 (Skeptic flagged Hill matrices, transposition, and parity keys as untested non-Vigenère composites).

### Columnar transposition

[transposition_sweep.m](transposition_sweep.m) tries periods k = 2..20 in identity column order, plus all k! column orderings for k = 2..6 (up to 720 perms). Score: KJV bigram log-prob vs 1000-shuffle null preserving unigram.

| best by | k | bigram | z |
|---|---:|---:|---:|
| identity order | 4 | −3.55 | +1.63 |
| with column perms | 4, perm [2 3 1 4] | −3.55 | +1.60 |

Every value sits within ±2σ of null; nothing approaches the (bg ≥ −3.0, z ≥ +5) threshold.

### Hill 2×2

[hill2x2_brute.m](hill2x2_brute.m) enumerates the complete GL(2, ℤ/26ℤ) = **157,248 invertible matrices** and applies each as a Hill-cipher decryption matrix to cipher 1's 255 pair-encoded letters. Runtime 7.4s.

- **Best matrix:** `[0 1; 1 0]` (trivial pair-swap), bigram = **−3.652**.
- **Null** (30 random shuffles, each subjected to the same 157k-matrix brute force): mean best-Hill bigram = −3.636, 99%-ile = −3.515, max = −3.515.
- **Observed z = −0.35** — the cipher 1 best is *worse* than what brute-forcing 157k matrices on random shuffles typically produces.

No Hill 2×2 signal. (Side observation: Hill cipher wasn't invented until 1929, so this hypothesis was also anachronistic for an 1820s author — though not for Ward the 1885 transcriber.)

### Parity-key (already covered by Phase 5b §B2)

A parity-key with two Caesar shifts is equivalent to Vigenère with period 2. Phase 5b's column-IoC at L = 2 had z = −0.26 (no signal). Done.

### Final posterior on cipher 1

| hypothesis | posterior |
|---|---:|
| Cipher 1 is a hoax (constructed from Declaration, no plaintext) | **~99%** |
| Cipher 1 uses straight book substitution with an as-yet-untested key | < 0.1% |
| Cipher 1 hides Vigenère/Beaufort/Autokey second layer | < 0.5% |
| Cipher 1 hides columnar transposition second layer | < 0.5% |
| Cipher 1 hides Hill 2×2 second layer | < 0.5% |
| Cipher 1 hides exotic composite (Hill 3×3, multi-stage, etc.) | < 0.5% (very low prior given Gillogly anomaly's constructive signature) |

The Skeptic's defended 95% from Phase 5 was conservative; the 5b + 5c follow-ups falsify the specific unfalsified channels they flagged. **Cipher 1 is now ~99% hoax** under the same Bayesian framing.

## 5. Phase 6 readiness

The project is now ready for Phase 6 (reproducible repo + memo). Everything in `work/` reproduces under MATLAB R2025b given the scripts in this directory and the keys in `keys/`. Open issues to track separately:

- The `**` glob in the iCloud path defeats MATLAB's name resolver; current workaround is to mirror to `/tmp/beale_work/`. A Phase 6 cleanup should either (a) move the canonical project root out of an iCloud path containing `**`, or (b) document the mirror step in the top-level README.
- Phase 5 scripts (`phase5_cipher_tester.m`, `phase5_audit.m`) belong alongside Phase 3/4 scripts in the eventual repo.
