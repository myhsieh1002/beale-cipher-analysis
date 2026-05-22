---
title: "A Reproducible Re-examination of Beale Ciphers B1 and B3: Systematically Closing the Composite-Cipher Hypotheses, with Methodological Cautions"
author:
  - name: "Ming-Yu Hsieh"
    affiliation: "Center for Evidence-Based Medicine, Chung Shan Medical University Hospital; and School of Medicine, Chung Shan Medical University, Taichung, Taiwan"
    email: "cshy1392@csh.org.tw"
    orcid: "0000-0002-5797-3474"
keywords: "Beale ciphers; book cipher; historical cryptanalysis; hoax detection; reproducibility; index of coincidence"
date: "2026"
---

**Ming-Yu Hsieh**
Director, Center for Evidence-Based Medicine, Chung Shan Medical University Hospital, Taichung, Taiwan; and
Vice Director, School of Medicine, Chung Shan Medical University, Taichung, Taiwan
Correspondence: cshy1392@csh.org.tw · ORCID: 0000-0002-5797-3474

# Abstract

The three Beale ciphers (published by J. B. Ward in 1885) remain a touchstone problem in historical cryptanalysis: cipher B2 decrypts against the United States Declaration of Independence to a coherent description of a buried treasure, while B1 and B3 have resisted 140 years of attack. Building on Gillogly's 1980 observation that B1 decoded against the Declaration produces an anomalous alphabetic run, we report a fully reproducible, open-source re-examination that (i) re-establishes the B2 positive control under a single explicit scoring framework, (ii) systematically forecloses the principal *composite-cipher* hypotheses for B1 and B3 — Caesar, short- and long-keyword Vigenère, autokey, Beaufort, columnar transposition over all periods to 25, and the complete enumeration of all 157,248 invertible Hill 2×2 matrices — none of which yields English plaintext, and (iii) quantifies the Gillogly anomaly with a generative "alphabet-walking" construction model that yields a likelihood ratio of at least 100:1 in favour of deliberate construction over encryption. We additionally document two methodological pitfalls that recur in book-cipher analysis: the index-of-coincidence baseline inflation produced by a skewed key's first-letter distribution, and the dependence of significance on null-distribution construction. Our conclusions agree with the prevailing hoax verdict for B1 and B3; the contribution is the rigour, completeness, and reproducibility of the negative result, together with a calibrated statement of residual uncertainty. All code, data, and a continuous-integration test suite are publicly archived.

**Keywords:** Beale ciphers; book cipher; historical cryptanalysis; hoax detection; index of coincidence; reproducibility

---

# 1. Introduction

In the spring of 1885, a twenty-one-page pamphlet entitled *The Beale Papers* was printed in Lynchburg, Virginia, by the Virginian Book and Job Print and offered for sale by James B. Ward [@ward1885]. It told of one Thomas J. Beale, who in 1820–1822 supposedly buried gold, silver, and jewels in Bedford County, Virginia, and left three numeric ciphertexts: B1 encoding the burial location, B2 the contents of the deposit, and B3 the names of next of kin. The pamphlet disclosed that B2 had been solved using the Declaration of Independence as a running key — each cipher number indexing a word, decrypted to that word's initial letter — yielding the famous opening "I have deposited in the county of Bedford…". B1 and B3 were said to remain unsolved.

The Beale ciphers have since attracted both treasure-hunters and cryptographers. Within the scholarly literature the central question has been not "what is the plaintext of B1/B3?" but "do B1 and B3 encode any plaintext at all?" — that is, are they genuine ciphers or a hoax? Gillogly [-@gillogly1980] gave the most influential single piece of evidence for the hoax position: decoding B1 against the Declaration produces, at one location, a near-perfect alphabetical run of letters, which is extraordinarily improbable for a meaningful message but natural if the numbers were *constructed* from the Declaration rather than *encrypted* into it. Hammer [-@hammer1979], Kruh [-@kruh1982; -@kruh1988], and more recently Campanelli [-@campanelli2021; -@campanelli2023] and Wassmer [-@wassmer2024] have added statistical and structural arguments largely supporting the hoax verdict, while Pelling [-@pelling2018] has maintained a dissenting position arguing that the Gillogly anomaly could be the signature of a hidden second cipher layer.

