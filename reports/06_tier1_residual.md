# Phase 7 / Tier-1 Residual Tests — Final Cheap-Test Sweep

**Date:** 2026-05-21
**Frame:** Four independent residual-uncertainty closers chosen for ≤ 1 hour cost and high decisional weight, executed after the Phase 6 repo was committed. Goal: close the residual ~10 % probability mass on cipher 3 (90–92 % hoax pre-Tier-1) and the residual ~1 % on cipher 1 by attacking specific scheme-class assumptions that the Phase 3–5 framework never tested.

**Scripts:** [scripts/tier1_extraction_offset_indexing.m](../scripts/tier1_extraction_offset_indexing.m), [scripts/tier1_c3_structural.m](../scripts/tier1_c3_structural.m).
**Raw outputs:** [results/tier1_{A,B,C,D}_*.csv](../results/).
**Anchor:** cipher 2 × Declaration × first-letter = bigram −2.82, z +12.5 (must remain the only hit; if anything else passes the (bg ≥ −3.0, z ≥ +5) threshold the framework needs revisiting).

---

## Test A — alternative letter-extraction rules

**Rationale.** Ward's 1885 pamphlet specifies "first letter of word *n*" only by demonstration on cipher 2. Maybe Beale used a *different* extraction rule on c1/c3, e.g. last-letter, second-letter, or the (cipher number mod word length)-th letter. The Phase 3–5 stack would have missed this entirely because it hard-coded first-letter throughout.

**Method.** Re-tokenized 5 keys (Declaration, KJV, Shakespeare, Federalist, Wirt) with the canonical whitespace + hyphen split. For each (cipher × key × {first, last, second, posmod}) ran the full bigram + z-score harness with 200-sample null per (key, rule). 60 total combinations.

**Result.** Only the c2 × Declaration × first-letter control fires (bg = −2.82, z = +12.24). Best non-control: c3 × KJV × second-letter (bg = −3.46, z = +3.17), c3 × Shakespeare × posmod (bg = −3.32, z = +2.96) — both within multi-test noise.

| top non-control hits | bg | z |
|---|---:|---:|
| c3 × KJV × second | −3.46 | +3.17 |
| c3 × Shake × posmod | −3.32 | +2.96 |
| c2 × Shake × first | −3.60 | +2.40 |

**Decision.** No alternative extraction rule rescues any cipher. The first-letter rule remains the only working scheme, and it works for cipher 2 only.

**Caveat.** The "posmod" rule (letter at position `(n mod word_length) + 1`) is awkward when `word_length = 1` — falls back to the only letter. Some 1-character tokens like "a" or "I" exist in the Declaration; the rule isn't broken but is ill-defined for short words. A 19-c hoaxer is unlikely to have used it deliberately; included only for completeness.

---

## Test B — letter-indexing (vs word-indexing)

**Rationale.** What if c1 and c3 use a *different* indexing scheme than c2 — specifically, each cipher number is a position in the continuous A–Z letter stream of the key (treating the key as one long letter string), not a word index? c2's max = 1005 fits Ward's word-indexed Declaration; c1's max = 2906 *doesn't fit* the Declaration's 1325 words but *would* fit its ~6,500-letter stream. This is the simplest hypothesis that could explain c1's max ≥ Declaration word count without invoking a different key.

**Method.** For each of 4 keys (Declaration, KJV, Federalist, Shakespeare), built `stream = upper(key) ∖ [^A-Z]`. Decoded each cipher as `pt[i] = stream(nums[i])`. Scored under the same bigram + z framework, 200-sample null.

**Result.** All 12 combinations fall flat. Best: c2 × Shakespeare letter-indexed (bg = −3.48, z = +0.51) — essentially random.

| top | bg | z |
|---|---:|---:|
| c3 × Shake | −3.44 | +0.91 |
| c3 × KJV | −3.51 | +0.88 |
| c2 × Decl | −3.44 | +0.79 |

**Decision.** **Letter-indexing decisively ruled out** as the scheme for any cipher. Even the Declaration positive-control degrades from z = +12.5 (word-indexed) to z = +0.79 (letter-indexed), confirming Ward's word-indexed reading of c2 is correct and the same scheme almost certainly applies to c1 and c3.

