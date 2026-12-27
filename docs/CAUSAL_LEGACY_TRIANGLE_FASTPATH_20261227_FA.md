# Causal LEGACY terminal Triangle fast path + checked-index hot accessor removal — 27 Dec 2026

## Branch, base, and preservation
- Research branch: `research/causal-legacy-triangle-fastpath-20261227`, based on `research/causal-legacy-profile-20261227`.
- Complete patch stored at `research_artifacts/CAUSAL_LEGACY_TRIANGLE_FASTPATH_V_UNCHECKED_20261227.patch.gz.base64`.
- SHA-256 of compressed patch: `86da252993edb20791dd0af02f26e4fb2adc1414dbac5ee75218ebd3ac09c1f8`; raw patch SHA-256: `85c61071fa12d6318548611cc1051179c6413971aad78f76fdd12c4e661f0b95`; base64 Git file content SHA-256 (local source representation): `e184b8288c4e611006a2ece2c994d9fe86c6ab2d78d4f01b3f100e68d5e1df76`.
- The official v0.2.139 package, ABI `0x00020009`, MQL5 integration, and the user's previously accepted MT5 build/runtime gate remain unchanged. No software Release or Delivery ZIP was created.
- No Anchor, Candidate, Sub-test, or other search cap was added. Elliott rules and search ordering were not intentionally changed.

## Changes in this patch
1. **Terminal Triangle resolver fast path** in `src/ew_analysis_engine.cpp`: for the exact fixed terminal-depth raw Triangle probe signature, return the existing deterministic `status=1, quality=0` result without entering the generic `ResolveSubRequest` path. The path does not compute/consult a Pivot Ledger fingerprint and does not mutate the ledger. All diagnostic counters and terminal signature histogram entries are preserved through batch aggregation. Nonterminal/other requests continue through the existing resolver path unchanged.
2. **Proven-index Swing value access**: add `VUnchecked(size_t)`, then use it only after index validity/bounds have been established by the surrounding path. Applied in selected hot paths within `ew_impulse_search.cpp`, `ew_pattern_search.cpp`, and `ew_count_evaluator.cpp`. Guarded paths retain ordinary `V()`.
3. **Tests**: add parity checks for checked vs unchecked access for every valid fixture swing in both ordinary local-value storage and shared oriented-value storage. The new foundation test target was explicitly built and executed separately (it is excluded from the default CTest set).

## Exact 12M real-data replay
- Input: 29,429 observed M15 rows, SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`; same fixed snapshot, 90-day causal calibration, Parent-scoped Child, and same unlimited resource settings as the previous completed run.
- Runtime: approximately 347 seconds (`WALL_SECONDS=347`); exit code 0; `PROBE_COMPLETE`, `success=1`, `searchComplete=1`, `validationComplete=1`, `incomplete=0`; budget stops=0.
- Exact payload comparison (excluding only wall/CPU/RSS/exit footer lines): all 1,979 engine-output lines match the earlier optimized 12M result and terminal-fast-path-only result exactly. Snapshot, Root, Validation summary, all Phase counters and terminal signature histogram are unchanged.
- Snapshot: 1,955 pivots (1,951 confirmed with complete causal metadata), 217 waves, 216 completed, 19 validated, 198 provisional, one in progress.
- Selected Root: 17 completed legs, 10 validated, 7 unresolved. G2 A/C/E unresolved; G4 A/B/C unresolved (SHORT/NO_CANDIDATE); G5 W1 unresolved. `ATTEMPT_RESULT_NOT_SELECTED` is still the second refinement attempt status, not absence of a selected Root. Count acceptance remains OPEN. Targets=0 and TradeAdvisor is intentionally suppressed; this is structure-only output.
- Comparison: original optimized profile branch 358.53s; terminal fast path alone 352.11s (~1.8% reduction); terminal fast path + VUnchecked 347s (~3.2% below the original optimized run, ~1.45% below terminal-only). These are single-run timings at whole-second precision, not a statistically established benchmark.

## Independent clean replay verification
- Patch was replayed on a fresh extracted source tree: `patch --dry-run` and application both passed; changed files matched the working tree.
- Fresh CMake Release configure/build succeeded; `ew_target_coverage_probe` was built; CTest `6/6 PASS`.
- The excluded `ew_v17014_foundation_tests` target was explicitly built and run: `PASS: v1.70.14 domain foundation tests`.
- Evidence log SHA-256:
  - configure: `b5d39ea973043fa159b0bf213477ff487aac13c12b6c19fa1cde81ed7501f1d7`
  - Release build: `154b7137a56d84fc988c739ae5620a6ebe87286a1a71640c8c831c0bf1f0c580`
  - CTest: `0c5a904c3e7cdceef705738f3a4e6311ac8716eb6be51b1616740b31dbed1cf7`
  - Foundation target build: `759df4c25e5bf200bb084da9e5437d2d4246b42d15b12458d6c0fea99b561d0c`
  - Foundation test: `a7a7bf8c5cc7c286da134f88ba2bd15964eae801296720aea574b788382c817a`
  - Patch dry-run: `bcd760b7c756a731bbf09683f8fc213b4e6393f9cb82144a2d856fd480b277d3`
  - Patch apply: `05630fba7ce9004f61513cf590737f8e4ed05df2fdb9b90322da39f5f718cda2`
- 12M output log SHA-256: `333aabdf90d7764ccb43c14a9c9c11b73d62d4a86ceebee6e56ec79221a37dbf`.

## Current status and next action
- The 24M slice (52,982 observed rows, SHA-256 `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`) timed out at the external 900s boundary on the previous optimized branch. No snapshot was produced. Do not treat it as accepted or rejected structurally.
- The combined fast path improves 12M only modestly (~3.2%). It is a verified semantics-preserving improvement, but not enough evidence to launch another long 24M run blindly.
- Next: profile the current combined build, identify the next dominant function and repeated work, and implement only a bounded, correctness-proven optimization. After proving exact output invariance on the 12M reference, retry the same 24M slice. Then resolve Root/Count lineage and context stability before entering target/geometry acceptance.
