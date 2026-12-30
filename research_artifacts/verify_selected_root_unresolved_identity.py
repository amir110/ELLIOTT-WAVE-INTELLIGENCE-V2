#!/usr/bin/env python3
"""Recover selected-root unresolved D0 slot identities from the original Full Return.

The Full Return predates selectedRootLegValidationDetail. This verifier
correlates selected WAVE vector indices, the valid refinement-attempt rows,
the root-top pivot prefix, and the canonical HF M15 CSV.

It recovers unresolved selected-root slots and their segment geometry. It
does NOT transfer refinement-attempt reason masks onto the selected Root.
"""
from __future__ import annotations
import argparse
import csv
import hashlib
import re
import sys
from pathlib import Path

SEG = re.compile(
    r"G(?P<group>\d+):(?P<label>[^@]+)@(?P<start>\d+)-(?P<end>\d+):"
    r"v(?P<valid>\d+):r(?P<reason>\d+):(?P<why>.*)"
)


def kv(line: str) -> dict[str, str]:
    return dict(re.findall(r"(\w+)=([^ ]+)", line))


def sha(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def fail(message: str) -> int:
    print("FAIL: " + message, file=sys.stderr)
    return 2


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("probe_log", type=Path)
    parser.add_argument("m15_csv", type=Path)
    args = parser.parse_args()

    raw = args.probe_log.read_bytes()
    lines = raw.decode("utf-8").splitlines()
    snapshot_line = next((line for line in lines if line.startswith("SNAPSHOT ")), None)
    if snapshot_line is None:
        return fail("SNAPSHOT line missing")
    snapshot = kv(snapshot_line)
    detail_match = re.search(r'rootValidation="([^"]*)"', snapshot_line)
    if detail_match is None:
        return fail("rootValidation detail missing")

    attempt_rows = []
    for item in detail_match.group(1).split(";"):
        match = SEG.fullmatch(item)
        if match is None:
            return fail("malformed rootValidation item: " + item)
        attempt_rows.append(match.groupdict())

    selected_waves = []
    for line in lines:
        if not line.startswith("WAVE "):
            continue
        wave = kv(line)
        if wave.get("degree") == "0" and wave.get("alternate") == "0":
            selected_waves.append(wave)
    waves_by_index = {int(wave["index"]): wave for wave in selected_waves}

    completed = int(snapshot.get("selectedRootCompletedLegs", "-1"))
    validated = int(snapshot.get("selectedRootValidatedLegs", "-1"))
    unresolved = int(snapshot.get("selectedRootUnvalidatedLegs", "-1"))
    if (completed, validated, unresolved) != (20, 13, 7):
        return fail(f"unexpected selected-root counts {(completed, validated, unresolved)}")
    if len(attempt_rows) != 20:
        return fail(f"expected 20 refinement-attempt slots, found {len(attempt_rows)}")

    unresolved_slots = []
    valid_matches = []
    for index, row in enumerate(attempt_rows):
        wave = waves_by_index.get(index)
        if row["valid"] == "1":
            if wave is None:
                return fail(f"attempt-valid slot {index} absent from selected WAVE output")
            label = row["label"]
            if label.startswith("W") and label[1:] in {"1", "2", "3", "4", "5"}:
                label = label[1:]
            observed = (wave["group"], wave["label"], wave["startBar"], wave["endBar"])
            expected = (row["group"], label, row["start"], row["end"])
            if observed != expected:
                return fail(f"valid slot {index} mismatch: {observed} != {expected}")
            if wave["validated"] != "1" or wave["inProgress"] != "0":
                return fail(f"slot {index} is not a completed validated WAVE")
            valid_matches.append(index)
        else:
            if wave is not None:
                return fail(f"attempt-unresolved slot {index} unexpectedly emitted a WAVE")
            unresolved_slots.append(index)

    actual_gaps = sorted(set(range(20)) - set(waves_by_index))
    if actual_gaps != unresolved_slots:
        return fail(f"selected WAVE index gaps {actual_gaps} != attempt unresolved slots {unresolved_slots}")
    if len(valid_matches) != 13 or len(unresolved_slots) != 7:
        return fail("valid/unresolved slot counts disagree")

    first_wave = waves_by_index.get(0)
    g4c = waves_by_index.get(15)
    g6w2 = waves_by_index.get(20)
    if not first_wave or not g4c or not g6w2:
        return fail("required anchor/neighboring WAVE rows missing")
    anchor_bar = int(first_wave["startBar"])
    start = int(g4c["endBar"])
    end = int(g6w2["startBar"])
    if (start, end) != (51101, 52614):
        return fail(f"G5/G6 bracketing changed: {(start, end)}")

    with args.m15_csv.open("r", encoding="utf-8", newline="") as stream:
        bars = list(csv.DictReader(stream))
    if len(bars) != int(snapshot["bars"]):
        return fail("M15 CSV bar count differs from Full Return")
    anchor_time = int(bars[anchor_bar]["timestamp"]) // 1000

    calibration = []
    for line in lines:
        if line.startswith("PIVOT_CALIBRATION "):
            row = kv(line)
            if row.get("method") == snapshot.get("method"):
                calibration.append(row)

    # The first root-top MergeSwingLedger call occurs before any child requests.
    # PivotLedger assigns monotonically increasing IDs at first insertion.
    root_top = [row for row in calibration if int(row["pivotId"]) <= 276]
    if len(root_top) != 276:
        return fail("calibrated root-top prefix does not contain 276 pivots")
    root_top.sort(key=lambda row: int(row["pivotId"]))
    if [int(row["pivotId"]) for row in root_top] != list(range(1, 277)):
        return fail("root-top pivot IDs 1..276 are not continuous")
    if not all(int(root_top[i]["extremeTime"]) < int(root_top[i + 1]["extremeTime"]) for i in range(275)):
        return fail("root-top pivot times are not strictly increasing")
    if not all(root_top[i]["isHigh"] != root_top[i + 1]["isHigh"] for i in range(275)):
        return fail("root-top pivot sides do not alternate")

    bar_by_time = {int(row["timestamp"]) // 1000: i for i, row in enumerate(bars)}
    bar_to_pivot = {}
    for row in root_top:
        bar = bar_by_time.get(int(row["extremeTime"]))
        if bar is None:
            return fail(f"root-top pivot {row['pivotId']} has no exact M15 bar")
        bar_to_pivot[bar] = int(row["pivotId"])

    # Four unresolved selected-root slots run from G4:C's known end to G6:W2's
    # known start. Only four consecutive root-top intervals exist in this span.
    g5_boundaries = [start]
    g5_boundaries.extend(bar for bar in sorted(bar_to_pivot) if start < bar < end)
    g5_boundaries.append(end)
    if len(g5_boundaries) != 5:
        return fail(f"expected five top-pivot boundaries for four unresolved slots: {g5_boundaries}")
    g5_pivot_ids = [bar_to_pivot[bar] for bar in g5_boundaries]
    if g5_pivot_ids != list(range(g5_pivot_ids[0], g5_pivot_ids[0] + 5)):
        return fail(f"G5/G6 boundary pivots are not consecutive: {g5_pivot_ids}")

    # G3's missing A/C/E slots are bounded by the adjacent validated B/D waves.
    g3_ranges = {}
    for index in (8, 10, 12):
        previous = waves_by_index[index - 1]
        following = waves_by_index[index + 1]
        begin = int(previous["endBar"])
        finish = int(following["startBar"])
        if begin >= finish:
            return fail(f"G3 slot {index} has invalid adjacent-wave boundaries")
        g3_ranges[index] = (begin, finish)

    if 19 not in unresolved_slots or int(g6w2["startBar"]) != g5_boundaries[-1]:
        return fail("G6 W1 / in-progress W2 continuity failed")

    print("probe_log_sha256=" + sha(args.probe_log))
    print("hf_m15_csv_sha256=" + sha(args.m15_csv))
    print(f"selected_root_counts=completed:{completed},validated:{validated},unresolved:{unresolved}")
    print(f"selected_root_anchor=bar:{anchor_bar},time:{anchor_time}")
    print("selected_root_D0_WAVE_indices=" + ",".join(str(i) for i in sorted(waves_by_index)))
    print("attempt_valid_slots_match_selected_WAVEs=" + ",".join(map(str, valid_matches)))
    print("selected_root_unresolved_slot_indices=" + ",".join(map(str, unresolved_slots)))
    print("G3_unresolved_selected_slot_geometry:")
    for index, (begin, finish) in g3_ranges.items():
        print(f"  slot={index} aligned_label={attempt_rows[index]['label']} bars={begin}-{finish}")
    print("G5_G6_unresolved_selected_slot_geometry:")
    aligned_labels = {16: "G5:A", 17: "G5:B", 18: "G5:C", 19: "G6:W1"}
    for offset, index in enumerate((16, 17, 18, 19)):
        print(
            f"  slot={index} aligned_label={aligned_labels[index]} "
            f"bars={g5_boundaries[offset]}-{g5_boundaries[offset + 1]} "
            f"rootPivotIds={g5_pivot_ids[offset]}->{g5_pivot_ids[offset + 1]}"
        )
    print("root_top_pivot_prefix=276_confirmed_pivots_chronological_and_alternating=true")
    print("slot_mapping=13_valid_attempt_rows_match_selected_WAVEs_by_index;7_unresolved_attempt_slots_equal_selected_WAVE_index_gaps")
    print("scope=unresolved selected-root slots and geometry recovered; selected-root reason masks are not recovered from this old Return")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
