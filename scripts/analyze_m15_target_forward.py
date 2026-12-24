#!/usr/bin/env python3
"""Forward-only audit of projected Elliott targets from C++ Probe logs.

Target direction is reconstructed exactly as the target builder does it:
compare projectedPrice with the source/incomplete wave's startPrice. The
as-of Bid close is then checked to distinguish already-passed projections
from levels still ahead. Only later bars are searched for future touches.

OHLC cannot prove the path through a level when a bar opens beyond it; such
cases are labeled GAP_OPEN_BEYOND, not ordinary traded-at-level touches.
"""
from __future__ import annotations
import argparse, csv, datetime as dt, json, re
from pathlib import Path


def parse_kv(line: str) -> dict[str, str]:
    return dict(re.findall(r"(\w+)=([^\s]+)", line))


def iso(epoch: int | None) -> str | None:
    return dt.datetime.fromtimestamp(epoch, dt.timezone.utc).isoformat().replace("+00:00", "Z") if epoch else None


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--csv", type=Path, required=True, help="Observed Bid/Ask-derived M15 OHLC CSV")
    ap.add_argument("--log", type=Path, required=True, help="C++ target coverage Probe log")
    ap.add_argument("--out", type=Path, required=True)
    args = ap.parse_args()

    rows = []
    with args.csv.open(newline="", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f)
        required = {"timestamp", "open", "high", "low", "close"}
        if not required.issubset(set(reader.fieldnames or [])):
            raise SystemExit(f"CSV missing columns: {sorted(required - set(reader.fieldnames or []))}")
        previous = -1
        for x in reader:
            t = int(x["timestamp"]) // 1000
            if t <= previous:
                raise SystemExit("Non-increasing M15 timestamps")
            previous = t
            rows.append({"t": t, "open": float(x["open"]), "high": float(x["high"]),
                         "low": float(x["low"]), "close": float(x["close"])})
    if len(rows) < 500:
        raise SystemExit("M15 input below engine minimum")
    row_index = {r["t"]: i for i, r in enumerate(rows)}

    lines = args.log.read_text(encoding="utf-8", errors="replace").splitlines()
    waves: dict[tuple[int, int], dict[str, str]] = {}
    target_lines = []
    for line in lines:
        if line.startswith("WAVE "):
            d = parse_kv(line)
            waves[(int(d["snapshot"]), int(d["index"]))] = d
        elif line.startswith("TARGET "):
            target_lines.append(parse_kv(line))

    targets = []
    for target in target_lines:
        snap = int(target["snapshotTime"])
        wi = int(target["waveIndex"])
        px = float(target["projectedPrice"])
        i = row_index.get(snap)
        if i is None:
            raise SystemExit(f"No exact as-of M15 bar for snapshot {snap}")
        wave = waves.get((snap, wi))
        if wave is None or "startPrice" not in wave:
            raise SystemExit(f"Missing source WAVE row for snapshot={snap}, waveIndex={wi}")
        origin = float(wave["startPrice"])
        close = rows[i]["close"]
        if abs(px - origin) < 1e-10:
            direction = "AT_ORIGIN"
        else:
            direction = "UP" if px > origin else "DOWN"

        if direction == "AT_ORIGIN":
            status, event = "AT_ORIGIN", None
        elif (direction == "UP" and close >= px) or (direction == "DOWN" and close <= px):
            status, event = "ALREADY_PASSED_AT_SNAPSHOT", None
        else:
            status, event = "NO_FUTURE_TOUCH", None
            for r in rows[i + 1:]:
                if direction == "UP":
                    if r["open"] >= px:
                        status = "GAP_OPEN_BEYOND"
                        event = {"timeUTC": iso(r["t"]), "open": r["open"], "high": r["high"],
                                 "low": r["low"], "close": r["close"]}
                        break
                    if r["high"] >= px:
                        status = "INTRABAR_CROSS"
                        event = {"timeUTC": iso(r["t"]), "open": r["open"], "high": r["high"],
                                 "low": r["low"], "close": r["close"]}
                        break
                else:
                    if r["open"] <= px:
                        status = "GAP_OPEN_BEYOND"
                        event = {"timeUTC": iso(r["t"]), "open": r["open"], "high": r["high"],
                                 "low": r["low"], "close": r["close"]}
                        break
                    if r["low"] <= px:
                        status = "INTRABAR_CROSS"
                        event = {"timeUTC": iso(r["t"]), "open": r["open"], "high": r["high"],
                                 "low": r["low"], "close": r["close"]}
                        break

        targets.append({
            "snapshotUTC": iso(snap), "index": int(target["index"]), "waveIndex": wi,
            "waveLabel": wave.get("label"), "ratio": float(target["ratio"]),
            "projectionOriginPrice": origin, "snapshotBidClose": close,
            "projectedPrice": px, "directionFromProjectionOrigin": direction,
            "projectionBasisValidated": int(target.get("projectionBasisValidated", "0")),
            "builderActualPriceAcceptedAtSnapshot": int(target.get("actualPriceAccepted", "0")),
            "status": status, "event": event,
        })

    from collections import Counter
    counts = Counter(x["status"] for x in targets)
    summary = {
        "dataset": "CarlosSilva1/xauusd-ticks; observed Bid/Ask tick-derived M15 OHLC",
        "datasetRevision": "d14fc64dc3b0452732e60662d94b500a6bb3d534",
        "license": "CC-BY-4.0",
        "bars": len(rows), "firstUTC": iso(rows[0]["t"]), "lastUTC": iso(rows[-1]["t"]),
        "targetRecords": len(targets), "statusCounts": dict(counts),
        "method": "Direction=sign(projectedPrice - sourceWave.startPrice), matching CEWTargetBuilder origin direction; compare as-of Bid close to projected price before scanning only later Bid OHLC bars. A future bar opening beyond a level is GAP_OPEN_BEYOND, not counted as an intrabar touch.",
        "targets": targets,
    }
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({k: v for k, v in summary.items() if k != "targets"}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
