"""CPU checks for the held-out evaluation: lock, inputs, replay job and report. No test prompt is read."""

import contextlib
import copy
import hashlib
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import tomllib
import unittest
from unittest.mock import patch

import numpy as np

from demo.kaggle_runtime import JobAborted
from demo.oracle import digest
from specadapt import heldout_inputs
from specadapt.adaptive_k import EntropyKPolicy, LogisticKPolicy, save_policy
from specadapt.training_inputs import MAX_NEW_TOKENS, RECORDING_RUN, TASKS, sha256_file
from training import build_heldout_inputs as builder, heldout_report as report
from training.kaggle import heldout_test as heldout
from training.kaggle.k_policy import ARMS as POLICY_ARMS
from training.kaggle.m1_combo import COUNTS, arm_summary

try:
    import torch
    import safetensors  # noqa: F401
except ImportError:
    torch = None

ROOT = Path(__file__).resolve().parents[1]
RUNS = ROOT / "results/runs"
PAIRS = ("P1", "P2", "P4")
WEIGHTS = dict(features=["entropy", "top1_prob", "top1_top2_margin"], mean=[0, 0, 0], scale=[1, 1, 1],
               intercept=0.0, coef=[0, 0, 0])
TRAINING_RUNS = {"P1": "20261126T144529500687Z", "P2": "20261124T052050221490Z", "P4": "20261126T143216954422Z"}
POLICY_RUNS = {"P1": "20261127T021809418137Z", "P2": "20261126T142508996346Z", "P4": "20261127T021748338460Z"}


def toml(path):
    return tomllib.loads((ROOT / path).read_text(encoding="utf-8"))


def job_of(pair):
    return toml(f"training/jobs/{pair.lower()}-test.toml")


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


def stored_policy_files(root, job):
    """Policy files that match the job, whose hashes are rewritten to them."""
    for key, entry in job["policies"].items():
        policy = (LogisticKPolicy(entry["threshold"], 8, WEIGHTS) if key.startswith("logistic")
                  else EntropyKPolicy(entry["threshold"], 8))
        save_policy(policy, root / f"policy-{key}.json")
        entry["sha256"] = sha256_file(root / f"policy-{key}.json")


class LockTests(unittest.TestCase):
    def setUp(self):
        self.lock = toml("checkpoints_frozen.toml")

    def test_every_job_equals_the_lock_and_the_settings_of_its_stored_jobs(self):
        self.assertEqual(set(self.lock["pairs"]), set(PAIRS))
        for pair in PAIRS:
            job, stored = job_of(pair), toml(f"training/jobs/{pair.lower()}-k.toml")
            heldout.check_job(job, self.lock)
            for key in ("pair", "t2_sha256", "cost_ratio", "same_tokenizer", "k", "k_max", "cache_k", "seed"):
                self.assertEqual(job[key], stored[key], (pair, key))
            b1, t2 = job["controls"]["B1-k3"], job["controls"]["T2-k3"]
            self.assertEqual((b1["accepted"], b1["proposed"]),
                             (stored["gate"]["b1_accepted"], stored["gate"]["b1_proposed"]))
            self.assertEqual(t2["accepted"] / t2["proposed"], stored["gate"]["t2_acceptance"])
        self.assertEqual({key: entry["sha256"] for key, entry in job_of("P1")["policies"].items()},
                         toml("training/jobs/p1-m1fix.toml")["policies"])

    def test_the_lock_pins_the_files_in_the_repository(self):
        self.assertEqual(self.lock["asset_plan_sha256"], sha256_file(ROOT / "asset_plan.toml"))
        self.assertEqual(self.lock["splits_sha256"], sha256_file(ROOT / "training/dataset/splits.toml"))
        self.assertEqual(set(self.lock["heldout_inputs"]),
                         {heldout_inputs.MANIFEST_NAME, "qwen_7b-test.jsonl", "vicuna_7b-test.jsonl"})

    def test_a_job_that_differs_from_the_lock_is_refused(self):
        job = job_of("P2")
        policies = copy.deepcopy(job["policies"])
        policies["logistic-t2"]["threshold"] += 1e-9
        for change in (dict(cost_ratio=0.06), dict(t1_sha256="0" * 64), dict(k=4), dict(extra=1),
                       dict(policies=policies), dict(pair="P1")):
            with self.assertRaises(JobAborted), contextlib.redirect_stdout(io.StringIO()):
                heldout.check_job({**job, **change}, self.lock)
        for change in (dict(controls={}), dict(preflight_minutes=6)):
            with self.assertRaises(ValueError):
                heldout.check_job({**job, **change}, self.lock)

    @unittest.skipUnless(RUNS.is_dir(), "the stored runs are only on the author's machine")
    def test_locked_values_are_those_of_the_stored_runs(self):
        for pair in PAIRS:
            job = job_of(pair)
            training = json.loads((RUNS / TRAINING_RUNS[pair] / "summary.json").read_text(encoding="utf-8"))
            for tier in ("T1", "T2"):
                weights = RUNS / TRAINING_RUNS[pair] / "artifacts" / f"{tier.lower()}.safetensors"
                self.assertEqual(job[f"{tier.lower()}_sha256"], training["tiers"][tier]["weights_sha256"])
                self.assertEqual(job[f"{tier.lower()}_sha256"], sha256_file(weights))
            control = job["controls"]["T1-k3"]
            self.assertEqual([control[key] for key in ("accepted", "proposed")],
                             [training["tiers"]["T1"][key] for key in ("accepted", "proposed")])
            heldout.locked_policies(job, RUNS / POLICY_RUNS[pair])
            stored = json.loads((RUNS / report.VALIDATION[pair] / "summary.json").read_text(encoding="utf-8"))
            for name in heldout.EXACT_CONTROLS:
                self.assertTrue(heldout.control_matches(stored["arms"][name], job["controls"][name]), (pair, name))


