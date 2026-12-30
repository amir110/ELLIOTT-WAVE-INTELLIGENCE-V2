#!/usr/bin/env python3
"""Classify retained G6:W1 alternate candidates from focused trace output.

No candidate found in this retained-alternate list is not an exhaustive proof
that no Leading Diagonal candidate exists in the full enumerator search.
"""
from __future__ import annotations
import hashlib
import sys
from pathlib import Path

TARGET_START = "52125"
TARGET_END = "52614"
TARGET_ROLE = "IMPULSE_1"


def parse_fields(line: str) -> dict[str, str]:
    fields: dict[str, str] = {}
    for part in line.strip().split("|")[1:]:
        if "=" in part:
            key, value = part.split("=", 1)
            fields[key] = value
    return fields


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: check_g6_w1_alt_candidates.py <focused-trace.log>", file=sys.stderr)
        return 2
    path = Path(sys.argv[1])
    raw = path.read_bytes()
    text = raw.decode("utf-8", errors="strict")
    section = ""
    in_target = False
    winner_rows: list[dict[str, str]] = []
    alternate_rows: list[dict[str, str]] = []
    for line in text.splitlines():
        if line.startswith("TRACE_GROUP="):
            section = line.partition("=")[2]
            in_target = section == "G6_IN_PROGRESS_IMPULSE_W1"
            continue
        if not in_target:
            continue
        if line.startswith("FOCUSED_RESOLVED_COUNT|"):
            row = parse_fields(line)
            if row.get("role") == TARGET_ROLE and row.get("startBar") == TARGET_START and row.get("endBar") == TARGET_END:
                winner_rows.append(row)
        elif line.startswith("FOCUSED_ALTERNATE_COUNT|"):
            row = parse_fields(line)
            if row.get("role") == TARGET_ROLE and row.get("startBar") == TARGET_START and row.get("endBar") == TARGET_END:
                alternate_rows.append(row)

    print(f"trace_sha256={hashlib.sha256(raw).hexdigest()}")
    print(f"target=G6:W1 bars={TARGET_START}-{TARGET_END}")
    print(f"selected_winner_rows={len(winner_rows)}")
    print(f"retained_alternate_rows={len(alternate_rows)}")
    if not winner_rows:
        print("TECHNICAL_STATUS=FAIL_NO_SELECTED_G6_W1_RESOLVER_ROW")
        return 1

    for index, row in enumerate(winner_rows):
        print(
            "WINNER[{}] kind={} diag={} patternBit={} validated={} reason={} pivots={}".format(
                index, row.get("kind", "?"), row.get("diag", "not_emitted"),
                row.get("patternBit", "?"), row.get("structureValidated", "?"),
                row.get("validationReasonMask", "?"), row.get("pivotBars", "?")
            )
        )

    leading = [row for row in alternate_rows if row.get("diag") == "1" and row.get("patternBit") == "2"]
    validated = [row for row in leading if row.get("structureValidated") == "1" and row.get("validationReasonMask") == "0"]
    print(f"leading_diagonal_alternates={len(leading)}")
    print(f"validated_leading_diagonal_alternates={len(validated)}")
    for index, row in enumerate(alternate_rows):
        print(
            "ALT[{}] scale={} mode={} kind={} diag={} patternBit={} validated={} reason={} pivots={}".format(
                index, row.get("scaleIndex", "?"), row.get("modeIndex", "?"),
                row.get("kind", "?"), row.get("diag", "?"), row.get("patternBit", "?"),
                row.get("structureValidated", "?"), row.get("validationReasonMask", "?"),
                row.get("pivotBars", "?")
            )
        )
        for leg in range(1, 6):
            if f"leg{leg}Checked" in row:
                print(
                    "  LEG{} checked={} validated={} reason={} endpointBar={}".format(
                        leg, row.get(f"leg{leg}Checked"), row.get(f"leg{leg}Validated"),
                        row.get(f"leg{leg}Reason", "?"), row.get(f"leg{leg}Bar", "?")
                    )
                )

    print("TECHNICAL_STATUS=PASS_TRACE_COMPLETED")
    if validated:
        print("FINDING=VALIDATED_LEADING_DIAGONAL_ALTERNATE_RETAINED; ROOT_RESELECTION_STILL_REQUIRED")
    elif leading:
        print("FINDING=LEADING_DIAGONAL_ALTERNATE_RETAINED_BUT_UNRESOLVED")
    else:
        print("FINDING=NO_LEADING_DIAGONAL_IN_RETAINED_ALTERNATES; NOT_AN_EXHAUSTIVE_NO_CANDIDATE_PROOF")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
