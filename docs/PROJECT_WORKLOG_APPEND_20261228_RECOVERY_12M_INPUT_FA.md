# Recovery note — exact 12M input restored, Sideways replay must be restarted
Date: 2026-12-28
Branch: `research/causal-legacy-sideways-memo-20261228`

## Verified recovery artifacts
- Official package restored from the conversation Library:
  `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.139.zip`
  - Size: 964,467 bytes
  - SHA-256: `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`
  - Matches the official baseline hash already recorded in the project worklog.
- Five-year observed HF XAUUSD M15 evidence archive restored:
  `HF_FIVE_YEAR_TARGET_TRADE_CANDIDATE_EVIDENCE_20261224.zip`
  - Size: 20,507,546 bytes
  - SHA-256: `c82c056b81f0a978d3c51ef8692d5fdb5054c9bd26defcda17046f3e3898fdfd`
- The source M15 CSV inside that archive was verified against its metadata:
  - 118,272 observed bars
  - SHA-256: `6b33f21ac2ed8636eb40662c4e0eb33dbc6e15480ed1bcbdd061ba956f608c086`
  - HF source revision: `d14fc64dc3b0452732e60662d94b500a6bb3d534`
  - No synthetic bars, interpolation, resampling, or gap filling.
- The exact 12M replay input was reconstructed by selecting the source CSV rows from `2025-02-17T00:00:00Z` through and including `2026-05-18T00:00:00Z`:
  - 29,429 observed bars
  - 5,315,785 bytes
  - SHA-256: `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`
  - This exactly matches the 12M input hash in the prior research report.

## Sideways memo execution status
- The previous research report recorded the new Sideways memo 12M process as running, with a local log path `/mnt/data/ew_work/recovery/sideways_memo_12m_probe.log`.
- That detached process/log is not present in the recovered runtime, and no completion record for it exists in the research branch or main worklog.
- Therefore its status is **REPLAY REQUIRED / NOT ACCEPTED**. It is not a PASS, not a structural FAIL, and not an inferred timeout.
- The original exact-output gate remains: `PROBE_COMPLETE`, Search and Validation complete, `incomplete=0`, zero budget stops, then byte-for-byte normalized equality with the previous 12M engine payload (1,979 engine lines; normalized SHA-256 `c025bfa40d21f1b51e1dc9bbff7570e763b7ed261bc02a827c3dfc00f917737e`).

## Preservation
- No official package, ABI, DLL, MQL5 file, or release was modified.
- No MetaEditor, MT5, or parity suite was rerun.
- No Elliott rule, search order, validation threshold, or Anchor/Candidate/Sub-test limit was changed.

## Next actions
1. Reconstruct the verified research source from the official v0.2.139 package using the preserved patches in their recorded order; dry-run each patch and retain the resulting source hashes.
2. Build the ordinary Release probe, CTest, and Foundation test target.
3. Restart the exact 12M Sideways memo replay and persist its complete log and normalized payload comparison before accepting or rejecting the memo.
4. Only after exact 12M output invariance, profile the optimized build and rerun the fixed 24M slice. A timeout remains INCOMPLETE and must trigger fresh profiling, not an Elliott-rule relaxation or a hidden search cap.
5. Keep Root/Count acceptance open until unresolved Root legs and context/lookback stability are explained by complete candidate-parent lineage.

This note records recovery and next actions only; it does not claim that the Sideways memo or 24M run has passed.