class ReplayTests(unittest.TestCase):
    def setUp(self):
        self.job = job_of("P2")

    def test_nine_arms_are_the_stored_seven_and_two_more(self):
        self.assertEqual({name: heldout.ARMS[name] for name in POLICY_ARMS}, POLICY_ARMS)
        self.assertEqual(set(heldout.ARMS) - set(POLICY_ARMS), {"T1-k3", "B1-k3-m1"})
        self.assertEqual(heldout.ARM_ORDER, ("B1-k3", "T2-k3", "T1-k3", "T2-logistic-m1", "T2-logistic", "T2-entropy",
                                             "T2-k3-m1", "T0-b1-m1-entropy", "B1-k3-m1"))
        self.assertEqual(set(report.ARMS), set(heldout.ARMS))
        self.assertEqual(set(report.CONTROLS), set(heldout.CONTROLS))

    def test_policies_need_the_locked_hash_and_threshold(self):
        with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()):
            root = Path(folder)
            stored_policy_files(root, self.job)
            policies = heldout.locked_policies(self.job, root)
            self.assertEqual({key: policy.threshold for key, policy in policies.items()},
                             {key: entry["threshold"] for key, entry in self.job["policies"].items()})
            for key in self.job["policies"]:
                changed = copy.deepcopy(self.job)
                changed["policies"][key]["threshold"] += 0.1
                with self.assertRaises(JobAborted):
                    heldout.locked_policies(changed, root)
            save_policy(EntropyKPolicy(9.0, 8), root / "policy-entropy-t2.json")
            with self.assertRaisesRegex(JobAborted, "policy-entropy-t2.json"):
                heldout.locked_policies(self.job, root)

    def test_heldout_dataset_must_be_the_locked_one(self):
        with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()):
            root = Path(folder)
            write(root / "inputs" / heldout_inputs.MANIFEST_NAME, dict(splits_sha256="s"))
            lock = dict(splits_sha256="s", heldout_inputs={
                heldout_inputs.MANIFEST_NAME: sha256_file(root / "inputs" / heldout_inputs.MANIFEST_NAME)})
            self.assertEqual(heldout.heldout_directory(lock, root), root / "inputs")
            with self.assertRaisesRegex(JobAborted, "split manifest"):
                heldout.heldout_directory(dict(lock, splits_sha256="t"), root)
            with self.assertRaisesRegex(JobAborted, "differs from the checksum"):
                heldout.heldout_directory(dict(lock, heldout_inputs={heldout_inputs.MANIFEST_NAME: "0"}), root)
            write(root / "copy" / heldout_inputs.MANIFEST_NAME, {})
            with self.assertRaisesRegex(JobAborted, "found 2"):
                heldout.heldout_directory(lock, root)
            with self.assertRaisesRegex(JobAborted, "found 0"):
                heldout.heldout_directory(lock, root / "nothing")

    def run_job(self, changed=None):
        """run() with a fake replay: the controls return their stored counts, `changed` overrides some."""
        calls, files = [], {}
        validation = [(dict(task=task, prompt_id=f"val/{task}"), None) for task in TASKS]
        test = [(dict(task=task, prompt_id=f"test/{source}", source_dataset=source), None)
                for task, source in heldout_inputs.COMPOSITION]

        class Progress:
            def once(self, *args, **kwargs):
                pass

        def fake_replay(model, draft, target, prompts, label, progress, **options):
            calls.append((label, model, options))
            total = dict(accepted=50, proposed=100, rounds=50, draft_steps=100)
            if label.startswith("control-"):
                total.update(self.job["controls"][label.removeprefix("control-")])
            total.update((changed or {}).get(label, {}))
            rows = []
            for index, (row, _) in enumerate(prompts):
                share = {key: value // len(prompts) + (value % len(prompts) if index == 0 else 0)
                         for key, value in total.items()}
                rows.append(dict(share, task=row["task"], prompt_id=row["prompt_id"], generated_tokens=50,
                                 cache_rounds=0, draft_tokens=share["draft_steps"], replay_seconds=0.0))
                if options["mode"] == "m1":
                    rows[-1]["cache_by_match"] = {"2": dict(rounds=1, proposed=3, accepted=1)}
            return rows

        policies = {"entropy-b1-m1": EntropyKPolicy(3.0, 8), "entropy-t2": EntropyKPolicy(2.0, 8),
                    "logistic-t2": LogisticKPolicy(0.4, 8, WEIGHTS)}
        summary = dict(arms={}, controls={})
        assets = (dict(B1="b1", T1="t1", T2="t2"), "draft", "target", validation, test, policies)
        with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()), \
                patch.object(heldout, "ARTIFACTS", Path(folder)), patch.object(heldout, "replay_arm", fake_replay), \
                patch.object(heldout, "write_json", lambda path, data: files.__setitem__(path.name, data)):
            try:
                heldout.run(self.job, summary, Progress(), assets)
                error = None
            except JobAborted as aborted:
                error = str(aborted)
        return summary, calls, files, error

    def test_controls_run_first_then_the_nine_arms(self):
        summary, calls, files, error = self.run_job()
        self.assertIsNone(error)
        self.assertEqual([label for label, _, _ in calls],
                         ["control-B1-k3", "control-T2-k3", "control-T1-k3", *heldout.ARM_ORDER])
        self.assertTrue(all(check["passed"] for check in summary["controls"].values()))
        self.assertEqual(summary["prompts"], dict(validation=4, test=5))
        self.assertEqual(list(summary["arms"]), list(heldout.ARMS))
        for label, model, options in calls:
            name = label.removeprefix("control-")
            drafter, mode, key = heldout.ARMS[name]
            self.assertEqual((model, options["mode"], options["same_tokenizer"]), (drafter.lower(), mode, False))
            self.assertEqual(options["k"], 8 if key else 3, name)
            self.assertEqual("policy" in options, key is not None)
            self.assertEqual(options.get("cache_k"), 8 if key and mode == "m1" else None, name)
        for name, arm in summary["arms"].items():
            _, mode, key = heldout.ARMS[name]
            self.assertEqual(("cache" in arm, "policy" in arm), (mode == "m1", key is not None), name)
            self.assertEqual(set(arm["code_by_source"]), {"humaneval", "mbpp"})
            self.assertEqual(sum(part["accepted"] for part in arm["code_by_source"].values()),
                             arm["per_task"]["code"]["accepted"])
            self.assertIn("cost_vs_b1_k3", arm["per_task"]["code"])
            self.assertTrue(all("source_dataset" in row for row in files[f"arm-{name}.json"]))
        self.assertEqual(set(files) - {"summary.json"}, {f"arm-{name}.json" for name in heldout.ARMS}
                         | {f"control-{name}.json" for name in heldout.CONTROLS})

    def test_a_failed_control_aborts_before_any_test_row(self):
        for name in heldout.EXACT_CONTROLS:
            stored = self.job["controls"][name]
            summary, calls, _, error = self.run_job({f"control-{name}": dict(draft_steps=stored["draft_steps"] + 1)})
            self.assertIn(name, error)
            self.assertFalse(summary["controls"][name]["passed"])
            self.assertTrue(all(label.startswith("control-") for label, _, _ in calls))
            self.assertEqual(summary["arms"], {})

    def test_t1_control_has_a_tolerance_of_a_tenth_of_a_point(self):
        stored = self.job["controls"]["T1-k3"]
        for shift, passed in ((0.0009, True), (-0.0009, True), (0.0011, False), (-0.0011, False)):
            accepted = round(stored["accepted"] + shift * stored["proposed"])
            summary, calls, _, error = self.run_job({"control-T1-k3": dict(accepted=accepted)})
            self.assertIs(summary["controls"]["T1-k3"]["passed"], passed)
            self.assertEqual(error is None, passed)
            self.assertEqual(len(calls), 12 if passed else 3)


