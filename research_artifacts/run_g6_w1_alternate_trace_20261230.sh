#!/usr/bin/env bash
set -euo pipefail
KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$KIT_ROOT/Source"
BUILD="${EWI_BUILD_DIR:-$KIT_ROOT/build-g6-alt-trace}"
CSV="$KIT_ROOT/Inputs/XAUUSD_M15_24M.csv"
FULL_LOG="$KIT_ROOT/Inputs/full_24m_probe.log"
RESULTS="$KIT_ROOT/Results"
OUT="$RESULTS/g6_w1_alternate_trace.log"
SUMMARY="$RESULTS/g6_w1_alternate_summary.txt"
mkdir -p "$RESULTS"

cd "$KIT_ROOT"
sha256sum -c INPUTS.sha256

cmake -S "$SRC" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD" --target ew_v17014_domain -j1

g++ -std=c++17 -O2 -pthread -I"$SRC/include" \
  "$KIT_ROOT/Trace/ew_focused_root_trace.cpp" \
  "$BUILD/libew_v17014_domain.a" \
  -o "$BUILD/ew_focused_root_trace_alt"

"$BUILD/ew_focused_root_trace_alt" "$CSV" "$FULL_LOG" > "$OUT"
python3 "$KIT_ROOT/scripts/check_g6_w1_alt_candidates.py" "$OUT" | tee "$SUMMARY"
sha256sum "$OUT" "$SUMMARY" | tee "$RESULTS/RESULTS.sha256"
printf '\nTRACE_OUTPUT=%s\nSUMMARY_OUTPUT=%s\n' "$OUT" "$SUMMARY"
