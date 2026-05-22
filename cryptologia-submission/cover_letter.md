[Author Name]
[Affiliation]
[Address]
[Email]

[Date]

To the Editor, *Cryptologia*

Dear Editor,

Please consider the enclosed manuscript, **"A Reproducible Re-examination of Beale Ciphers B1 and B3: Systematically Closing the Composite-Cipher Hypotheses, with Methodological Cautions,"** for publication in *Cryptologia*.

The Beale ciphers are among the most thoroughly examined problems in the journal's history, and I want to be candid at the outset about novelty: the manuscript does **not** claim a new conclusion. It agrees with the hoax verdict for B1 and B3 that Gillogly (*Cryptologia* 4(2), 1980) first argued and that Kruh, Campanelli, and others have since reinforced in these pages. The contribution is instead one of **rigour, completeness, and reproducibility**, which I believe fits *Cryptologia*'s longstanding interest in well-documented historical cryptanalysis:

1. **Systematic closure of the composite-cipher hypothesis class.** Rather than refuting a single scheme, the paper sweeps the family of "book substitution followed by a classical transform" — Caesar, short- and long-keyword Vigenère, autokey, Beaufort, columnar transposition over all periods to 25, and the *complete* enumeration of all 157,248 invertible Hill 2×2 keys — across ten candidate key texts. To my knowledge the exhaustive Hill 2×2 result has not previously been reported for these ciphers.

2. **A generative quantification of the Gillogly anomaly.** The paper replaces the bare improbability statement with an explicit alphabet-walking construction model, yielding a likelihood ratio (≥ 100:1 for construction over encryption) and a combinatorial account (≈ 1.88 × 10²¹ number-tuples decode to the same anomalous string) of why the anomaly's numbers look random while its letters are ordered.

3. **Two methodological cautions** of general use in book-cipher work: the index-of-coincidence baseline inflation caused by a skewed key's first-letter distribution (which can manufacture a spurious Vigenère "signal"), and the several-sigma dependence of significance on null-distribution construction.

4. **Full reproducibility.** All code, data, key corpus, figures, and a continuous-integration regression suite are openly archived; every figure regenerates from raw data by a single script.

The paper directly engages the principal dissenting view (Pelling's double-encipherment hypothesis), falsifying its polyalphabetic and Hill 2×2 forms while stating plainly what remains open.

A note on background: my own field is clinical evidence-based medicine, not cryptology. I undertook this work as a cross-disciplinary application of the reproducibility and pre-specified-analysis discipline of clinical research to a classic problem in cryptologic history. I hope the outside perspective is a feature rather than a liability; I have been careful to ground every claim in the prior *Cryptologia* literature and to make the entire apparatus auditable.

In the interest of transparency, the manuscript includes a disclosure that the analysis pipeline and a manuscript draft were produced with an AI coding assistant under my direction; all methods are fully specified and reproducible, and no conclusion rests on an unverifiable AI judgement. I am the sole author and take full responsibility for the content.

The work has not been published elsewhere and is not under consideration by another journal. I have no competing interests to declare.

Thank you for your consideration.

Sincerely,

[Author Name]
