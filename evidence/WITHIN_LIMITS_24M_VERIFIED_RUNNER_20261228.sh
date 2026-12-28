#!/usr/bin/env bash
set -euo pipefail
# Args: 12m_log probe_binary canonical_24m_csv preset_file metadata_file output_log
LOG12="$1"; PROBE="$2"; INPUT="$3"; PRESET="$4"; META="$5"; LOG="$6"
EXPECTED_ENGINE_SHA="fa0d267910db49e90ff0d95858839a7f84d71c79e7c3d88e80e2cd32ff6ff49b"
EXPECTED_INPUT_SHA="2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff"
FILTER='^(SNAPSHOT|WAVE|PIVOT_CALIBRATION_SUMMARY|PIVOT_CALIBRATION|ENGINE_SUMMARY|PROBE_COMPLETE) '
for f in "$LOG12" "$PROBE" "$INPUT" "$PRESET" "$META"; do [[ -f "$f" ]] || { echo "GATE_FAIL: missing $f"; exit 2; }; done
[[ -x "$PROBE" ]] || { echo "GATE_FAIL: probe is not executable"; exit 2; }
INPUT_SHA="$(sha256sum "$INPUT" | awk '{print $1}')"
[[ "$INPUT_SHA" == "$EXPECTED_INPUT_SHA" ]] || { echo "GATE_FAIL: wrong input SHA $INPUT_SHA"; exit 3; }
ENGINE_SHA="$(grep -E "$FILTER" "$LOG12" | sha256sum | awk '{print $1}')"
ENGINE_LINES="$(grep -Ec "$FILTER" "$LOG12")"
[[ "$ENGINE_LINES" == "1975" ]] || { echo "GATE_FAIL: 12M engine lines $ENGINE_LINES"; exit 4; }
[[ "$ENGINE_SHA" == "$EXPECTED_ENGINE_SHA" ]] || { echo "GATE_FAIL: 12M engine SHA $ENGINE_SHA"; exit 5; }
echo "GATE_PASS: 12M Engine payload and canonical 24M CSV verified"
HERE="$(cd "$(dirname "$0")" && pwd)"
"$HERE/run_probe.sh" "$LOG" "$PROBE" "$INPUT" --timeframe 15 --symbol XAUUSD_HF_PUBLIC --point 0.001 --digits 3 --meta "$META" --set-file "$PRESET" --method LEGACY --final-only --market-structure-only --max-sub-tests 0 --causal-legacy-calibration-days 90 --min-swing-bars 2.5