This paper does not claim a novel conclusion. We agree with the hoax verdict for B1 and B3. Our contribution is methodological and evidential:

1. **A single, explicit scoring framework** anchored on the B2 positive control, applied uniformly to every hypothesis we test, with a stated decision rule that requires both an absolute English-likeness threshold and a null-relative significance threshold.
2. **Systematic closure of the composite-cipher hypothesis class** for B1 and B3 — the family of "book substitution followed by a simple classical transform" — including the exhaustive enumeration of all invertible Hill 2×2 keys, which to our knowledge has not previously been reported for these ciphers.
3. **A generative quantification of the Gillogly anomaly** that produces a likelihood ratio rather than a bare p-value, and an explicit combinatorial account of why the anomaly's number sequence looks random while its letter sequence is ordered.
4. **Two reusable methodological cautions** for book-cipher analysis, and a fully reproducible open-source pipeline with a continuous-integration regression suite.

We are explicit throughout about what the statistics can and cannot establish: they characterise the mathematical provenance of the three numeric arrays, not the historical question of Ward's motives or whether a physical treasure ever existed.

# 2. Related work

The primary source is Ward's 1885 pamphlet [@ward1885], which contains the three ciphers and the narrative framing. The Declaration-of-Independence key for B2 and the ~5 % residual letter errors in the published B2 decode are discussed by Hammer [-@hammer1979], who analysed the encoding habits of the B2 author.

Gillogly [-@gillogly1980] reported that B1 decoded against the Declaration yields the letter string beginning `ABFDEFGHIIJKLMMNOHPP` in the published transcription — containing a long monotonic alphabetic run — and argued this is incompatible with genuine plaintext and indicative of construction. Kruh [-@kruh1982; -@kruh1988] surveyed the hoax case ("a bamboozlement") on linguistic and historical grounds. Campanelli applied Benford’s-law analysis [-@campanelli2021] and a broader statistical cryptanalysis [-@campanelli2023], both consistent with the hoax verdict. Wassmer [-@wassmer2024] argued via a key-search argument that no key reduces B1/B3 to sentences, although under the assumption of single-layer book substitution. Pelling [-@pelling2018] is the most articulate dissenter, proposing that the Gillogly run might be an artefact of a hidden double encipherment — a hypothesis that, importantly, predicts that single-layer tests will fail even for a genuine cipher, and therefore must be addressed on its own terms rather than by accumulating single-layer negatives.

Our work differs from these in scope and reproducibility rather than in conclusion. Where prior treatments establish the hoax verdict through one or a few decisive arguments, we attempt to *close the hypothesis space* of simple and composite book ciphers exhaustively and to publish the apparatus so the negative result can be audited and extended.

# 3. Data and methods

## 3.1 Cipher arrays and key corpus

The three cipher arrays were transcribed from the standard published source and cross-checked against the Wikisource transcription of the 1885 pamphlet. Their descriptive statistics are given in Table 1.

**Table 1.** Descriptive statistics of the three Beale cipher arrays.

| cipher | count | max value | unique values | duplicate ratio |
|---|---:|---:|---:|---:|
| B1 | 520 | 2906 | 298 | 0.43 |
| B2 | 761 | 1005 | 183 | 0.76 |
| B3 | 618 | 975 | 263 | 0.57 |

The single most consequential descriptive fact is that `max(B1) = 2906` exceeds the Declaration's word count (1322–1325 depending on tokenization), so the Declaration cannot be B1's running key under straightforward word indexing — yet B1 decoded against the Declaration's first ~1325 words still exhibits the Gillogly anomaly (§4.3).

