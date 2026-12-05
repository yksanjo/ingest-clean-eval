# ingest → clean → eval

Three small Rust tools, each with a CLI and a Python package, that cover the data path of an LLM or RAG pipeline:

| tool | job | install |
|---|---|---|
| [**ripdoc**](https://github.com/yksanjo/ripdoc) | Extract PDF, DOCX, HTML, Markdown and text, and split it into structure-aware chunks (heading breadcrumbs, token limits) as JSONL | `pip install ripdoc-rag` · `cargo install ripdoc-cli` |
| [**seam**](https://github.com/yksanjo/seam) | Clean JSONL: JSON Schema validation, exact and MinHash near-duplicate removal, token counts and filters | `pip install seam-data` · `cargo install seam-data` |
| [**tally**](https://github.com/yksanjo/tally) | Run evals with a completion cache and per-case diffs, so you see which cases regressed and re-scoring is free | `pip install tally-evals` · `cargo install tally-evals` |

They share one format, JSON Lines, so you can pipe them into each other or swap any one for your own tool.

## The demo

`docs/` holds a small help center for a fictional sensor, made messy on purpose: an old draft that nearly duplicates the setup guide, a contact blurb repeated on every page, and one HTML page with a nav bar and footer. `questions.jsonl` has 12 support questions with known answers.

```bash
./run.sh            # 512-token chunks
./run.sh 24 small   # 24-token chunks, saved as run "small"
tally diff kestrel-rag small
```

```text
== 1. ripdoc: extract and chunk docs/ (pdf, docx, html, md, txt)
ripdoc: 4 files → 17 chunks (~902 tokens) in 0.00s
== 2. seam: validate, drop exact and near duplicates, cap chunk size
seam: 17 records · 17 valid · 0 invalid
seam: 17 records · 5 duplicates removed (29.4%, exact) · 12 kept
seam: 12 records · 2 duplicates removed (16.7%, near (threshold 0.5)) · 10 kept
== 3. retrieve: questions + chunks -> eval cases
== 4. tally: eval, cached and saved for diffing
kestrel-rag · echo
  pass rate  100.0%  (12/12 passed, 0 errors)
```

Shrinking the chunks breaks retrieval, and the diff shows which cases broke and why:

```text
pass rate 100.0% → 66.7% (-33.3 pts)
4 regressions · 0 fixes · 0 still failing · 8 unchanged passing · 12 outputs changed

REGRESSED pairing-range
  before: Context: Kestrel K2 Setup Guide > Pairing Hold the button for 5 seconds until the ring light pulses …
  after:  Context: Kestrel K2 Setup Guide > Pairing Pairing uses Bluetooth Low Energy --- Kestrel K2 Setup Gui…
  ✗ answer_in_context: missing "30 meters"
```

The fact got separated from its subject: "Pairing uses Bluetooth Low Energy" | "and works from up to 30 meters away." The second chunk shares no words with the question, so retrieval never finds it.

### What each step does

1. **`ripdoc ingest`** walks `docs/` and writes one JSON chunk per line with `source`, `heading_path`, `text` and `n_tokens`. HTML navigation and footers are dropped.
2. **`seam validate`** checks every chunk against `chunk.schema.json`. **`seam dedup`** removes exact repeats, then near-duplicates by MinHash. **`seam tokens --max`** caps chunk size.
3. **`retrieve.py`** is a 30-line keyword retriever, standing in for whatever you actually use (BM25, embeddings). It writes tally cases with the retrieved context in `vars.context`.
4. **`tally run`** scores each case. The config uses the `echo` provider, which returns the prompt itself, so the eval asks a narrower question: *did the answer survive extraction, cleaning and retrieval?* That runs offline with no API key. To test real answers, change `[provider]` in `eval.toml` to `anthropic` or `openai`. Completions are cached, so after the first run, changes to scorers or expected answers re-score for free.

## More examples

- [`examples/advisories`](examples/advisories): real security advisories from RustSec and GitHub (Markdown plus full HTML pages). seam removes a quarter of the chunks as boilerplate and mirrors, and no answer is lost.

## Run it

Needs `ripdoc`, `seam` and `tally` on your PATH (see the install column above, or download binaries from each repo's releases) and Python 3 for `retrieve.py`.

## License

MIT OR Apache-2.0
