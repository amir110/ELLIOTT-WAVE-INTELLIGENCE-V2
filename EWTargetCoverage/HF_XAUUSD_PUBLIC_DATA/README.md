# Public XAUUSD research sources — no raw data stored here

This folder documents external public sources for private, non-commercial project research. No raw tick, OHLC, CSV, Parquet, or archive data is committed here.

Preferred Hugging Face sources:
- Long M1 structure history: `Pcitycrypto/xauusd` — CC-BY-4.0, 4,207,608 rows, approximately 230 MB, 2011-11-01 through 2024-01-03; OHLC plus tick volume. Timezone is not explicitly identified in its card, so do not assume UTC. It has no Ask/spread.
- Quote-aware tick history: `CarlosSilva1/xauusd-ticks` — CC-BY-4.0, 2021-05-24 through 2026-05-24, about 286.8 million rows / 2.65 GB; millisecond UTC ticks with bid/ask prices and volumes. It is an aggregated feed reconstructed from broker data, not the user's MT5 broker.

HistData.com also lists XAU/USD and provides free CSV data in Tick and M1 granularities, organized by pair/year/month. Its latest actual month must be verified before relying on it; a 2022 update post is not evidence of complete 2026 coverage.

See `docs/HUGGINGFACE_HISTDATA_XAUUSD_RESEARCH_GUIDE_FA.md` for source details, licenses, time-basis warnings, acceptance rules, and the distinction between public feed research and broker parity.

Raw public data is intentionally not stored in this repository. Only aggregate, non-price-reconstructive diagnostics and source metadata may be recorded. Attribute CC-BY datasets to their authors and retain exact dataset revision and SHA-256 in each test record.
