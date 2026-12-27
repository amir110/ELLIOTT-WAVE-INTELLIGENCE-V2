# Causal LEGACY Top/Child research patch

Branch: `research/causal-legacy-child-20261227`

This is a research-only patch against the official v0.2.139 source tree. It does not modify the official release, ABI 0x00020009, MQL5 host, or delivery ZIP.

## Files
- `CAUSAL_LEGACY_CHILD_20261227.patch.gz.b64` — gzip-compressed unified patch encoded as base64.
- `docs/CAUSAL_LEGACY_CHILD_20261227_FA.md` — Persian implementation and test report.

## Reconstruct and apply
From a fresh extraction of the official migration ZIP:
```bash
base64 -d CAUSAL_LEGACY_CHILD_20261227.patch.gz.b64 > causal.patch.gz
gzip -dc causal.patch.gz > CAUSAL_LEGACY_CHILD_20261227.patch
patch --dry-run -p1 < CAUSAL_LEGACY_CHILD_20261227.patch
patch -p1 < CAUSAL_LEGACY_CHILD_20261227.patch
```

Official base ZIP SHA-256:
`bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`

Build was completed with GCC/CMake. CTest result: 6/6 PASS, including the new causal calibration contract test. The test uses an 82-row observed XAUUSD/D1 fixture and a 20-day test window; this is a code-contract test, not 6M/12M/24M market acceptance.

The research option is C++ opt-in and defaults off. Production research calibration is 90 days. No ABI or MQL host integration is included. See the report for remaining limitations and acceptance gates.
