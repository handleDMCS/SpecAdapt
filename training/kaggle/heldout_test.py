"""One held-out evaluation: the fixed configurations of a pair on its 400 recorded test prompts.

Nothing is trained, fitted or selected. Adapters, stopping rules and thresholds come from the stored runs
and must equal checkpoints_frozen.toml, which was committed before any test row was replayed.

  a. Preflight: the job TOML equals the lock, the attached inputs carry the locked checksums, and no test
     prompt is among the training or validation prompts.
  b. Controls on the validation prompts: B1 and T2 at fixed K must reproduce their stored counts exactly,
     and T1, which is loaded here for the first time outside its training run, its stored acceptance
     within a tolerance. A failed control aborts before any test row is replayed.
  c. Nine arms on all test prompts. summary["arms"] has the schema of k_policy, and code is also reported
     by source (HumanEval and MBPP).
"""

import json
from pathlib import Path
import tomllib

from demo import kaggle_runtime as runtime
from demo.assets import load_plan
from specadapt.heldout_inputs import CODE_SOURCES, MANIFEST_NAME, load_heldout, row_count
from specadapt.training_inputs import MAX_NEW_TOKENS, read_json, sha256_file
from training.kaggle.k_policy import ARMS as POLICY_ARMS, cache_table, options, record_config
from training.kaggle.m1_combo import COUNTS, arm_summary, load_assets, rates, replay_arm, with_oracles
from training.kaggle.p1_m1_replay import CONTROL_COUNTS, control_matches, stored_policies
from training.kaggle.train_pair import (
    PAIRS, Progress, attach, checked_merge, deadline, submission_provenance, write_json,
)

ARTIFACTS = Path("artifacts")
LOCK = Path("checkpoints_frozen.toml")
# name: (drafter, mode, policy key or None), as in k_policy.
ARMS = {**POLICY_ARMS, "T1-k3": ("T1", "baseline", None), "B1-k3-m1": ("B1", "m1", None)}
# The arms the main claims compare first, so a late failure still leaves them.
ARM_ORDER = ("B1-k3", "T2-k3", "T1-k3", "T2-logistic-m1", "T2-logistic", "T2-entropy", "T2-k3-m1",
             "T0-b1-m1-entropy", "B1-k3-m1")
EXACT_CONTROLS = ("B1-k3", "T2-k3")
CONTROLS = (*EXACT_CONTROLS, "T1-k3")
T1_TOLERANCE_PP = 0.1
T0_POLICY = "entropy-b1-m1"
# What a job TOML holds besides the locked settings of its pair.
JOB_ONLY = {"pair", "max_minutes", "preflight_minutes", "controls"}


def check_job(job, lock):
    """The job TOML is the locked entry of its pair, plus time limits and the stored control counts."""
    if not 0 < job["preflight_minutes"] <= min(5, job["max_minutes"]):
        raise ValueError("Set a positive preflight budget of at most five minutes.")
    entry = lock["pairs"].get(job["pair"])
    if entry is None or {key: value for key, value in job.items() if key not in JOB_ONLY} != entry:
        runtime.abort(f"The job TOML of {job['pair']} differs from {LOCK}.")
    if (entry["draft"], entry["target"]) != PAIRS[job["pair"]]:
        raise ValueError("The lock names another drafter or target for this pair.")
    if set(ARM_ORDER) != set(ARMS) or len(ARM_ORDER) != len(ARMS):
        raise ValueError("ARM_ORDER must list every arm once.")
    if set(job["controls"]) != set(CONTROLS):
        raise ValueError(f"Give the stored counts of the controls {CONTROLS}.")
    if set(job["policies"]) != {key for _, _, key in ARMS.values() if key}:
        raise ValueError("Give the SHA-256 and the threshold of every stored policy.")


def heldout_directory(lock, root=Path("/kaggle/input")):
    """The folder of the one attached held-out dataset, if its files are the locked ones."""
    manifests = list(root.rglob(MANIFEST_NAME))
    if len(manifests) != 1:
        runtime.abort(f"Attach exactly one private held-out dataset, found {len(manifests)}.")
    directory = manifests[0].parent
    for name, expected in lock["heldout_inputs"].items():
        if sha256_file(directory / name) != expected:
            runtime.abort(f"{name} differs from the checksum in {LOCK}.")
    if read_json(manifests[0])["splits_sha256"] != lock["splits_sha256"]:
        runtime.abort("The held-out inputs come from another split manifest.")
    return directory


