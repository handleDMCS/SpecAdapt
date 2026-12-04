"""Gate and report of the held-out evaluation, from the three collected test runs. CPU and numpy only.

  uv run python training/heldout_report.py <ts-p1> <ts-p2> <ts-p4>

Prints one gate table per pair and, if every gate passes, writes one JSON with the nine arms on test and
validation, the eight claims of training_notes/heldout_test.md with their 95% intervals, and the gains per
task with code split by source. The intervals are a paired bootstrap over prompts: prompts are resampled with
replacement inside each task, the same draw serves every arm, and each statistic is recomputed from pooled
counts. They cover the choice of prompts, not the retraining of an adapter.
"""

import argparse
import json
from pathlib import Path

import numpy as np

from specadapt.heldout_inputs import CODE_SOURCES, row_count
from specadapt.training_inputs import TASKS, read_json, sha256_file


ROOT = Path(__file__).resolve().parents[1]
RUNS = ROOT / "results/runs"
LOCK = ROOT / "checkpoints_frozen.toml"
# Validation runs of the seven arms that were on file before the test. T1 comes from the test job's control.
VALIDATION = {"P1": "20261204T050520390252Z", "P2": "20261126T142508996346Z", "P4": "20261127T021748338460Z"}
THESIS_NAME = {"P1": "P1", "P2": "P2", "P4": "P3"}
ARMS = ("B1-k3", "T1-k3", "T2-k3", "B1-k3-m1", "T0-b1-m1-entropy", "T2-k3-m1", "T2-entropy", "T2-logistic",
        "T2-logistic-m1")
CONTROLS = ("B1-k3", "T2-k3", "T1-k3")
FULL, T0 = "T2-logistic-m1", "T0-b1-m1-entropy"
COUNTS = ("accepted", "proposed", "rounds", "draft_steps", "generated_tokens", "cache_rounds", "draft_tokens")
ACCEPTED, PROPOSED, ROUNDS, STEPS, GENERATED, CACHE_ROUNDS, DRAFT_TOKENS = range(len(COUNTS))
RESAMPLES, SEED = 10_000, 42


def draw_weights(tasks, resamples=RESAMPLES, seed=SEED):
    """How often each prompt is drawn in each resample, prompts resampled inside their own task."""
    rng = np.random.default_rng(seed)
    tasks = np.asarray(tasks)
    weights = np.zeros((resamples, len(tasks)))
    for task in TASKS:
        members = np.flatnonzero(tasks == task)
        if len(members):
            weights[:, members] = rng.multinomial(len(members), np.full(len(members), 1 / len(members)), resamples)
    return weights


class Sample:
    """Pooled counts of every arm: row 0 is the point estimate, the other rows are the resamples."""

    def __init__(self, per_prompt, cost_ratio, weights=None, keep=None):
        first = next(iter(per_prompt.values()))
        prompts = [row["prompt_id"] for row in first]
        mask = np.ones(len(first)) if keep is None else np.array([float(keep(row)) for row in first])
        weights = mask[None] if weights is None else np.vstack([np.ones(len(first)), weights]) * mask
        self.cost_ratio, self.totals = cost_ratio, {}
        for arm, rows in per_prompt.items():
            if [row["prompt_id"] for row in rows] != prompts:
                raise ValueError(f"{arm} covers other prompts than the first arm.")
            self.totals[arm] = weights @ np.array([[row[key] for key in COUNTS] for row in rows], float)

    def acceptance(self, arm):
        return self.totals[arm][:, ACCEPTED] / self.totals[arm][:, PROPOSED]

    def cost(self, arm):
        total = self.totals[arm]
        return (total[:, ROUNDS] + self.cost_ratio * total[:, STEPS]) / total[:, GENERATED]

    def relative_cost(self, arm):
        return self.cost(arm) / self.cost("B1-k3")

    def cheapest(self):
        return min(self.totals, key=lambda arm: self.cost(arm)[0])

    def measures(self, arm):
        total = self.totals[arm][0]
        return dict(acceptance=float(self.acceptance(arm)[0]),
                    tokens_per_call=float(total[GENERATED] / total[ROUNDS]), draft_steps=int(total[STEPS]),
                    mean_draft_length=float(total[DRAFT_TOKENS] / (total[ROUNDS] - total[CACHE_ROUNDS])),
                    cache_hit_rate=float(total[CACHE_ROUNDS] / total[ROUNDS]),
                    modeled_cost=float(self.cost(arm)[0]), relative_cost=float(self.relative_cost(arm)[0]),
                    accepted=int(total[ACCEPTED]), proposed=int(total[PROPOSED]), rounds=int(total[ROUNDS]),
                    generated_tokens=int(total[GENERATED]))


def estimate(values):
    """Point estimate, with the 95% interval when there are resamples."""
    result = dict(value=float(values[0]))
    if len(values) > 1:
        low, high = np.percentile(values[1:], [2.5, 97.5])
        result.update(low=float(low), high=float(high))
    return result


def cost_cut(sample, arm, reference):
    return 1 - sample.cost(arm) / sample.cost(reference)