We assembled a corpus of ten candidate key texts spanning the canonical and the Beale-locale plausible: the Declaration of Independence, the U.S. Constitution, the Articles of Confederation, Paine's *Common Sense*, the *Federalist Papers*, the King James Bible, the complete works of Shakespeare, Watts's *Hymns and Spiritual Songs*, Wirt's 1817 *Sketches of the Life and Character of Patrick Henry*, and the narrative text of Ward's pamphlet itself. Two additional early-nineteenth-century American texts (Irving's *Sketch-Book*; Cooper's *The Pioneers*) were used only to build alternative scoring models (§3.5).

## 3.2 Decoding scheme

Following Ward's stated method for B2, each cipher number *n* is mapped to the initial letter of the *n*-th word of the key text. Tokenization splits on whitespace **and** hyphens; this hyphen-splitting is essential — without it the B2 positive control drops from an 85 % to a 59 % character match against the canonical plaintext, because the Beale enumeration counts hyphenated compounds as separate words. Out-of-range numbers (those exceeding the key's word count) are recorded as gaps and excluded from scoring.

## 3.3 English-likeness scoring

Decoded letter strings are scored by their mean per-character bigram log-probability under a model trained on the King James Bible body (3.2 million letters, Laplace-smoothed). For reference, this model assigns real English text a mean bigram log-probability of approximately −2.6; random English-frequency letters, −3.48; uniformly random letters, −5.13. We supplement the bigram score with a common-word substring rate and a single-letter χ² statistic, but the bigram score is the primary discriminator.

## 3.4 Null distributions and decision rule

For each (cipher × key × scheme) we construct a null distribution by drawing 200 random integer sequences of the same length and value range, indexing each into the *same* key under the *same* scheme, and scoring identically. The reported z-score is (observed − null mean)/null standard deviation.

Our decision rule requires **both**:

> bigram log-probability ≥ −3.0 (absolute English-likeness) **and** z ≥ +5 (null-relative significance).

The conjunction is necessary. A high z alone is misleading: when a key's first-letter distribution is strongly skewed (e.g. the King James Bible, dominated by initial "T"), the null is itself far from English, so a decode that is merely slightly less skewed than the null can attain a high z while remaining nowhere near English. We encountered exactly this false positive (§4.4) and the absolute threshold rejects it.

## 3.5 Generative hoax model

To quantify the Gillogly anomaly we use an "alphabet-walking" construction model with a single parameter *p*. At each step, with probability *p* the model advances to the next letter of the alphabet; otherwise it (usually) jumps to a random letter. For the chosen letter it emits the index of a uniformly random Declaration word beginning with that letter. This model encodes the hypothesis "a constructor decided on a roughly alphabetical letter sequence and then chose convenient Declaration words to realise it." We compare the longest monotonic alphabet run it produces against B1's observed value.

## 3.6 Reproducibility

All analyses are implemented in MATLAB (R2025b) with an independent Python re-implementation of the load-bearing tests used for continuous integration. Code, data, the key corpus, the figure-generating scripts, and a unit-test suite are archived in a public repository (§Data availability). The figures in this paper are regenerated from raw data by a single script.

# 4. Results

## 4.1 Positive control (B2)

Decoding B2 against the Declaration with hyphen-split tokenization reproduces the canonical plaintext at 96 of the first 113 characters (85 %), the residual being the well-documented Beale-Papers encoding errors. Its bigram score is −2.82 with z = +12.5 — the unique English-quality result in the entire study, and the anchor against which all other candidates are judged.

## 4.2 Single-key scan

Figure 1 plots the bigram score of every (cipher × key) decode. Only the B2 × Declaration point (starred) crosses the English threshold. Every B1 and B3 decode against every key lies below the random-English-frequency reference line; the best B1 result (Articles of Confederation, −3.66) and best B3 result (Wirt, −3.67) are statistically indistinguishable from chance.

![Figure 1](figures/fig1_bigram_landscape.png)

*Figure 1. Decoded-text English-likeness (mean bigram log-probability) for all (cipher × key) pairs. The B2 × Declaration positive control (green star) is the only decode that reaches English-quality scores; all B1 and B3 decodes fall at or below the random-English-frequency baseline.*

## 4.3 The Gillogly anomaly, quantified

