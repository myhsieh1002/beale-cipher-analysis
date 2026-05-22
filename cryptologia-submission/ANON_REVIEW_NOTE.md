# Data-availability link: anon-review workflow

This note records how the data-availability link for the Cryptologia
submission is handled during double-anonymized review, and what to switch
it to on acceptance. (This file lives only on `main`; it is intentionally
excluded from the `anon-review` branch.)

## The `anon-review` branch

`anon-review` is a dedicated branch for mirroring through
**anonymous.4open.science** during double-anonymized peer review. Relative
to `main` it:

- removes the entire `cryptologia-submission/` directory (it carries the
  author's name, email, ORCID, postal address, the manuscript, and the
  title page); and
- replaces the `myhsieh1002/beale-cipher-analysis` GitHub-handle mention
  in `NARRATIVE.md` and `NARRATIVE_zh-TW.md` with a neutral phrase.

It has been verified to contain **zero** identity strings
(`git grep` for name / handle / email / institution / ORCID / address all
return nothing). `git` history is not exposed by 4open.science, so commit
authorship does not leak either.

**Do NOT merge `anon-review` into `main`.** It exists solely as a clean
anonymized snapshot source.

## During review (anonymized link)

1. Sign in to <https://anonymous.4open.science> with GitHub and authorize
   read access (the repo may stay private).
2. Select repository `beale-cipher-analysis`, **branch `anon-review`**.
3. Set an expiry comfortably beyond the expected review period (~12 months).
4. Generate the link — it looks like
   `https://anonymous.4open.science/r/beale-cipher-analysis-XXXX/`
   (the `XXXX` suffix is assigned by the service) — and paste it into the
   ScholarOne "Data Availability" field (≤ 100 characters).

## On acceptance (de-anonymized link)

Replace the anonymized link with the real, public location:

- make `main` public, and use `https://github.com/myhsieh1002/beale-cipher-analysis`; and/or
- mint a permanent archival DOI (e.g. via Zenodo's GitHub integration) and
  cite that DOI in the final Data Availability statement.

The manuscript's in-text Data Availability statement should then be updated
from the anonymized wording back to the explicit URL/DOI.
