"""Stage the adapters and stopping rules of the thesis as one private Kaggle dataset per pair (route A).

    uv run python reproduce/publish_stored_checkpoints.py            # stage under build/ and verify
    uv run python reproduce/publish_stored_checkpoints.py --upload   # also create the private datasets

The jobs find a checkpoint by file name and SHA-256 among their attached inputs, so a dataset of your own
that holds the published files serves in place of the author's notebooks. Each file is checked against
checkpoints_frozen.toml before it is staged.
"""

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import sys
import tomllib

ROOT = Path(__file__).resolve().parents[1]
# (training run, rule-fitting run) per pair, as named in checkpoints_frozen.toml.
STORED = {"P1": ("20261126T144529500687Z", "20261127T021809418137Z"),
          "P2": ("20261124T052050221490Z", "20261126T142508996346Z"),
          "P4": ("20261126T143216954422Z", "20261127T021748338460Z")}


def sha256_file(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def stage(pair, entry, owner, output_root):
    training_run, rules_run = STORED[pair]
    files = [(training_run, "t1.safetensors", entry["t1_sha256"]), (training_run, "t2.safetensors", entry["t2_sha256"])]
    files += [(rules_run, f"policy-{key}.json", policy["sha256"]) for key, policy in entry["policies"].items()]
    slug = f"specadapt-stored-{pair.lower()}"
    directory = output_root / slug
    if directory.exists():
        shutil.rmtree(directory)
    directory.mkdir(parents=True)
    for run, name, expected in files:
        source = ROOT / "results/runs" / run / "artifacts" / name
        if not source.is_file() or sha256_file(source) != expected:
            raise ValueError(f"{source.relative_to(ROOT).as_posix()} is absent or differs from checkpoints_frozen.toml.")
        shutil.copyfile(source, directory / name)
    (directory / "dataset-metadata.json").write_text(json.dumps({
        "id": f"{owner}/{slug}", "title": slug, "licenses": [{"name": "other"}],
        "description": f"Private copy of the SpecAdapt adapters and stopping rules of pair {pair}, from the "
                       f"published runs {training_run} and {rules_run}.",
    }, indent=2) + "\n", encoding="utf-8")
    print(f"Staged {pair}: {len(files)} files match the lock, in {directory}")
    return directory, f"{owner}/{slug}"


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--output", type=Path, default=ROOT / "build", help="where to stage the three folders")
    parser.add_argument("--upload", action="store_true", help="create the private Kaggle datasets after staging")
    args = parser.parse_args()
    metadata = ROOT / "kernel-metadata.json"
    if not metadata.is_file():
        parser.exit(1, "Missing kernel-metadata.json: run reproduce/check_local.py and follow it.\n")
    owner = json.loads(metadata.read_text(encoding="utf-8-sig"))["id"].split("/")[0]
    lock = tomllib.loads((ROOT / "checkpoints_frozen.toml").read_text(encoding="utf-8"))
    try:
        staged = [stage(pair, lock["pairs"][pair], owner, args.output.resolve()) for pair in STORED]
    except ValueError as error:
        parser.exit(1, f"{error}\n")
    if args.upload:
        sys.path.insert(0, str(ROOT))
        from training.build_training_inputs import publish
        for directory, ref in staged:
            publish(directory, ref)
    else:
        print("Nothing was uploaded. Add --upload to create the private datasets.")


if __name__ == "__main__":
    main()
