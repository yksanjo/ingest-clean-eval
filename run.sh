#!/usr/bin/env bash
# ingest -> clean -> eval, end to end. Needs: ripdoc, seam, tally on PATH, python3.
#   ./run.sh            # default chunking (512 tokens)
#   ./run.sh 48 small   # tiny chunks, saved as run "small"; then: tally diff kestrel-rag small
set -euo pipefail
cd "$(dirname "$0")"
MAX_TOKENS="${1:-512}"
NAME="${2:-kestrel-rag}"
mkdir -p out

echo "== 1. ripdoc: extract and chunk docs/ (pdf, docx, html, md, txt)"
ripdoc ingest docs --max-tokens "$MAX_TOKENS" --overlap 0 --include-headings -o out/chunks.jsonl

echo "== 2. seam: validate, drop exact and near duplicates, cap chunk size"
seam validate out/chunks.jsonl --schema chunk.schema.json --show 5 \
  || echo "   (warning only here; in CI, let a failed validation stop the build)"
seam dedup out/chunks.jsonl -o out/exact.jsonl --removed out/removed-exact.jsonl
seam dedup out/exact.jsonl --near --ngram 2 --threshold 0.5 -o out/clean.jsonl --removed out/removed-near.jsonl
seam tokens out/clean.jsonl --max 600 -o out/final.jsonl
echo "chunks: $(wc -l < out/chunks.jsonl) extracted -> $(wc -l < out/exact.jsonl) after exact dedup -> $(wc -l < out/final.jsonl) after near dedup"

echo "== 3. retrieve: questions + chunks -> eval cases"
python3 retrieve.py out/final.jsonl questions.jsonl out/cases.jsonl 2

echo "== 4. tally: eval, cached and saved for diffing"
tally run eval.toml --name "$NAME" --show-failures