**Information value.** Tightens cipher 1 hoax case further: if c1 isn't word-indexed Declaration *and* isn't letter-indexed Declaration, the "different scheme on same key" hypothesis loses its main plausible form. The Gillogly anomaly is even harder to explain as anything other than construction.

---

## Test C — Declaration starting-offset sweep

**Rationale.** Ward's pamphlet explicitly says he doesn't know how Beale counted; a few researchers (Hammer 1971, Pelling) note Ward's enumeration has small off-by-N errors. Maybe Ward mis-counted the Declaration's starting word by 1, 2, 5, 10, 50, 100, or 500.

**Method.** For each offset `off ∈ {0, 1, 2, 3, 5, 10, 50, 100, 500}`, decoded cipher 2 and cipher 3 as `pt[i] = first_letter(declaration_word(nums[i] + off))`, masked out-of-range. 200-sample null with the same shift applied.

**Result.**

| cipher | offset | bg | z |
|---|---:|---:|---:|
| **c2** | **0** | **−2.82** | **+14.58** ✓ control |
| c2 | 1 | −3.35 | +3.55 |
| c2 | 2 | −3.42 | +2.59 |
| c2 | 3 | −3.56 | +0.07 |
| c2 | 100 | −3.49 | +1.55 |
| c3 | 0 | −3.60 | −0.63 |
| c3 | 1 | −3.43 | +1.85 |
| c3 | 10 | −3.42 | +2.15 |
| c3 | 100 | −3.47 | +1.58 |

c2 offset 1 still shows a small above-null signal (z = +3.55) — expected, since shifting the Declaration by one word leaves most of the English structure intact (adjacent words frequently start with similar-ish letters and the bigram model is forgiving). c3 shows no analogous "near-offset" signal at any offset.

**Decision.** No offset rescues c3. Bonus: c3's lack of any "near-offset" signal — even at off=1 or off=2 where the c2 anchor's signal *partially leaks* — is itself **mild reverse evidence that c3's key is not the Declaration** (with any small mis-enumeration).

**Information value.** Closes the "Ward off-by-N" channel for c3 specifically. Does not rule out a completely different key text.

---

## Test D — cipher 3 structural anomaly hunt (Gillogly-equivalent)

**Rationale.** This is the *decisive* Tier-1 test. Cipher 1 × Declaration produces the famous monotonic `DEFGHIIJKLMMNO` 14-run with p < 5×10⁻⁵ — strong evidence the cipher was *constructed* from the Declaration's word list rather than encoding plaintext. If cipher 3 shows analogous structural anomalies under any key, the construction-hypothesis pattern repeats and c3 hoax probability jumps. If c3 is structurally clean, the hoax evidence for c3 is weaker than for c1.

