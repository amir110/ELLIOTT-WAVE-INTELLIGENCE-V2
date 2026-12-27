# Causal LEGACY profiling and semantics-preserving optimization — 27 Dec 2026

## Scope and preservation
- Research-only branch: `research/causal-legacy-profile-20261227`, based on `research/causal-legacy-child-20261227`.
- The official v0.2.139 package, ABI `0x00020009`, MQL5 integration, and the user's previously accepted MT5 gate are unchanged.
- This is not a new software release. No candidate/resource limits were introduced; Anchor/Candidate/Sub-test limits remain unlimited as before.
- Apply after the causal LEGACY patch and the Parent-scoped Child Swing cache patch on the v0.2.139 base.
- The complete optimization/profiling patch is stored as base64-encoded gzip at `research_artifacts/CAUSAL_LEGACY_PROFILE_OPTIMIZATIONS_20261227.patch.gz.base64`. Decode with `base64 -d <file> > profile.patch.gz`, then `gzip -dc profile.patch.gz > profile.patch`, then `patch --dry-run -p1 < profile.patch` before applying.

## What the patch changes
1. Moves the small `CEWCountEvaluator::V` accessor inline without changing its bounds checks or shared/inline/overflow value selection.
2. Adds `CEWRangeExtremaIndex::WithinLimits`, combining the inclusive MaxHigh and MinLow segment-tree traversals into one traversal. It may stop early only when a running maximum already exceeds the high limit or running minimum is already below the low limit. The foundation test compares it with the original separate predicates over all fixture intervals and a grid of limits.
3. Reads the const Pivot Ledger record view directly when computing the cache fingerprint instead of copying each record through `TryGet`.
4. Resolves the Pivot Ledger `(extremeTime, side)` once in `MergeSwingLedger` and passes the known index to the merge path. Confirmed-pivot calibration metadata remains immutable; a defensive index check retains a fallback lookup.
5. Adds opt-in profiling zones behind the `EW_CAUSAL_PROFILE` compile definition. It reports cumulative calls/timing for child swing construction, resolver, search, chain and hierarchy, plus cache and validation counters. Profiling is not compiled into the ordinary Release build.

## Diagnostic evidence
- The previous 12M slice is retained unchanged: 29,429 rows, SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- At the 50-second profiling sample on 12M: child cache 2,401,237 hits / 8,613 misses; `ResolveSubOptions` 955,126 calls; `ResolveSubRequest` 58,908,957 calls; `SearchMode` 2,566,582 calls; 0 validation-budget stops. The sampled log had not reached `HIERARCHY_DETECT`, so the dominant cost is still in candidate resolution/search before the hierarchy stage.
- A function-level gprof sample on the earlier profile build ranked `FindIndexTimeSide`, `TryGet`, `LegsConsistent`, range extrema queries, cache fingerprinting and `MergeSwingLedger` among its largest self-time contributors. These are diagnostic samples, not complete-run timings.

## Reproducibility checks completed
- The complete patch passed `patch --dry-run` and applied cleanly to a fresh copy of the causal + child-cache source tree.
- Fresh ordinary CMake Release configure/build passed; `ew_target_coverage_probe` was built separately.
- CTest: 6/6 PASS.
- For the same 6M window, normalized output matches exactly across 969 lines after normalizing only the absolute `setFile` path. Pivot/wave/root diagnostics are unchanged.
- Recorded wall time: baseline 15.63s; optimized runs 5.17s, 5.18s, and 5.09s in the available runs. This is promising but still a small sample; do not treat it as a stable benchmark until reversed-order repetitions are completed.

## 12M acceptance status at report creation
- A fresh ordinary Release build from the clean replay tree is running the identical 12M slice with the original options and no time/resource caps.
- It is not accepted unless it ends with `PROBE_COMPLETE`, `searchComplete=1`, and `incomplete=0`. The final wall-time and structure comparison must be appended after the process finishes.
- The 24M final run remains deferred until the 12M result is known.
- Root/Count remains unaccepted unless all selected Root legs validate and context stability/fingerprint conditions are satisfied. This profiling patch does not change those acceptance criteria.


