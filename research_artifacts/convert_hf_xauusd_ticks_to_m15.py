#!/usr/bin/env python3
"""Build observed-tick XAUUSD M15 Bid/Ask OHLC from retained HF Parquet shards."""
from __future__ import annotations
import argparse, csv, datetime as dt, hashlib, json, math, sys
from pathlib import Path
import numpy as np
import pyarrow as pa
import pyarrow.parquet as pq

SOURCE = "CarlosSilva1/xauusd-ticks"
REVISION = "d14fc64dc3b0452732e60662d94b500a6bb3d534"
LICENSE = "CC-BY-4.0"
POINT = 0.001
DIGITS = 3
INTERVAL = 15 * 60 * 1000
HEADER = ["timestamp", "open", "high", "low", "close", "spread", "bid_volume", "ask_volume",
          "ask_open", "ask_high", "ask_low", "ask_close", "tick_count"]
REQUIRED = ["timestamp", "bid_price", "ask_price", "bid_volume", "ask_volume"]

def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()

def utc(ms: int) -> str:
    return dt.datetime.fromtimestamp(ms / 1000, tz=dt.timezone.utc).isoformat()

class Bar:
    __slots__ = ("bucket", "bo", "bh", "bl", "bc", "ao", "ah", "al", "ac", "spread", "bv", "av", "ticks")
    def __init__(self, bucket, start, end, bid, ask, bid_vol, ask_vol, spread_points):
        self.bucket = int(bucket)
        self.bo = float(bid[start]); self.bh = float(np.max(bid[start:end]))
        self.bl = float(np.min(bid[start:end])); self.bc = float(bid[end - 1])
        self.ao = float(ask[start]); self.ah = float(np.max(ask[start:end]))
        self.al = float(np.min(ask[start:end])); self.ac = float(ask[end - 1])
        self.spread = int(spread_points[end - 1])
        self.bv = float(np.sum(bid_vol[start:end], dtype=np.float64))
        self.av = float(np.sum(ask_vol[start:end], dtype=np.float64))
        self.ticks = end - start
    def merge(self, other):
        if self.bucket != other.bucket:
            raise ValueError("Cannot merge different M15 buckets")
        self.bh = max(self.bh, other.bh); self.bl = min(self.bl, other.bl); self.bc = other.bc
        self.ah = max(self.ah, other.ah); self.al = min(self.al, other.al); self.ac = other.ac
        self.spread = other.spread; self.bv += other.bv; self.av += other.av; self.ticks += other.ticks

