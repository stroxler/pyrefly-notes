#!/usr/bin/env python3
"""Soft reproduction of the reviewed Pyright witness corpus; never execute samples."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import shutil
import subprocess
import time

AUDIT = Path(__file__).resolve().parents[1]


def check_case(case: dict, binary: str, output: Path, migrated: bool) -> dict:
    source_dir = AUDIT / "corpus" / "repros" / case["id"]
    destination = output / case["id"]
    destination.mkdir(parents=True, exist_ok=True)
    config = destination / "pyrefly.toml"
    if not migrated:
        config.write_text(
            'preset = "default"\nsearch-path = '
            + json.dumps([str(source_dir)])
            + "\n"
        )
    record = {"id": case["id"], "python_version": case["python_version"],
              "mode": "migrated" if migrated else "default"}
    if migrated:
        source_config = {
            "typeCheckingMode": "standard", "pythonVersion": case["python_version"],
            "include": [str(source_dir / "repro.py")], "extraPaths": [str(source_dir)],
            **case.get("pyright_config", {}), **case.get("init_config", {}),
        }
        (destination / "pyrightconfig.json").write_text(json.dumps(source_config, indent=2))
        migration_argv = [binary, "init", "--non-interactive", "--dry-run", "--print-config",
                          "--migrate-from", "pyright", str(destination)]
        migration = subprocess.run(migration_argv, text=True, capture_output=True, timeout=40)
        (destination / "migration.stderr.txt").write_text(migration.stderr)
        record["migration_exit"] = migration.returncode
        if migration.returncode or not migration.stdout.strip():
            record.update(status="migration-failed", structured=False)
            return record
        config.write_text(migration.stdout)
    argv = [binary, "check", "--config", str(config), "--threads", "1",
            "--skip-interpreter-query", "--disable-search-path-heuristics",
            "--python-version", case["python_version"], "--python-platform", "linux",
            "--summary=none", "--color=never", "--min-severity=info", "-o", "json:-",
            str(source_dir / "repro.py")]
    record["argv"] = argv
    start = time.monotonic()
    try:
        proc = subprocess.run(argv, cwd=source_dir, text=True, capture_output=True, timeout=40)
        (destination / "stdout.json").write_text(proc.stdout)
        (destination / "stderr.txt").write_text(proc.stderr)
        record["exit"] = proc.returncode
        data = json.loads(proc.stdout)
        if not isinstance(data.get("errors"), list):
            raise ValueError("No structured error list")
        record.update(status="completed", structured=True, diagnostics=data["errors"])
    except subprocess.TimeoutExpired:
        record.update(status="timeout", structured=False)
    except (ValueError, json.JSONDecodeError):
        record.update(status="unstructured-output", structured=False)
    record["duration_s"] = time.monotonic() - start
    return record


def safe_check_case(case: dict, binary: str, output: Path, migrated: bool) -> dict:
    try:
        return check_case(case, binary, output, migrated)
    except Exception as error:
        return {"id": case["id"], "status": "replay-error", "structured": False,
                "detail": f"{type(error).__name__}: {error}"}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pyrefly", default="pyrefly", help="Pyrefly executable to test")
    parser.add_argument("--output", type=Path, required=True,
                        help="New output directory; dated snapshots are never overwritten")
    parser.add_argument("--case", action="append", default=[], help="Select a witness ID; repeatable")
    parser.add_argument("--migrated", action="store_true", help="Preview init migration before checking")
    parser.add_argument("--workers", type=int, default=2)
    args = parser.parse_args()
    binary = shutil.which(args.pyrefly)
    if binary is None:
        parser.error(f"Cannot find executable: {args.pyrefly}")
    if args.output.exists():
        parser.error("Choose a new output directory, so prior evidence is preserved")
    if not 1 <= args.workers <= 4:
        parser.error("--workers must be between 1 and 4")
    cases = [json.loads(line) for line in (AUDIT / "corpus" / "witnesses.jsonl").read_text().splitlines()]
    known = {case["id"] for case in cases}
    if set(args.case) - known:
        parser.error(f"Unknown witness IDs: {sorted(set(args.case) - known)}")
    if args.case:
        cases = [case for case in cases if case["id"] in args.case]
    output = args.output.resolve()
    output.mkdir(parents=True)
    version = subprocess.run([binary, "--version"], text=True, capture_output=True, check=True)
    (output / "version.txt").write_text(version.stdout)
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        results = list(pool.map(lambda case: safe_check_case(case, binary, output, args.migrated), cases))
    (output / "results.jsonl").write_text("".join(json.dumps(record) + "\n" for record in results))
    for record in results:
        print(record["id"], record["status"], len(record.get("diagnostics", [])), "diagnostics")
    print("Diagnostics are evidence to review, not an automatic compatibility score.")
    return 0 if all(record["structured"] for record in results) else 2


if __name__ == "__main__":
    raise SystemExit(main())
