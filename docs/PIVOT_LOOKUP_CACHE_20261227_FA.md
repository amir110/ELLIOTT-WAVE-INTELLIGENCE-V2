# Pivot Ledger positive lookup cache — causal LEGACY scale-up research — 27 Dec 2026

## Branch, base, and patch
- Research branch: `research/causal-legacy-pivot-lookup-cache-20261227`, based on `research/causal-legacy-sparse-rmq-20261227`.
- Patch: `research_artifacts/PIVOT_LOOKUP_CACHE_20261227.patch`.
- Local raw patch SHA-256: `9b729c60d5dcb6c9b6ab54c06f8043fd4be0b5d6a1a6eb26cd664b1ee0237e4e`; 185 diff lines.
- This is research-only. Official package v0.2.139, ABI `0x00020009`, MQL5/MT5 integration and user's prior accepted MT5 build/runtime gate remain unchanged. No software Release or Delivery ZIP was created.
- No Anchor/Candidate/Sub-test cap, Elliott-rule change, reduced degree scope or search-order change was made.

## Why this cache
- On the current Sparse Table + Triangle terminal fast path + VUnchecked build, function profiling ranked `FindIndexTimeSide` as a hot path: about 10.7M calls in the sampled run, nearly all from repeated `MergeSwingLedger` lookup paths.
- Child Swing construction/cache was no longer dominant (>99% cache hit in the profiling sample). The cache below targets only repeated ledger index resolution and stores no swing, validation, ranking, or structural result.

## Implementation
- Adds a 4,096-slot direct-mapped, positive-only cache keyed by the exact `(datetime, side)`.
- Uses SplitMix64 over the full timestamp (plus side separation) before selecting a slot; this avoids the pathological aliasing that would result from masking low bits of regularly spaced M15 timestamps.
- Exact time and side are rechecked on every hit; a slot collision can only cause a miss, never a false index.
- Only successful nonnegative index resolutions are cached. Negative lookups are not cached, so a later insert is immediately visible.
- Vector indices are stable under append-only insertion. The corresponding entry is stored when a pivot is inserted. `Reset` and any effective `PruneBefore` clear all cache slots because pruning compacts vector indices. If PruneBefore removes nothing, indices are unchanged and the cache remains valid.
- Provisional pivot price updates and confirmation metadata do not change the immutable `(time, side) -> index` identity; confirmed geometry remains immutable.
- The cache is a fixed per-ledger array; it adds no dynamic allocation to the hot lookup path.

## Correctness tests
- A missing lookup before insertion must not poison later lookup.
- The test searches for two distinct same-side keys that collide under the exact 4,096-slot SplitMix hash, inserts both, and proves both resolve to their correct indexes.
- Append-only insertion preserves prior indexes.
- Effective PruneBefore shifts indices and clears the cache; subsequent lookups resolve the rebuilt map indexes.
- Reset clears cache and index state.
- Fresh full Release build passed; CTest `6/6 PASS`; explicit `ew_v17014_foundation_tests` passed.
- Clean patch chain was replayed on an extraction of official v0.2.139; all five prior patches applied in order. This new cache was then added on top and the full build/tests above passed.

## Same-input 12M comparison
- Input: 29,429 observed M15 rows; SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`; same fixed snapshot `2026-05-18T00:00:00Z`, 90-day warm-up, Parent-scoped Child, LEGACY, same options and unlimited resource settings.
- Baseline build: same five-patch Sparse Table + Triangle terminal fast path + VUnchecked source, without this new Pivot Ledger cache.
  - Runtime: 614.728s; exit 0; `PROBE_COMPLETE`, Search/Validation complete, `incomplete=0`, budget stops=0.
  - Full log SHA-256: `a336d92804e8ec0df95eea4e2f9076d6d324e18a5f8a83e77c0fc41d04871ef4`.
- Cache build:
  - Runtime: 519.565s; exit 0; `PROBE_COMPLETE`, Search/Validation complete, `incomplete=0`, budget stops=0.
  - Full log SHA-256: `be68e5a42498b6ecb05ab7a6b459e1015da4f4979e1c69fcf6d576e6550ae3b5`.
- Saving: 95.163s (15.48%) on this same-input pair.
- Full payload comparison: 1,979 engine lines in both outputs. After normalizing only the absolute `setFile=` path and removing runner-only `COMMAND`, `CONTEXT`, process-exit and elapsed-time lines, **all 1,979 engine lines match byte-for-byte**. Normalized output SHA-256 in both runs: `c025bfa40d21f1b51e1dc9bbff7570e763b7ed261bc02a827c3dfc00f917737e`.
- The identical payload includes the full `SNAPSHOT`, detailed `rootValidation`, `validationSummary`, phase counters, request-origin histogram, terminal signature histogram, all Pivot/Wave records, `PIVOT_CALIBRATION_SUMMARY`, `ENGINE_SUMMARY`, and `PROBE_COMPLETE`.

## Structural result and acceptance boundary
- Both runs: 1,955 pivots (1,951 confirmed with complete causal metadata), 217 waves, 216 completed, 19 validated, 198 provisional, one in progress.
- Selected Root: 17 completed legs, 10 validated, 7 unresolved. G2 A/C/E unresolved; G4 A/B/C unresolved; G5 W1 unresolved. `rootVerificationStatus=ATTEMPT_RESULT_NOT_SELECTED` describes the second refinement attempt and does not mean the initial Root is absent.
- Count/Root acceptance is still OPEN. Targets=0, TradeAdvisor explicitly suppressed; no target, projection, reward/risk, or trading inference is made here.
- This is a same-input two-run comparison in the current environment, not yet a multi-day benchmark. It is accepted as an exact-output research optimization, subject to the 24M scale test.

## Next step
- Run the same 24M observed-data slice (52,982 rows; SHA-256 `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`) with this cache.
- If the 24M run completes, inspect the Root/Count lineage and Context stability, then continue the previously agreed Target/Projection/Trade Geometry work.
- If it times out, retain the exact 12M optimization and profile the remaining hotspots before another long run. No search reduction or hidden cap is allowed.