@unittest.skipIf(torch is None, "PyTorch and safetensors are required for the adapter checkpoint")
class StoredAdapterTests(unittest.TestCase):
    def test_a_stored_adapter_loads_and_merges_like_the_trained_one(self):
        from safetensors.torch import save_file
        from specadapt.alignment import adapter_parameters
        from training.kaggle.train_pair import attach

        spec = importlib.util.spec_from_file_location("alignment_fixture",
                                                      Path(__file__).with_name("test_alignment.py"))
        fixture = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(fixture)
        example = fixture.encode_example(fixture.BoundaryTokenizer(),
                                         dict(prompt="P", text="abc", stop_reason="eos", prompt_id="x"), 8)
        for tier in ("T1", "T2"):
            torch.manual_seed(42)
            base = fixture.TinyDraft()
            trained = copy.deepcopy(base)
            config = dict(rank=2, lr=0.01, epochs=1)
            attach(trained, tier, config)
            with torch.no_grad():
                for parameter in adapter_parameters(trained).values():
                    parameter.add_(0.01 * torch.randn_like(parameter))
            ids = torch.tensor([example.input_ids])
            with torch.no_grad():
                expected = trained(ids).logits
            with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()):
                path = Path(folder) / f"{tier.lower()}.safetensors"
                state = {name: parameter.detach().clone() for name, parameter in adapter_parameters(trained).items()}
                save_file(state, path, metadata=dict(tier=tier, config=json.dumps(config)))
                self.assertEqual(heldout.find_weights(path.name, sha256_file(path), Path(folder)), path)
                with self.assertRaises(JobAborted):
                    heldout.find_weights(path.name, "0" * 64, Path(folder))
                with self.assertRaisesRegex(ValueError, "checkpoint"):
                    heldout.merge_stored_adapter(copy.deepcopy(base), path, "T2" if tier == "T1" else "T1", example)
                merged, info = heldout.merge_stored_adapter(copy.deepcopy(base), path, tier, example)
            self.assertEqual(info["config"], config)
            self.assertLess(info["merge_error"], 1e-3)
            self.assertEqual(adapter_parameters(merged), {})
            self.assertEqual({parameter.dtype for parameter in merged.parameters()}, {torch.float16})
            with torch.no_grad():
                actual = merged.float()(ids).logits
            # The difference is the FP16 rounding of the weights.
            torch.testing.assert_close(actual, expected, rtol=0, atol=2e-2)


