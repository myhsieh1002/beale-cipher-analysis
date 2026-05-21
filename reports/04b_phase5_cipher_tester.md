# Phase 5 — Cipher 3: composite-scheme follow-up

## Method

Book-decode cipher 3 with hyphen-split first-letter tokenization against each of 7 candidate keys (Declaration body, Constitution, Articles of Confederation, Common Sense, Federalist, KJV, Shakespeare). For each (key × scheme × parameter), applied one of three schemes — long-phrase Vigenère (13 keywords), plaintext-autokey with 3 primers, Beaufort with 8 long keywords — and scored the result against a KJV-trained Laplace-smoothed bigram log-prob matrix. Per (key, scheme, parameter) null = 200 random-index decodes pushed through the same scheme; z-score reported. Decision rule: **z ≥ +5 AND bigram ≥ −3.0**. Total: 7 × (13 + 3 + 8) = 168 attempts.

## Top-5 by scheme

### Scheme 1 — Long-phrase Vigenère

| key | keyword | bigram | z |
|---|---|---:|---:|
| Articles of Confed | WHENINTHECOURSEOFHUMANEVENTS | −4.673 | +2.39 |
| Shakespeare | LIFELIBERTYHAPPINESS | −4.598 | +2.37 |
| Constitution | GOLDSILVERJEWELS | −4.870 | +2.19 |
| Common Sense | IHAVEDEPOSITEDINTHECOUNTY | −4.753 | +1.92 |
| Articles of Confed | BEALETREASURE | −4.728 | +1.90 |

### Scheme 2 — Autokey (plaintext continuation)

| key | primer | bigram | z |
|---|---|---:|---:|
| KJV Bible | BEALE | −4.922 | +1.63 |
| Federalist | JEFFERSON | −5.008 | +1.20 |
| Constitution | JEFFERSON | −5.010 | +1.19 |
| Constitution | BEALE | −5.007 | +1.16 |
| Constitution | KEY | −5.052 | +0.98 |

### Scheme 3 — Beaufort

| key | keyword | bigram | z |
|---|---|---:|---:|
| Constitution | IHAVEDEPOSITEDINTHECOUNTY | −4.878 | +1.64 |
| Federalist | WHENINTHECOURSEOFHUMANEVENTS | −4.758 | +1.44 |
| Articles of Confed | KINGJAMESBIBLE | −4.830 | +1.31 |
| Constitution | BEDFORDCOUNTYVIRGINIA | −5.101 | +1.16 |
| Shakespeare | ROBERTMORRISSLYNCHBURG | −5.035 | +1.14 |

## Pass/fail verdicts

- **Long Vigenère:** FAIL. Best z = +2.39, bigram = −4.67. Far below threshold on both axes.
- **Autokey:** FAIL. Best z = +1.63, bigram = −4.92. The longer primers (`JEFFERSON`) do not help; autokey amplifies any non-English drift in the underlying letter stream.
- **Beaufort:** FAIL. Best z = +1.64, bigram = −4.88. Symmetric to Vigenère and equally null.

No combination cleared (z ≥ +5 AND bigram ≥ −3.0). For calibration, cipher 2 / Declaration scored bigram ≈ −2.82 with z well above +5 — a true book-cipher hit dominates these null distributions by an order of magnitude. The cipher-3 maxima sit ~2 standard deviations above noise, exactly what one expects from cherry-picking the best of 168 plausible-looking keys against a random letter stream (multiple-testing inflated noise).

## Recommendation

**Move the cipher-3 residual-real probability down**, from the 15–30% prior toward roughly **5–12%**. The three new scheme families exhaust the natural composite-cipher extensions of the existing (book + Caesar/short-Vigenère) negative result without producing any signal. The remaining plausible-but-untested avenues (columnar transposition layered on the book decode, a different key text entirely, Beale 1's own "DEFGHIIJKLMMNO"-style structural artefact masking a different scheme) are now the dominant source of residual probability — not the composite ciphers tried here.
