# Public XAUUSD research sources — raw Tick snapshot retained outside Git source tree

This folder documents external public sources for private, non-commercial project research. No raw tick, OHLC, CSV, Parquet, or archive data is committed in the Git source tree.

## Preferred Hugging Face sources

- Long M1 structure history: `Pcitycrypto/xauusd` — the dataset card declares CC-BY-4.0, 4,207,608 rows, approximately 230 MB, 2011-11-01 through 2024-01-03; OHLC plus tick volume. Timezone is not explicitly identified in its card, so do not assume UTC. It has no Ask/spread.
- Quote-aware Tick history: `CarlosSilva1/xauusd-ticks` — the dataset card declares CC-BY-4.0. The exact pinned revision tested is `d14fc64dc3b0452732e60662d94b500a6bb3d534`. Its complete observed coverage in that revision is 2021-05-24T00:00:00.256Z through 2026-05-22T20:59:59.132Z: 286,823,542 Tick rows across 174 Parquet partitions (2,652,343,193 Parquet bytes), with millisecond UTC timestamps, Bid/Ask prices and volumes. It is an aggregated feed reconstructed from broker data, not the user's MT5 broker.

## Validation and conversion

The pinned Tick snapshot was downloaded in ten archive shards, every Parquet partition was checked against its manifest by row count, byte length and SHA-256, then the Tick data were converted into observed-only Bid/Ask OHLC for M5, M15, H1, H4, D1 and MN1. Spread is the Ask-Bid value on the final observed Tick in each candle. No synthetic bars, interpolation, gap filling or resampling were used.

An MN1 streaming boundary defect was found on the real May-2021 partition and fixed in the HF converter. The regression test on 1,156,740 real ticks now emits exactly one May-2021 MN1 bar.

The C++ Probe matrix produced a useful historical result on M15: a 10-snapshot LEGACY rolling run (30-day cadence) completed 10/10 and generated 3 Target snapshots / 12 Target records / 3 valid historical Trade-Geometry snapshots. RANGE_FRACTION on the same snapshots completed 10/10 but produced zero Targets and zero Trade records. This is diagnostic method divergence, not a profitability claim or evidence one method is superior.

See:
- `docs/HF_XAUUSD_RETAINED_DATA_PROBE_RESULTS_V0.2.136_20261223_FA.md`
- `docs/HF_MN1_BATCH_BOUNDARY_FIX_20261223_FA.md`
- `docs/HUGGINGFACE_HISTDATA_XAUUSD_RESEARCH_GUIDE_FA.md`
- `PROJECT_WORKLOG.md`

## Raw-data retention note

Raw Parquet files were not added to Git commit history. The first retention attempt created ten GitHub Actions artifacts in this public repository with a 90-day expiry (recorded expiry: 2027-03-23). Those artifacts are not private storage. The temporary retention/download workflows have since been removed to prevent new public artifact uploads; the existing artifacts could not be deleted with the available GitHub connector. A private Library upload was blocked by the upload quota. The current research workspace retains the ten downloaded archive shards and the extracted source Parquet files; the user was also provided the ten shard files directly in the conversation.

HistData.com lists XAU/USD in free CSV Tick and M1 granularities. Verify the last actual available month before relying on its history; a 2022 update post is not evidence of full 2026 coverage.

Attribute CC-BY datasets to their authors and retain exact dataset revision and SHA-256 for each test. Hugging Face public-feed research is separate from the user's broker parity suite.
