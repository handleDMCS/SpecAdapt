"""Replay P1's seven arms after the shared-tokenizer fix of the vocabulary bridge. Nothing is trained or fitted.

P1's drafter and target share one tokenizer, but the M1 arms of run 20261127T021809418137Z sent the draft
tokens through text, which changed about one valid proposal in six. This job repeats those arms with the
fixed bridge and with everything else loaded from the stored runs: the T2 weights, the fitted logistic rule
and the three chosen thresholds, each checked against its SHA-256 in the job TOML.

  a. Controls: the four arms without M1 must reproduce the stored counts exactly, or the job aborts.
  b. The three M1 arms on all validation prompts.
  c. Diagnostic: the stored entropy-threshold candidates of T0 on the sweep subset. T0's threshold was chosen
     with the old bridge; the job reports whether it is still the cheapest candidate and selects nothing.

summary["arms"] has the schema of k_policy, so readers of that summary work on this one.
"""

from pathlib import Path

from demo import kaggle_runtime as runtime
from specadapt.adaptive_k import EntropyKPolicy, load_policy
from specadapt.training_inputs import MAX_NEW_TOKENS, sha256_file
from training.kaggle.k_policy import ARMS, cache_table, options, record_config
from training.kaggle.m1_combo import arm_summary, load_assets, replay_arm, select_subset, with_oracles
from training.kaggle.train_pair import Progress, deadline, submission_provenance, write_json

ARTIFACTS = Path("artifacts")
CONTROLS = ("B1-k3", "T2-k3", "T2-entropy", "T2-logistic")
M1_ARMS = ("T2-k3-m1", "T2-logistic-m1", "T0-b1-m1-entropy")
CONTROL_COUNTS = ("accepted", "proposed", "rounds", "draft_steps")
T0_POLICY = "entropy-b1-m1"


def check_job(job):
    if not 0 < job["preflight_minutes"] <= min(5, job["max_minutes"]):
        raise ValueError("Set a positive preflight budget of at most five minutes.")
    if job["pair"] != "P1" or job["same_tokenizer"] is not True:
        raise ValueError("This job replays P1, whose drafter and target share one tokenizer.")
    if set(CONTROLS) | set(M1_ARMS) != set(ARMS) or set(job["controls"]) != set(CONTROLS):
        raise ValueError("Every arm is either a control with stored counts or an M1 arm.")
    if set(job["policies"]) != {key for _, _, key in ARMS.values() if key}:
        raise ValueError("Give the SHA-256 of every stored policy.")
    if job["t0"]["stored_percentile"] not in job["t0"]["percentiles"] or \
            len(job["t0"]["percentiles"]) != len(job["t0"]["thresholds"]):
        raise ValueError("The T0 candidates need one threshold per percentile and the stored choice among them.")


def stored_policies(job, root=Path("/kaggle/input")):
    """The policies fitted and chosen by the p1-k run, found by name and SHA-256."""
    policies = {}
    for key, expected in job["policies"].items():
        candidates = list(root.rglob(f"policy-{key}.json"))
        matching = [path for path in candidates if sha256_file(path) == expected]
        if not matching:
            runtime.abort(f"No attached policy-{key}.json has SHA-256 {expected}; found {len(candidates)} file(s).")
        policies[key] = load_policy(matching[0])
        if policies[key].k_max != job["k_max"]:
            runtime.abort(f"policy-{key}.json drafts up to {policies[key].k_max}, not {job['k_max']}.")
    t0 = job["t0"]
    if policies[T0_POLICY].threshold != t0["thresholds"][t0["percentiles"].index(t0["stored_percentile"])]:
        runtime.abort("The stored T0 threshold is not the candidate named in the job TOML.")
    return policies


def control_matches(result, stored):
    return all(result[key] == stored[key] for key in CONTROL_COUNTS)


def t0_diagnostic(points, stored_percentile):
    cheapest = min(points, key=lambda point: point["modeled_cost_per_token"])
    return dict(points=points, stored_percentile=stored_percentile, cheapest_percentile=cheapest["percentile"],
                stored_is_cheapest=cheapest["percentile"] == stored_percentile)


