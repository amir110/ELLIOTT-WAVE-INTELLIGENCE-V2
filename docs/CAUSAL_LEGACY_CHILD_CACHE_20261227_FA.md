# Parent-scoped causal LEGACY Child Swing cache — 27 Dec 2026

This patch is applied **after** `CAUSAL_LEGACY_CHILD_20261227.patch.gz` on top of the official v0.2.139 source.

## Change
- Adds an Analyze-snapshot-local cache for raw parent-scoped causal LEGACY child swings.
- Exact key: `startBar, endBar, startIsHigh, startConfirmationBar, DoubleBits(causalSensitivity)`.
- OHLC/time data, calibration profile, minSwingBars, useLog, and calibration-day policy are immutable for one Analyze invocation; the cache is cleared at Analyze start.
- Only raw swing-builder output is cached. Pivot ledger merges, validation, candidate ranking, budget accounting, and trade logic are not cached or bypassed.
- Cache state is included in Root alternate-count replay capture/restore, matching the existing ATR/MDF cache lifecycle.
- No Anchor/Candidate/Sub-test limit or budget cap was added.

## Evidence so far
- Build succeeded after the change; CTest is `6/6 PASS`.
- 6M Parent-scoped market output preserves the previously recorded structural signature: 957 pivots, 123 waves, 7 validated, 116 provisional, one in-progress; selected Root diagnostics remain 12 completed / 6 validated / 6 unvalidated. `rootVerificationStatus=ATTEMPT_RESULT_NOT_SELECTED` describes the refinement attempt, not absence of the initially selected Root.
- Runtime changed from the earlier 34.659s baseline to 15.77s with caching (54.5% lower).
- 12M baseline without cache reached the explicit 900s timeout. Cached 12M is being re-evaluated with the identical 29,429-bar slice and identical source SHA; its final status will be appended after completion.
- 24M slice prepared: 52,982 observed bars, SHA-256 `7aacf05de9c5d25e69e69f1de1b72283f27042e7f7b8b7e75405820656a4b36c`? No — the exact 24M hash is recorded separately in the generated metadata file; do not use the 6M/12M hash here.

This is a research optimization only. It has not been merged into the official package or MT5 ABI.
