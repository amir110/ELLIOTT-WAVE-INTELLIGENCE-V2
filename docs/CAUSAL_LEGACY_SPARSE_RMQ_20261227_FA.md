# Sparse-table O(1) OHLC range extrema — causal LEGACY research — 27 Dec 2026

## Branch, base, and patch preservation
- Research branch: `research/causal-legacy-sparse-rmq-20261227`, based on `research/causal-legacy-triangle-fastpath-20261227`.
- Patch: `research_artifacts/CAUSAL_LEGACY_SPARSE_RMQ_20261227.patch.gz.base64`.
- Compressed patch SHA-256: `734173c06ef5abec83fd442b7c6dfe11d0e65d56e68a921a1f974141b4889c51`; raw patch SHA-256: `3f19676298e672f4cb08155a900c497c2696549ecd3a96bdc7495bac184b09d5`.
- Official v0.2.139 package, ABI `0x00020009`, MQL5 integration, and the user's previously accepted MT5 build/runtime gate remain unchanged. No software Release or Delivery ZIP was created.
- No search limits or Elliott-rule changes were introduced.

## Change
- Replaces the segment-tree-backed inclusive OHLC range extrema query with flat max/min sparse tables.
- For an inclusive `[first,last]` interval, `floorLog2[length]` selects the largest power-of-two block; the query combines the block starting at `first` and the equally sized block ending at `last`. This is exact for idempotent max/min and answers `MaxHigh`, `MinLow`, and `WithinLimits` in O(1).
- NaN handling remains the same as the prior segment tree: NaN highs map to negative infinity and NaN lows map to positive infinity.
- No approximate query, sampling, or interval truncation. Allocation arithmetic is explicitly checked; allocation failure is not silently treated as a partial/successful index.

## Tests and 6M real-data replay
- Fresh Release configure/build succeeded. CTest: 6/6 PASS. The separately excluded `ew_v17014_foundation_tests` target was explicitly built and run: PASS.
- Foundation test now compares every interval on a 100-bar fixture against direct OHLC scanning across threshold pairs, including NaN entries.
- Real 6M observed input: 17,419 bars; SHA-256 `7aacf05de9c5d25e69e69f1de1b72283f27042e7f5c9200ab492d862dc03e70e`.
- Probe completed in 4s, exit 0, `PROBE_COMPLETE`, Search/Validation complete; snapshot 957 pivots, 123 waves, 7 validated, matching the prior 6M reference.
- Engine payload is exactly equal across all 969 non-footer output lines to both prior 6M reference logs after normalizing only the absolute set-file path and removing the existing informational line/empty trailing line. No Pivot/Wave/Root/diagnostic change was found.
- Prior 6M timings in the available optimized runs were approximately 5.09–5.17s. The 4s result is promising but only one run; do not treat as a statistically settled benchmark.

## 12M replay status
- Same 12M input: 29,429 observed bars, SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- A first local replay command was externally interrupted by the tool at 450s and produced no final Snapshot. This was not an engine-reported timeout.
- A second run is now executing under a 900s external timeout wrapper with the identical options. Its result has not yet been emitted; no claim of completion or performance improvement is made until `PROBE_COMPLETE` arrives.
- 24M has not been run with this patch. The previous branch's 24M run timed out at 900s.
- Next acceptance requirement: compare full 12M engine payload to the known 347s reference exactly; if it is identical and runtime improves, replay the 24M slice. If runtime is worse, revert this Sparse Table patch and retain the prior segment tree.

## Evidence log SHA-256
- Configure: `7c073a554036ade2f0aed0564af4ade98e661ee8c9d80cb546b4cca67ad88180`
- Release build: `9a2f52946dda8960a4e6c1d1fd19677c2408011318b52bb17f33a31a04a4de9a`
- Foundation target build: `759df4c25e5bf200bb084da9e5437d2d4246b42d15b12458d6c0fea99b561d0c`
- CTest: `73eeae80e7864afd9324f8f0f7bda05f4d081900cc87e960ad2ece40f59798a6`
- Foundation test: `a7a7bf8c5cc7c286da134f88ba2bd15964eae801296720aea574b788382c817a`
- 6M output: `ce0fcd017d7d138cdbb9f8fb4b0788e58d1b0d3ee508347d4c78d29eed113875`


## 12M sparse-table replay — complete 27 Dec 2026
- The second 12M run completed normally in 315s; exit 0; `PROBE_COMPLETE`, `success=1`, `searchComplete=1`, `validationComplete=1`, `incomplete=0`, budget stops=0.
- Input is unchanged: 29,429 observed bars, SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- Engine output matches the previous combined Triangle fastpath + VUnchecked 12M reference exactly across all 1,977 non-footer engine lines (only the runtime/footer fields are omitted from comparison). Pivot/Wave/Root diagnostics, validation counters, Phase totals and signature histograms are unchanged.
- Snapshot remains 1,955 pivots (1,951 confirmed with complete causal metadata), 217 waves, 216 completed, 19 validated, 198 provisional, one in progress; Root 17 completed / 10 validated / 7 unresolved. Root/Count acceptance remains OPEN; Targets=0 and TradeAdvisor is suppressed.
- Runtime improved from 347s to 315s (~9.2% lower). The prior reference was already 3.2% faster than the preceding optimized baseline, so cumulative reduction from 358.53s is ~12.1%. This is single-run evidence; more paired measurements are still useful.
- 6M also completed in 4s with exact payload equality against both existing 6M reference logs.
- 12M log SHA-256: `f0a773cd8090b352469d36b33d5240dcf9349f869098a0d52fec6612e2a55073`.
- Next: run the identical 24M observed-data slice under the same Sparse Table build and settings. If complete, compare structural outputs and continue Count/Root/context lineage review. 24M has not yet been rerun with this patch.


## 24M sparse-table replay — external timeout (27 Dec 2026)
- The exact 24M input was run using the Sparse Table build and the same LEGACY 90-day causal / Parent-scoped Child settings as the completed 12M run.
- Input: 52,982 observed bars, SHA-256 `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`.
- At 900s the external wrapper terminated the run: `WALL_SECONDS=900`, `PROBE_EXIT_CODE=124`; CPU was ~99.9%; last measured RSS ~151,192 KB. The output contains only the initial market-structure-only line plus timeout footer; there is no `SNAPSHOT` and no `PROBE_COMPLETE`.
- Log SHA-256: `8f69af5189393bd8fed6465cfdfab86d884333231abe10c6066ebb9c45f1b276`. No 24M process remains active.
- This is `INCOMPLETE_TIMEOUT`, not a structural rejection. The 12M sparse-table result remains valid and exactly matches the previous build across all 1,977 engine lines; runtime 315s vs 347s (~9.2% faster). 6M output is also exact.
- Do not retry the same 24M binary unchanged. Next step: repeat instrumentation / function profiling on the **Sparse Table + Triangle terminal fast path + VUnchecked** build, because the previous function profile predates Sparse Table and its range-query cost reductions. Prioritize remaining `MergeSwingLedger` / `FindIndexTimeSide`, `ImpulseFromW1`, resolver request fan-out, and validation; use bounded diagnostic sampling only.
- Any further optimization must preserve the exact 12M engine payload, diagnostics and resource policy before another 24M replay. Root/Count acceptance remains OPEN; Targets=0, TradeAdvisor suppressed. No change to official v0.2.139, ABI `0x00020009`, MQL5 or MT5 integration.
