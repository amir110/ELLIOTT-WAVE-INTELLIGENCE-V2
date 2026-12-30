#!/usr/bin/env python3
"""Reconcile retained Root validated D0 WAVE records with valid refinement detail.

This does not claim unresolved refinement legs are the selected Root's unresolved legs.
"""
from __future__ import annotations
import argparse, hashlib, re, sys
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
    attempt_rows = []
    for item in match.group(1).split(";"):
        row = ROOT_DETAIL.fullmatch(item)
        if row is None:
            print(f"FAIL: malformed rootValidation item: {item}", file=sys.stderr)
            return 2
        attempt_rows.append(row.groupdict())
    attempt_valid = set()
    attempt_unresolved = []
    for row in attempt_rows:
        if row["valid"] == "1":
            label = row["label"]
            if label.startswith("W") and label[1:] in {"1", "2", "3", "4", "5"}:
                label = label[1:]
            attempt_valid.add((row["group"], label, row["start"], row["end"]))
        else:
            attempt_unresolved.append(row)
    selected_valid = set()
    for line in lines:
        if not line.startswith("WAVE "):
            continue
        wave = fields(line)
        if (wave.get("degree") == "0" and wave.get("validated") == "1" and
                wave.get("inProgress") == "0" and wave.get("alternate") == "0"):
            selected_valid.add((wave["group"], wave["label"], wave["startBar"], wave["endBar"]))
    completed = int(snap.get("selectedRootCompletedLegs", "-1"))
    validated = int(snap.get("selectedRootValidatedLegs", "-1"))
    unresolved = int(snap.get("selectedRootUnvalidatedLegs", "-1"))
    check_counts = (len(attempt_rows) == 20 and len(attempt_valid) == 13 and
                    len(attempt_unresolved) == 7 and completed == 20 and
                    validated == 13 and unresolved == 7)
    check_sets = attempt_valid == selected_valid and len(selected_valid) == 13
    print(f"log_sha256={hashlib.sha256(raw).hexdigest()}")
    print(f"selected_root_counts=completed:{completed},validated:{validated},unresolved:{unresolved}")
    print(f"refinement_detail_counts=completed:{len(attempt_rows)},validated:{len(attempt_valid)},unresolved:{len(attempt_unresolved)}")
    print(f"emitted_selected_degree0_validated_waves={len(selected_valid)}")
    print(f"validated_segment_sets_match={str(check_sets).lower()}")
    print("unresolved_refinement_attempt_segments:")
    for row in attempt_unresolved:
        print(f"  G{row['group']}:{row['label']} bars={row['start']}-{row['end']} reason={row['why']}")
    print("scope=validated-subset correspondence only; unresolved-leg identity is NOT proven")
    return 0 if check_counts and check_sets else 1

if __name__ == "__main__":
    raise SystemExit(main())