class Writer:
    def __init__(self, path: Path):
        self.path = path
        self.stream = path.open("w", encoding="utf-8", newline="")
        self.writer = csv.writer(self.stream, lineterminator="\n")
        self.writer.writerow(HEADER)
        self.pending = None; self.rows = 0; self.first = None; self.last = None; self.tick_rows = 0
    def emit(self, bar):
        if self.last is not None and bar.bucket <= self.last:
            raise ValueError("Generated M15 timestamps are not strictly increasing")
        self.writer.writerow([
            bar.bucket, format(bar.bo, ".10f"), format(bar.bh, ".10f"), format(bar.bl, ".10f"),
            format(bar.bc, ".10f"), bar.spread, format(bar.bv, ".12g"), format(bar.av, ".12g"),
            format(bar.ao, ".10f"), format(bar.ah, ".10f"), format(bar.al, ".10f"),
            format(bar.ac, ".10f"), bar.ticks
        ])
        if self.first is None: self.first = bar.bucket
        self.last = bar.bucket; self.rows += 1
    def consume(self, ts, bid, ask, bid_vol, ask_vol, spread_points):
        if len(ts) == 0: return
        self.tick_rows += len(ts)
        buckets = (ts // INTERVAL) * INTERVAL
        starts = np.r_[0, np.flatnonzero(buckets[1:] != buckets[:-1]) + 1].astype(np.int64)
        ends = np.r_[starts[1:], len(buckets)].astype(np.int64)
        groups = [Bar(buckets[s], int(s), int(e), bid, ask, bid_vol, ask_vol, spread_points)
                  for s, e in zip(starts, ends)]
        if self.pending is not None:
            if groups and groups[0].bucket == self.pending.bucket:
                self.pending.merge(groups.pop(0))
            if groups:
                self.emit(self.pending); self.pending = None
            else:
                return
        for group in groups[:-1]: self.emit(group)
        self.pending = groups[-1]
    def close(self):
        if self.pending is not None:
            self.emit(self.pending); self.pending = None
        self.stream.flush(); self.stream.close()

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args()
    files = sorted(args.input.rglob("*.parquet"))
    if len(files) != 174:
        raise ValueError(f"Expected 174 Parquet partitions, found {len(files)}")
    args.output_dir.mkdir(parents=True, exist_ok=True)
    out = args.output_dir / "XAUUSD_M15_HF_TICK_UTC.csv"
    out.unlink(missing_ok=True)
    for path in (out.with_suffix(".meta.json"), out.with_suffix(".meta.txt"),
                 args.output_dir / "hf_xauusd_tick_conversion_summary.json"):
        path.unlink(missing_ok=True)

    writer = Writer(out)
    previous_ts = None; input_rows = 0; accepted_rows = 0
    first_tick = None; last_tick = None; input_hashes = []
    point_check_count = 0; max_point_error = 0.0
    try:
        for file_index, path in enumerate(files, start=1):
            parquet = pq.ParquetFile(path)
            schema = parquet.schema_arrow
            missing = [name for name in REQUIRED if name not in schema.names]
            if missing: raise ValueError(f"{path}: missing columns {missing}")
            ts_type = schema.field("timestamp").type
            if not pa.types.is_timestamp(ts_type) or ts_type.unit != "ms" or ts_type.tz not in (None, "UTC", "utc"):
                raise ValueError(f"{path}: unexpected timestamp type {ts_type}")
            local_rows = 0
            for batch in parquet.iter_batches(columns=REQUIRED, batch_size=250_000):
                columns = {name: batch.column(batch.schema.get_field_index(name)) for name in REQUIRED}
                if any(column.null_count for column in columns.values()):
                    raise ValueError(f"{path}: null required field")
                ts = columns["timestamp"].cast(pa.int64()).to_numpy(zero_copy_only=False).astype(np.int64, copy=False)
                bid = columns["bid_price"].to_numpy(zero_copy_only=False).astype(np.float64, copy=False)
                ask = columns["ask_price"].to_numpy(zero_copy_only=False).astype(np.float64, copy=False)
                bid_vol = columns["bid_volume"].to_numpy(zero_copy_only=False).astype(np.float64, copy=False)
                ask_vol = columns["ask_volume"].to_numpy(zero_copy_only=False).astype(np.float64, copy=False)
                if not len(ts): continue
                if np.any(np.diff(ts) < 0): raise ValueError(f"{path}: timestamps decrease within batch")
                if previous_ts is not None and int(ts[0]) < previous_ts:
                    raise ValueError(f"Parquet sequence is not chronological at {path}")
                previous_ts = int(ts[-1]); n = len(ts)
                input_rows += n; local_rows += n
                if not (np.isfinite(bid).all() and np.isfinite(ask).all() and
                        np.isfinite(bid_vol).all() and np.isfinite(ask_vol).all()):
                    raise ValueError(f"{path}: non-finite numeric values")
                if np.any(bid <= 0) or np.any(ask < bid): raise ValueError(f"{path}: invalid Bid/Ask quote")
                if np.any(bid_vol < 0) or np.any(ask_vol < 0): raise ValueError(f"{path}: negative volume")

                bid_points = bid / POINT
                ask_points = ask / POINT
                spread_points_float = (ask - bid) / POINT
                errors = (
                    np.abs(bid_points - np.rint(bid_points)),
                    np.abs(ask_points - np.rint(ask_points)),
                    np.abs(spread_points_float - np.rint(spread_points_float))
                )
                error = max(float(x.max(initial=0.0)) for x in errors)
                max_point_error = max(max_point_error, error); point_check_count += n
                if error > 1e-5:
                    raise ValueError(f"{path}: point-grid mismatch ({error}); no rounding applied")
                spread_points = np.rint(spread_points_float).astype(np.int64)

                writer.consume(ts, bid, ask, bid_vol, ask_vol, spread_points)
                accepted_rows += n
                if first_tick is None: first_tick = int(ts[0])
                last_tick = int(ts[-1])

            digest = sha256(path)
            input_hashes.append({
                "path": str(path.relative_to(args.input)), "rows": parquet.metadata.num_rows,
                "bytes": path.stat().st_size, "sha256": digest
            })
            print(f"VALIDATED_PARTITION {file_index}/174 rows={local_rows} sha256={digest}", flush=True)
    finally:
        writer.close()

    if input_rows != 286_823_542 or accepted_rows != 286_823_542:
        raise ValueError(f"Expected 286823542 ticks, got input={input_rows} accepted={accepted_rows}")
    if writer.rows != 118_272: raise ValueError(f"Expected 118272 M15 bars, got {writer.rows}")
    csv_hash = sha256(out)
    if csv_hash != "6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086":
        raise ValueError(f"Output hash does not match previously retained M15 dataset: {csv_hash}")

    meta = {
        "export_status": "PASS", "source": "HUGGINGFACE_CARLOSSILVA1_XAUUSD_TICKS",
        "dataset": SOURCE, "dataset_revision": REVISION, "license": LICENSE,
        "attribution": "CarlosSilva1, XAU/USD Tick Data, Hugging Face dataset, CC-BY-4.0",
        "symbol": "XAUUSD", "timeframe": "M15", "timeframe_minutes": 15,
        "time_basis": "UTC_EPOCH_MILLISECONDS",
        "price_basis": "BID_OHLC_WITH_ASK_OHLC_AND_OBSERVED_LAST_TICK_SPREAD",
        "spread_semantics": "(ask-bid)/0.001 on final observed tick in each UTC M15 bar",
        "point": POINT, "digits": DIGITS, "rows": writer.rows, "tick_rows_in_window": accepted_rows,
        "first_bar_utc": utc(writer.first), "last_bar_utc": utc(writer.last),
        "first_tick_utc": utc(first_tick), "last_tick_utc": utc(last_tick),
        "synthetic_bars": 0, "interpolation": 0, "gap_filling": 0, "resampling": 0,
        "derived_from_observed_ticks": True, "input_files": len(files), "input_rows": input_rows,
        "input_sha256": input_hashes,
        "spread_point_check": {
            "checked_ticks": point_check_count, "max_fractional_point_error": max_point_error,
            "tolerance": 1e-5, "pass": True
        },
        "csv_file": out.name, "csv_bytes": out.stat().st_size, "csv_sha256": csv_hash
    }
    meta_json = out.with_suffix(".meta.json")
    meta_json.write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    meta_txt = out.with_suffix(".meta.txt")
    meta_txt.write_text("\n".join([
        "export_status=PASS", f"source={meta['source']}", "symbol=XAUUSD", "timeframe=M15",
        "timeframe_minutes=15", "time_basis=UTC_EPOCH_MILLISECONDS", "point=0.001", "digits=3",
        f"dataset={SOURCE}", f"dataset_revision={REVISION}", f"license={LICENSE}",
        f"first_bar_utc={meta['first_bar_utc']}", f"last_bar_utc={meta['last_bar_utc']}",
        f"csv_sha256={csv_hash}"
    ]) + "\n", encoding="utf-8")
    summary = {
        "status": "PASS", "source": SOURCE, "dataset_revision": REVISION, "license": LICENSE,
        "tick_rows": input_rows, "parquet_partitions": len(files),
        "first_tick_utc": utc(first_tick), "last_tick_utc": utc(last_tick),
        "m15_bars": writer.rows, "m15_csv_sha256": csv_hash,
        "point_check_max_fractional_error": max_point_error
    }
    (args.output_dir / "hf_xauusd_tick_conversion_summary.json").write_text(
        json.dumps(summary, indent=2) + "\n", encoding="utf-8"
    )
    print(f"HF_XAUUSD_M15_PASS ticks={input_rows} partitions={len(files)} bars={writer.rows} sha256={csv_hash}")

if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(f"HF_M15_CONVERT_FAIL {type(exc).__name__}: {exc}", file=sys.stderr)
        raise SystemExit(2)
