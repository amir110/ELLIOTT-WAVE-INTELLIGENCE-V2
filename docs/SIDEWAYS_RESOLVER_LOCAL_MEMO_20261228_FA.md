# Sideways resolver local memo — 28 Dec 2026

## Scope and current acceptance state
- Research-only branch: `research/causal-legacy-sideways-memo-20261228`, based on `research/causal-legacy-pivot-lookup-cache-20261227`.
- Official software package remains v0.2.139, ABI `0x00020009`; no MQL5/MT5 integration changes and no software Release.
- This is a semantics-preserving optimization experiment. No Anchor/Candidate/Sub-test caps, reduced degree scope, search-order changes, or Elliott rule changes were introduced.
- A clean CMake Release configure/build passed. `ew_target_coverage_probe` and `ew_v17014_foundation_tests` were built explicitly. CTest `6/6 PASS`; explicit Foundation suite `PASS: v1.70.14 domain foundation tests`.

## Profile evidence before this patch
The profiling build was isolated from the ordinary Release build and used the same real 12M input (29,429 rows, SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`).

- 40s sample: 23.8M resolver requests, 3.09M SearchMode calls; cumulative Search ~104.7s and Resolver Request ~81.5s (nested scopes; not additive).
- 20s sub-zones: `POLICY_BUILD` 10.77M calls / 846.8ms; `PIVOT_FINGERPRINT` 2.50M / 328.2ms; `CACHE_KEY_BUILD` 1.54M / 2,129.7ms; `CACHE_LOOKUP` 958,358 / 184.9ms; `IMPULSE_SEARCH_RUN` cumulative 32,958ms; `PATTERN_SEARCH_RUN` 17,558ms.
- 20s Impulse fan-out: W1 3,508,936 calls; W2 loop 13,088,070; W3 41,111,031; W4 51,649,472; 22,010,650 Sideways resolver callbacks. Fibonacci picks: W2 5M, W3 13.5M, W4 22.3M.
- 15s exact Sideways pair profile: 15.4M callbacks; 3.259M unique `(from,to,ledgerRevision)` tuples; 12.155M repeats (~79%).
- Refined 15s nonterminal profile: 273,352 nonterminal Sideways calls; 54,659 unique `(from,to,ledgerRevision)`; 218,693 repeats (~79.9%). Fixed-terminal calls were 16,207,308 and already use a batched terminal fast path.
- Raw local diagnostic logs retained in the active research workspace with SHA-256:
  - 40s overall: `2fb443265b92a92397e5213523d3625bc9ebda6a794f3a719948c0df4c8018c5`
  - 20s sub-zones: `30f3901c5ef419494da5596fc5518ecfc2e5736c2a4a755c5171c73217d376db`
  - 20s Impulse fan-out: `b9e50fe138f51e7464e41fad729e47397b18d67a76ca7890cc5fe86a5b8d1baf`
  - 15s all Sideways duplicates: `61ee9d29b783d55dcc9e7bcdfc2301055d5c0c12ed612cb0646a5e0f2bfd5ba8`
  - 15s nonterminal Sideways duplicates: `4c8123f5232d5e160ec4a92c0523f5a71a7078097b21d97941a979133aa14f57`

## Patch design
- Source patch: `research_artifacts/SIDEWAYS_RESOLVER_LOCAL_MEMO_20261228.patch`.
- Local SHA-256: `8673bfad43352233069ff63b3bf844f2414c068cc2ec89de6bb804dae6f305f9`; 9,638 bytes / 175 lines.
- Adds resolver cache metadata reporting to `ResolveSubRequest` so the Sideways memo only stores values actually present in the authoritative stable resolver cache.
- Adds a SearchMode-local memo keyed by exact `(fromSwing,toSwing, PivotLedger revision, validation phase, active parent index)`. Swing endpoints and other request flags are constant within this SearchMode invocation.
- Only stable resolver-cache results are copied into the local memo. Provisional candidate results and budget-dependent/unresolved-budget results are not memoized because retry epochs may clear provisional state or require re-evaluation.
- Fixed-terminal requests are excluded and continue through the existing terminal aggregation path.
- On a local hit, the same request/phase/raw/cache-hit diagnostics as an authoritative stable cache hit are updated. Validation-start, resolver-request, parent and budget counters are not changed, matching the underlying stable cache-hit semantics.
- If a resolver request changes the Pivot Ledger, the local entry is stored under the **post-resolution** Ledger revision. Any subsequent Ledger revision change naturally causes a miss. Full key equality protects against hash collisions.
- The local memo is scoped to one SearchMode call and has no capacity limit. The `reserve(4096)` call is initial allocation only, not a search cap.

## Reproducibility
- The patch was generated as a diff against the clean six-patch baseline, then applied to a second independent copy.
- `patch --dry-run -p1`: PASS.
- Patch application: PASS.
- Modified header and implementation compare byte-for-byte with the tested source tree.
- Release build: PASS; CTest 6/6 PASS; Foundation suite PASS.

## 12M exact-output replay — running at report creation
- Input: 29,429 observed bars; SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- Settings: LEGACY, 90-day causal calibration, Parent-scoped Child, fixed snapshot 2026-05-18, same v0.2.134 exhaustive profile, unlimited Anchor/Candidate/Sub-test settings.
- Process is detached with a 900s external wrapper; log path in the working environment: `/mnt/data/ew_work/recovery/sideways_memo_12m_probe.log`. At report creation it had emitted only the expected market-structure-only start line and remained CPU-bound. No final result is claimed here.
- Acceptance requires `PROBE_COMPLETE`, Search/Validation complete, zero incomplete/budget stops, and exact normalized equality against the previous Pivot Cache 12M engine payload (1,979 engine lines; expected normalized SHA-256 `c025bfa40d21f1b51e1dc9bbff7570e763b7ed261bc02a827c3dfc00f917737e`).
- If any engine line differs, the memo patch is not accepted. If exact, compare runtime and retain the output evidence before any 24M retry.
