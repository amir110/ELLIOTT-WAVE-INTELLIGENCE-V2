# Indicator chart review — 2026-12-22 execution 17:31

Source folder: [elliottwaveanalyzer_charts_2612221731](../elliottwaveanalyzer_charts_2612221731/)

This review is for the newer execution only. It supersedes no prior evidence and does not mix screenshots from `elliottwaveanalyzer_charts_2612220314`.

## Evidence received

Ten XAUUSD screenshots plus the applied `.set` file:
- Weekly, Daily, H12, H4, H1, M30, M15, M5, M2, M1.
- The screenshots show the Indicator UI and C++ runtime panel. There are no EA-specific screenshots, Experts/Journal logs, or execution/deal records in this folder.

User confirmed the C++ and MQL5 compilation of the delivered v0.2.129 build succeeded. This chart pack is post-compile runtime evidence.

## Runtime settings read from the supplied set

- Lookback 1,600; degrees 3; `InpMaxValidationDepth=3`.
- `InpMaxSubTests=3000`; `InpAllowTruncation=true`.
- `InpShowAlternate=true`; Registry history enabled; Alternate Count Archive display and collection enabled; draw cap 80.
- `InpShowTrade=true`; Trade degree 2; minimum RR 1.3.
- MTF enabled; auto timeframes enabled; require-valid and filter both enabled; 800 MTF bars; hide mismatches enabled.
- `InpShowTargets=true`; `InpShowReversal=true`; Panel enabled.

## Panel snapshot

| Timeframe | Structural validation | Root challenger single-pivot seeds not archived | Search |
|---|---:|---:|---|
| W1 | 0/24 NONE | 5 | COMPLETE |
| D1 | 0/71 NONE | 5 | COMPLETE |
| H12 | 1/48 PARTIAL | 1 | COMPLETE |
| H4 | 1/61 PARTIAL | 4 | COMPLETE |
| H1 | 1/35 PARTIAL | 11 | COMPLETE |
| M30 | 1/44 PARTIAL | 11 | COMPLETE |
| M15 | 2/46 PARTIAL | 56 | COMPLETE |
| M5 | 1/53 PARTIAL | 39 | BOUNDED / TRUNCATED / UNRESOLVED |
| M2 | 2/43 PARTIAL | 15 | COMPLETE |
| M1 | 1/32 PARTIAL | 12 | COMPLETE |

These are screenshot-time panel values, not independent test results. PARTIAL/NONE does not mean all visible wave labels are validated. Candidate drawings, Target/Fibonacci projections and confirmed structural validation are separate states.

## Findings

### 1. Competing Root visibility is now evident

The charts show explicit `Root D1 v0` labels and independently drawn purple dashed Root branches on several timeframes, including H4, H1, M30 and M15. This is the intended visible behavior after separating COMPETING_ROOT rendering from ordinary ALTERNATE membership. H4's panel is enabled in this run.

However, the visual density is high. Registry history and Alternate Count Archive are both enabled, with up to 80 archived counts drawn. On D1/H4/H1/M15 the large number of purple rays and repeated Root labels compete with the primary wave labels and price series. This is a presentation/readability issue, not a reason to delete or discard competing Root records. Follow-up should separate active competing Roots from historical/archive overlays, deduplicate repeated labels and provide independent display limits/toggles while preserving the full Registry/archive data.

### 2. One-pivot seed diagnostic is now distinct

The panel reports `single-pivot seeds not archived`, with the counts shown in the table. These are in-progress one-pivot observations, not multi-pivot Count materialization failures. They must not be forced into chronological Counts or treated as valid completed alternate structures. M15's 56 and M5's 39 warrant focused investigation with the exact matching market bars and IDs, but the aggregate counter alone does not prove data loss.

### 3. M5 is explicitly budget-limited in this run

The supplied set has `InpMaxSubTests=3000` and permits truncation. M5 confirms `Search: BOUNDED / TRUNCATED / UNRESOLVED`, validation incomplete, Alternate Count archive not committed because hierarchy/root-challenger observation is incomplete, and Trade output suppressed. This is consistent with the configured sub-test ceiling. M5 is not evidence of an exhaustive search and cannot pass Target/Trade acceptance in this state. Do not relax the Trade gate.

All other nine panels show Search COMPLETE in their displayed snapshot; this alone does not make their structural validation complete.

### 4. Trade gate behavior is conservative in the screenshots

- M5 explicitly blocks its setup because validation is incomplete and suppresses Trade output.
- M1 reports a W1 setup in progress and says no trade: prior legs at that degree exist; wait for W2.
- Other inspected panels report no trade-eligible in-progress wave.
- There is no screenshot or log from the EA itself and no evidence of a broker order being sent. Indicator Trade/Setup diagnostics must not be counted as EA order-execution verification.

### 5. MTF data and alignment need attention

The set requires valid MTF analysis and enables MTF filtering. Some lower-timeframe panels show opposing directional context between D1 and H4/W1 slots (for example H1/M30/H4 panels). The MTF gate should continue to block any setup that fails the configured alignment/validity contract. W1 and D1 panels also explicitly show `PERIOD_MN1: not enough bars / C++ analysis failed`; monthly MTF context is unavailable in those screenshots and should not be represented as a valid confirmation.

### 6. Cross-run comparisons have limits

The new screenshots include later bars through 2026-12-22 than the earlier chart pack and add H12/M2/M1. Differences in validation denominators or counts between the two folders cannot be attributed to a code regression or improvement from screenshots alone because the market observation endpoints differ. The earlier raw M5/M15 CSV coverage documented in the previous worklog ends on 2026-12-18, so it cannot reproduce the full newer chart window.

## Follow-up priorities

1. Improve Registry/Competing Root visualization density without changing stored Root identities, candidates or validation results. Separate current active competitors from Registry history and archived alternate counts; use deterministic ordering and label de-duplication.
2. Trace M15/M5 single-pivot seeds against the exact new broker bars. Preserve same-candle chronology safeguards; do not synthesize pivots or Counts.
3. Re-run Target / Forward Projection / Trade Advisor coverage using exact raw broker data through the new chart endpoint. Do not infer target acceptance from chart lines alone.
4. Keep M5 validation-incomplete and Trade-suppressed until an uncapped/exhaustive or otherwise explicitly complete observation is achieved. A 3,000 sub-test run with truncation enabled is not an exhaustive acceptance run.
5. Investigate monthly MTF history availability for W1/D1 charts.
6. Validate EA order lifecycle separately with EA Experts/Journal evidence; the current folder contains Indicator charts only.

## Acceptance status

- Latest v0.2.129 C++ and MQL5 compile: user-confirmed PASS.
- Indicator chart initialization and multi-timeframe drawing: observed.
- Competing Root visibility: observed, visual density needs refinement.
- Full structural validation: NOT ACCEPTED (most panels PARTIAL/NONE).
- M5 exhaustive search: NOT ACCEPTED (bounded at 3,000 with truncation enabled).
- Target/Forward Projection coverage for this newer chart window: NOT YET VERIFIED.
- EA order lifecycle/integration: NOT VERIFIED by this chart pack.
