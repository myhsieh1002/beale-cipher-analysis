# Phase 5 audit — robustness of Phase 3/4 conclusions

**Driver:** `/tmp/beale_work/phase5_audit.m`  **Raw:** `phase5_audit_results.mat`

## Pre-flight correction
User-supplied **PG #2105** is *not* Cooper's *Pioneers* — it's Carlyle's
*Friedrich II of Prussia, Vol. 5* (1860s, British). Cooper's *Pioneers*
(1823) is **PG #2275**. Substituted PG #2275 for the early-19c-American
corpus.

## Audit C — reproducibility

Cipher 2 × Declaration end-to-end, first 120 chars:
```
IHAREDEPOSCTEDINTHECOPNTFOLBEDOORTABOUTFOURMILESFROMBULORDSI
NANEWCARATIONORRAULTSIWFESTBELOWTHESURLACSOFTHSGTOUNDTSFOTLO
```
Match vs canonical: **98/121 = 81.0 %**, consistent with Hammer/Gillogly
error accounting. **Reproduces cleanly.**

## Audit A — bigram-model dependence

Three models: **KJV** (3.23 M letters), **AM** = Irving+Cooper (1.34 M),
**FED** = Federalist+Common Sense (1.03 M). Uniform-int null, N=200.

| Case | KJV bg / z | AM bg / z | FED bg / z |
|---|---|---|---|
| **c2 × Declaration** | −2.82 / **+12.0** | −2.79 / **+12.5** | −2.83 / **+12.5** |
| c1 × KJV, Caesar 1 | −4.04 / +6.1 | −4.07 / +6.4 | −4.19 / +6.7 |
| c1 × Constitution | −3.70 / −0.5 | −3.62 / −0.3 | −3.76 / −0.7 |
| c1 × Articles | −3.66 / +1.1 | −3.62 / +1.3 | −3.78 / +1.3 |
| c1 × Common Sense | −3.71 / 0.0 | −3.67 / −0.3 | −3.86 / −0.8 |
| c1 × Federalist | −3.76 / −0.2 | −3.68 / +0.1 | −3.76 / +0.5 |
| c1 × KJV | −3.96 / −5.2 | −3.85 / −3.7 | −3.99 / −3.3 |
| c1 × Shakespeare | −3.67 / +1.1 | −3.61 / +1.2 | −3.82 / +0.6 |
| c3 × Declaration | −3.60 / −0.7 | −3.58 / −0.6 | −3.68 / −0.1 |
| c3 × Constitution | −3.80 / −1.8 | −3.70 / −1.7 | −3.86 / −2.4 |
| c3 × Articles | −3.70 / +0.3 | −3.64 / +0.6 | −3.80 / +0.6 |
| c3 × Common Sense | −3.73 / −0.7 | −3.66 / −0.3 | −3.82 / −0.6 |
| c3 × Federalist | −3.81 / −0.8 | −3.72 / −0.5 | −3.82 / −0.3 |
| c3 × KJV | −4.00 / −4.1 | −3.93 / −3.4 | −4.07 / −3.2 |
| c3 × Shakespeare | −3.74 / +0.2 | −3.67 / +0.4 | −3.84 / +0.3 |

**Verdict: conclusions hold.** Positive control fires at +12σ in all
three corpora (AM and FED are slightly stronger than KJV). No c1 / c3
key pairing hits z ≥ +2 anywhere. The Caesar-1/KJV bump persists at ≈+6σ
in every model but remains 1.2 bigram-units worse than real English.

## Audit B — null-distribution audit

### B1 — Empirical-resample null (N=500, KJV bigram)

| Test | Obs bg | Uniform-int z | Empirical-resample z |
|---|---|---|---|
| c2 × Declaration | −2.82 | **+12.10** | **+11.41** |
| c1 × KJV, Caesar 1 | −4.04 | +6.22 | **−0.03** |

**Real finding.** The +6σ "anomaly" for c1 × KJV × Caesar-1 *collapses to
z ≈ 0* under an empirical null. Mechanism: cipher-1 has a heavy small-N
tail (median 188, max 2906); resampling its histogram into KJV's
T-heavy first letters reproduces the apparent T-bias. The c2 positive
control loses only 0.7σ (12.1 → 11.4); still a > 10σ rejection.

### B2 — Alternative null for Gillogly max-run (N=20,000)

Observed in c1 × Declaration (510 in-range letters): **2 runs of len ≥ 5,
max-run = 14** ("DEFGHIIJKLMMNO").

| Null | mean max | 99 %-ile | max ever | p(maxlen ≥ 14) |
|---|---|---|---|---|
| A — English-frequency (KJV unigram) | 3.56 | 5 | 8 | < 5 × 10⁻⁵ |
| B — Random int → Declaration FL | 3.97 | 7 | 10 | < 5 × 10⁻⁵ |

**Verdict: conclusions hold.** Null B (the cipher-matched comparison) is
more demanding than A — its tail is 2 letters longer — but neither null
produced a max-run ≥ 14 in 20,000 trials. p-value bound essentially
unchanged: the 14-letter run remains a > 4σ-equivalent rejection.

## Combined verdict

The cipher-1 ≳ 99 % hoax posterior **survives every robustness check.**

- Audit A: positive control +12σ in all three corpora; no c1/c3 rescue.
- Audit B1: positive control still +11σ under empirical null.
- Audit B2: p < 5 × 10⁻⁵ under Declaration-matched null.

**Bug for Phase 4 writeup:** **z = +6.6** for c1 × KJV × Caesar-1 is
null-construction-dependent — it goes to **z ≈ 0** under the empirical
null. The qualitative claim ("every c1 attempt fails to reach bigram
≥ −3.0") is unchanged, but the gloss "artifact of T-heavy KJV null"
should become: "the apparent +6.6σ is itself an artifact of the
uniform-int null; under the empirical null there is no signal at all."
This *strengthens* the hoax case.

**Curation:** use PG #2275 (not #2105) for *The Pioneers*.