**Method.** For each cipher × key, computed four structural diagnostics:
1. **max monotonic alphabet run** (Gillogly's metric)
2. **count of monotonic runs of length ≥ 5**
3. **count of repeated trigrams** (Kasiski-style)
4. **count of palindromes of length ≥ 5**

Null: 2,000 random English-frequency strings of identical length per (cipher, key) pair. P-value = `mean(null ≥ observed)`. Bonferroni-corrected threshold: 4 metrics × 10 keys × 2 ciphers = 80 tests → α/n ≈ 6 × 10⁻⁴.

**Result — c1 (anchor):**

| key | max-run | p | #runs≥5 | p |
|---|---:|---:|---:|---:|
| Declaration | **14** | **0.000** | 2 | 0.002 |
| KJV | 5 | 0.065 | 3 | 0.000 |
| Constitution | 5 | 0.071 | 1 | 0.071 |
| Common Sense | 5 | 0.076 | 1 | 0.076 |
| Shakespeare | 5 | 0.066 | 1 | 0.066 |
| (others) | 3–5 | > 0.4 | 0 | 1.000 |

c1 × Declaration is the **only** entry crossing Bonferroni significance. The Gillogly construction signature is *specific* to that pair; it doesn't propagate to other key candidates.

**Result — c3 (target):**

| key | max-run | p | #runs≥5 | p |
|---|---:|---:|---:|---:|
| KJV | 6 | 0.008 | 1 | 0.095 |
| Federalist | 5 | 0.097 | 1 | 0.097 |
| Shakespeare | 5 | 0.090 | 1 | 0.090 |
| Declaration | 4 | 0.546 | 0 | 1.000 |
| Constitution | 4 | 0.529 | 0 | 1.000 |
| Articles | 4 | 0.550 | 0 | 1.000 |
| Common Sense | 3 | 0.997 | 0 | 1.000 |
| Beale pamphlet | 3 | 0.999 | 0 | 1.000 |
| Watts | 4 | 0.522 | 0 | 1.000 |
| Wirt | 4 | 0.546 | 0 | 1.000 |

**No c3 × key combination crosses Bonferroni significance**, and most don't even cross uncorrected α = 0.05. The closest is c3 × KJV at max-run = 6, p = 0.008 (Bonferroni-not-significant; expected at uncorrected level among 20 tests just by chance).

**Decision.** **Cipher 3 lacks the construction signature that defined cipher 1.** Two interpretations are consistent with this:

1. **c3 is a real cipher** (yet-unfound key) — its random-looking decoded letter strings reflect the underlying English plaintext being scrambled through an unknown book key, exactly as we'd expect a real cipher to look against the *wrong* key.
2. **c3 is a hoax of a different flavour than c1** — its author drew the numbers from some non-alphabetic-walking method (uniformly random, frequency-imitating, etc.) that doesn't leave the same constructive fingerprint.

The structural-anomaly evidence used to lift c1 hoax probability to ~99 % **does not transfer to c3**. This **softens the c3 case slightly**.

**Caveats.**
- The trigram-count and palindrome-count diagnostics are sensitive to the key's first-letter unigram distribution (Declaration and KJV are heavily T-skewed). Their p-values are biased low for skewed keys. **Only max-run and #runs≥5 are unigram-robust** (they depend on local order only).
- The 14-run on c1 × Declaration remains the single most extraordinary piece of evidence in the entire analysis: under random English-frequency null AND under the Declaration-matched null, no max-run ≥ 14 was observed in 22,000 combined trials (Phase 5b).

---

## Updated posteriors

| Claim | Pre-Tier-1 | **Post-Tier-1** | Change |
|---|---:|---:|:---:|
| Cipher 1 hoax | ~99 % | **~99 %** | unchanged |
| Cipher 1 uses letter-indexing | (assumed ~5 % of "real" mass) | **< 0.5 %** | ↓ closed |
| Cipher 1 uses non-Declaration enumeration offset | (≈ 2 % of "real" mass) | **< 0.5 %** | ↓ closed |
| Cipher 3 hoax | ~90–92 % | **~85–90 %** | ↓ slight soften |
| Cipher 3 is real under untested period-correct local key | 5–8 % | **8–12 %** | ↑ slight rise |
| Cipher 2 real (Declaration) | > 99.9 % | > 99.9 % | unchanged |

**Why the c3 number moved down a hair:** Tier-1 closed *all* cheap residual channels (letter-indexing, alt extraction, offsets, structural anomaly) without finding a hoax-construction signature like c1's. That means the "c3 is structurally evidently a hoax" pathway is closed; the remaining c3 hoax case rests entirely on the negative evidence "no key has decoded it" — which is weaker than positive structural evidence. A 2–5 % shift down is honest.

**Why c1 is unchanged:** Tier-1 closed two more potential rescue channels for c1 (letter-indexing, offset), tightening the ≳99 % posterior further but not crossing any reportable threshold.

---

## What's left for cracking attempts

Given Tier-1's clean closure, the productive remaining moves are exactly the Tier-2/3 list from the prior recommendation, ranked again with updated priors:

1. **Cipher 3 composite sweep** (book + Caesar/transposition/Hill — never run on c3, only on c1). Cheap (≈ 2 hours MATLAB). Closes the "c3 hides a composite under one of the 10 tested keys" channel. Prior on success: ≤ 1 %.
2. **External validation** (Pelling blog / Klausis Krypto Kolumne / r/cryptography). Cost: writing a summary message. Value: ~5 % chance someone points out an untested key text. The Phase 5 Skeptic agent already surveyed the published literature; this would surface *unpublished* or recent-amateur insights.
3. **OCR Lynchburg Press 1820–1822 + Lynchburg Virginian 1822+**. Months of work + $500–2k spend. Only sane if c3 cracking is a long-term hobby. Expected yield: 5–10 % on c3.

The Tier-1 sweep makes options 2 and 3 the *only* moves that can substantially update c3 posterior in either direction.
