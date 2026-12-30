#!/usr/bin/env python3
"""Reconcile retained Root's emitted validated D0 WAVE records with the
valid subset of rootValidation detail, and check the attempted chain's
bar-to-bar continuity through the live W2.

This does NOT claim that unresolved refinement legs are identical to the
selected Root's unresolved legs.
"""
from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path

ROOT_DETAIL = re.compile(
    r"G(?P<group>\d+):(?P<label>[^@]+)@(?P<start>\d+)-(?P<end>\d+):"
    r"v(?P<valid>\d+):r(?P<reason>\d+):(?P<why>.*)"
)


def fields(line: str) -> dict[str, str]:
    return dict(re.findall(r"(\w+)=([^ ]+)", line))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("log", type=Path)
    args = parser.parse_args()
    raw = args.log.read_bytes()
    lines = raw.decode("utf-8").splitlines()
    snapshot = next((line for line in lines if line.startswith("SNAPSHOT ")), None)
    if snapshot is None:
        print("FAIL: no SNAPSHOT line", file=sys.stderr)
        return 2
    snap = fields(snapshot)
    match = re.search(r'rootValidation="([^"]*)"', snapshot)
    if match is None:
        print("FAIL: no rootValidation detail", file=sys.stderr)
        return 2

    attempt_rows: list[dict[str, str]] = []
    for item in match.group(1).split(";"):
        row = ROOT_DETAIL.fullmatch(item)
        if row is None:
            print(f"FAIL: malformed rootValidation item: {item}", file=sys.stderr)
            return 2
        attempt_rows.append(row.groupdict())

    attempt_valid: set[tuple[str, str, str, str]] = set()
    attempt_unresolved: list[dict[str, str]] = []
    for row in attempt_rows:
        if row["valid"] == "1":
            label = row["label"]
            if label.startswith("W") and label[1:] in {"1", "2", "3", "4", "5"}:
                label = label[1:]
            attempt_valid.add((row["group"], label, row["start"], row["end"]))
        else:
            attempt_unresolved.append(row)

    selected_valid: set[tuple[str, str, str, str]] = set()
    live_w2: tuple[int, int] | None = None
    for line in lines:
        if not line.startswith("WAVE "):
            continue
        wave = fields(line)
        if (wave.get("degree") == "0" and wave.get("validated") == "1" and
                wave.get("inProgress") == "0" and wave.get("alternate") == "0"):
            selected_valid.add((wave["group"], wave["label"], wave["startBar"], wave["endBar"]))
        if (wave.get("degree") == "0" and wave.get("group") == "6" and
                wave.get("label") == "2" and wave.get("inProgress") == "1" and
                wave.get("alternate") == "0"):
            live_w2 = (int(wave["startBar"]), int(wave["endBar"]))

    completed = int(snap.get("selectedRootCompletedLegs", "-1"))
    validated = int(snap.get("selectedRootValidatedLegs", "-1"))
    unresolved = int(snap.get("selectedRootUnvalidatedLegs", "-1"))
    check_counts = (len(attempt_rows) == 20 and len(attempt_valid) == 13 and
                    len(attempt_unresolved) == 7 and completed == 20 and
                    validated == 13 and unresolved == 7)
    check_sets = attempt_valid == selected_valid and len(selected_valid) == 13

    ordered = sorted(attempt_rows, key=lambda row: (int(row["start"]), int(row["end"])))
    contiguous = all(int(ordered[i]["end"]) == int(ordered[i + 1]["start"])
                     for i in range(len(ordered) - 1))
    expected_sequence = (
        [("1", x) for x in ("A", "B", "C")] +
        [("2", f"W{i}") for i in range(1, 6)] +
        [("3", x) for x in ("A", "B", "C", "D", "E")] +
        [("4", x) for x in ("A", "B", "C")] +
        [("5", x) for x in ("A", "B", "C")] +
        [("6", "W1")]
    )
    observed_sequence = [(row["group"], row["label"]) for row in ordered]
    topology_matches = observed_sequence == expected_sequence
    w2_continues = bool(ordered and live_w2 and int(ordered[-1]["end"]) == live_w2[0])

    print(f"log_sha256={hashlib.sha256(raw).hexdigest()}")
    print(f"selected_root_counts=completed:{completed},validated:{validated},unresolved:{unresolved}")
    print(f"refinement_detail_counts=completed:{len(attempt_rows)},validated:{len(attempt_valid)},unresolved:{len(attempt_unresolved)}")
    print(f"emitted_selected_degree0_validated_waves={len(selected_valid)}")
    print(f"validated_segment_sets_match={str(check_sets).lower()}")
    print(f"attempt_chain_contiguous={str(contiguous).lower()}")
    print(f"attempt_chain_topology_matches_G1_to_G6={str(topology_matches).lower()}")
    print(f"live_G6_W2_bars={live_w2}")
    print(f"attempt_G6_W1_ends_at_live_W2_start={str(w2_continues).lower()}")
    print("unresolved_refinement_attempt_segments:")
    for row in attempt_unresolved:
        print(f"  G{row['group']}:{row['label']} bars={row['start']}-{row['end']} reason={row['why']}")
    print("scope=validated-subset match and attempt-chain continuity; unresolved selected-Root identity is NOT proven")

    passed = check_counts and check_sets and contiguous and topology_matches and w2_continues
    return 0 if passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
