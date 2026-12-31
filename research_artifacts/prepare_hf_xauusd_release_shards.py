#!/usr/bin/env python3
"""Download, SHA-verify and safely extract the retained HF XAUUSD Parquet release shards."""
from __future__ import annotations
import argparse, hashlib, json, shutil, subprocess, sys, zipfile
from pathlib import Path, PurePosixPath

EXPECTED_ROWS = 286_823_542
EXPECTED_PARQUET_BYTES = 2_652_343_193
EXPECTED_PARTITIONS = 174
RELEASE_TAG = "hf-xauusd-ticks-2021-2026-v1"
REPO = "amir110/ELLIOTT-WAVE-INTELLIGENCE-V2"

def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()

def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", type=Path, required=True)
    ap.add_argument("--output", type=Path, required=True)
    args = ap.parse_args()
    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    if manifest.get("source") != "CarlosSilva1/xauusd-ticks":
        raise RuntimeError("Unexpected data source in shard manifest")
    if manifest.get("revision") != "d14fc64dc3b0452732e60662d94b500a6bb3d534":
        raise RuntimeError("Pinned HF revision mismatch")
    if manifest.get("license_declared_by_dataset_card") != "CC-BY-4.0":
        raise RuntimeError("Expected CC-BY-4.0 source declaration")
    if manifest.get("tick_rows") != EXPECTED_ROWS:
        raise RuntimeError("Tick row count mismatch in manifest")
    if manifest.get("parquet_partitions") != EXPECTED_PARTITIONS:
        raise RuntimeError("Partition count mismatch in manifest")
    if manifest.get("parquet_bytes") != EXPECTED_PARQUET_BYTES:
        raise RuntimeError("Parquet byte count mismatch in manifest")

    args.output.mkdir(parents=True, exist_ok=True)
    archive_dir = args.output / ".release-shards"
    archive_dir.mkdir(parents=True, exist_ok=True)
    parquet_root = args.output / "parquet"
    parquet_root.mkdir(parents=True, exist_ok=True)
    root = f"https://github.com/{REPO}/releases/download/{RELEASE_TAG}"

    extracted_files = []
    extracted_bytes = 0
    for shard in manifest["shards"]:
        filename = shard["file"]
        dest_zip = archive_dir / filename
        url = f"{root}/{filename}"
        print(f"DOWNLOAD {filename} bytes={shard['bytes']}", flush=True)
        subprocess.run([
            "curl", "--fail", "--location", "--retry", "5", "--retry-all-errors",
            "--connect-timeout", "30", "--output", str(dest_zip), url
        ], check=True)
        actual_bytes = dest_zip.stat().st_size
        actual_sha = sha256(dest_zip)
        if actual_bytes != shard["bytes"] or actual_sha != shard["sha256"]:
            raise RuntimeError(
                f"{filename}: release asset verification failed; "
                f"bytes={actual_bytes}/{shard['bytes']} sha256={actual_sha}/{shard['sha256']}"
            )

        with zipfile.ZipFile(dest_zip, "r") as zf:
            for info in zf.infolist():
                if info.is_dir() or not info.filename.lower().endswith(".parquet"):
                    continue
                rel = PurePosixPath(info.filename)
                if rel.is_absolute() or ".." in rel.parts:
                    raise RuntimeError(f"Unsafe ZIP member path: {info.filename}")
                target = parquet_root.joinpath(*rel.parts)
                target.parent.mkdir(parents=True, exist_ok=True)
                if target.exists():
                    raise RuntimeError(f"Duplicate Parquet member across shards: {info.filename}")
                with zf.open(info, "r") as src, target.open("wb") as dst:
                    shutil.copyfileobj(src, dst, length=1024 * 1024)
                if target.stat().st_size != info.file_size:
                    raise RuntimeError(f"Extracted size mismatch: {info.filename}")
                extracted_files.append(target)
                extracted_bytes += info.file_size
        dest_zip.unlink()
        print(
            f"SHARD_PASS {filename} sha256={actual_sha} "
            f"extracted_partitions={len(extracted_files)}",
            flush=True
        )

    if len(extracted_files) != EXPECTED_PARTITIONS:
        raise RuntimeError(f"Expected 174 Parquet files, extracted {len(extracted_files)}")
    if extracted_bytes != EXPECTED_PARQUET_BYTES:
        raise RuntimeError(
            f"Parquet bytes mismatch: extracted={extracted_bytes} expected={EXPECTED_PARQUET_BYTES}"
        )
    extracted_files.sort()
    manifest_out = {
        "status": "PASS",
        "source": manifest["source"],
        "revision": manifest["revision"],
        "license": manifest["license_declared_by_dataset_card"],
        "tick_rows_expected": EXPECTED_ROWS,
        "parquet_files_extracted": len(extracted_files),
        "parquet_bytes_extracted": extracted_bytes,
        "parquet_files": [
            {"path": str(p.relative_to(parquet_root)), "bytes": p.stat().st_size, "sha256": sha256(p)}
            for p in extracted_files
        ]
    }
    out_manifest = args.output / "EXTRACTED_PARQUET_MANIFEST.json"
    out_manifest.write_text(json.dumps(manifest_out, indent=2) + "\n", encoding="utf-8")
    print(
        f"HF_RELEASE_SHARDS_EXTRACT_PASS partitions={len(extracted_files)} "
        f"bytes={extracted_bytes} source_rows={EXPECTED_ROWS}",
        flush=True
    )
    return 0

if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"HF_SHARD_PREPARE_FAIL {type(exc).__name__}: {exc}", file=sys.stderr)
        raise SystemExit(2)
