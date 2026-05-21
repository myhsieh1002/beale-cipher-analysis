# Tier-2 Composite Cipher Sweep on Cipher 3

**Date:** 2026-05-21
**Goal:** Close the c3 "book + non-Vigenère composite" channel. Phase 4 covered c3 × {Caesar, short Vigenère}; Phase 5b covered c3 × {long Vigenère, Autokey, Beaufort}. Phase 5c sweept transposition and Hill 2×2 on **cipher 1** only. This Tier 2 extends the c1-only composite work to cipher 3, across its top-5 most-tested book keys.

**Scripts:** [scripts/tier2_c3_transposition.m](../scripts/tier2_c3_transposition.m), [scripts/tier2_c3_hill.m](../scripts/tier2_c3_hill.m).
**Raw outputs:** [results/tier2_c3_transposition.csv](../results/tier2_c3_transposition.csv), [results/tier2_c3_hill.csv](../results/tier2_c3_hill.csv).

## Keys tested

The five highest-bigram book candidates for cipher 3 from the Phase 3 / 5b scans, in descending order of *least bad* base bigram (none reach English):

| key | base c3 bigram | base z |
|---|---:|---:|
| Wirt's *Patrick Henry* | −3.67 | +2.06 |
| Declaration of Independence | −3.60 | −0.67 |
| Articles of Confederation | −3.70 | +0.17 |
| Shakespeare (complete) | −3.74 | +0.04 |
| KJV Bible | −4.00 | −4.69 |

For comparison: real English bigram ≈ −2.6; cipher 2 / Declaration positive control = −2.82.

## 1. Columnar transposition

Periods k = 2..20 in identity column order, plus all k! column permutations for k = 2..6 (up to 720 perms). Score: KJV bigram log-prob vs 1000-shuffle null (preserves unigram per key, k pair).

**Result.** Best across 125 (5 keys × 25 schemes) combinations:

| best by | key | scheme | bigram | z |
|---|---|---|---:|---:|
| any | Declaration | k=9 identity | **−3.46** | +1.49 |
| permutation-best | Declaration | k=2 perm [2 1] | −3.49 | +0.97 |

No combination clears the (bg ≥ −3.0 AND z ≥ +5) threshold by anything close to a margin. Even the best transposition only nudges the bigram from the c3 baseline (−3.60) to −3.46 — a degree of improvement consistent with cherry-picking the best of 125 noisy trials.

**Decision.** **c3 is not a book + columnar transposition cipher under any of the five tested keys.**

## 2. Hill 2×2 brute force

All 157,248 invertible 2×2 mod-26 matrices applied as decryption matrices to c3's pair-encoded letters under each of the 5 keys. Null per key: 10 random-shuffle trials, each subjected to the same 157k matrix sweep (best-of-brute null).

**Result.**

| key | n pairs | obs best bg | null mean | null max | z | best M |
|---|---:|---:|---:|---:|---:|---|
| Decl | 309 | −3.59 | −3.49 | −3.41 | **−2.90** | [0 1;1 0] |
| Wirt | 308 | −3.65 | −3.64 | −3.59 | −0.26 | [0 1;1 0] |
| Artic | 303 | −3.70 | −3.64 | −3.57 | −1.49 | [1 0;0 1] |
| KJV | 308 | −3.80 | −3.80 | −3.77 | −0.02 | [1 0;0 5] |
| Shake | 309 | −3.74 | −3.68 | −3.64 | −1.99 | [1 0;0 1] |

**Every key gives a negative z** — c3's observed best Hill matrix is *worse* than what the best-of-brute null produces from random shuffles. The "winning" matrices are all trivial: pair-swap [0 1;1 0], identity, or single-column shift — variants that barely transform the letter distribution.

**Decision.** **c3 is not a book + Hill 2×2 cipher under any of the five tested keys.** The pattern repeats Phase 5c's c1 finding: the cipher's letter distribution is sufficiently skewed by the book substitution stage that no Hill transformation rescues English readability.

**Side note.** Hill cipher wasn't invented until 1929 (Lester Hill), so this hypothesis was anachronistic for an 1820s Beale author but plausible for an 1885 Ward transcriber. Negative anyway.

## Updated posteriors

| Claim | Pre-Tier-2 | **Post-Tier-2** |
|---|---:|---:|
| Cipher 1 hoax | ~99 % | ~99 % (unchanged) |
| Cipher 3 hoax | ~85–90 % | **~88–92 %** |
| Cipher 3 real under book + transposition | (~1 % of "real" mass) | < 0.3 % |
| Cipher 3 real under book + Hill 2×2 | (~1 %) | < 0.3 % |
| Cipher 3 real under truly-untested key text | 6–10 % | 6–10 % (unchanged) |
| Cipher 2 real (Declaration) | > 99.9 % | > 99.9 % |

The c3 hoax probability nudges up modestly (~3 points) because two more "could it hide under a composite?" channels are now closed. The remaining ~6–10 % "c3 might be real" mass is entirely in **untested keys** (Beale-locale local sources, primarily 1820s Lynchburg newspapers).

## What's left to try for cracking

The Tier-2 sweep exhausts the cheap-test landscape:

| avenue | expected yield on c3 | cost |
|---|---:|---|
| Hill 3×3 on c3 × top keys | < 0.5 % | ~ 6 hr MATLAB (5 keys × 1.7×10⁸ matrices, with optimisation) |
| External validation (Pelling, Klausis blog, r/cryptography) | 5 % | few hours to write + wait |
| OCR Lynchburg 1820–22 newspapers | 6–10 % | 2–4 months, $500–2,000 |
| Multi-stage composite (book + transposition + Caesar) | < 0.5 % | ~ 4 hr MATLAB |
| Different word-extraction × different key | < 0.5 % | already partially done in Tier 1 |

**Only the OCR project meaningfully shifts the c3 posterior.** Everything else is closing increasingly low-probability channels in the residual ~10 %.

## Methodology notes for synthesis narrative

- **Negative-z pattern on Hill brute force is a signature.** When the observed best Hill bigram is *worse* than what a random shuffle of the same letters achieves under the same 157k brute, it means the cipher's letter distribution is *more skewed* than random — typically because the book substitution stage already produced a distribution dominated by 2–3 first letters (T, A, B-heavy from Declaration; T-heavy from KJV). The brute force can't recover meaningful structure from a degenerate input. We saw this for both c1 × Declaration and now c3 × {Decl, Wirt, Artic, KJV, Shake}.
- **Trivial-matrix dominance.** Every key's best Hill matrix was a near-trivial transformation (pair swap, identity, or single-column shift). A real Hill cipher would have a non-trivial winning matrix with detectable structure.
- **Five-key generalisation.** Phase 5c's single-key result (c1 × Declaration) could have been a Declaration-specific quirk. Replicating across five distinct keys shows the negative result is robust to key choice — strengthens the Phase 5c verdict retroactively.