class HeldoutInputTests(unittest.TestCase):
    """The builder and the loader on two made-up prompts."""

    SPLITS = {"core": ("test/core.jsonl", 1), "expansion": ("test/expansion.jsonl", 1)}
    COMPOSITION = {("math", "gsm8k"): 1, ("code", "humaneval"): 1}

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        for module, name, value in ((heldout_inputs, "SPLITS", self.SPLITS), (builder, "SPLITS", self.SPLITS),
                                    (heldout_inputs, "COMPOSITION", self.COMPOSITION),
                                    (builder, "TARGETS", ("qwen_7b",)),
                                    (builder, "TRAINING_SPLITS", {"val": ("train/val.jsonl", 1)})):
            patcher = patch.object(module, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)

    def prompt(self, source, task, text):
        return dict(prompt_id=f"{source}/test/0", task=task, source_dataset=source, source_split="test", row_id=0,
                    prompt=text, prompt_sha256=digest(text))

    def write_inputs(self, validation_text="seen", **manifest_changes):
        prompts = {"core": self.prompt("gsm8k", "math", "two plus two"),
                   "expansion": self.prompt("humaneval", "code", "def f():")}
        seen = dict(self.prompt("mbpp", "code", validation_text), source_split="validation")
        model = dict(key="qwen_7b", revision="r")
        oracle, directory = self.root / "oracle", self.root / "oracle/qwen_7b/test"
        directory.mkdir(parents=True)
        lines = ["files = ["]
        for relative, row in (("test/core.jsonl", prompts["core"]), ("test/expansion.jsonl", prompts["expansion"]),
                              ("train/val.jsonl", seen)):
            entry = ", ".join(f"{key} = {json.dumps(row[key])}"
                              for key in ("source_dataset", "source_split", "row_id", "prompt_sha256"))
            lines.append(f'  {{ path = "{relative}", rows = [{{ {entry} }}] }},')
        (oracle / "splits.toml").write_text("\n".join([*lines, "]"]), encoding="utf-8")
        splits = sha256_file(oracle / "splits.toml")
        write(oracle / "budget.json", dict(run_id=RECORDING_RUN, splits_sha256=splits, git_sha="g",
                                           models=dict(qwen_7b=model)))
        files = {}
        for name, prompt in prompts.items():
            write(self.root / "prompts/test" / f"{name}.jsonl", prompt)
            write(directory / f"{name}.jsonl", dict(
                prompt_id=prompt["prompt_id"], prompt_sha256=prompt["prompt_sha256"], task=prompt["task"],
                source_dataset=prompt["source_dataset"], text="ok", input_ids=[1], token_ids=[5, 2],
                stop_reason="eos", max_new_tokens=MAX_NEW_TOKENS))
            files[f"{name}.jsonl"] = dict(rows=1, sha256=sha256_file(directory / f"{name}.jsonl"))
        manifest = dict(target=model, split="test", splits_sha256=splits, git_sha="g", dtype="float16",
                        decoding="greedy", max_new_tokens=MAX_NEW_TOKENS, recording_gpu="A10", eos_token_ids=[2])
        write(directory / "manifest.json", {**manifest, **manifest_changes})
        write(directory / "complete.json", dict(target="qwen_7b", oracle="test", recording_gpu="A10", files=files,
                                                manifest_sha256=sha256_file(directory / "manifest.json")))

    def build(self):
        with contextlib.redirect_stdout(io.StringIO()) as printed:
            builder.build(self.root / "prompts", self.root / "oracle", self.root / "out",
                          dict(models=[dict(key="qwen_7b", revision="r")]), "owner/heldout")
        self.assertNotIn("two plus two", printed.getvalue())
        return self.root / "out"

    def test_build_then_load(self):
        self.write_inputs()
        directory = self.build()
        record, rows = heldout_inputs.load_heldout(directory, "qwen_7b", [dict(prompt_id="x", prompt_sha256="y")])
        self.assertEqual([row["prompt_id"] for row in rows], ["gsm8k/test/0", "humaneval/test/0"])
        self.assertEqual(set(rows[0]), {"prompt_id", "task", "source_dataset", "prompt", "prompt_sha256", "text",
                                        "input_ids", "token_ids", "stop_reason"})
        self.assertEqual(record["split"], "test")
        with self.assertRaises(FileExistsError):
            self.build()
        for planted in (dict(prompt_id="gsm8k/test/0", prompt_sha256="y"),
                        dict(prompt_id="x", prompt_sha256=digest("def f():"))):
            with self.assertRaisesRegex(ValueError, "share"):
                heldout_inputs.load_heldout(directory, "qwen_7b", [planted])
        with (directory / "qwen_7b-test.jsonl").open("a", encoding="utf-8") as stream:
            stream.write("\n")
        with self.assertRaisesRegex(ValueError, "checksum"):
            heldout_inputs.load_heldout(directory, "qwen_7b", [])

    def test_builder_refuses_a_test_prompt_that_is_also_in_validation(self):
        self.write_inputs(validation_text="two plus two")
        with self.assertRaisesRegex(ValueError, "share prompt_sha256"):
            self.build()
        self.assertFalse((self.root / "out").exists())

    def test_builder_refuses_another_recording(self):
        self.write_inputs(split="train")
        with self.assertRaisesRegex(ValueError, "provenance"):
            self.build()