Decoding B1 against the Declaration (the 510 in-range letters) produces, at one position, the fourteen-letter monotonic run `DEFGHIIJKLMMNO`. This run occurs exactly once in B1 and not at all in B2 or B3. Under a random-English-frequency null its probability is below 5 × 10⁻⁵ (no run ≥ 14 in 20,000 trials); under a null of random integers indexed into the Declaration, likewise below 5 × 10⁻⁵. A third, more demanding null addresses a natural skeptical objection — could B1's own serial number structure manufacture the run without any deliberate alphabetic targeting? B1's cipher numbers carry a modest positive lag-1 autocorrelation (+0.25), so we generated surrogates by first-difference resampling (randomly permuting B1's consecutive increments and re-accumulating), which preserves that autocorrelation while destroying any alphabetic ordering. Across 20,000 such surrogates decoded against the Declaration the longest run never reached 14 (mean 3.6, maximum ever observed 9), giving P(max-run ≥ 14) < 5 × 10⁻⁵. The anomaly is therefore not an artefact of B1's number-level autocorrelation.

Figure 2 contrasts the English-frequency null with the alphabet-walking construction model at *p* = 0.20. The observed value of 14 is unreachable for the English null but lies comfortably within the construction model's distribution (≈ 9 % of trials reach ≥ 14, rising to ≈ 24 % at *p* = 0.30). The likelihood ratio of construction over English plaintext for the observed run is therefore at least 100:1.

![Figure 2](figures/fig2_hoax_walker_maxrun.png)

*Figure 2. Distribution of the longest monotonic alphabet run in a 510-letter decode under (grey) a random-English-frequency null and (red) the alphabet-walking construction model at p = 0.20. B1's observed run of 14 (dashed line) is impossible under the former and commonplace in the tail of the latter.*

The combinatorial reason the construction model fits so easily — and the reason B1's anomaly is so telling — is the *many-to-one* mapping from numbers to letters. The Declaration contains 37 words beginning with D, 36 with E, 63 with F, and so on (the run's fourteen letters draw on buckets of sizes 37, 36, 63, 19, 80, 68, 68, 10, 4, 34, 29, 29, 19, 147). The number of *distinct* cipher-number tuples that decode to the identical string `DEFGHIIJKLMMNO` is the product of these bucket sizes, ≈ 1.88 × 10²¹. A genuine encryptor has no such freedom — the numbers are fixed by the message, and the decoded letters would not happen to form a ladder. A constructor fixes the target letters first and then selects any convenient word for each, with ~10²¹ choices; this is precisely why B1's actual numbers (`320, 37, 122, 113, 6, 140, 8, 120, 305, 42, 58, 461, 44, 106` for the run) look non-arithmetic and random while the letters they produce are ordered. The apparent randomness of the numbers is camouflage; the structure resides in the letter layer.

## 4.4 Composite ciphers I: Caesar, Vigenère, autokey, Beaufort

We applied to B1 and B3, across all ten keys, the following post-substitution transforms: Caesar shifts 0–25; Vigenère with twenty short keywords and a set of long Beale-thematic phrase keys; autokey with three primers; and Beaufort with eight long keys. Table 2 summarises the best result of each family. No combination clears the decision rule. The single highest z (B1 × KJV × Caesar-1, z = +6.6 under the uniform-integer null) is a null-construction artefact: under an empirical-resample null drawn from B1's own number histogram it collapses to z = −0.03, while its absolute bigram of −4.04 was never near English. This is the false positive that motivates the absolute threshold in our decision rule.

**Table 2.** Best result of each composite-cipher family for B1 and B3 (none reaches the bigram ≥ −3.0, z ≥ +5 threshold).

| scheme | cipher | best key / parameter | bigram | z |
|---|---|---|---:|---:|
| Caesar (0–25) | B1 | KJV, shift 1 | −4.04 | +6.6* |
| Caesar (0–25) | B3 | KJV, shift 1 | −3.57 | +9.4* |
| Vigenère (long) | B3 | Articles × WHENINTHE… | −4.67 | +2.4 |
| Autokey | B3 | KJV, primer BEALE | −4.92 | +1.6 |
| Beaufort | B3 | Constitution × IHAVE… | −4.88 | +1.6 |

