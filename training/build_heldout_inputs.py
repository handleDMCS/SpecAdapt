"""Join the recorded test prompts and answers and optionally publish them as their own private Kaggle dataset.

Prints counts and checksums only, never a row.
"""

import argparse
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import tomllib

from demo.assets import load_plan
from specadapt.heldout_inputs import (
    DATASET_SLUG, MANIFEST_NAME, SPLITS, check_composition, check_disjoint, target_file,
)
from specadapt.training_inputs import (
    MAX_NEW_TOKENS, RECORDING_RUN, SPLITS as TRAINING_SPLITS, TARGETS, indexed_rows, read_json, sha256_file,
)
from training.build_training_inputs import ROOT, join_rows, publish, write_json


def frozen_rows(split_manifest, relative):
    entries = next(entry["rows"] for entry in split_manifest["files"] if entry["path"] == relative)
    return {f"{row['source_dataset']}/{row['source_split']}/{row['row_id']}": row for row in entries}


def load_prompts(prompt_root, split_manifest):
    """The test prompts by split, equal to the frozen manifest and disjoint from training and validation."""
    prompts = {}
    for name, (relative, count) in SPLITS.items():
        indexed = indexed_rows(prompt_root / relative)
        frozen = {key: row["prompt_sha256"] for key, row in frozen_rows(split_manifest, relative).items()}
        if len(indexed) != count or {key: row["prompt_sha256"] for key, row in indexed.items()} != frozen:
            raise ValueError(f"Prompt coverage or hashes differ from the frozen split: {relative}")
        prompts[name] = indexed
    rows = [row for indexed in prompts.values() for row in indexed.values()]
    if len({row["prompt_id"] for row in rows}) != len(rows):
        raise ValueError("The test splits share prompts.")
    for relative, _ in TRAINING_SPLITS.values():
        check_disjoint(rows, [dict(prompt_id=key, prompt_sha256=row["prompt_sha256"])
                              for key, row in frozen_rows(split_manifest, relative).items()])
    return prompts


def join_target(prompts, directory, record, complete):
    rows = []
    for name, (_, count) in SPLITS.items():
        source = directory / f"{name}.jsonl"
        expected = complete["files"][source.name]
        if expected["rows"] != count or sha256_file(source) != expected["sha256"]:
            raise ValueError(f"Oracle file checksum or row count mismatch for {directory.parent.name}/{source.name}.")
        oracle_rows = indexed_rows(source)
        joined = join_rows(prompts[name], oracle_rows, count, record["eos_token_ids"], MAX_NEW_TOKENS)
        for row in joined:
            # prompt_id is <dataset>/<split>/<row>, so the recorded source is checked against it.
            row["source_dataset"] = oracle_rows[row["prompt_id"]]["source_dataset"]
            if row["source_dataset"] != row["prompt_id"].split("/")[0]:
                raise ValueError(f"Source dataset mismatch for {row['prompt_id']}.")
        rows.extend(joined)
    check_composition(rows, directory.parent.name)
    return rows


def build(prompt_root, oracle_root, output, plan, dataset_ref):
    if output.exists():
        raise FileExistsError(f"Choose a new output directory: {output}")
    budget = read_json(oracle_root / "budget.json")
    split_path = oracle_root / "splits.toml"
    if budget["run_id"] != RECORDING_RUN or sha256_file(split_path) != budget["splits_sha256"]:
        raise ValueError("Recording run or split manifest fingerprint differs.")
    with split_path.open("rb") as stream:
        prompts = load_prompts(prompt_root, tomllib.load(stream))
    models = {entry["key"]: entry for entry in plan["models"]}
    manifest = dict(schema_version=1, recording_run_id=RECORDING_RUN, splits_sha256=budget["splits_sha256"],
                    targets={})
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".heldout-inputs-", dir=output.parent) as temp:
        staging = Path(temp) / "dataset"
        staging.mkdir()
        for target in TARGETS:
            directory = oracle_root / target / "test"
            manifest_path = directory / "manifest.json"
            complete, record = read_json(directory / "complete.json"), read_json(manifest_path)
            if (complete["target"] != target or complete["oracle"] != "test"
                    or complete["manifest_sha256"] != sha256_file(manifest_path)
                    or record["target"] != models[target] or record["target"] != budget["models"][target]
                    or record["split"] != "test" or record["splits_sha256"] != budget["splits_sha256"]
                    or record["git_sha"] != budget["git_sha"] or record["dtype"] != "float16"
                    or record["decoding"] != "greedy" or record["max_new_tokens"] != MAX_NEW_TOKENS
                    or record["recording_gpu"] != complete["recording_gpu"]):
                raise ValueError(f"Unexpected test oracle provenance for {target}.")
            rows = join_target(prompts, directory, record, complete)
            destination = staging / target_file(target)
            with destination.open("w", encoding="utf-8", newline="\n") as stream:
                for row in rows:
                    stream.write(json.dumps(row, ensure_ascii=False) + "\n")
            record["file"] = dict(rows=len(rows), sha256=sha256_file(destination),
                                  oracle_sha256={name: data["sha256"] for name, data in complete["files"].items()})
            manifest["targets"][target] = record
            print(f"Verified {target}: {len(rows)} rows, {record['file']['sha256']}", flush=True)
        write_json(staging / MANIFEST_NAME, manifest)
        print(f"{MANIFEST_NAME}: {sha256_file(staging / MANIFEST_NAME)}", flush=True)
        write_json(staging / "dataset-metadata.json", {
            "id": dataset_ref, "title": DATASET_SLUG, "licenses": [{"name": "other"}],
            "description": "Private SpecAdapt held-out test prompts with recorded greedy target answers.",
        })
        staging.rename(output)
    return manifest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--prompts", type=Path, default=ROOT / "training/dataset")
    parser.add_argument("--oracles", type=Path, default=ROOT / "results/modal" / RECORDING_RUN / "oracle-dump")
    parser.add_argument("--output", type=Path, default=ROOT / "build" / DATASET_SLUG)
    parser.add_argument("--upload", action="store_true",
                        help="Create the private Kaggle dataset from an output that is already built")
    args = parser.parse_args()
    owner = read_json(ROOT / "kernel-metadata.json")["id"].split("/")[0]
    ref = f"{owner}/{DATASET_SLUG}"
    if args.upload:
        # Upload the very files the lock pins instead of building them again.
        with (ROOT / "checkpoints_frozen.toml").open("rb") as stream:
            locked = tomllib.load(stream)["heldout_inputs"]
        if {name: sha256_file(args.output / name) for name in locked} != locked:
            raise ValueError("The built held-out inputs differ from checkpoints_frozen.toml.")
        publish(args.output, ref)
        return
    build(args.prompts, args.oracles, args.output, load_plan(ROOT / "asset_plan.toml"), ref)
    print(f"Held-out inputs: {args.output}")


if __name__ == "__main__":
    main()