def quantities(sample):
    """Every number behind the claims: name -> (arms it needs, values). Gains in points, cuts as fractions."""
    def gain(arm, reference):
        return 100 * (sample.acceptance(arm) - sample.acceptance(reference))

    best = sample.cheapest()
    others = [arm for arm in sample.totals if arm != FULL]
    runner_up = min(others, key=lambda arm: sample.cost(arm)[0])
    table = {
        "C1": dict(lora_gain_pp=(("T2-k3", "B1-k3"), gain)),
        "C2": dict(output_adapter_gain_pp=(("T1-k3", "B1-k3"), gain), lora_over_output_adapter_pp=(("T2-k3", "T1-k3"), gain)),
        "C3": dict(logistic_cost_cut=(("T2-logistic", "T2-k3"), None), entropy_cost_cut=(("T2-entropy", "T2-k3"), None)),
        "C4": dict(logistic_minus_entropy_cost=(("T2-logistic", "T2-entropy"),
                                                lambda a, b: sample.cost(a) - sample.cost(b))),
        "C5": dict(bridge_cut_fixed_k=(("T2-k3-m1", "T2-k3"), None), bridge_cut_logistic=((FULL, "T2-logistic"), None)),
        "C6": dict(full_method_cut_vs_b1=((FULL, "B1-k3"), None), full_method_cut_vs_next_cheapest=((FULL, runner_up), None)),
        "C7": dict(t0_cut_vs_b1=((T0, "B1-k3"), None),
                   t0_share_recovered=((T0, best), lambda a, b: (1 - sample.relative_cost(a)) / (1 - sample.relative_cost(b)))),
        "C8": dict(bridge_gain_untrained_pp=(("B1-k3-m1", "B1-k3"), gain), bridge_cut_untrained=(("B1-k3-m1", "B1-k3"), None)),
    }
    found = {}
    for claim, entries in table.items():
        found[claim] = {}
        for name, ((arm, reference), function) in entries.items():
            if arm in sample.totals and reference in sample.totals:
                values = (function or (lambda a, b: cost_cut(sample, a, b)))(arm, reference)
                found[claim][name] = dict(arm=arm, reference=reference, **estimate(values))
    return found


CLAIMS = {"C1": "LoRA raises acceptance", "C2": "LoRA gains more than the output adapter, which gains over B1",
          "C3": "both stopping rules lower the trained drafter's cost", "C4": "the two rules are nearly level (reported)",
          "C5": "the bridge lowers the trained drafter's cost", "C6": "the full method is the cheapest of the nine",
          "C7": "training-free T0 is cheaper than B1", "C8": "the bridge helps the untrained drafter (condition on P2 only)"}


def judge(claim, pair, values):
    """Whether the condition of the note holds on the point estimates; None where it has no condition."""
    if claim == "C4" or (claim == "C8" and pair != "P2"):
        return None
    names = {"C7": ("t0_cut_vs_b1",)}.get(claim, tuple(values))
    return all(values[name]["value"] > 0 for name in names)


def gains(per_prompt, cost_ratio, weights):
    """Acceptance and gain over B1 of both adapters, per task and for each code source."""
    parts = {task: lambda row, task=task: row["task"] == task for task in TASKS}
    parts.update({f"code/{source}": lambda row, source=source: row["task"] == "code" and
                  row.get("source_dataset") == source for source in CODE_SOURCES})
    arms = {arm: per_prompt[arm] for arm in ("B1-k3", "T1-k3", "T2-k3")}
    table = {}
    for part, keep in parts.items():
        prompts = sum(map(keep, arms["B1-k3"]))
        if not prompts:
            continue
        sample = Sample(arms, cost_ratio, weights, keep)
        table[part] = dict(prompts=prompts, **{arm: dict(
            acceptance=float(sample.acceptance(arm)[0]), accepted=int(sample.totals[arm][0, ACCEPTED]),
            proposed=int(sample.totals[arm][0, PROPOSED]),
            **({} if arm == "B1-k3" else
               dict(gain_pp=estimate(100 * (sample.acceptance(arm) - sample.acceptance("B1-k3")))))) for arm in arms})
    return table


def check_counts(summary, per_prompt):
    """The per-prompt files add up to the totals in the summary."""
    for arm, rows in per_prompt.items():
        for key in COUNTS:
            if sum(row[key] for row in rows) != summary["arms"][arm][key]:
                raise ValueError(f"{summary['pair']} {arm}: the per-prompt {key} do not add up to the summary.")


def gate(summary, lock_sha256):
    """The mechanical checks of the note: name -> (value, passed)."""
    arms, controls = summary.get("arms", {}), summary.get("controls", {})
    prompts = {arm: data["prompts"] for arm, data in arms.items()}
    return {
        "verdict": (summary["verdict"], summary["verdict"] == "pass"),
        "controls": ({arm: controls.get(arm, {}).get("passed") for arm in CONTROLS},
                     set(controls) == set(CONTROLS) and all(check["passed"] for check in controls.values())),
        "arms": (len(arms), set(arms) == set(ARMS)),
        "prompts": (sorted(set(prompts.values())), bool(prompts) and set(prompts.values()) == {row_count()}),
        "lock": (summary.get("lock_sha256"), summary.get("lock_sha256") == lock_sha256),
    }