def synthetic_arm(prompts, accepted, steps, rounds):
    """Per-prompt counts with a little variation, 20 tokens proposed and 20 generated per prompt."""
    return [dict(row, accepted=accepted + index % 3, proposed=20, rounds=rounds + index % 2, draft_steps=steps,
                 generated_tokens=20, cache_rounds=1, draft_tokens=steps, replay_seconds=0.0)
            for index, row in enumerate(prompts)]


# arm: (accepted, drafter steps, rounds). Every claim holds with these.
LEVELS = {"B1-k3": (4, 40, 16), "T1-k3": (6, 38, 14), "T2-k3": (8, 36, 12), "B1-k3-m1": (5, 30, 15),
          "T0-b1-m1-entropy": (5, 20, 14), "T2-k3-m1": (8, 28, 12), "T2-entropy": (9, 34, 11),
          "T2-logistic": (9, 33, 11), "T2-logistic-m1": (7, 24, 11)}


class ReportTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.lock = self.root / "lock.toml"
        self.lock.write_text("x = 1\n", encoding="utf-8")
        for name, value in (("RUNS", self.root), ("LOCK", self.lock), ("RESAMPLES", 200)):
            patcher = patch.object(report, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)

    def test_bootstrap_draws_inside_each_task_and_is_reproducible(self):
        tasks = ["math"] * 5 + ["code"] * 3
        weights = report.draw_weights(tasks, 500)
        np.testing.assert_array_equal(weights, report.draw_weights(tasks, 500))
        self.assertEqual(set(weights[:, :5].sum(axis=1)), {5})
        self.assertEqual(set(weights[:, 5:].sum(axis=1)), {3})
        self.assertAlmostEqual(weights.mean(), 1.0)

    def test_interval_matches_the_normal_approximation_and_is_paired(self):
        rng = np.random.default_rng(0)
        prompts = [dict(task=task, prompt_id=f"{task}/{n}") for task in TASKS for n in range(100)]
        base = synthetic_arm(prompts, 0, 40, 10)
        for row in base:
            row["accepted"] = int(rng.integers(0, 13))
        better = [dict(row, accepted=row["accepted"] + 4) for row in base]
        weights = report.draw_weights([row["task"] for row in prompts], 4000)
        sample = report.Sample({"B1-k3": base, "T2-k3": better}, 0.1, weights)
        single = report.estimate(sample.acceptance("B1-k3"))
        values = np.array([row["accepted"] / 20 for row in base]).reshape(4, 100)
        half_width = 1.96 * np.sqrt(values.var(axis=1).mean() / 400)
        self.assertAlmostEqual((single["high"] - single["low"]) / 2, half_width, delta=0.1 * half_width)
        gain = report.estimate(sample.acceptance("T2-k3") - sample.acceptance("B1-k3"))
        for key in ("value", "low", "high"):
            self.assertAlmostEqual(gain[key], 0.2)

    def test_measures_equal_the_job_summary(self):
        prompts = [dict(task=task, prompt_id=task) for task in TASKS]
        rows = synthetic_arm(prompts, 4, 40, 10)
        summary, measures = arm_summary(rows, 0.0623), report.Sample({"B1-k3": rows}, 0.0623).measures("B1-k3")
        for ours, theirs in (("acceptance", "acceptance"), ("tokens_per_call", "tokens_per_round"),
                             ("draft_steps", "draft_steps"), ("mean_draft_length", "mean_k"),
                             ("cache_hit_rate", "cache_round_share"), ("modeled_cost", "modeled_cost_per_token")):
            self.assertAlmostEqual(measures[ours], summary[theirs])
        self.assertEqual(set(report.COUNTS), set(COUNTS))

    def write_runs(self, levels=None, **summary_changes):
        levels = levels or LEVELS
        test = [dict(task=task, source_dataset=source, prompt_id=f"{source}/{n}")
                for (task, source), count in heldout_inputs.COMPOSITION.items() for n in range(count)]
        validation = [dict(task=task, prompt_id=f"val/{task}/{n}") for task in TASKS for n in range(80)]

        def dump(name, prompts, arms, prefix="arm"):
            found = {}
            for arm in arms:
                rows = synthetic_arm(prompts, *levels[arm])
                write(self.root / name / "artifacts" / f"{prefix}-{arm}.json", rows)
                found[arm] = arm_summary(rows, 0.1)
            return found

        timestamps = []
        for pair, stored in report.VALIDATION.items():
            write(self.root / stored / "summary.json",
                  dict(pair=pair, cost_ratio=0.1, arms=dump(stored, validation, POLICY_ARMS)))
            run = f"test-{pair}"
            dump(run, validation, ("T1-k3",), "control")
            summary = dict(pair=pair, verdict="pass", cost_ratio=0.1, lock_sha256=sha256_file(self.lock),
                           provenance={}, controls={arm: dict(passed=True) for arm in heldout.CONTROLS},
                           arms=dump(run, test, heldout.ARMS))
            write(self.root / run / "summary.json", {**summary, **summary_changes})
            timestamps.append(run)
        return timestamps

    def run_report(self, timestamps):
        with contextlib.redirect_stdout(io.StringIO()) as printed:
            code = report.main([*timestamps, "--output", str(self.root / "report.json")])
        return code, printed.getvalue()

    def document(self):
        return json.loads((self.root / "report.json").read_text(encoding="utf-8"))

    def test_report_judges_every_claim_and_never_overwrites(self):
        timestamps = self.write_runs()
        code, printed = self.run_report(timestamps[::-1])
        self.assertEqual(code, 0)
        self.assertIn("Branch B.a", printed)
        document = self.document()
        self.assertEqual((document["branch"], document["failed_claims"]), ("B.a", []))
        self.assertEqual(document["bootstrap"]["resamples"], 200)
        self.assertEqual(document["pairs"]["P4"]["thesis_name"], "P3")
        p2 = document["pairs"]["P2"]
        self.assertEqual({claim: data["holds"] for claim, data in p2["claims"].items()},
                         {**{f"C{n}": True for n in (1, 2, 3, 5, 6, 7, 8)}, "C4": None})
        self.assertIsNone(document["pairs"]["P1"]["claims"]["C8"]["holds"])
        self.assertEqual(p2["prompts"], dict(test=400, validation=320))
        self.assertIsNone(p2["arms"]["B1-k3-m1"]["validation"])
        self.assertIsNotNone(p2["arms"]["T1-k3"]["validation"])
        self.assertEqual(p2["cheapest"]["test"], "T2-logistic-m1")
        gain = p2["claims"]["C1"]["test"]["lora_gain_pp"]
        self.assertAlmostEqual(gain["value"], 20.0)
        self.assertTrue(gain["low"] <= gain["value"] + 1e-9 and gain["value"] <= gain["high"] + 1e-9)
        self.assertEqual({part: data["prompts"] for part, data in p2["gains"]["test"].items()},
                         {"math": 100, "code": 100, "instruction": 100, "summarization": 100,
                          "code/humaneval": 50, "code/mbpp": 50})
        before = hashlib.sha256((self.root / "report.json").read_bytes()).hexdigest()
        with self.assertRaises(FileExistsError):
            self.run_report(timestamps)
        self.assertEqual(hashlib.sha256((self.root / "report.json").read_bytes()).hexdigest(), before)

    def test_a_claim_that_fails_is_named(self):
        code, _ = self.run_report(self.write_runs({**LEVELS, "T2-logistic-m1": (7, 60, 12)}))
        self.assertEqual(code, 0)
        document = self.document()
        self.assertEqual(document["branch"], "B.b")
        self.assertEqual(document["failed_claims"], [f"{claim} on {pair}" for pair in PAIRS for claim in ("C5", "C6")])

    def test_a_failed_gate_writes_no_report(self):
        for change in (dict(verdict="fail"), dict(lock_sha256="0"), dict(arms={}),
                       dict(controls={arm: dict(passed=arm != "T1-k3") for arm in heldout.CONTROLS})):
            code, printed = self.run_report(self.write_runs(**change))
            self.assertEqual(code, 1, change)
            self.assertIn("STOP", printed)
            self.assertFalse((self.root / "report.json").exists())

    def test_counts_that_do_not_add_up_are_refused(self):
        timestamps = self.write_runs()
        path = self.root / timestamps[0] / "artifacts/arm-T2-k3.json"
        rows = json.loads(path.read_text(encoding="utf-8"))
        rows[0]["accepted"] += 1
        write(path, rows)
        with self.assertRaisesRegex(ValueError, "add up"):
            self.run_report(timestamps)


if __name__ == "__main__":
    unittest.main()
