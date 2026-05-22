# The Beale Ciphers Investigation — A Narrative Account

A long-form record of how this project went from "let's look at the three Beale ciphers" to "cipher 1 is ~99 % a hoax, cipher 3 is ~90 % a hoax, cipher 2 is real, the treasure is not findable from these texts." Written for a reader who has not lived through the phase reports — every number that appears in this document is reproducible from `scripts/` and `results/`. For the one-page version, see [MEMO.md](MEMO.md).

---

## I. Background, in three paragraphs

In June 1885, an anonymous pamphlet published in Lynchburg, Virginia by James B. Ward claimed that a man named Thomas J. Beale had buried roughly $40,000 in gold, silver, and jewels in Bedford County, Virginia, in 1820–1822, and had left behind three numeric ciphertexts encoding (1) the precise burial location, (2) a description of the deposit, and (3) a list of next-of-kin to receive the treasure. The pamphlet revealed that cipher #2 had been broken by an associate of Ward's using the U.S. Declaration of Independence as the key — each cipher number indexing the corresponding word, and the cipher decoding to "I have deposited in the county of Bedford…". Ciphers #1 and #3 had resisted every attempt.

The Beale Papers have been picked over by amateurs and professionals for 140 years. In the 1970s Carl Hammer ran statistical tests that supported authenticity; in 1980 James Gillogly published a famously dissenting result in *Cryptologia* showing that cipher #1, decoded against the Declaration, produces a near-perfect alphabetic ladder of letters ("DEFGHIIJKLMMNO") — strong evidence the cipher was constructed *from* the Declaration but does not encode plaintext. The literature has since accumulated more evidence (Kruh 1982, Nickell, Friedman/Kullback stylistic analyses, Campanelli 2022 Benford-law analysis, Wassmer 2024 IACR ePrint) generally favouring the hoax verdict, while a coherent dissenting tradition (Nick Pelling, *Cipher Mysteries*) argues that the Gillogly anomaly may be the signature of a hidden second cipher layer.

This project replicates the well-known cipher-2 positive control, then mounts a systematic Bayesian-flavoured attack on ciphers 1 and 3: enumerate the plausible key texts, the plausible cipher schemes, the plausible composite combinations, and quantify the residual probability that anything was missed. It is not the first such effort but it is the first I know of to publish the full code, data, and adversarial-review pipeline alongside the conclusion.

---

## What this report means by *hoax*

"Hoax" here is a precise, positive claim — not "we gave up because we couldn't solve it." It means:

> **The cipher numbers were not produced by encrypting any meaningful plaintext. They were constructed to look like a cipher while encoding no message.** Ciphers 1 and 3 don't decrypt not because the right key hasn't been found, but because there is nothing inside them to decrypt.

It is worth separating this from three adjacent claims it is *not*:

1. *"The cipher is real, the key just hasn't been found yet."* — We argue against this (residual probability: cipher 1 < 1 %, cipher 3 ~6–10 %).
2. *"It uses a scheme we didn't test."* — Largely falsified: Vigenère, Beaufort, Autokey, columnar transposition, and the full space of Hill 2×2 matrices were all swept.
3. *"The whole Beale story is a fabrication Ward invented to sell pamphlets."* — Compatible with our result, but this is a **historical** claim that our statistics cannot establish. We proved something narrower and firmer: a mathematical property of the three numeric arrays themselves. We did **not** prove Ward lied or that no treasure ever physically existed.

The "why" behind the construction — fraud, a joke that grew teeth, or a private code whose meaning died with its author — is **speculation**; statistics can establish *how* the numbers were built, not the motive. See §XIV.

One-line version: *cipher 2 really does encode the treasure inventory (broken since 1885); the numbers in cipher 1 (location) and cipher 3 (names) are constructs. The location cipher doesn't decrypt because there was never a lock, not because no one found the key.* Confidence: cipher 1 ~99 %, cipher 3 ~88–92 %.

## II. Phase 1 — Anchoring on the cipher-2 positive control