def read_arms(directory, arms, prefix="arm"):
    return {arm: read_json(directory / "artifacts" / f"{prefix}-{arm}.json") for arm in arms}


def pair_report(summary, run_dir, validation_dir, resamples):
    pair, cost_ratio = summary["pair"], summary["cost_ratio"]
    test = read_arms(run_dir, ARMS)
    check_counts(summary, test)
    stored = read_json(validation_dir / "summary.json")
    if stored["pair"] != pair or stored["cost_ratio"] != cost_ratio:
        raise ValueError(f"The validation run of {pair} belongs to another pair or step ratio.")
    validation = read_arms(validation_dir, stored["arms"])
    check_counts(stored, validation)
    validation = {**validation, **read_arms(run_dir, ("T1-k3",), "control")}

    weights = draw_weights([row["task"] for row in test["B1-k3"]], resamples)
    sample, reference = Sample(test, cost_ratio, weights), Sample(validation, cost_ratio)
    on_test, on_validation = quantities(sample), quantities(reference)
    claims = {claim: dict(claim=text, holds=judge(claim, pair, on_test[claim]), test=on_test[claim],
                          validation=on_validation[claim]) for claim, text in CLAIMS.items()}
    return dict(
        thesis_name=THESIS_NAME[pair], run=run_dir.name, validation_run=validation_dir.name, cost_ratio=cost_ratio,
        prompts=dict(test=len(test["B1-k3"]), validation=len(validation["B1-k3"])),
        provenance=summary["provenance"], controls=summary["controls"],
        cheapest=dict(test=sample.cheapest(), validation=reference.cheapest()),
        arms={arm: dict(test=dict(sample.measures(arm), acceptance_interval=estimate(sample.acceptance(arm)),
                                  relative_cost_interval=estimate(sample.relative_cost(arm))),
                        validation=reference.measures(arm) if arm in validation else None) for arm in ARMS},
        claims=claims, gains=dict(test=gains(test, cost_ratio, weights), validation=gains(validation, cost_ratio, None)))


def show(value):
    text = f"{value['value']:+.4f}"
    return text + (f" [{value['low']:+.4f}, {value['high']:+.4f}]" if "low" in value else "")


def print_gate(pair, checks):
    print(f"\n== {pair} (thesis: {THESIS_NAME[pair]})")
    for name, (value, passed) in checks.items():
        print(f"  {name:9s} {'PASS' if passed else 'STOP'}  {value}")


def print_claims(report):
    for claim, data in report["claims"].items():
        state = {True: "HOLDS", False: "FAILS", None: "report"}[data["holds"]]
        print(f"  {claim} {state:6s} {data['claim']}")
        for name, value in data["test"].items():
            before = data["validation"].get(name)
            print(f"       {name}: test {show(value)}, validation {show(before) if before else '-'}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs=3, help="Timestamps of the three collected test runs, in any order")
    parser.add_argument("--output", type=Path, default=ROOT / "results/heldout_test_report.json")
    args = parser.parse_args(argv)
    if args.output.exists():
        raise FileExistsError(f"Refusing to overwrite {args.output}.")
    lock_sha256 = sha256_file(LOCK)
    summaries = {}
    for timestamp in args.runs:
        summary = read_json(RUNS / timestamp / "summary.json")
        summaries[summary["pair"]] = (summary, RUNS / timestamp)
    if set(summaries) != set(VALIDATION):
        raise ValueError(f"Expected one run of each pair {sorted(VALIDATION)}, got {sorted(summaries)}.")
    reports, stopped = {}, False
    for pair, timestamp in VALIDATION.items():
        summary, run_dir = summaries[pair]
        checks = gate(summary, lock_sha256)
        print_gate(pair, checks)
        if not all(passed for _, passed in checks.values()):
            stopped = True
            print(f"  {summary.get('error', '')}")
            continue
        reports[pair] = pair_report(summary, run_dir, RUNS / timestamp, RESAMPLES)
        print_claims(reports[pair])
    if stopped:
        print("\nSTOP: a gate failed. No report is written.")
        return 1
    failed = [f"{claim} on {pair}" for pair, report in reports.items()
              for claim, data in report["claims"].items() if data["holds"] is False]
    document = dict(schema_version=1, lock_sha256=lock_sha256, branch="B.b" if failed else "B.a", failed_claims=failed,
                    bootstrap=dict(resamples=RESAMPLES, seed=SEED, interval="2.5th to 97.5th percentile",
                                   unit="prompt, resampled within its task, the same draw for every arm"),
                    pairs=reports)
    with args.output.open("x", encoding="utf-8", newline="\n") as stream:
        stream.write(json.dumps(document, indent=2, allow_nan=False) + "\n")
    print(f"\nBranch {document['branch']}" + (f": {', '.join(failed)} did not hold" if failed else
                                               ": every condition holds") + f"\nReport: {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
