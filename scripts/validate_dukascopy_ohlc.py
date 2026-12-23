#!/usr/bin/env python3
"""Validate Dukascopy XAUUSD OHLC CSVs without filling market-session gaps."""
from __future__ import annotations

import argparse
import collections
import csv
import hashlib
import json
import math
from datetime import datetime, timezone
from pathlib import Path

TIMEFRAMES = ("m5", "m15", "h1", "h4", "d1", "mn1")
TIMEFRAME_MINUTES = {"m5": 5, "m15": 15, "h1": 60, "h4": 240, "d1": 1440, "mn1": 43200}
HEADER = ["timestamp", "open", "high", "low", "close"]


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def utc_iso(timestamp_ms: int) -> str:
    return datetime.fromtimestamp(timestamp_ms / 1000, tz=timezone.utc).isoformat()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--directory", required=True, type=Path)
    parser.add_argument("--from-date", required=True)
    parser.add_argument("--to-exclusive", required=True)
    parser.add_argument("--tool-version", default="dukascopy-node@1.52.0")
    args = parser.parse_args()

    start_ms = int(datetime.strptime(args.from_date, "%Y-%m-%d").replace(tzinfo=timezone.utc).timestamp() * 1000)
    end_ms = int(datetime.strptime(args.to_exclusive, "%Y-%m-%d").replace(tzinfo=timezone.utc).timestamp() * 1000)
    if end_ms <= start_ms:
        raise SystemExit("Invalid date range: to-exclusive must be after from-date.")

    manifest = {
        "source": "Dukascopy public market-data feed accessed with dukascopy-node",
        "source_notice": "dukascopy-node is an independent open-source client and is not affiliated with or endorsed by Dukascopy Bank SA.",
        "instrument": "XAUUSD",
        "price_type": "BID",
        "time_basis": "UTC; Unix epoch milliseconds at the start of each candle",
        "range": {"from_inclusive": args.from_date, "to_exclusive": args.to_exclusive},
        "tool_version": args.tool_version,
        "columns": HEADER,
        "data_handling": {
            "synthetic_bars": False,
            "interpolation": False,
            "gap_filling": False,
            "resampling_after_download": False,
            "zero_volume_flats_included": False,
            "note": "The source omits zero-volume flat candles by default and does not fabricate weekend/session bars. Time gaps are preserved."
        },
        "timeframes": {}
    }

    checksum_lines: list[str] = []
    for timeframe in TIMEFRAMES:
        filename = f"XAUUSD_{timeframe.upper()}_DUKASCOPY_BID_{args.from_date.replace('-', '')}_{args.to_exclusive.replace('-', '')}.csv"
        path = args.directory / filename
        if not path.is_file() or path.stat().st_size == 0:
            raise SystemExit(f"Missing or empty file: {path}")

        row_count = 0
        previous_ts = -1
        first_ts = None
        last_ts = None
        monthly_counts: collections.Counter[str] = collections.Counter()

        with path.open("r", encoding="utf-8-sig", newline="") as stream:
            reader = csv.reader(stream)
            try:
                header = next(reader)
            except StopIteration:
                raise SystemExit(f"Empty CSV: {path}")
            if header != HEADER:
                raise SystemExit(f"Unexpected CSV header in {path}: {header!r}; expected {HEADER!r}")

            for line_number, row in enumerate(reader, start=2):
                if len(row) != 5:
                    raise SystemExit(f"{path}:{line_number}: expected 5 columns, got {len(row)}")
                try:
                    timestamp_ms = int(row[0])
                    opened, high, low, close = (float(value) for value in row[1:])
                except (TypeError, ValueError) as exc:
                    raise SystemExit(f"{path}:{line_number}: invalid numeric value: {exc}")

                if timestamp_ms < start_ms or timestamp_ms >= end_ms:
                    raise SystemExit(f"{path}:{line_number}: timestamp outside requested UTC range")
                if timestamp_ms <= previous_ts:
                    raise SystemExit(f"{path}:{line_number}: duplicate or non-increasing timestamp")
                if not all(math.isfinite(value) and value > 0 for value in (opened, high, low, close)):
                    raise SystemExit(f"{path}:{line_number}: OHLC must be finite and positive")
                if high < max(opened, close, low) or low > min(opened, close, high):
                    raise SystemExit(f"{path}:{line_number}: inconsistent OHLC relationship")

                month = datetime.fromtimestamp(timestamp_ms / 1000, tz=timezone.utc).strftime("%Y-%m")
                monthly_counts[month] += 1
                row_count += 1
                if first_ts is None:
                    first_ts = timestamp_ms
                last_ts = timestamp_ms
                previous_ts = timestamp_ms

        minimum_rows = 100_000 if timeframe in ("m5", "m15") else 50
        if row_count < minimum_rows:
            raise SystemExit(f"{timeframe.upper()} unexpectedly short: {row_count} rows (< {minimum_rows})")

        digest = sha256_file(path)
        checksum_lines.append(f"{digest}  {filename}")
        meta_name = filename[:-4] + ".meta.txt"
        meta_path = args.directory / meta_name
        period = "PERIOD_" + timeframe.upper()
        meta_lines = [
            "export_status=PASS",
            "source=DUKASCOPY_PUBLIC_BID",
            "symbol=XAUUSD",
            f"timeframe={period}",
            f"timeframe_minutes={TIMEFRAME_MINUTES[timeframe]}",
            "time_basis=UTC_UNIX_EPOCH_MILLISECONDS",
            "price_basis=DUKASCOPY_BID_OHLC_ONLY",
            "spread_available=false",
            "ask_available=false",
            "trade_mode=MARKET_STRUCTURE_ONLY",
            f"rows={row_count}",
            f"first_bar_utc={utc_iso(first_ts)}",
            f"last_bar_utc={utc_iso(last_ts)}",
            "synthetic_bars=0",
            "interpolation=0",
            "gap_filling=0",
            "resampling=0",
        ]
        meta_path.write_text("\n".join(meta_lines) + "\n", encoding="utf-8")
        meta_digest = sha256_file(meta_path)
        checksum_lines.append(f"{meta_digest}  {meta_name}")
        manifest["timeframes"][timeframe.upper()] = {
            "file": filename,
            "metadata_file": meta_name,
            "rows": row_count,
            "bytes": path.stat().st_size,
            "sha256": digest,
            "metadata_sha256": meta_digest,
            "first_bar_utc": utc_iso(first_ts),
            "last_bar_utc": utc_iso(last_ts),
            "monthly_row_counts_utc": dict(sorted(monthly_counts.items()))
        }
        print(f"PASS {timeframe.upper():>3}: rows={row_count:,} bytes={path.stat().st_size:,} first={utc_iso(first_ts)} last={utc_iso(last_ts)} sha256={digest}")

    manifest_path = args.directory / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    checksum_lines.append(f"{sha256_file(manifest_path)}  manifest.json")
    (args.directory / "SHA256SUMS.txt").write_text("\n".join(checksum_lines) + "\n", encoding="ascii")
    print(f"PASS manifest and SHA256SUMS written to {args.directory}")


if __name__ == "__main__":
    main()
