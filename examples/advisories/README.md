# Security advisories → RAG chunks

The same pipeline on real, messy input: 8 RustSec advisories (Markdown with a TOML header) and the 7 matching GitHub Advisory Database pages (full HTML as served, with navigation and scoring explainers). Most facts appear twice, in two formats.

```bash
./fetch.sh       # downloads the 15 sources into raw/
./run.sh raw     # ripdoc only, saved as run "raw"
./run.sh         # ripdoc + seam, saved as run "clean"
tally diff raw clean
```

## What happens

```text
ripdoc: 15 files → 194 chunks (~17410 tokens) in 0.01s · 0 failed · 0 empty
seam: 194 records · 31 duplicates removed (16.0%, exact) · 163 kept
seam: 163 records · 16 duplicates removed (9.8%, near (threshold 0.7)) · 147 kept
```

- **ripdoc** turns each GitHub page into small, labelled chunks. "Affected versions", "Patched versions", "Severity" and "CVE ID" each become their own chunk, with the advisory title as the breadcrumb, e.g. `crossbeam-channel Vulnerable to Double Free on Drop > Patched versions` → `0.5.15`.
- **seam** drops 47 of 194 chunks (24%). Exact dedup removes the CVSS and EPSS explainers that GitHub repeats word for word on every page. Near dedup removes their slightly different variants, plus five RustSec descriptions that GitHub mirrors with small edits.
- **tally** asks 13 questions with known answers (patched versions, affected ranges, CVE IDs, severity, a replacement crate). Both runs score 12/13: the cleaned index is a quarter smaller and loses no answers.

## The miss

`deno-patched` fails in both runs. The answer chunk exists (`... > Patched versions` → `2.2.5`), but the 30-line keyword retriever has no stemming ("patches" ≠ "patched"), so two Deno title chunks outrank it. That's the kind of failure the eval is for: swap in BM25 or embeddings and `tally diff` shows whether it's fixed, and whether anything else broke.

## Known rough edge

ripdoc keeps a little GitHub page chrome as tiny chunks ("Skip to content", "Navigation Menu / Sign in"). They're harmless here, since they never match a question, but they're tracked as a ripdoc fix.

Sources: [RustSec advisory database](https://github.com/rustsec/advisory-db) (CC0) and [GitHub Advisory Database](https://github.com/advisories) (CC-BY 4.0). They're downloaded at run time, not stored in this repo.