def locked_policies(job, root=Path("/kaggle/input")):
    """The stored policies by SHA-256, through the loader of the P1 replay, with their locked thresholds."""
    policies = stored_policies(dict(
        policies={key: entry["sha256"] for key, entry in job["policies"].items()}, k_max=job["k_max"],
        t0=dict(stored_percentile=0, percentiles=[0], thresholds=[job["policies"][T0_POLICY]["threshold"]])), root)
    for key, policy in policies.items():
        if policy.threshold != job["policies"][key]["threshold"]:
            runtime.abort(f"policy-{key}.json has another threshold than {LOCK}.")
    return policies


def find_weights(name, expected, root=Path("/kaggle/input")):
    candidates = list(root.rglob(name))
    matching = [path for path in candidates if sha256_file(path) == expected]
    if not matching:
        runtime.abort(f"No attached {name} has SHA-256 {expected}; found {len(candidates)} file(s).")
    return matching[0]


def merge_stored_adapter(model, weights, tier, example):
    """Load a stored adapter checkpoint into an FP32 drafter and merge it, as the training run did."""
    import torch
    from safetensors import safe_open
    from safetensors.torch import load_file
    from specadapt.alignment import adapter_parameters

    with safe_open(str(weights), framework="pt") as stream:
        metadata = stream.metadata()
    if metadata["tier"] != tier:
        raise ValueError(f"Expected a {tier} checkpoint, got {metadata['tier']}.")
    config = json.loads(metadata["config"])
    adapter = attach(model, tier, config)
    state = load_file(weights)
    if state.keys() != adapter_parameters(model).keys():
        raise ValueError(f"Unexpected parameter names in the {tier} adapter checkpoint.")
    model.load_state_dict(state, strict=False)
    error = checked_merge(model, adapter, tier, example)
    return model.to(dtype=torch.float16), dict(config=config, merge_error=error)


def load_t1(job, draft_tokenizer, row):
    import torch
    from huggingface_hub import snapshot_download
    from transformers import AutoModelForCausalLM
    from specadapt.alignment import encode_example

    weights = find_weights("t1.safetensors", job["t1_sha256"])
    spec = next(entry for entry in load_plan(Path("asset_plan.toml"))["models"] if entry["key"] == job["draft"])
    directory = snapshot_download(spec["repo"], revision=spec["revision"], allow_patterns=spec["files"])
    model = AutoModelForCausalLM.from_pretrained(directory, local_files_only=True, dtype=torch.float32,
                                                 device_map={"": 0}, attn_implementation="sdpa").eval()
    max_length = read_json(Path(directory) / "config.json")["max_position_embeddings"]
    return merge_stored_adapter(model, weights, "T1", encode_example(draft_tokenizer, row, max_length))


def preflight(job, lock, summary, progress):
    """(models, tokenizers, validation prompts, test prompts, policies), everything checked against the lock."""
    if sha256_file(Path("asset_plan.toml")) != lock["asset_plan_sha256"]:
        runtime.abort(f"asset_plan.toml differs from {LOCK}.")
    directory = heldout_directory(lock)
    policies = locked_policies(job)
    models, draft, target, record, fit, validation = load_assets(job, summary, progress)
    test_record, test = load_heldout(directory, job["target"], [*fit, *validation])
    for key in ("target", "tokenizer_sha256", "eos_token_ids", "splits_sha256"):
        if test_record[key] != record[key]:
            runtime.abort(f"The test and validation recordings differ in {key}.")
    progress.update("preflight", action="merge_t1")
    models["T1"], summary["t1"] = load_t1(job, draft, validation[0])
    summary["provenance"].update(
        t1_sha256=job["t1_sha256"], heldout_inputs_sha256=sha256_file(directory / MANIFEST_NAME),
        test_recording_gpu=test_record["recording_gpu"], test_oracle_sha256=test_record["file"]["oracle_sha256"])
    record_config(job, summary)
    return models, draft, target, with_oracles(validation, record, target), \
        with_oracles(test, test_record, target), policies


def code_by_source(per_prompt, cost_ratio):
    table = {}
    for source in CODE_SOURCES:
        rows = [item for item in per_prompt if item["task"] == "code" and item["source_dataset"] == source]
        counts = {key: sum(item[key] for item in rows) for key in COUNTS}
        table[source] = dict(**counts, **rates(counts, cost_ratio), prompts=len(rows))
    return table


