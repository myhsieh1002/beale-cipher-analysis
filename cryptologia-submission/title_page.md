# Title Page

*(Submitted separately from the anonymized manuscript, as required for double-anonymized peer review.)*

## Title

A Reproducible Re-examination of Beale Ciphers B1 and B3: Systematically Closing the Composite-Cipher Hypotheses, with Methodological Cautions

## Author

**Ming-Yu Hsieh**

- Director, Center for Evidence-Based Medicine, Chung Shan Medical University Hospital, Taichung, Taiwan
- Vice Director, School of Medicine, Chung Shan Medical University, Taichung, Taiwan

**Corresponding author:** Ming-Yu Hsieh
**Email:** cshy1392@csh.org.tw
**ORCID:** 0000-0002-5797-3474
**Postal address:** 3F-7, No. 189, Futian 1st Street, South District, Taichung City, Taiwan (R.O.C.)

(Single author.)

## Abstract

The three Beale ciphers (published by J. B. Ward in 1885) remain a touchstone problem in historical cryptanalysis: cipher B2 decrypts against the United States Declaration of Independence to a coherent description of a buried treasure, while B1 and B3 have resisted 140 years of attack. Building on Gillogly's 1980 observation that B1 decoded against the Declaration produces an anomalous alphabetic run, we report a fully reproducible, open-source re-examination that (i) re-establishes the B2 positive control under a single explicit scoring framework, (ii) systematically forecloses the principal composite-cipher hypotheses for B1 and B3 — Caesar, short- and long-keyword Vigenère, autokey, Beaufort, columnar transposition over all periods to 25, and the complete enumeration of all 157,248 invertible Hill 2×2 matrices — none of which yields English plaintext, and (iii) quantifies the Gillogly anomaly with a generative "alphabet-walking" construction model that yields a likelihood ratio of at least 100:1 in favour of deliberate construction over encryption. We additionally document two methodological pitfalls that recur in book-cipher analysis. Our conclusions agree with the prevailing hoax verdict for B1 and B3; the contribution is the rigour, completeness, and reproducibility of the negative result, together with a calibrated statement of residual uncertainty.

## Keywords

Beale ciphers; book cipher; historical cryptanalysis; hoax detection; index of coincidence; reproducibility

## Data availability statement

All code, cipher data, the key-text corpus, figure-generating scripts, phase-by-phase analysis reports, and a continuous-integration test suite are archived at the project repository <https://github.com/myhsieh1002/beale-cipher-analysis> (currently private; access available to the editors and reviewers on request, and to be made public on acceptance).

## Disclosure of AI assistance

The analysis pipeline, statistical computations, figure generation, and a draft of this manuscript were produced with the assistance of an AI coding agent operating under the direction of the author, using MATLAB and Python tooling. All methods are fully specified and reproducible from the archived code; no result depends on an unverifiable AI judgement. The AI system is a tool and is not an author.

## Disclosure / conflict of interest statement

The author reports no conflict of interest.

## Funding

This work received no external funding.

## Acknowledgements

The author thanks the maintainers of Project Gutenberg, Wikisource, and Documenting the American South for the public-domain key texts, and the cryptologic-history community — in particular the published work of J. Gillogly, L. Kruh, C. Hammer, L. Campanelli, R. Wassmer, and the analyses of N. Pelling — without which this re-examination would have no foundation.

## Author biographical note

Ming-Yu Hsieh is a physician and clinical researcher who directs the Center for Evidence-Based Medicine at Chung Shan Medical University Hospital and serves as Vice Director of the School of Medicine at Chung Shan Medical University, Taichung, Taiwan. This study is a cross-disciplinary application of clinical-research methodology — pre-specified analysis, reproducibility, and adversarial review — to a classic problem in cryptologic history.
