# Causal LEGACY child merge revision cache — 2026-12-28

## Change
The child swing builder cache was already serving repeated requests, but each cache hit still passed the same swing vector through `MergeSwingLedger`. This patch tracks the exact Pivot Ledger revision under which each child request's canonical merged vector was produced. A repeated request may bypass the merge only when its request key matches and the global Pivot Ledger revision is unchanged. Any ledger mutation forces a fresh merge. Diagnostic trace mode continues to execute the original merge path. No candidate, anchor, degree, validation, search order, or Elliott rule is removed or capped.

## Build and tests
- Full Release build completed for all configured targets (11/11 in this build tree).
- CTest: 6/6 PASS.
- Foundation tests: PASS.
- Patch dry-run against a clean v0.2.139 + six accepted patches + High-first baseline: PASS.
- New Probe binary SHA-256: `d0d9b137a31b29713791fbfc77b63d4917db7dbc7c1918f35b2cb8a7d12856a`.

## Exact-output 12M
- Input: 29,429 rows; SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- Duration: 504.150s; Exit=0; `PROBE_COMPLETE`; Search/Validation complete; `incomplete=0`.
- Raw log SHA-256 `6cb00546ede32027c5a5e14159a90ed62ee8c30bf26b67db6be77ed10da0062c`; 735,824 bytes / 1,978 lines.
- Raw log is byte-identical to the accepted 12M confirmatory reference. Engine payload: 1,975 lines; SHA-256 `fa0d267910db49e90ff0d95858839a7f84d71c79e7c3d88e80e2cd32ff6ff49b`.
- Runtime was 3.73% below the earlier 523.674s confirmatory run. This is a single unpaired comparison, so performance gain is indicative only and is not yet accepted as a paired benchmark.

## Fresh 24M profile
- Same 52,982-row canonical 24M input; profile sample wall time approximately 70.149s.
- Before this patch, `MergeSwingLedger` appeared 1,838,142 times in the comparable High-first 24M sample. After this patch, the profile reports 36,580 calls, approximately 98.01% fewer. Its self share fell to 0.39% in the new sample.
- `MergeCachedSubSwingLedger` was called 2,087,009 times; `BuildSubSwings` was called 2,087,009 times. The next hotspots now include `CEWSubResolver::Resolve` (9.09%), `FindFiveLeg` (6.47%), `LegsConsistent` (4.96%), `SearchModeOnSwings` (4.96%), `Quality` (4.02%), and `EWFib_Pick` (3.63%).

## 24M acceptance result
- A fresh full 24M replay with this patch still reached the 900-second external timeout: 900.021s, Exit=124, no `SNAPSHOT` or `PROBE_COMPLETE`.
- Status remains `INCOMPLETE_TIMEOUT`, not structural rejection. The raw log is the same 99-byte timeout-only output (SHA-256 `1511e276053892ddf4c9b8b218e546637cad6a84931d1bb7b7d9fcbe38e07df0`).

## Decision
Keep this revision-aware merge reuse in the research workstream because it is output-identical on 12M and materially reduces redundant ledger merge calls. Do not mark its performance acceptance complete until a paired benchmark is available; do not promote it to Production yet. The next optimization investigation should target the now-dominant resolver/search paths, especially the repeated range scan in `CEWSubResolver::Resolve`, using the existing sparse range-extrema index without changing semantics.
