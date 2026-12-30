#!/usr/bin/env python3
"""Verify bar/pivot/calibration identity for the retained Root-refinement chain.

This validates the 21 boundaries in rootValidation against the canonical HF
M15 24M CSV and the Full Return PIVOT_CALIBRATION ledger. It deliberately does
not assert that unresolved refinement-attempt legs are the selected Root's
unresolved legs.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import re
import sys
from pathlib import Path

SEGMENT = re.compile(
    r"G(?P<group>\d+):(?P<label>[^@]+)@(?P<start>\d+)-(?P<end>\d+):"
    r"v(?P<valid>\d+):r(?P<reason>\d+):(?P<why>.*)"
)


def key_values(line: str) -> dict[str, str]:
    return dict(re.findall(r"(\w+)=([^ ]+)", line))


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def fail(message: str) -> int:
    print(f"FAIL: {message}", file=sys.stderr)
    return 2


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("probe_log", type=Path)
    parser.add_argument("m15_csv", type=Path)
    args = parser.parse_args()

    log_text = args.probe_log.read_text(encoding="utf-8")
    snapshot = next((line for line in log_text.splitlines() if line.startswith("SNAPSHOT ")), None)
    if snapshot is None:
        return fail("SNAPSHOT line not found")
    snap = key_values(snapshot)
    root_match = re.search(r'rootValidation="([^"]*)"', snapshot)
    if root_match is None:
        return fail("rootValidation field not found")

    segments: list[dict[str, str]] = []
    for item in root_match.group(1).split(";"):
        match = SEGMENT.fullmatch(item)
        if match is None:
            return fail(f"malformed rootValidation segment: {item}")
        segments.append(match.groupdict())
    if len(segments) != 20:
        return fail(f"expected 20 rootValidation segments, found {len(segments)}")

    segments.sort(key=lambda item: (int(item["start"]), int(item["end"])))
    for index in range(len(segments) - 1):
        if int(segments[index]["end"]) != int(segments[index + 1]["start"]):
            return fail(f"bar gap/overlap between {segments[index]} and {segments[index + 1]}")

    boundaries = sorted({int(value) for item in segments for value in (item["start"], item["end"])})
    if len(boundaries) != 21:
        return fail(f"expected 21 unique boundaries, found {len(boundaries)}")

    with args.m15_csv.open("r", encoding="utf-8", newline="") as stream:
        bars = list(csv.DictReader(stream))
    if snap.get("bars") != str(len(bars)):
        return fail(f"bar count mismatch: SNAPSHOT={snap.get('bars')} CSV={len(bars)}")

    calibrations: dict[int, list[dict[str, str]]] = {}
    for line in log_text.splitlines():
        if line.startswith("PIVOT_CALIBRATION "):
            record = key_values(line)
            if record.get("method") == snap.get("method"):
                timestamp = int(record["extremeTime"])
                calibrations.setdefault(timestamp, []).append(record)

    verified: list[dict[str, object]] = []
    missing: list[int] = []
    for bar_index in boundaries:
        if not 0 <= bar_index < len(bars):
            return fail(f"boundary bar index outside CSV: {bar_index}")
        bar = bars[bar_index]
        bar_time = int(bar["timestamp"]) // 1000
        pivot_candidates = calibrations.get(bar_time, [])
        if not pivot_candidates:
            missing.append(bar_index)
            continue
        # A small number of unrelated ledger entries may share an extremeTime.
        # For a chain boundary, resolve only by an exact candle-extreme match.
        matching = [
            candidate for candidate in pivot_candidates
            if abs(float(candidate["price"]) -
                   float(bar["high"] if int(candidate["isHigh"]) else bar["low"])) <= 1.0e-9
        ]
        if len(matching) != 1:
            return fail(f"boundary bar {bar_index} has {len(matching)} exact calibration matches")
        pivot = matching[0]
        extreme_time = int(pivot["extremeTime"])
        confirmed_time = int(pivot["confirmedTime"])
        is_high = int(pivot["isHigh"])
        price = float(pivot["price"])
        candle_extreme = float(bar["high"] if is_high else bar["low"])
        verified.append({
            "bar": bar_index,
            "time": extreme_time,
            "pivot_id": int(pivot["pivotId"]),
            "side": "HIGH" if is_high else "LOW",
            "price": price,
            "candle_extreme": candle_extreme,
            "price_matches_candle": abs(price - candle_extreme) <= 1.0e-9,
            "complete_window": pivot["completeWindow"] == "1",
            "lookahead_bars": int(pivot["lookaheadBars"]),
            "confirmed_after_extreme": confirmed_time >= extreme_time,
            "confirmed_time": confirmed_time,
            "profile_id": pivot["profileId"],
        })

    if missing:
        return fail(f"missing calibration pivots for boundary bars {missing}")
    if len({int(item["pivot_id"]) for item in verified}) != len(verified):
        return fail("pivot IDs are not unique across boundaries")
    if len({str(item["profile_id"]) for item in verified}) != 1:
        return fail("boundary pivots do not share one calibration profile")
    if any(not item["complete_window"] for item in verified):
        return fail("one or more boundary pivots have incomplete calibration windows")
    if any(item["lookahead_bars"] != 0 for item in verified):
        return fail("one or more boundary pivots have nonzero lookahead")
    if any(not item["confirmed_after_extreme"] for item in verified):
        return fail("one or more pivots are confirmed before their extreme")
    if any(not item["price_matches_candle"] for item in verified):
        return fail("one or more pivot prices differ from candle high/low")
    if any(verified[i]["side"] == verified[i + 1]["side"] for i in range(len(verified) - 1)):
        return fail("pivot sides do not alternate")

    print(f"probe_log_sha256={sha256(args.probe_log)}")
    print(f"canonical_m15_csv_sha256={sha256(args.m15_csv)}")
    print(f"probe_bar_count={snap['bars']} csv_bar_count={len(bars)}")
    print(f"root_validation_segments={len(segments)} unique_boundaries={len(boundaries)}")
    print(f"calibration_pivots={sum(len(items) for items in calibrations.values())} distinct_extreme_times={len(calibrations)} matched_boundaries={len(verified)} missing_boundaries=0")
    print(f"complete_windows={sum(bool(item['complete_window']) for item in verified)}")
    print(f"zero_lookahead={sum(item['lookahead_bars'] == 0 for item in verified)}")
    print(f"confirmed_after_extreme={sum(bool(item['confirmed_after_extreme']) for item in verified)}")
    print(f"pivot_price_matches_candle_extreme={sum(bool(item['price_matches_candle']) for item in verified)}")
    print("unique_profile_ids=%d" % len(set(str(item.get("profile_id")) for item in verified)))
    print("alternating_high_low_sequence=true")
    print("boundary_rows:")
    for item in verified:
        print(
            f"  bar={item['bar']} pivotId={item['pivot_id']} side={item['side']} "
            f"price={item['price']:.6f} extremeTime={item['time']} "
            f"confirmedTime={item['confirmed_time']} profileId={item['profile_id']}"
        )
    print("scope=causal confirmed-pivot validity of refinement-attempt chain boundaries; selected-Root unresolved identity is NOT proven")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