\*z inflated by uniform-integer null; collapses under empirical resampling (see text).

## 4.5 Composite ciphers II: the Vigenère-period test

Pelling's double-encipherment hypothesis specifically predicts a hidden polyalphabetic layer. We tested for one directly. B1's 510-letter Declaration decode has a full-string index of coincidence (IoC) of 0.0865 — *higher* than English (0.067), because the decode inherits the Declaration's heavily "T"-skewed first-letter distribution. A naïve Friedman/Kasiski reading would misinterpret this elevated IoC as a strong polyalphabetic signal; in fact it indicates the opposite. The correct null is a random permutation of the same letters, preserving the unigram. Figure 3 shows the column IoC for candidate keyword lengths 1–25 against that shuffle null: the observed values track the null mean at every length, with no length exceeding a z of +3. The Kasiski trigram gap GCD is 1 and the Friedman keyword-length estimate is 0.56 (< 1, indicating sub-English IoC inflation rather than polyalphabetic structure). The strict-Vigenère form of the double-encipherment hypothesis is thereby falsified.

![Figure 3](figures/fig3_ioc_by_period.png)

*Figure 3. Mean column index of coincidence for B1's Declaration decode at candidate Vigenère keyword lengths L = 1–25 (red), against a unigram-preserving shuffle null (grey band, 1st–99th percentile). The observed IoC tracks the null at every L; the elevated baseline (≈ 0.087) reflects the key's skewed first-letter distribution, not a polyalphabetic period.*

## 4.6 Composite ciphers III: transposition and Hill 2×2

Columnar transposition was swept for periods 2–25 in identity column order and for periods 2–6 over all column permutations, against B1 × Declaration and against B3 × its five best keys. The best result (B3 × Declaration, period 9) reached bigram −3.46, z +1.49 — not a hit.

