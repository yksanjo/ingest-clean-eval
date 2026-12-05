#!/usr/bin/env bash
# Download the advisories into raw/: RustSec entries (Markdown, CC0) and the
# matching GitHub Advisory Database pages (HTML, CC-BY 4.0), as served.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p raw
RUSTSEC=(
  ammonia/RUSTSEC-2025-0071 crossbeam-channel/RUSTSEC-2025-0024 capnp/RUSTSEC-2025-0143
  astral-tokio-tar/RUSTSEC-2025-0110 deno/RUSTSEC-2025-0138 alloy-dyn-abi/RUSTSEC-2025-0073
  below/RUSTSEC-2025-0149 adler/RUSTSEC-2025-0056
)
GHSA=(
  GHSA-mm7x-qfjj-5g2c GHSA-pg9f-39pc-qf8g GHSA-5w5r-mf82-595p GHSA-j5gw-2vrg-8fgx
  GHSA-8vxj-4cph-c596 GHSA-pgp9-98jm-wwq2 GHSA-9mc5-7qhg-fp3w
)
for a in "${RUSTSEC[@]}"; do
  curl -sfL "https://raw.githubusercontent.com/rustsec/advisory-db/main/crates/$a.md" -o "raw/$(basename "$a").md"
done
for g in "${GHSA[@]}"; do
  curl -sfL "https://github.com/advisories/$g" -o "raw/$g.html"
  sleep 1
done
echo "raw/: $(ls raw | wc -l | tr -d ' ') files"
