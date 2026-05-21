# Phase 3 Report — Candidate Key-Text Scan

**Date:** 2026-05-21
**Scope:** Test 7 candidate book-cipher key texts against all 3 Beale ciphers, with a built-in positive-control anchor (cipher 2 × Declaration).

## 1. Methodology

For every (cipher, key) pair we:

1. Tokenize the key with whitespace + hyphen splitting (Beale 1885 convention; reproduced in Phase 1).
2. Map each cipher integer `n` to the first letter of word `n` (1-indexed).
3. Score the resulting letter string with three independent metrics:
   - **bigram_logprob** — mean log-prob per adjacent letter pair, using a bigram model trained on the KJV Bible.
   - **word_hit_rate** — substring rate of common English words (THE/AND/OF/TO/IN/IS/IT/FOR/WITH/ARE) per 1000 chars.
   - **chi2_unigram** — χ² of letter frequencies vs English (smaller = more English-like).
4. Build a per-pair null distribution: 200 random integer sequences of the same length and value range, indexed into the *same* key. Convert each metric to a z-score against this null.

Reference corpus: KJV Bible body (3.2M letters) for both bigram and unigram English frequencies.
Reproducible scripts: [work/phase3_scan.m](phase3_scan.m), [work/gillogly_test.m](gillogly_test.m).
Raw output: [work/phase3_results.csv](phase3_results.csv).

## 2. Candidate Keys

| key | tokens (hyphen-split) | usable vs c1 (max=2906) | vs c2 (1005) | vs c3 (975) |
|---|---:|:-:|:-:|:-:|
| Declaration of Independence | 1,325 | ❌ short | ✅ | ✅ |
| U.S. Constitution | 4,730 | ✅ | ✅ | ✅ |
| Articles of Confederation | 5,259 | ✅ | ✅ | ✅ |
| Common Sense (Paine) | 22,067 | ✅ | ✅ | ✅ |
| Federalist Papers | 192,696 | ✅ | ✅ | ✅ |
| KJV Bible | 821,516 | ✅ | ✅ | ✅ |
| Shakespeare (complete) | 967,343 | ✅ | ✅ | ✅ |

## 3. Results

### 3.1 Positive control — cipher 2 × Declaration

| metric | value | null mean | **z-score** |
|---|---:|---:|---:|
| bigram_logprob | −2.815 | −3.65 | **+12.46** |
| word_hit_rate | 80.2 / 1000 | 41 | **+5.04** |
| χ² unigram | 100.4 | 405 | **+6.95** |

All three signals fire with z > +5 — the methodology can clearly detect a true book cipher.

### 3.2 Cipher 1 — best per metric across keys

| metric | best key | z |
|---|---|---:|
| bigram_logprob | Shakespeare | +1.09 |
| word_hit_rate | KJV Bible | +1.39 |
| χ² unigram | Articles of Confederation | +1.87 |

**No key produces a z-score remotely comparable to cipher 2/Declaration (+12.5).** Best individual signals stay below +2 — within the range of random fluctuation.

### 3.3 Cipher 3 — best per metric across keys

| metric | best key | z |
|---|---|---:|
| bigram_logprob | Articles of Confederation | +0.17 |
| word_hit_rate | Federalist | +0.90 |
| χ² unigram | Articles of Confederation | +1.00 |

Even weaker than cipher 1; nothing above +1.

### 3.4 Gillogly (1980) alphabet-run test — cipher 1 × Declaration

Decoded cipher 1 against the Declaration (98% of positions fall within its 1,325 tokens; 2% out-of-range are masked). Looked for monotonic non-decreasing letter runs (step ≤ 1) of length ≥ 5.

**Observed:**
- Pos 81, length 6: `AABBCC`
- Pos 186, length **14**: `DEFGHIIJKLMMNO`

**Null** (1,000 random English-frequency strings of same length):
- Mean max-run length: 3.55, 99th percentile: 5
- **p(max ≥ 14) < 0.001** — no null trial reached length 14.
- Count of runs ≥ 5: observed 2 vs null mean 0.08; **p = 0.003**.

This is Gillogly's original 1980 finding, reproduced. The alphabet-like substring is so improbable under English-plaintext null that it is essentially proof-of-construction: cipher 1 was almost certainly built *from the Declaration* but encodes something other than English plaintext (or no plaintext at all).

## 4. Interpretation

1. **Cipher 2 is a real book cipher** keyed by the Declaration of Independence (confirmed in Phase 1; here scored at z = +12.5 bigram).
2. **Cipher 1 is NOT a plain book cipher in English** against any of the seven canonical candidates. Combined with Gillogly's alphabet anomaly (p < 0.001), cipher 1 is most consistent with one of:
   - **Hoax:** Beale (or Ward) used the Declaration's word list to generate plausible-looking numbers without encoding meaningful plaintext. The "DEFGHIIJKLMMNO" run looks like the hoaxer cycled through alphabetic positions.
   - **Composite cipher:** plain book substitution + a second transformation (Caesar shift, Vigenère, transposition). This would have to be tested in Phase 4.
   - **Different key:** a text not yet tested. Plausibility shrinks with each well-known candidate ruled out.
3. **Cipher 3** shows no signal anywhere yet. Less diagnostic than cipher 1 (lacks the Gillogly anomaly), but equally fails the English-plaintext test against all candidates.

## 5. Bayesian-ish reading

Treating the hoax hypothesis as a prior of ~40% (literature consensus), this evidence raises it:

- Cipher 2 ✓ being a real cipher: 0 update (the hoax hypothesis only ever claimed 1 & 3 are fake, with 2 used as decoy).
- Cipher 1 failing 7 strong candidate keys: ~2× likelihood ratio against any-book-cipher (-2x update).
- Cipher 1 showing the alphabet run: ~10–100× likelihood ratio for hoax over real-cipher.
- Cipher 3 failing all 7 candidates: ~2× LR against any-book-cipher (smaller update — no alphabet anomaly).

Combined: posterior on hoax for cipher 1 ≈ **85–95%**. For cipher 3, ≈ **65–80%** (still consistent with a yet-untested key or a composite scheme).

## 6. Next steps

- **Phase 4 priorities:**
  1. Composite cipher 1: try Caesar shifts (0–25) over book-decoded cipher 1 against each key; same for Vigenère with short keywords. Score with same harness.
  2. Cipher 3-specific: try local Virginia texts (Bedford Co. records, Lynchburg newspapers of 1820s) — domain-specific, weak prior.
  3. Pseudo-random-key test: simulate hoax — generate fake "ciphers" by sampling word indices from a Declaration-like text in patterned ways (alphabet walk, etc.) and confirm Gillogly anomaly arises naturally.
- **Phase 5:** spin up the four-agent collaboration (Text Hunter, Cipher Tester, Statistical Auditor, Skeptic) once Phase 4 surfaces hypotheses worth adversarial review.
