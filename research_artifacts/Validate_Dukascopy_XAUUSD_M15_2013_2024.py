#!/usr/bin/env python3
"""Strictly validate annual Dukascopy M15 CSVs and merge them losslessly."""
from __future__ import annotations
import csv, hashlib, json, math, os, sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

EXPECTED_HEADER = ["timestamp", "open", "high", "low", "close", "volume"]
BAR_MS = 15 * 60 * 1000
START_MS = int(datetime(2013, 1, 1, tzinfo=timezone.utc).timestamp() * 1000)
END_MS = int(datetime(2025, 1, 1, tzinfo=timezone.utc).timestamp() * 1000)

def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()

def iso_utc(ms: int) -> str:
    return datetime.fromtimestamp(ms / 1000, tz=timezone.utc).isoformat().replace("+00:00", "Z")

def fail(message: str) -> None:
    raise SystemExit("VALIDATION_FAIL: " + message)

def main() -> int:
    if len(sys.argv) != 3:
        print("usage: Validate-Dukascopy-XAUUSD-M15.py <raw_years_dir> <output_dir>", file=sys.stderr)
        return 2
    raw_dir, out_dir = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    if not raw_dir.is_dir():
        fail(f"raw directory not found: {raw_dir}")
    out_dir.mkdir(parents=True, exist_ok=True)
    records = []
    annual = []
    for year in range(2013, 2025):
        path = raw_dir / f"XAUUSD_M15_BID_{year}.csv"
        if not path.is_file() or path.stat().st_size == 0:
            fail(f"missing/empty annual file: {path.name}")
        count = 0
        with path.open("r", encoding="utf-8-sig", newline="") as f:
            reader = csv.reader(f)
            try:
                header = next(reader)
            except StopIteration:
                fail(f"empty CSV: {path.name}")
            if [x.strip().lower() for x in header] != EXPECTED_HEADER:
                fail(f"unexpected header in {path.name}: {header!r}")
            for line_no, row in enumerate(reader, start=2):
                if len(row) != 6:
                    fail(f"{path.name}:{line_no}: expected 6 fields, got {len(row)}")
                try:
                    ts = int(row[0])
                    o, h, l, c, v = (float(x) for x in row[1:])
                except Exception as exc:
                    fail(f"{path.name}:{line_no}: parse error: {exc}")
                if not all(math.isfinite(x) for x in (o, h, l, c, v)):
                    fail(f"{path.name}:{line_no}: non-finite numeric value")
                if min(o, h, l, c) <= 0 or v < 0:
                    fail(f"{path.name}:{line_no}: non-positive OHLC or negative volume")
                if h + 1e-9 < max(o, c, l) or l - 1e-9 > min(o, c, h):
                    fail(f"{path.name}:{line_no}: inconsistent OHLC geometry")
                if ts < START_MS or ts >= END_MS:
                    fail(f"{path.name}:{line_no}: timestamp outside requested range: {ts}")
                if ts % BAR_MS != 0:
                    fail(f"{path.name}:{line_no}: timestamp not aligned to 15m UTC boundary: {ts}")
                row_year = datetime.fromtimestamp(ts / 1000, tz=timezone.utc).year
                if row_year != year:
                    fail(f"{path.name}:{line_no}: row year {row_year} does not match file year {year}")
                records.append((ts, row[1], row[2], row[3], row[4], row[5]))
                count += 1
        if count < 1000:
            fail(f"implausibly low candle count in {year}: {count}")
        annual.append({"year": year, "rows": count, "bytes": path.stat().st_size, "sha256": sha256(path)})
    records.sort(key=lambda r: r[0])
    timestamps = [r[0] for r in records]
    duplicates = sum(1 for a, b in zip(timestamps, timestamps[1:]) if a == b)
    if duplicates:
        fail(f"duplicate timestamps detected: {duplicates}")
    if len(timestamps) != len(set(timestamps)):
        fail("duplicate timestamps detected by set check")
    if any(a >= b for a, b in zip(timestamps, timestamps[1:])):
        fail("timestamps are not strictly increasing after sorting")
    gaps = [b - a for a, b in zip(timestamps, timestamps[1:]) if b - a > BAR_MS]
    gap_hist = Counter(round(g / 3600000, 2) for g in gaps)
    canonical = out_dir / "XAUUSD_M15_BID_2013-2024_UTC.csv"
    tmp = canonical.with_suffix(canonical.suffix + ".tmp")
    with tmp.open("w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(EXPECTED_HEADER)
        w.writerows(records)
    os.replace(tmp, canonical)
    report = {
        "status": "PASS", "instrument": "XAUUSD", "timeframe": "M15",
        "price_side": "BID", "timezone": "UTC",
        "date_range_start_inclusive": "2013-01-01T00:00:00Z",
        "date_range_end_exclusive": "2025-01-01T00:00:00Z",
        "source": "Dukascopy public historical data API via dukascopy-node 1.52.0",
        "flats": "excluded by CLI default; no synthetic candles inserted",
        "total_rows": len(records), "first_timestamp_utc": iso_utc(timestamps[0]),
        "last_timestamp_utc": iso_utc(timestamps[-1]), "duplicates": duplicates,
        "ohlc_invalid_rows": 0, "timestamp_alignment_invalid_rows": 0,
        "gaps_over_15m_count": len(gaps),
        "max_gap_hours": round(max(gaps) / 3600000, 3) if gaps else 0,
        "largest_gap_examples_hours": gap_hist.most_common(20),
        "annual_files": annual, "canonical_csv": canonical.name,
        "canonical_bytes": canonical.stat().st_size, "canonical_sha256": sha256(canonical)
    }
    (out_dir / "DATA_QUALITY_REPORT.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())