def run(job, summary, progress, assets, policies):
    models, draft, target, record, _, validation = assets
    prompts = with_oracles(validation, record, target)
    subset = with_oracles(select_subset(validation, job["sweep_prompts_per_task"]), record, target)
    summary["prompts"] = dict(validation=len(prompts), sweep=len(subset))
    ARTIFACTS.mkdir(exist_ok=True)
    arms = summary["arms"]

    def arm(name):
        drafter, mode, key = ARMS[name]
        policy = policies.get(key)
        per_prompt = replay_arm(models[drafter], draft, target, prompts, name, progress,
                                **options(job, mode, policy))
        result = arm_summary(per_prompt, job["cost_ratio"])
        if policy is not None:
            result["policy"] = dict(kind=policy.name, threshold=policy.threshold, k_max=policy.k_max)
        if mode == "m1":
            result["cache"] = cache_table(per_prompt)
        arms[name] = result
        write_json(ARTIFACTS / f"arm-{name}.json", per_prompt)
        progress.once("result", arm=name, acceptance=result["acceptance"], mean_k=result["mean_k"],
                      tokens_per_round=result["tokens_per_round"], cost=result["modeled_cost_per_token"],
                      cache_share=result["cache_round_share"])
        return result

    for name in CONTROLS:
        result, stored = arm(name), job["controls"][name]
        summary["controls_exact"][name] = control_matches(result, stored)
        write_json(Path("summary.json"), summary)
        if not summary["controls_exact"][name]:
            got = {key: result[key] for key in CONTROL_COUNTS}
            runtime.abort(f"Control {name} does not reproduce the stored run: {got}, expected {stored}.")
    for name in M1_ARMS:
        arm(name)
        write_json(Path("summary.json"), summary)
    base = arms["B1-k3"]
    for result in arms.values():
        result["cost_vs_b1_k3"] = result["modeled_cost_per_token"] / base["modeled_cost_per_token"]
        for task, data in result["per_task"].items():
            data["cost_vs_b1_k3"] = data["modeled_cost_per_token"] / base["per_task"][task]["modeled_cost_per_token"]
    summary["arms"] = {name: arms[name] for name in ARMS}
    write_json(Path("summary.json"), summary)

    drafter, mode, _ = ARMS["T0-b1-m1-entropy"]
    points = []
    for percentile, threshold in zip(job["t0"]["percentiles"], job["t0"]["thresholds"]):
        per_prompt = replay_arm(models[drafter], draft, target, subset, f"t0-p{percentile}", progress,
                                **options(job, mode, EntropyKPolicy(threshold, job["k_max"])))
        result = arm_summary(per_prompt, job["cost_ratio"])
        points.append(dict(percentile=percentile, threshold=threshold, acceptance=result["acceptance"],
                           mean_k=result["mean_k"], tokens_per_round=result["tokens_per_round"],
                           modeled_cost_per_token=result["modeled_cost_per_token"]))
        progress.once("t0-diagnostic", percentile=percentile, cost=result["modeled_cost_per_token"])
    summary["t0_threshold_diagnostic"] = t0_diagnostic(points, job["t0"]["stored_percentile"])


def main():
    job = runtime.job_config()
    check_job(job)
    summary = dict(verdict="running", pair=job["pair"], k=job["k"], k_max=job["k_max"],
                   cost_ratio=job["cost_ratio"], max_new_tokens=MAX_NEW_TOKENS, seed_cache=False,
                   provenance=submission_provenance(), job=job, controls_exact={}, arms={})
    try:
        with deadline(job["max_minutes"] * 60, "Job exceeded max_minutes."), Progress() as progress:
            with deadline(job["preflight_minutes"] * 60, "Preflight exceeded its budget."):
                policies = stored_policies(job)
                assets = load_assets(job, summary, progress)
                record_config(job, summary)
            run(job, summary, progress, assets, policies)
    except Exception as error:
        summary.update(verdict="fail", error=f"{type(error).__name__}: {error}")
        write_json(Path("summary.json"), summary)
        raise
    summary["verdict"] = "pass"
    write_json(Path("summary.json"), summary)


if __name__ == "__main__":
    main()