## 12M optimized replay — completed 27 Dec 2026
- The fresh ordinary Release build (no profiling instrumentation) completed the identical 12M input after `358.53s`; exit code 0; CPU 99%; peak RSS 85,564 KB.
- Input remains 29,429 observed bars, SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`. Options and the 90-day causal calibration/Parent-scoped Child policy are unchanged; `maxAnchors=0`, `maxCandidatesPerLeg=0`, `maxSubTests=0`.
- Final status: `PROBE_COMPLETE`, `success=1`, `searchComplete=1`, `validationComplete=1`, `incomplete=0`, budget stops=0.
- Snapshot: 1,955 pivots (1,951 confirmed with complete causal profile metadata), 217 waves, 216 completed, 19 validated, 198 provisional, one in progress. Targets=0 and TradeAdvisor remains explicitly suppressed; this is structural-only evidence.
- Selected Root: 17 completed legs, 10 validated, 7 unresolved. Root details: G1 W1–W5 all validated; G2 A/C/E unresolved; G3 A/B/C validated; G4 A/B/C unresolved (SHORT/NO_CANDIDATE); G5 W1 unresolved. `rootVerificationStatus=ATTEMPT_RESULT_NOT_SELECTED` still means the refinement attempt did not replace the selected Root. Root/Count acceptance is therefore OPEN.
- Previous cached 12M run timed out at 900.006s. This optimized replay now completes in 358.53s: a successful computational completion, but not proof that Root/Count is accepted.
- Full local output log SHA-256: `dd77b9781a543fddcb498369fb067810243edd88f995139ece1edbd8a9faab32`.
- Clean replay source passed CMake Release build, separately built `ew_target_coverage_probe`, and CTest `6/6 PASS`. Patch SHA-256 (raw): `219ff272dbcc5f6a29f65ac4ee4928d633fa3b2623990e0b8fdff8f093452398`; gzip SHA-256: `a3159095ac434b52ccce6c991d5a1ae3b486eec02007649297fc8710118294dc`.
- Next gate: build the 24M observed-data slice and run the same Release probe. Then review Count lineage and Root unresolved legs across context expansions; no trading authorization follows from this structural probe.


## 24M slice reproducibility — prepared 27 Dec 2026
- Extracted from the same five-year observed HF M15 source and the same fixed snapshot `2026-05-18T00:00:00Z`; analysis start `2024-05-18T00:00:00Z`, 90-day warm-up start `2024-02-18T00:00:00Z`.
- 52,982 observed rows; first bar `2024-02-18T23:00:00Z`; last bar `2026-05-18T00:00:00Z`; 579 observed gaps >45m; largest gap 263,700s.
- SHA-256 `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`, exactly matching the already-recorded 24M slice hash. No synthetic bars, interpolation, resampling, or gap-fill.
- The final 24M engine execution is the next stage and has not yet been accepted.


## 24M optimized replay — external timeout (27 Dec 2026)
- The same ordinary Release probe with the same causal 90D/Parent-scoped Child settings ran on the exact prepared 24M slice for 900.00s and was terminated by the external timeout wrapper: exit code 124; CPU 99%; peak RSS 140,200 KB.
- Input: 52,982 observed bars; SHA-256 `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`. It matches the already documented prepared slice. No synthetic data, resampling, interpolation, or gap-fill.
- Output contains only the initial market-structure-only message and timeout footer. No `SNAPSHOT`, no `PROBE_COMPLETE`, and no completed Root/Count evidence were emitted. This is `INCOMPLETE_TIMEOUT`, not a structural rejection and not an accepted result.
- The probe process is confirmed terminated; no active 24M process remains. Output log SHA-256 `5e46a2ab1aa8f5931565bcaa84999d451b2025a3bd5a5d1c96e75f794bd93184`.
- Do not rerun this 24M binary unchanged. Continue with the dominant 12M diagnostic: `SIDEWAYS_TRIANGLE_PROBE` made 368,956,201 requests, including 365,799,535 terminal accepts; this resolver call is inside nested W1/W2/W3/W4 enumeration. Evaluate safe deduplication keyed by swing pair **and Pivot Ledger revision**, because the resolver can mutate the shared ledger. Any optimization must preserve exact status/quality and must re-evaluate after a ledger revision change.
- After implementing and testing this cache, first rerun the 12M slice for exact structural signature comparison, then run the same 24M slice. The previously completed 12M result (358.53s) remains valid and separately recorded. Root/Count acceptance remains OPEN.
