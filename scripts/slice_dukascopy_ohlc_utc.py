#!/usr/bin/env python3
"""Create a strict UTC date-window slice of a Dukascopy OHLC CSV.

Selects existing rows verbatim. It does not create bars, resample, interpolate,
fill gaps, reorder rows, or transform prices/timestamps.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path

HEADER = ["timestamp", "open", "high", "low", "close"]


def as_epoch_ms(value: str) -> int:
    return int(datetime.strptime(value, "%Y-%m-%d").replace(tzinfo=timezone.utc).timestamp() * 1000)


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", type=Path, required=True)
    ap.add_argument("--output", type=Path, required=True)
    ap.add_argument("--from-date", required=True, help="UTC inclusive YYYY-MM-DD")
    ap.add_argument("--to-exclusive", required=True, help="UTC exclusive YYYY-MM-DD")
    ap.add_argument("--minimum-rows", type=int, default=50)
    args = ap.parse_args()

    start_ms = as_epoch_ms(args.from_date)
    end_ms = as_epoch_ms(args.to_exclusive)
    if end_ms <= start_ms or args.minimum_rows < 1:
        raise SystemExit("Invalid date range or minimum rows.")
    if not args.input.is_file():
        raise SystemExit(f"Input does not exist: {args.input}")

    args.output.parent.mkdir(parents=True, exist_ok=True)
    rows = 0
    previous = -1
    first = last = None
    with args.input.open("rb") as source, args.output.open("wb") as target:
        header = source.readline()
        if not header:
            raise SystemExit("Empty input CSV.")
        decoded_header = header.decode("utf-8-sig").strip("\r\n")
        if next(csv.reader([decoded_header])) != HEADER:
            raise SystemExit(f"Unexpected header: {decoded_header!r}")
        target.write(header)
        for line_no, raw in enumerate(source, start=2):
            if not raw.strip():
                continue
            decoded = raw.decode("utf-8-sig").strip("\r\n")
            fields = next(csv.reader([decoded]))
            if len(fields) != 5:
                raise SystemExit(f"Line {line_no}: expected five columns.")
            stamp = int(fields[0])
            if stamp <= previous:
                raise SystemExit(f"Line {line_no}: source timestamps are not strictly increasing.")
            previous = stamp
            if stamp < start_ms or stamp >= end_ms:
                continue
            target.write(raw)
            rows += 1
            first = stamp if first is None else first
            last = stamp

    if rows < args.minimum_rows:
        args.output.unlink(missing_ok=True)
        raise SystemExit(f"Selected only {rows} rows; minimum is {args.minimum_rows}.")

    meta = {
        "source": "DUKASCOPY_PUBLIC_BID",
        "symbol": "XAUUSD",
        "time_basis": "UTC_UNIX_EPOCH_MILLISECONDS",
        "price_basis": "DUKASCOPY_BID_OHLC_ONLY",
        "spread_available": False,
        "ask_available": False,
        "trade_mode": "MARKET_STRUCTURE_ONLY",
        "window_from_inclusive_utc": args.from_date,
        "window_to_exclusive_utc": args.to_exclusive,
        "rows": rows,
        "first_bar_epoch_ms": first,
        "last_bar_epoch_ms": last,
        "synthetic_bars": 0,
        "interpolation": 0,
        "gap_filling": 0,
        "resampling": 0,
        "input_file": args.input.name,
        "input_sha256": sha256(args.input),
        "output_file": args.output.name,
        "output_sha256": sha256(args.output),
    }
    meta_path = args.output.with_suffix(".meta.json")
    meta_path.write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"PASS rows={rows:,} first_epoch_ms={first} last_epoch_ms={last}")
    print(f"SHA256 {sha256(args.output)}  {args.output.name}")
    print(f"META {meta_path}")


if __name__ == "__main__":
    main()
