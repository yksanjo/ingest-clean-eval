#!/usr/bin/env bash
# Security advisories -> chunks -> clean -> retrieval eval.
#   ./run.sh         # with seam cleaning, saved as run "clean"
#   ./run.sh raw     # skip seam, saved as run "raw"; then: tally diff raw clean
# raw/ holds RustSec advisories (Markdown) and the matching GitHub advisory
# pages (HTML, saved as served), so most facts appear twice in two formats.
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-clean}"
mkdir -p out

echo "== ripdoc: extract and chunk raw/"
ripdoc ingest raw --include-headings -o out/chunks.jsonl

if [ "$MODE" = clean ]; then
  echo "== seam: drop repeated boilerplate and mirrored copies"
  seam dedup out/chunks.jsonl -o out/exact.jsonl
  seam dedup out/exact.jsonl --near --threshold 0.7 -o out/final.jsonl --removed out/removed-near.jsonl
else
  cp out/chunks.jsonl out/final.jsonl
fi
echo "chunks for retrieval: $(wc -l < out/final.jsonl | tr -d ' ')"

echo "== retrieve + tally"
python3 ../../retrieve.py out/final.jsonl questions.jsonl out/cases.jsonl 2
tally run eval.toml --name "$MODE" --show-failures