Before testing anything ambitious, you need to know that your harness can detect a real cipher when given one. Cipher 2 is that test. Ward's pamphlet says: take the Declaration of Independence, number each word starting at "When in the Course…" as word 1, and replace each cipher number *n* with the first letter of word *n*. We implemented exactly this against a clean Project Gutenberg copy of the Declaration.

The first attempt produced gibberish. Only 59 of the first 113 characters matched the canonical plaintext. After a few minutes of inspection it became obvious that hyphenated words ("self-evident", "Nature's") were being treated differently than Ward's enumeration intended. **Splitting on whitespace *and* hyphens raised the match rate to 96/113 = 85 %.** The remaining 15 % are the well-documented Beale-Papers encoding errors (Hammer 1971, Gillogly 1980): the cipher's author wrote "TEN HUNDRED FOURTEEN" instead of "ONE THOUSAND FOURTEEN" for 1014, and made specific letter-level mistakes at known positions.

This 85 % became the **anchor** for every subsequent test. Whenever a candidate decoding scored a letter-by-letter bigram log-probability near the cipher-2/Declaration value of −2.82, we would call it real English. Anything within a bigram unit of that — say −2.8 to −3.0 — would warrant follow-up. Anything below −3.0 was noise, no matter how good the z-score against a null distribution. Real English in a KJV-trained bigram model lives at −2.60; random English-frequency letters at −3.48; uniformly random letters at −5.13. The cipher-2 anchor at −2.82 sat decisively inside English territory; every other (cipher × key × scheme) we ever tested over the next two days fell outside it.

The first lesson of the project, then, was discipline: do not declare a result "above the null" without also checking the absolute score against an external reference. Phase 5 would later catch a real bug born of forgetting this.

---

## III. Phase 2 — Descriptive statistics

Before scanning keys, basic frequency statistics on the three cipher arrays. Cipher 1 contains 520 numbers ranging up to 2906; cipher 2, 761 numbers up to 1005; cipher 3, 618 numbers up to 975. The Declaration of Independence (after hyphen-splitting) has 1325 tokens. Cipher 2's and cipher 3's max values fit comfortably inside that; cipher 1's does not.

That single observation — `max(cipher 1) > Declaration word count` — became the load-bearing first clue that cipher 1, if it is a book cipher at all, uses a *different* key than the Declaration. This is the obvious read; it is also the read that, in retrospect, primed the Gillogly-style construction hypothesis. If cipher 1 doesn't fit the Declaration as a key, why does cipher 1, decoded against the Declaration's first 1325 words anyway, show the cleanest alphabet ladder in the literature? Because the cipher's author *used* the Declaration to *construct* the numbers, walking the alphabet through whichever word happened to start with the next letter — without caring about decryption.

