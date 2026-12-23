# XAUUSD Dukascopy OHLC — 2021-01-01 to 2026-12-23

This dataset is a multi-timeframe, multi-year research input for the Elliott Wave C++ engine.

## Provenance and contract

- Instrument: XAUUSD.
- Source: Dukascopy public historical market-data feed, accessed with the independent `dukascopy-node` CLI.
- Price side: BID.
- Timeframes: M5, M15, H1, H4, D1 and MN1.
- Date interval: `2021-01-01 00:00:00 UTC` inclusive to `2026-12-23 00:00:00 UTC` exclusive.
- CSV timestamps: Unix epoch milliseconds in UTC; candle-start timestamps.
- CSV columns: `timestamp,open,high,low,close`.
- Data is not converted into the user's broker-server timezone or broker's BID/ASK convention.
- No synthetic candles, interpolation, resampling, or session-gap filling are performed after download. The Dukascopy client omits zero-volume flat candles by default; natural weekend/session gaps remain.

`manifest.json` records each file's row count, byte count, SHA-256, first/last timestamp and monthly row counts. `SHA256SUMS.txt` provides file checksums.

## Intended use and limitations

Use this dataset for long-history search, MDF/LEGACY/RANGE/ATR/SMC comparison, structure/validation diagnostics, and period-window studies. For example, analyze separate 1-year, 2-year, 3-year and full-history prefixes without altering source bars.

This is a distinct price feed from the user's MT5 broker export. Do not splice it into broker CSVs, use it for exact broker-chart parity, or interpret it as evidence that the broker's last price/time matches. Any target/trading coverage on Dukascopy must be reported separately from broker-specific results.

Dukascopy's instrument page lists XAUUSD history availability beginning in 2003 for intraday candles, so the selected 2021 start is within the published availability window. The independent client is not affiliated with or endorsed by Dukascopy Bank SA.
