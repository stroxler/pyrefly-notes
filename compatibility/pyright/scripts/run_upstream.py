#!/usr/bin/env python3
"""Soft replay of captured Python roots with translated configs, not a Jest replay."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import gzip
import json
from pathlib import Path
import shutil
import subprocess
import tarfile

AUDIT = Path(__file__).resolve().parents[1]
DATE = "2026-12-02"


def rebase(value, sources: Path):
    if isinstance(value, str):
        for name, directory in (("PYRIGHT_SOURCE", "pyright"), ("BASEDPYRIGHT_SOURCE", "basedpyright")):
            value = value.replace("{" + name + "}", str(sources / directory))
        return value
    if isinstance(value, list):
        return [rebase(item, sources) for item in value]
    if isinstance(value, dict):
        return {key: rebase(item, sources) for key, item in value.items()}
    return value


def path_value(value):
    return value.get("path") if isinstance(value, dict) else value


def translated_config(record):
    source = record["config"]
    env = record["default_execution_environment"]
    version = env["pythonVersion"]
    config = {
        "typeCheckingMode": source.get("effectiveTypeCheckingMode", "standard"),
        "pythonVersion": f"{version['major']}.{version['minor']}",
        "pythonPlatform": env.get("pythonPlatform") or "Linux",
        "include": record["root_paths"], **source["diagnosticRuleSet"],
    }
    root = path_value(env.get("root")) or path_value(source.get("projectRoot"))
    root = root or str(Path(record["repo_root"]) / "packages/pyright-internal/src/tests/samples")
    config["extraPaths"] = [root] + [path_value(p) for p in env.get("extraPaths", []) if path_value(p)]
    constants = source.get("defineConstant", {})
    if "map" in constants:
        config["defineConstant"] = dict(constants["map"])
    for key in ("typeshedPath", "stubPath"):
        if path_value(source.get(key)):
            config[key] = path_value(source[key])
    config.setdefault("typeshedPath", str(Path(record["repo_root"]) / "packages/pyright-internal/typeshed-fallback"))
    return config


def check(record, binary: str, output: Path):
    route = output / record["id"].replace(":", "-")
    route.mkdir(parents=True)
    result = {key: record[key] for key in ("id", "repo", "test_name", "original_baseline_assertion_status")}
    try:
        materialized = {}
        for root in record["roots"]:
            if root.get("inline_content") is None:
                continue
            relative = Path(root["source"].lstrip("/"))
            if ".." in relative.parts:
                raise ValueError("Unsafe inline source path")
            target = route / "materialized" / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(root["inline_content"])
            materialized[root["source"]] = str(target)
        record = {**record, "root_paths": [materialized.get(p, p) for p in record["root_paths"]]}
        config = translated_config(record)
        if materialized:
            config["extraPaths"] = [str(route / "materialized")] + config["extraPaths"]
        missing = [p for p in record["root_paths"] if not Path(p).is_file()]
        if missing:
            result.update(status="missing-source", structured=False, missing_sources=missing)
            return result
        (route / "pyrightconfig.json").write_text(json.dumps(config, indent=2))
        argv = [binary, "init", "--non-interactive", "--dry-run", "--print-config",
                "--migrate-from", record["repo"], str(route)]
        migration = subprocess.run(argv, cwd=route, text=True, capture_output=True, timeout=40)
        (route / "migration.stderr.txt").write_text(migration.stderr)
        (route / "pyrefly.toml").write_text(migration.stdout)
        if migration.returncode or not migration.stdout.strip():
            result.update(status="migration-failed", structured=False)
            return result
        argv = [binary, "check", "--config", str(route / "pyrefly.toml"), "--threads", "1",
                "--skip-interpreter-query", "--disable-search-path-heuristics", "--summary=none",
                "--color=never", "--min-severity=info", "--relative-to=",
                "--typeshed-path", config["typeshedPath"], "-o", "json:-", *record["root_paths"]]
        proc = subprocess.run(argv, cwd=route, text=True, capture_output=True, timeout=40)
        (route / "stdout.json").write_text(proc.stdout)
        (route / "stderr.txt").write_text(proc.stderr)
        diagnostics = json.loads(proc.stdout)["errors"]
        if not isinstance(diagnostics, list):
            raise ValueError("No diagnostic array")
        result.update(status="completed", structured=True, exit=proc.returncode,
                      argv=argv, diagnostics=diagnostics, root_materialization=materialized)
    except subprocess.TimeoutExpired:
        result.update(status="timeout", structured=False)
    except Exception as error:
        result.update(status="replay-error", structured=False, detail=f"{type(error).__name__}: {error}")
    (route / "result.json").write_text(json.dumps(result, indent=2))
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pyrefly", default="pyrefly")
    parser.add_argument("--output", type=Path, required=True, help="New output directory")
    parser.add_argument("--source-root", type=Path, help="Existing extracted pyright/ and basedpyright/ roots")
    parser.add_argument("--repo", choices=("pyright", "basedpyright"))
    parser.add_argument("--case", action="append", default=[], help="Exact invocation ID; repeatable")
    parser.add_argument("--priority", action="store_true", help="Run the small priority capture, not full capture")
    parser.add_argument("--workers", type=int, default=2)
    args = parser.parse_args()
    binary = shutil.which(args.pyrefly)
    if binary is None:
        parser.error("Pyrefly executable not found")
    if args.output.exists():
        parser.error("Use a new output directory to preserve earlier evidence")
    if not 1 <= args.workers <= 4:
        parser.error("--workers must be between 1 and 4")
    output = args.output.resolve()
    output.mkdir(parents=True)
    snapshot = AUDIT / "artifacts" / DATE
    sources = args.source_root.resolve() if args.source_root else output / "sources"
    if not args.source_root:
        for repo in ("pyright", "basedpyright"):
            destination = sources / repo
            destination.mkdir(parents=True)
            with tarfile.open(snapshot / f"{repo}-trunk-fixtures.tar.gz") as archive:
                archive.extractall(destination, filter="data")
    filename = "priority-upstream-manifest.jsonl" if args.priority else "upstream-manifest.jsonl.gz"
    opener = open if args.priority else gzip.open
    with opener(snapshot / filename, "rt") as source:
        records = [rebase(json.loads(line), sources) for line in source]
    if args.repo:
        records = [record for record in records if record["repo"] == args.repo]
    if args.case:
        unknown = set(args.case) - {record["id"] for record in records}
        if unknown:
            parser.error(f"Unknown invocation IDs: {sorted(unknown)}")
        records = [record for record in records if record["id"] in args.case]
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        results = list(pool.map(lambda record: check(record, binary, output / "cases"), records))
    (output / "results.jsonl").write_text("".join(json.dumps(record) + "\n" for record in results))
    counts = {}
    for record in results:
        counts[record["status"]] = counts.get(record["status"], 0) + 1
    print(len(results), "invocations", counts)
    print("Structured output is not a passing compatibility test. Configuration/fixture translation is approximate.")
    return 0 if all(record["structured"] for record in results) else 2


if __name__ == "__main__":
    raise SystemExit(main())
