# Public XAUUSD research sources — durable Tick snapshot retained on GitHub

This folder documents public market-data sources used for non-commercial project research. The raw XAUUSD Tick snapshot is stored as **GitHub Release Assets** in this repository, not in Git source history or expiring Actions artifacts.

## Preferred Hugging Face sources

- Long M1 structure history: `Pcitycrypto/xauusd` — the dataset card declares CC-BY-4.0, 4,207,608 rows, approximately 230 MB, 2011-11-01 through 2024-01-03; OHLC plus tick volume. Timezone is not explicitly identified in its card, so do not assume UTC. It has no Ask/spread.
- Quote-aware Tick history: `CarlosSilva1/xauusd-ticks` — the dataset card declares CC-BY-4.0. The exact pinned revision tested is `d14fc64dc3b0452732e60662d94b500a6bb3d534`. Its complete observed coverage in that revision is 2021-05-24T00:00:00.256Z through 2026-05-22T20:59:59.132Z: 286,823,542 Tick rows across 174 Parquet partitions (2,652,343,193 Parquet bytes), with millisecond UTC timestamps, Bid/Ask prices and volumes. It is an aggregated feed reconstructed from broker data, not the user's MT5 broker.

## Durable GitHub storage

<https://github.com/amir110/ELLIOTT-WAVE-INTELLIGENCE-V2/releases/tag/hf-xauusd-ticks-2021-2026-v1>

Release tag: `hf-xauusd-ticks-2021-2026-v1`

The published Release has 10 original-Parquet ZIP shards plus one SHA-256 inventory file. All 11 assets were verified as uploaded; each raw ZIP digest matches the pinned shard manifest. The 12 temporary Actions artifacts (10 raw shards, aggregate validation metadata and the offline PyArrow wheel) were deleted after successful Release verification; current Actions artifact count is zero.

Raw Parquet files are intentionally not committed into the Git source tree. Release assets provide durable distribution without adding multiple gigabytes to every Git clone.

## Validation and conversion

The pinned Tick snapshot was downloaded in ten archive shards, every Parquet partition was checked against its manifest by row count, byte length and SHA-256, then the Tick data were converted into observed-only Bid/Ask OHLC for M5, M15, H1, H4, D1 and MN1. Spread is the Ask-Bid value on the final observed Tick in each candle. No synthetic bars, interpolation, gap filling or resampling were used.

An MN1 streaming boundary defect was found on the real May-2021 partition and fixed in the HF converter. The regression test on 1,156,740 real ticks now emits exactly one May-2021 MN1 bar.

The C++ Probe matrix produced a useful historical result on M15: a 10-snapshot LEGACY rolling run (30-day cadence) completed 10/10 and generated 3 Target snapshots / 12 Target records / 3 valid historical Trade-Geometry snapshots. RANGE_FRACTION on the same snapshots completed 10/10 but produced zero Targets and zero Trade records. This is diagnostic method divergence, not a profitability claim or evidence one method is superior.

See:
- `docs/HF_XAUUSD_RETAINED_DATA_PROBE_RESULTS_V0.2.136_20261223_FA.md`
- `docs/HF_MN1_BATCH_BOUNDARY_FIX_20261223_FA.md`
- `docs/HF_XAUUSD_GITHUB_RELEASE_STORAGE_POLICY_20261223_FA.md`
- `docs/HUGGINGFACE_HISTDATA_XAUUSD_RESEARCH_GUIDE_FA.md`
- `PROJECT_WORKLOG.md`

## Source attribution

Dataset: https://huggingface.co/datasets/CarlosSilva1/xauusd-ticks  
Attribution: CarlosSilva1  
License declared by dataset card: CC-BY-4.0  
License: https://creativecommons.org/licenses/by/4.0/  
Pinned revision: `d14fc64dc3b0452732e60662d94b500a6bb3d534`

The Release notes state that the original Parquet payloads are repackaged byte-for-byte in ZIPs, with only packaging and SHA-256 inventory added by this project. Retain the source attribution, license reference and pinned revision when redistributing. This public-feed research is separate from the user's broker parity suite.