We then enumerated the *entire* group of invertible 2×2 matrices modulo 26 — all 157,248 of them — as candidate Hill decryption matrices, applied to B1 × Declaration and to B3 × its five best keys, with a best-of-brute-force null from random letter shuffles. For every cipher–key pair the observed best-matrix bigram was no better than, and frequently worse than, the shuffle-null best-of-brute; the "winning" matrices were invariably trivial (pair-swap, identity, or single-column shift). No Hill 2×2 key recovers English for either cipher under any tested book key. (Hill's cipher postdates the Beale era by a century, so this hypothesis is anachronistic for an 1820s author, though not for an 1885 transcriber; it is negative regardless.)

## 4.7 Robustness

Retraining the bigram model on two alternative corpora — an early-nineteenth-century American corpus (Irving + Cooper) and a Federalist + *Common Sense* corpus — leaves the conclusions unchanged: the B2 positive control fires at z ≈ +12 in all three models, and no B1 or B3 decode reaches z ≥ +2 in any. The Gillogly anomaly's significance is likewise stable across both the English-frequency and Declaration-matched nulls.

# 5. Discussion

## 5.1 A calibrated verdict

Table 3 states our posterior assessment. We distinguish, following the structure of the evidence, between the *conditional* claim (given that a cipher is a single-layer book cipher or a hoax) and the *unconditional* claim (allowing for untested exotic schemes). For B1 the composite-cipher closures of §4.4–4.6 and the Gillogly quantification of §4.3 jointly support a hoax posterior of approximately 99 %. For B3, which exhibits *no* analogous construction signature (its decodes are structurally unremarkable under every key), the case rests on the absence of any decrypting key rather than on positive evidence of construction; we therefore assign a more conservative ~88–92 %, with the residual concentrated in untested key texts — chiefly Beale-locale primary sources such as the 1820s Lynchburg newspapers (the *Lynchburg Press*, 1820–1822, and *The Virginian*, 1822 onward). OCR full text of these titles is in fact available through the Library of Congress *Chronicling America* collection and the Library of Virginia's *Virginia Chronicle*; systematically testing each issue as a candidate running key is therefore a tractable, if laborious, future undertaking rather than an inaccessible one, and was beyond the present scope.

**Table 3.** Posterior assessment.

| claim | posterior |
|---|---:|
| B2 is a genuine Declaration-keyed book cipher | > 99.9 % |
| B1 is a hoax (constructed, encodes no message) | ≈ 99 % |
| B1 conceals a Vigenère/transposition/Hill second layer | < 0.5 % each (falsified) |
| B3 is a hoax | ≈ 88–92 % |
| B3 is genuine under an untested key | ≈ 6–10 % |

## 5.2 On the dissenting hypothesis

Pelling's double-encipherment proposal deserves direct engagement because it is the only hypothesis that can reconcile a genuine B1 with the Gillogly anomaly. Our §4.5 falsifies its most natural (polyalphabetic) form, and §4.6 closes the transposition and Hill 2×2 forms. What remains unfalsified is the broad class of *exotic* composites — Hill 3×3, multi-stage chains, key-derived irregular transpositions — for which no period-correct construction has been proposed and whose prior is further depressed by the very specificity of the Gillogly anomaly: B1 looks constructed *only* against the Declaration, exactly the signature expected of an author who had that document in front of him.

## 5.3 Methodological cautions

Two cautions generalise beyond the Beale ciphers. First, **the IoC baseline for a book-substitution decode is set by the key's first-letter distribution, not by the language**, and for a skewed key it sits well above the English value; Friedman/Kasiski analysis on such decodes must use a unigram-preserving shuffle null, not the textbook English IoC, or it will manufacture spurious polyalphabetic "signals." Second, **null-distribution choice can move a z-score by several standard deviations** (§4.4); significance claims on book ciphers should report the absolute language-model score alongside any z, and should prefer empirical-resample nulls that match the cipher's own value distribution.

## 5.4 Limitations

Our key corpus, though broad, is not exhaustive; a genuine B3 under an untested period-correct key remains possible at the ~6–10 % level. Our composite-cipher closure covers the simple and two-stage classical schemes but not arbitrary multi-stage or matrix schemes of order > 2. The bigram language model, while robust across three training corpora, is a coarse English-likeness proxy; a decode that is English only in a short subsection would be missed, although no such subsection-level signal appeared in any test.

# 6. Conclusion

A reproducible, exhaustive re-examination confirms the prevailing verdict: Beale cipher B2 is a genuine book cipher keyed by the Declaration of Independence, while B1 and B3 show every sign of being constructed artefacts that encode no message. For B1 the evidence is decisive — no simple or two-stage composite cipher over ten candidate keys yields English, and the Gillogly alphabetic run is at least 100 times more likely under deliberate construction than under genuine encryption. For B3 the evidence is strong but not decisive, the residual uncertainty lying in untested Beale-locale key texts. The value of the present work is less in the conclusion than in the closing of the hypothesis space, the calibrated statement of what remains open, and the public, auditable apparatus that makes both extensible.

# Disclosure of AI assistance

The analysis pipeline, statistical computations, figure generation, and a draft of this manuscript were produced with the assistance of an AI coding agent operating under the direction of the human author, using MATLAB and Python tooling. All methods are fully specified and reproducible from the archived code; no result in this paper depends on an unverifiable AI judgement. The AI system is a tool and is not an author.

# Data availability

All code, cipher data, the key-text corpus, figure-generating scripts, phase-by-phase analysis reports, and a continuous-integration test suite are archived at the project repository <https://github.com/myhsieh1002/beale-cipher-analysis> (currently private; access available to the editors and reviewers on request, and to be made public on acceptance).

# Acknowledgements

[To be completed.] The author thanks the maintainers of Project Gutenberg, Wikisource, and Documenting the American South for the public-domain key texts, and the cryptologic-history community — in particular the published work of J. Gillogly, L. Kruh, C. Hammer, L. Campanelli, R. Wassmer, and the analyses of N. Pelling — without which this re-examination would have no foundation.

# References

::: {#refs}
:::
