"""Held-out data contract: the 400 recorded test prompts per target, for the builder and the Kaggle job.

Kept apart from training_inputs on purpose: the test rows travel in their own private dataset, so no
training or selection job can read them.
"""

from collections import Counter

from specadapt.training_inputs import MAX_NEW_TOKENS, RECORDING_RUN, check_prompt, indexed_rows, read_json, \
    row_oracle, sha256_file


DATASET_SLUG = "specadapt-heldout-inputs"
MANIFEST_NAME = f"{DATASET_SLUG}.json"
# File stem: (path under training/dataset and in the split manifest, rows). Rows keep this order.
SPLITS = {"core": ("test/core.jsonl", 200), "expansion": ("test/expansion.jsonl", 200)}
COMPOSITION = {("math", "gsm8k"): 100, ("code", "humaneval"): 50, ("code", "mbpp"): 50,
               ("instruction", "alpaca"): 100, ("summarization", "xsum"): 100}
CODE_SOURCES = ("humaneval", "mbpp")


def row_count():
    return sum(count for _, count in SPLITS.values())


def target_file(target):
    return f"{target}-test.jsonl"


def check_composition(rows, name):
    found = Counter((row["task"], row["source_dataset"]) for row in rows)
    if found != COMPOSITION:
        raise ValueError(f"{name} has tasks and sources {dict(found)}, expected {COMPOSITION}.")


def check_disjoint(rows, seen):
    """No test prompt may share its ID or its text with a training or validation prompt."""
    for field in ("prompt_id", "prompt_sha256"):
        shared = {row[field] for row in rows} & {row[field] for row in seen}
        if shared:
            raise ValueError(f"{len(shared)} held-out rows share {field} with training or validation.")


def load_heldout(directory, target, seen):
    """The verified test rows of one target. `seen` holds its training and validation rows."""
    manifest = read_json(directory / MANIFEST_NAME)
    if manifest["schema_version"] != 1 or manifest["recording_run_id"] != RECORDING_RUN:
        raise ValueError("Unexpected held-out inputs schema or recording run.")
    record = manifest["targets"][target]
    if (record["target"]["key"] != target or record["split"] != "test"
            or record["max_new_tokens"] != MAX_NEW_TOKENS):
        raise ValueError(f"Unexpected held-out inputs contract for {target}.")
    path = directory / target_file(target)
    if sha256_file(path) != record["file"]["sha256"]:
        raise ValueError(f"Held-out input checksum mismatch for {path.name}.")
    rows = list(indexed_rows(path).values())
    if len(rows) != row_count() or record["file"]["rows"] != len(rows):
        raise ValueError(f"{path.name} must contain exactly {row_count()} rows.")
    check_composition(rows, path.name)
    for row in rows:
        check_prompt(row)
        row_oracle(row, record["eos_token_ids"], MAX_NEW_TOKENS)
    check_disjoint(rows, seen)
    return record, rows
