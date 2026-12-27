# Causal LEGACY Top/Child research patch

Branch: `research/causal-legacy-child-20261227`

This is a research-only patch against the official v0.2.139 source tree. It does not modify the official release, ABI 0x00020009, MQL5 host, or delivery ZIP.

## Included files
- `CAUSAL_LEGACY_CHILD_20261227.patch.gz` — complete unified patch (13 source/test/tool/script files).
- `docs/CAUSAL_LEGACY_CHILD_20261227_FA.md` — Persian implementation and test report.
- `evidence/ctest_causal_final3.log` — CTest result.
- `evidence/SHA256SUMS_CAUSAL_20261227.txt` — initial implementation/test hashes. The final patch and matrix hashes are recorded in the report/worklog.

## Reconstruct and apply
Extract the exact official migration ZIP (SHA-256 below), then from its `CPP_Migration_v1.70.14` folder:
```bash
gzip -dc CAUSAL_LEGACY_CHILD_20261227.patch.gz > CAUSAL_LEGACY_CHILD_20261227.patch
patch --dry-run -p1 < CAUSAL_LEGACY_CHILD_20261227.patch
patch -p1 < CAUSAL_LEGACY_CHILD_20261227.patch
```

Official base ZIP SHA-256:
`bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`

## Build and tests
```bash
cmake -S . -B build-causal -DCMAKE_BUILD_TYPE=Release
cmake --build build-causal --parallel 2
ctest --test-dir build-causal --output-on-failure
```
The six tests include the five unchanged baseline tests plus `ew_legacy_causal_calibration_tests`. The latter uses an 82-row observed XAUUSD/D1 fixture and a 20-day test profile solely to exercise the contract (no-lookahead, overlap stability, shared Top/Child statistics, confirmation freeze, and Preview metadata exclusion). It is not market acceptance.

## Real-data matrix
The included CLI accepts:
- `--causal-legacy-calibration-days 90`
- `--min-swing-bars 2.5`

The Python runner `scripts/run_causal_legacy_context_matrix.py` is project-root-relative. It expects the observed CSV and metadata at:
`hf_five_year_inputs/inputs/XAUUSD_M15_HF_TICK_UTC.csv` and `hf_five_year_inputs/inputs/XAUUSD_M15_HF_TICK_UTC.meta.txt`.
Place the public Hugging Face dataset snapshot files there after verifying their recorded hashes, build the `ew_target_coverage_probe` target, then run:
```bash
python scripts/run_causal_legacy_context_matrix.py
```
The runner creates 6M/12M/24M fixed-end slices with 90 days of pre-roll, uses the same 2026-05-18T00:00:00Z snapshot, does not resample/interpolate/fill gaps, and suppresses trade output (structure-only research).

## Status
Code-contract tests pass, but the rolling causal patch is not production-accepted until Root and Parent/Child Count lineage is resolved and stable across context extensions. No ABI/MQL host integration, ATR/MDF migration, Release ZIP, or new MT5 gate is included. See the report and `PROJECT_WORKLOG.md` for current real-market outcomes.
