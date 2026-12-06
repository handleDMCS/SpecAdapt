"""Compare a run of yours with the published run it repeats.

    uv run python reproduce/compare_runs.py <your run> <published run>

Each argument is a run timestamp under results/runs/, or a path. For two runs, every integer of summary.json
is compared at the same position: the accepted, proposed and generated tokens, the rounds and the drafter
steps of every configuration. Times and the record of the submission are left out. For two folders that are
not runs (two oracle dumps), the .jsonl files are compared by SHA-256.
"""

import argparse
import hashlib
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
SKIPPED = {"provenance", "minutes_per_phase", "gpu_config"}


def location(argument):
    path = Path(argument)
    if not path.exists():
        path = ROOT / "results/runs" / argument
    if not path.exists():
        sys.exit(f"Not found: {argument}. Collect the run first: uv run python -m demo.kaggle_run --resume {argument}")
    return path


def integers(value, path="", found=None):
    found = {} if found is None else found
    if isinstance(value, dict):
        for key, item in value.items():
            if key not in SKIPPED:
                integers(item, f"{path}/{key}", found)
    elif isinstance(value, list):
        for index, item in enumerate(value):
            integers(item, f"{path}[{index}]", found)
    elif isinstance(value, int) and not isinstance(value, bool):
        found[path] = value
    return found


def hashes(folder):
    return {path.relative_to(folder).as_posix(): hashlib.sha256(path.read_bytes()).hexdigest()
            for path in sorted(folder.rglob("*.jsonl"))}


def main():
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="backslashreplace")
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("mine", help="your run: a timestamp under results/runs/ or a path")
    parser.add_argument("published", help="the published run it repeats")
    args = parser.parse_args()
    mine, published = location(args.mine), location(args.published)
    if (mine / "summary.json").is_file() and (published / "summary.json").is_file():
        unit = "integers of summary.json"
        mine, published = (integers(json.loads((folder / "summary.json").read_text(encoding="utf-8")))
                           for folder in (mine, published))
    else:
        unit = ".jsonl files by SHA-256"
        mine, published = hashes(mine), hashes(published)
    if not published:
        sys.exit("Nothing to compare in the published run.")
    only = sorted(mine.keys() ^ published.keys())
    differing = sorted(key for key in mine.keys() & published.keys() if mine[key] != published[key])
    shared = len(mine.keys() & published.keys())
    print(f"Compared {shared} {unit}: {shared - len(differing)} equal, {len(differing)} different, "
          f"{len(only)} present on one side only.")
    for key in differing[:20]:
        print(f"  {key}: yours {mine[key]}, published {published[key]}")
    for key in only[:20]:
        print(f"  {key}: only in {'yours' if key in mine else 'the published run'}")
    if len(differing) > 20 or len(only) > 20:
        print("  (first 20 of each shown)")
    return 1 if differing or only else 0


if __name__ == "__main__":
    sys.exit(main())
