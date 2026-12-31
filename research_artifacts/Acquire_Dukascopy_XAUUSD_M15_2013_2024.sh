#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/data"
if [[ "$#" -gt 0 ]]; then OUT="$1"; fi
RAW="$OUT/raw_years"
CACHE="$OUT/.dukascopy_cache"
mkdir -p "$RAW" "$CACHE"
command -v node >/dev/null 2>&1 || { echo "ERROR: Node.js 20+ is required." >&2; exit 2; }
command -v npx >/dev/null 2>&1 || { echo "ERROR: npx is required." >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: python3 is required." >&2; exit 2; }
NODE_MAJOR="$(node -p 'Number(process.versions.node.split(".")[0])')"
if (( NODE_MAJOR < 20 )); then
  echo "ERROR: Node.js 20+ required; found $(node --version)." >&2
  exit 2
fi
echo "Node: $(node --version)"
echo "Dataset: XAUUSD M15 BID, 2013-01-01 through 2024-12-31 (UTC)"
echo "Output: $OUT"
for year in $(seq 2013 2024); do
  next=$((year + 1))
  from="$year-01-01"
  to="$next-01-01"
  name="XAUUSD_M15_BID_$year"
  file="$RAW/$name.csv"
  if [[ -s "$file" ]]; then
    echo "[KEEP] $file already exists; remove it to force re-download."
    continue
  fi
  echo "[DOWNLOAD] $year: $from <= timestamp < $to"
  npx --yes dukascopy-node@1.52.0 \
    -i xauusd -from "$from" -to "$to" \
    -t m15 -p bid -f csv -v \
    --directory "$RAW" --file-name "$name" \
    --cache --cache-path "$CACHE" \
    --retries 3 --batch-pause 2000
  [[ -s "$file" ]] || { echo "ERROR: expected output missing: $file" >&2; exit 3; }
done
python3 "$ROOT/Validate-Dukascopy-XAUUSD-M15.py" "$RAW" "$OUT"
echo "DONE: validation report and canonical CSV are in $OUT"