Other Phase-2 facts worth keeping: cipher 2 has 76 % duplicate values (the number 807 alone appears 18 times — Beale's word for "the"), cipher 1 has only 43 %, cipher 3 has 57 %. All three entropies are within 3 % of the maximum given their value range. Surface entropy can't discriminate hoax from real cipher because both achievable: a random integer sequence and a real book cipher both look "random" on this metric.

---

## IV. Phase 3 — The wide scan, and Gillogly's gift

The next move was simple in concept and exhausting in scope: tokenize seven canonical key texts (Declaration, U.S. Constitution, Articles of Confederation, Paine's *Common Sense*, *Federalist Papers*, KJV Bible, Shakespeare's complete works), decode each of the three ciphers against each key with the canonical first-letter rule, and score the result.

Scoring used three independent metrics: mean bigram log-probability (trained on the KJV body), substring rate of common English words (THE, AND, OF…), and χ² of single-letter frequency vs English. Each metric was z-scored against a per-pair null of 200 random integer sequences indexed into the *same* key. The cipher-2 / Declaration anchor produced z = +12.46 on bigram, +5.04 on word hits, +6.95 on χ². Every other entry — 20 (cipher × key) combinations between cipher 1 and cipher 3 and the seven keys — produced z-scores between −5 and +2, with bigram values between −4.06 and −3.60. **The Phase 3 wide scan failed to find a second working key**, full stop.

The most striking finding of Phase 3 had nothing to do with the wide scan. It was the Gillogly anomaly, replicated cleanly. When cipher 1 is decoded against the Declaration (using only the 98 % of cipher numbers that fall within the Declaration's word count), the resulting 510-letter string contains, at position 186, the substring **`DEFGHIIJKLMMNO`** — fourteen consecutive letters in non-decreasing alphabetical order. We checked this against two nulls: random English-frequency strings of the same length (1,000 trials, max-run-length 99th-percentile = 5, p(max ≥ 14) < 0.001) and random integers indexed into the Declaration (20,000 trials, max ever observed = 10, p < 5×10⁻⁵). The 14-letter run is essentially impossible under any English-plaintext null. It is, however, comfortably reproducible by an "alphabet-walking hoaxer" model — which we built next.

There is a subtlety here that turns out to be the whole game. The 14-run `DEFGHIIJKLMMNO` appears exactly **once** in cipher 1 (compact letter position 185, cipher positions 191–204) and **zero** times in ciphers 2 and 3. Its number group is `[320, 37, 122, 113, 6, 140, 8, 120, 305, 42, 58, 461, 44, 106]` — non-arithmetic, random-looking. But the mapping from numbers to letters is *massively many-to-one*: the Declaration contains 37 words starting with D, 36 with E, 63 with F, 19 with G, 80 with H, 68 with I, 10 with J, 4 with K, 34 with L, 29 with M, 19 with N, 147 with O. The number of *distinct* cipher-number tuples that would all decode to the same string `DEFGHIIJKLMMNO` is the product of those bucket sizes:

> **≈ 1.88 × 10²¹** (precisely 1,884,135,044,879,552,102,400).

This is the crux of the construction argument. A genuine encryptor's numbers are *forced* by the plaintext — they have no freedom, and the decoded letters would not happen to form an alphabetic ladder. A constructor, by contrast, decides on the target letters *first* (D, E, F, G…) and then grabs any convenient Declaration word for each — and has ~10²¹ ways to do it. That freedom is exactly why the resulting numbers look random and non-arithmetic while the letters line up into a ladder. **The numbers' apparent randomness is camouflage; the structure lives in the letter layer.** It is also why the alphabet-walking simulation reproduces the anomaly so cheaply — it merely samples a random word from each letter's bucket, and the buckets are large. The numbers themselves prove nothing (any of 10²¹ tuples would serve); the fact that *requires explanation* is why the decoded **letters** form a ladder at all, and only deliberate construction explains that.

---

## V. Phase 4 — Composite ciphers, then the hoax-feasibility simulation

If cipher 1 isn't a plain book cipher against any tested key, the next class of hypotheses is *composite*: book substitution layered with Caesar shift, with a short-keyword Vigenère, with Beaufort, with Autokey, and so on. Phase 4 swept (cipher × key × Caesar shift) for shifts 0–25 across the 7 keys × 2 ciphers (1 and 3), then (cipher × key × Vigenère keyword) for 20 short keywords (KEY, BEALE, JEFFERSON, GOLD, BEDFORD, …). Phase 5 later added long-phrase Vigenère ("BEALETREASURE", "IHAVEDEPOSITEDINTHECOUNTY", "WHENINTHECOURSEOFHUMANEVENTS"), Autokey with three primers, and Beaufort with eight long keys.

**None of these — 364 Phase-4 attempts plus 168 Phase-5 attempts — produced an English-quality bigram for cipher 1 or cipher 3.** The best single result for cipher 1 was Caesar shift 1 over the KJV book-decode, at bigram −4.04, z +6.64. The z was deceptive — Phase 5's audit later showed it to be a uniform-null artifact (under an empirical-resample null it collapsed to z = −0.03). The absolute bigram of −4.04 was the real story all along: nowhere close to English. Cipher 3 best: KJV Caesar 1 at bigram −3.57, z +9.43 — same artifact pattern.

The decisive Phase 4 result was the *generative* one. We built an "alphabet-walking hoaxer" simulator: at each step, with probability `p_walk`, advance to the next alphabet letter; otherwise pick a random letter; then for whichever letter is current, output the index of a randomly chosen Declaration word starting with that letter. Run 1000 trials at each of several `p_walk` values, measure the maximum monotonic alphabet run, compare to the cipher-1 observed value of 14.

- English-frequency null: P(max-run ≥ 14) = 0/1000.
- Hoax walker, `p_walk = 0.20`: P(max-run ≥ 14) = 10.6 %.
- Hoax walker, `p_walk = 0.30`: P(max-run ≥ 14) = 23.5 %.

The likelihood ratio of (hoax walker) over (English plaintext) for producing the observed 14-run is at least 100×. That is the strongest single piece of evidence in the project. The 14-run isn't an inferential edge case; it is a smoking gun for construction.

Cipher 1's hoax posterior at this point sat near 99 %, conditional on the cipher being either a real book cipher (any key, any short composite) or a hoax. The "real cipher we haven't found the key for" residual was below 1 %.

---

## VI. Phase 5 — The adversarial review

A 99 % posterior is dangerously close to overconfidence territory, so we ran an explicit adversarial pass. Four subagents launched in parallel, each with a self-contained brief:

- **Text Hunter** found six high-prior untested key candidates (Ward's 1885 pamphlet narrative itself, Watts's *Hymns and Spiritual Songs*, Wirt's 1817 *Patrick Henry*, the 1789 American Book of Common Prayer, Irving's *Sketch-Book*, Scott's *Ivanhoe*) plus four lower-prior, and flagged the gap that the 1820s Lynchburg newspapers exist only as microfilm.
- **Cipher Tester** ran 168 additional composite attempts (long-phrase Vigenère, Autokey, Beaufort) on cipher 3 across the 7 keys. All failed. Recommendation: drop cipher 3 residual-real from 15–30 % to 5–12 %.
- **Statistical Auditor** retrained the bigram model on Washington Irving + James Fenimore Cooper (early-19c American English) and on Federalist + Common Sense, and re-ran the key results. **The cipher-2 positive control fired at z ≈ +12 in all three corpora; no cipher-1 or cipher-3 attempt reached z ≥ +2 in any.** More importantly, the auditor caught a real bug: the Phase-4 c1 × KJV × Caesar-1 result reported as z = +6.6 (with the explanation "T-heavy KJV null") was itself a uniform-null artifact. Under an empirical-resample null (drawing from cipher 1's actual number histogram) it collapsed to z = −0.03. The bug was a wrong *mechanism* not a wrong *conclusion*, but it had to be fixed in writing — and the fix tightens the c1 hoax case rather than loosening it. The auditor also caught a separate error: I had mis-identified Project Gutenberg ID 2105 as Cooper's *Pioneers* (it is Carlyle's *Friedrich II Vol. 5*); the correct ID is 2275.
- **Skeptic** mounted the strongest available case *against* the hoax verdict. The big find was Pelling's double-encipherment hypothesis: the Gillogly alphabet ladder might be the signature of a hidden second cipher layer, in which case Phase 3–4's negative results carry less evidential weight (because that hypothesis explicitly *predicts* single-layer tests will fail). Secondary cracks: Ward's 1885 pamphlet introduced 23 deviations from the original Declaration plus 6 systematic counting errors that broke 130+ cipher-2 references — could the Gillogly run be a structured printer error rather than a hoax construction? Plus four untested composite-scheme classes (Hill 2×2, Hill 3×3, columnar transposition, per-position parity keys). The Skeptic defended a 95 % cipher-1 hoax posterior, four points lower than my pre-review 99 %, on the grounds that the Pelling hypothesis remained unfalsified.

The Skeptic and the Auditor were both correct within their domains. The Auditor's question was: are the statistical tests robust to corpus/null choices? Answer: yes, ≳ 99 % holds within the hypothesis space we tested. The Skeptic's question was: have we tested the right hypothesis space? Answer: no, four channels remain unfalsified. The honest synthesis was to mark the cipher-1 hoax posterior as ~96 % unconditionally (allowing for the Skeptic's untested channels) but ≳ 99 % conditional on the cipher being a single-layer book cipher or hoax. We then proceeded to falsify the Skeptic's unfalsified channels one at a time.

### Phase 5b — Closing Pelling's hypothesis

Three Text-Hunter candidates (Watts, Wirt, Beale pamphlet narrative) were dropped into the harness for all three ciphers. All nine pairs failed. Best new hit: cipher 3 × Wirt at bigram −3.67. Notably, the Beale pamphlet itself — the rank-1 "Ward used his own pamphlet" hoax candidate — scored *below* the null on cipher 2 (z = −4.17). The self-key hypothesis is therefore actively refuted, not merely unsupported.

Then the explicit Pelling test. Decode cipher 1 against the Declaration, take the 510 in-range letters, run Kasiski exam on trigrams and Index-of-Coincidence by candidate keyword length 1..25. The full-string IoC was 0.0865 — *higher* than English (0.067), because the Declaration's first-letter distribution is heavily T-biased and the decoded cipher inherits that skew. A naive reading of IoC would call this a "huge Vigenère signal"; in fact it is the opposite. The right null is a shuffle of the same letters (preserves unigram), and against that null no L from 2 to 25 produced a column-IoC z-score above +3. The Kasiski 3-gram gap GCD came out as 1; the Friedman keyword-length estimate K = 0.56 (less than 1, indicating sub-English IoC inflation rather than polyalphabetic structure). **The strict-Vigenère form of Pelling's hypothesis was decisively falsified.** Two-stage non-Vigenère composites (Hill, transposition) remained open at this point.

### Phase 5c — Closing the non-Vigenère composites for cipher 1

Columnar transposition periods 2..25 in identity column order, plus all k! column permutations for periods 2..6 (up to 720 perms): best is k=4 with bigram = −3.55, z = +1.60. Nothing close to a hit. Then Hill 2×2 brute force — all 157,248 invertible 2×2 mod-26 matrices applied as decryption matrices to cipher 1's pair-encoded letters under the Declaration key. The best matrix was [0 1; 1 0] (a trivial pair swap), bigram −3.652. The null distribution from 30 random-letter-shuffle trials, each subjected to the same 157k matrix sweep, had mean −3.636 and 99th percentile −3.515. The cipher-1 observed best is *worse than the null mean* (z = −0.35). The brute force, given 157k chances to find structure, found nothing. That is conclusive at this level.

By the end of Phase 5c the cipher-1 hoax posterior was firmly at ~99 %. The Skeptic's 4-point haircut was, in honest hindsight, conservative — Phases 5b and 5c falsified the specific channels the Skeptic had flagged.

---

## VII. Phase 6 — Reproducibility infrastructure

At this point the analysis chain had grown to 11 MATLAB scripts, 10 key text files, 3 cipher arrays, and 8 result CSVs scattered across an iCloud working directory and a `/tmp/beale_work` mirror (forced by the fact that MATLAB's name resolver fails on path components containing the `**` glob meta-character, which is part of the user's organisational convention). Phase 6 reorganised everything into a clean repo (`data/`, `keys/`, `scripts/`, `tests/`, `reports/`, `results/`) with a top-level `run_all.m` driver, a Python smoke test, a GitHub Actions CI configuration, a MATLAB unit-test suite (7 tests covering input integrity, cipher-2 decode regression, the Gillogly max-run persistence check, and a Hill-still-unsolved baseline), and a one-page MEMO.md. The repo was then pushed to GitHub as a private repo, with CI passing on every commit.

A genuine bug surfaced during Phase 6: the original phase-3 script wrote its output to `phase3_results.csv` while I had relocated an earlier copy to `phase3_scan.csv`, leaving a stale orphan. Caught and corrected. This is the kind of thing reproducibility infrastructure catches; it would have been embarrassing to ship with two slightly different copies of the same result and not notice.

---

## VIII. Tier 1 — Closing the structural-anomaly residual

Two days after the Phase 6 commit, a final cheap residual sweep designed to close any remaining cracks in the cipher-3 case:

- **Alternative letter-extraction rules** (last-letter, second-letter, position-mod-length-letter) on top 5 keys × 3 ciphers. Cipher 2 / Declaration / first-letter remained the only anchor; nothing else cleared the threshold.
- **Letter-indexing** (treating cipher numbers as positions in the continuous A–Z letter stream of the key, rather than as word indices). All 12 combinations failed; the cipher-2/Declaration positive control collapsed from z = +12.5 to z = +0.79 when reinterpreted this way, which is a clean sanity check that the test infrastructure correctly distinguishes word-indexing from letter-indexing.
- **Declaration starting-offset sweep** (offsets 0, 1, 2, 3, 5, 10, 50, 100, 500 on cipher 2 sanity and cipher 3 target). Cipher 2 offset 1 still leaks some English-ness (z = +3.55, intuitive: adjacent words start with similar-ish letters); cipher 3 shows no analogous signal at any offset. The latter is mild reverse evidence that cipher 3's key is not the Declaration with a small enumeration error.
- **Cipher-3 structural anomaly hunt** — the Gillogly-equivalent test. For each cipher × key, compute max monotonic alphabet run, count of runs ≥ 5, count of repeated trigrams, count of palindromes ≥ 5. Cipher 1 × Declaration confirms Gillogly at p < 0.0001 (Bonferroni-corrected). **No cipher-3 × key pair across 10 keys crosses Bonferroni significance.** The closest is cipher 3 × KJV with max-run = 6, p = 0.008 (uncorrected) — entirely expected among 80 tests.

The cipher-3 absence of construction signature is informative. It means the cipher-1 hoax evidence chain *does not transfer* to cipher 3. Two production interpretations of cipher 3's clean structural profile are consistent with the data: it is a real cipher under an as-yet-untested key, or it is a hoax produced by a method that doesn't leave structural fingerprints (uniform random number selection, frequency-imitating draws, etc.). Tier 1 cannot distinguish these.

The net effect was to soften cipher 3's hoax posterior slightly, from ~90 % to ~85–90 %, because we removed an evidential channel (structural anomaly) that had been implicitly carrying weight.

---

## IX. Tier 2 — Closing the c3 composite residual

The last cheap test. Phase 5c had run transposition and Hill 2×2 on cipher 1 × Declaration only. The same sweep on cipher 3, but across the five highest-bigram-scoring keys (Declaration, Wirt, Articles of Confederation, KJV, Shakespeare):

- 125 transposition attempts (5 keys × 25 schemes). Best: cipher 3 × Declaration × period 9 identity, bigram −3.46, z +1.49. No hits.
- 5 × 157,248 = 786,240 Hill 2×2 brute-force evaluations. **Every key gave a negative z** — observed best is worse than null mean for all 5. The winning matrices were uniformly trivial transformations (pair swap, identity, single-column shift). The pattern that emerged in Phase 5c for cipher 1 — that "best Hill matrix is worse than random shuffle's best Hill" indicates a degenerate input distribution — generalised cleanly across cipher 3 and five distinct keys.

Cipher 3 hoax posterior moved up modestly to ~88–92 %. The remaining ~6–10 % "cipher 3 might be a real cipher" mass is now concentrated entirely in *untested key texts* — primarily 1820s Lynchburg local sources that exist only as physical microfilm.

---

## X. Methodology insights worth preserving

A few things this project learned the hard way, that future cipher-cracking work should know.

**1. The bigram-vs-null trade-off.** A high z-score against a key-matched null does *not* imply English plaintext. It implies "more English-like than random integers indexed into this key." If the key has a heavily skewed first-letter distribution (KJV, T-biased Declaration), the null is itself far from English-like, and a cipher whose decoded letter distribution happens to be slightly less skewed than the null inherits a high z without actually being English. **Always require both bigram ≥ −3.0 absolute AND z ≥ +5 against null.** The absolute floor is the cipher-2 / Declaration anchor minus a generous margin. The two thresholds together caught every false positive we generated, including one that almost made it into a phase report.

**2. The Index-of-Coincidence trap on book-decoded ciphers.** Book substitution preserves the unigram of the key's first-letter distribution. For a heavily skewed key like the Declaration, the unigram IoC is already ~0.086, *above* English's 0.067. A naive Friedman/Kasiski analysis would call this a strong Vigenère signal; in fact it indicates the *absence* of any polyalphabetic structure. The right null for IoC analysis on book-decoded strings is a random permutation of the same letters (preserves unigram). Under that null, the cipher 1 IoC has z within ±3 across all candidate periods.

**3. Generative null beats correlative null.** The hoax-feasibility simulation in Phase 4 — an alphabet-walking hoaxer with one tunable parameter — was the single most informative null in the project. It gave us a likelihood ratio (≥ 100× hoax over English plaintext) rather than just a p-value. Always ask: under the alternative hypothesis I'm trying to defend or refute, what would the data look like? Then generate it.

**4. The positive-control discipline is everything.** Across roughly 1,200 individual (cipher × key × scheme) evaluations conducted across Phases 3 through Tier 2, exactly one cleared the threshold for English plaintext: cipher 2 × Declaration × first-letter × word-indexed. That is the only true positive in the dataset. Every claim made about cipher 1 or cipher 3 in this project descends from the discipline of comparing against that single anchor.

**5. Adversarial review caught a real bug.** The Phase-5 Statistical Auditor found that the c1 × KJV × Caesar-1 z = +6.6 result, which I had explained away as "T-heavy KJV null artifact," was *itself* the artifact. Under an empirical-resample null the z collapsed to −0.03. The qualitative claim was right ("no Caesar variant reaches English") but the published mechanism was wrong, and it would have been embarrassing to ship. Four-agent adversarial review is cheap relative to its bug-catching yield.

**6. Path-handling and tool limits.** MATLAB's name resolver fails on paths containing the `**` glob meta-character. Scripts that use `mfilename` or `which`-style name lookups inherit this failure. Workaround: mirror the working tree to `/tmp/beale_repo` before running. This is documented in the repo's README but worth noting as a general pattern — code that works fine in unix shells can break in MATLAB's name resolution layer.

---

## XI. The final verdict, with calibration

| Claim | Posterior |
|---|---:|
| Cipher 1 is a hoax (Declaration-constructed, no plaintext) | **~99 %** |
| Cipher 1 hides a Vigenère-style second cipher layer | < 0.5 % (Phase 5b falsified) |
| Cipher 1 hides a columnar-transposition second layer | < 0.5 % (Phase 5c falsified) |
| Cipher 1 hides a Hill 2×2 second layer | < 0.5 % (Phase 5c falsified) |
| Cipher 1 plaintext recoverable under an untested simple book cipher | < 0.5 % (Phases 3, 5b, Tier 1 falsified) |
| Cipher 1 plaintext recoverable under exotic composite (Hill 3×3, multi-stage) | < 0.5 % (low prior, untested) |
| Cipher 3 is a hoax | **~88–92 %** |
| Cipher 3 is a real cipher under an untested key (Beale-locale local sources) | 6–10 % |
| Cipher 3 hides a composite under a tested key | < 0.5 % (Tiers 1+2 falsified) |
| Cipher 2 is a real Declaration-keyed book cipher | > 99.9 % (Phase 1 verified) |

The cipher-1 number is high enough that, in conversation, treating cipher 1 as "a hoax" is correct. The cipher-3 number is high enough that treating cipher 3 as "probably a hoax" is correct, but not yet at the "settle the question" level. The honest 6–10 % residual on cipher 3 lives in a specific place — untested keys, primarily the 1820s Lynchburg newspaper corpus — and is OCRable but expensive.

---

## XII. What would change my mind

Falsification conditions, in order of weight:

- **A new candidate key text decodes cipher 3 with bigram ≥ −3.0 AND z ≥ +5 against the standard null.** The Tier-1 tightening of the threshold makes this a hard bar to clear, but any new key reaching it would force a major revision. Most-likely candidate space: 1820s Bedford County / Lynchburg primary sources, which were almost entirely out of scope here for OCR reasons. The Phase-5 Text Hunter agent's shortlist includes URLs.
- **A composite cipher (book + Caesar/Vigenère/transposition/Hill) under any of the 10 tested keys produces English plaintext for cipher 1 *and* coherently explains the DEFGHIIJKLMMNO 14-run** (either by reproducing it as a known artifact of the scheme or by showing it arises naturally in the plaintext). This is the Pelling-style escape and is the only one that could rehabilitate the hoax verdict on cipher 1 without invoking an untested key. The Phase-5b IoC and Phase-5c Hill 2×2 results make it specifically *harder* now than it was before — those falsified the most natural composite forms.
- **The cipher-3 array contains a structural anomaly we missed.** Tier 1 ran a four-metric anomaly sweep and found none above the Bonferroni threshold, but the metric set wasn't exhaustive. If someone produces a previously-undescribed anomaly that fires with p < 0.0001 on cipher 3 in a non-cherry-picked way, the c3 verdict shifts.

Conditions that would NOT change my mind:

- A claim of decryption that doesn't address the DEFGHIIJKLMMNO run.
- A claim that produces English text but only for a single subsection of the cipher and not the rest.
- A statistical argument based on z-scores without absolute bigram values.
- A claim based on cipher-2 decryption alone (cipher 2 has been broken since 1885 — it is the positive control here, not the question).

---

## XIII. What's left to try, if you want to crack cipher 3

Ordered by expected information yield per cost:

1. **External validation.** Send a summary message to Nick Pelling (CipherMysteries.com), Klaus Schmeh (Klausis Krypto Kolumne), and the r/codes / r/cryptography subreddit communities. Cost: a few hours to write. Expected yield: ~5 % chance of being pointed at an untested key text or scheme that the project missed. The Phase-5 Skeptic agent surveyed the *published* literature; this would surface unpublished and recent-amateur insights.

2. **OCR the 1820s Lynchburg newspapers.** The *Lynchburg Press* (1820–1822) and the *Lynchburg Virginian* (1822+) survive on microfilm at the Library of Virginia and Lynchburg Museum. They are the most Beale-locale-plausible primary sources never tested. Cost: 2–4 months of OCR work plus $500–2,000 in fees if using a commercial service (Tesseract handles 1820s typography poorly). Expected yield: 6–10 % on cipher 3, the only avenue with > 5 % expected yield remaining.

3. *(Long-tail)* Hill 3×3 brute force on cipher 1 × Declaration. ~1.7×10⁸ matrices, ~5 days MATLAB runtime, < 0.5 % expected yield. Not recommended.

4. *(Long-tail)* Multi-stage composites (book + Caesar + transposition; book + transposition + Vigenère) on cipher 1. ~4 hours MATLAB per combination, < 0.5 % expected yield. Not recommended.

For a hobby cracker who enjoys the puzzle, options 1 and 2 are the only ones with a defensible expected-value calculation. For a treasure hunter expecting a financial return, the math has never been in your favour and this analysis has not improved it.

---

## XIV. Coda

This project was conducted over roughly two days of focused work using MATLAB R2025b through an MCP-mediated bridge, with assistance from a coding agent maintaining the test scaffolding, four parallel subagents for the Phase-5 adversarial review, and the user as the project lead making method calls and curating the question set. The full pipeline runs in ~5 minutes on a Xeon W-2150B from a clean checkout via `run_all.m`. CI runs the Python smoke test on every push. The repository accompanies this submission; its public URL is withheld here to preserve anonymity for double-anonymized review.

The Beale ciphers, by the lights of every test this project ran, are not hiding treasure. Cipher 2 hides the treasure's *description* — that part is real. Ciphers 1 and 3 hide the location and the names. The numbers in those two ciphers were not encrypted from plaintext; they were assembled by someone who had the Declaration open in front of him and was walking letters through it. Why? Either to defraud (Ward in 1885 sold pamphlets), or as a joke that grew teeth, or as a private code whose meaning died with its author. The answer matters less than the fact: the location cipher does not decrypt because there is nothing in it to decrypt. The treasure hunt is over not because no one has found the key, but because the key never existed.