def check_control(name, result, stored):
    """Counts of a control, the stored ones, and whether it passed."""
    check = dict({key: result[key] for key in CONTROL_COUNTS}, acceptance=result["acceptance"], stored=stored)
    if name in EXACT_CONTROLS:
        return dict(check, passed=control_matches(result, stored))
    gap_pp = 100 * abs(result["acceptance"] - stored["accepted"] / stored["proposed"])
    return dict(check, gap_pp=gap_pp, tolerance_pp=T1_TOLERANCE_PP, passed=gap_pp <= T1_TOLERANCE_PP)


def run(job, summary, progress, assets):
    models, draft, target, validation, test, policies = assets
    summary["prompts"] = dict(validation=len(validation), test=len(test))
    ARTIFACTS.mkdir(exist_ok=True)

    def replay(name, prompts, label):
        drafter, mode, key = ARMS[name]
        return replay_arm(models[drafter], draft, target, prompts, label, progress,
                          **options(job, mode, policies.get(key)))

    for name in CONTROLS:
        per_prompt = replay(name, validation, f"control-{name}")
        write_json(ARTIFACTS / f"control-{name}.json", per_prompt)
        check = check_control(name, arm_summary(per_prompt, job["cost_ratio"]), job["controls"][name])
        summary["controls"][name] = check
        write_json(Path("summary.json"), summary)
        progress.once("control", arm=name, acceptance=check["acceptance"], passed=check["passed"])
        if not check["passed"]:
            runtime.abort(f"Control {name} does not reproduce the stored run: {check}.")

    sources = {row["prompt_id"]: row["source_dataset"] for row, _ in test}
    arms = summary["arms"]
    for name in ARM_ORDER:
        _, mode, key = ARMS[name]
        per_prompt = [dict(item, source_dataset=sources[item["prompt_id"]]) for item in replay(name, test, name)]
        result = arm_summary(per_prompt, job["cost_ratio"])
        if key:
            policy = policies[key]
            result["policy"] = dict(kind=policy.name, threshold=policy.threshold, k_max=policy.k_max)
        if mode == "m1":
            result["cache"] = cache_table(per_prompt)
        result["code_by_source"] = code_by_source(per_prompt, job["cost_ratio"])
        arms[name] = result
        base = arms["B1-k3"]
        result["cost_vs_b1_k3"] = result["modeled_cost_per_token"] / base["modeled_cost_per_token"]
        for group in ("per_task", "code_by_source"):
            for part, data in result[group].items():
                data["cost_vs_b1_k3"] = data["modeled_cost_per_token"] / base[group][part]["modeled_cost_per_token"]
        write_json(ARTIFACTS / f"arm-{name}.json", per_prompt)
        write_json(Path("summary.json"), summary)
        progress.once("result", arm=name, acceptance=result["acceptance"], mean_k=result["mean_k"],
                      tokens_per_round=result["tokens_per_round"], cost=result["modeled_cost_per_token"],
                      cache_share=result["cache_round_share"])
    summary["arms"] = {name: arms[name] for name in ARMS}


def main():
    job = runtime.job_config()
    with LOCK.open("rb") as stream:
        lock = tomllib.load(stream)
    check_job(job, lock)
    summary = dict(verdict="running", pair=job["pair"], split="test", k=job["k"], k_max=job["k_max"],
                   cost_ratio=job["cost_ratio"], max_new_tokens=MAX_NEW_TOKENS, seed_cache=False,
                   lock_sha256=sha256_file(LOCK), provenance=submission_provenance(), job=job, controls={}, arms={})
    try:
        with deadline(job["max_minutes"] * 60, "Job exceeded max_minutes."), Progress() as progress:
            with deadline(job["preflight_minutes"] * 60, "Preflight exceeded its budget."):
                assets = preflight(job, lock, summary, progress)
            if len(assets[4]) != row_count():
                raise ValueError("The held-out evaluation needs every test prompt.")
            run(job, summary, progress, assets)
    except Exception as error:
        summary.update(verdict="fail", error=f"{type(error).__name__}: {error}")
        write_json(Path("summary.json"), summary)
        raise
    summary["verdict"] = "pass"
    write_json(Path("summary.json"), summary)


if __name__ == "__main__":
    main()
