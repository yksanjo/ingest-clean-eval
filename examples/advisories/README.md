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
ripdoc: 15 files → 180 chunks (~17244 tokens) in 0.01s · 0 failed · 0 empty
seam: 180 records · 25 duplicates removed (13.9%, exact) · 155 kept
seam: 155 records · 16 duplicates removed (10.3%, near (threshold 0.7)) · 139 kept
```

- **ripdoc** drops GitHub's page chrome (site header, skip link, navigation) and turns each page into small, labelled chunks. "Affected versions", "Patched versions", "Severity" and "CVE ID" each become their own chunk, with the advisory title as the breadcrumb, e.g. `crossbeam-channel Vulnerable to Double Free on Drop > Patched versions` → `0.5.15`.
- **seam** drops 41 of 180 chunks (23%). Exact dedup removes the CVSS and EPSS explainers that GitHub repeats word for word on every page. Near dedup removes their slightly different variants, plus five RustSec descriptions that GitHub mirrors with small edits.
- **tally** asks 13 questions with known answers (patched versions, affected ranges, CVE IDs, severity, a replacement crate). Both runs score 13/13: the cleaned index is a quarter smaller and loses no answers.

## The miss the eval caught

The first version of `retrieve.py` had no stemming, and `deno-patched` failed: the answer chunk existed (`... > Patched versions` → `2.2.5`), but "patches" didn't match "patched", so two Deno title chunks outranked it. Adding crude suffix stripping took it to 13/13, and re-running the main demo confirmed nothing else moved. That's the workflow tally is for: change the retriever, then diff the runs.

Sources: [RustSec advisory database](https://github.com/rustsec/advisory-db) (CC0) and [GitHub Advisory Database](https://github.com/advisories) (CC-BY 4.0). They're downloaded at run time, not stored in this repo.
