"""CPU checks for the P1 replay job: its TOML, the stored policies, the control check and the diagnostic."""

import copy
import hashlib
import json
from pathlib import Path
import tempfile
import tomllib
import unittest
from unittest.mock import patch

from demo.kaggle_runtime import JobAborted
from specadapt.adaptive_k import EntropyKPolicy, LogisticKPolicy, save_policy
from training.kaggle import p1_m1_replay as replay
from training.kaggle.k_policy import ARMS

ROOT = Path(__file__).resolve().parents[1]
STORED = ROOT / "results/runs/20261127T021809418137Z"
TASKS = ("math", "code", "instruction", "summarization")
WEIGHTS = dict(features=["entropy", "top1_prob", "top1_top2_margin"], mean=[0, 0, 0], scale=[1, 1, 1],
               intercept=0.0, coef=[0, 0, 0])


def load(name):
    return tomllib.loads((ROOT / f"training/jobs/{name}.toml").read_text())


class ReplayJobTests(unittest.TestCase):
    def setUp(self):
        self.job = load("p1-m1fix")

    def test_job_keeps_the_settings_of_the_stored_run(self):
        replay.check_job(self.job)
        p1 = load("p1-k")
        for key in ("pair", "t2_sha256", "cost_ratio", "same_tokenizer", "k", "k_max", "cache_k", "seed",
                    "sweep_prompts_per_task"):
            self.assertEqual(self.job[key], p1[key], key)
        self.assertEqual(self.job["t0"]["percentiles"], p1["percentiles"])
        control = self.job["controls"]["B1-k3"]
        self.assertEqual((control["accepted"], control["proposed"]), (p1["gate"]["b1_accepted"], p1["gate"]["b1_proposed"]))
        control = self.job["controls"]["T2-k3"]
        self.assertEqual(control["accepted"] / control["proposed"], p1["gate"]["t2_acceptance"])
        for name in replay.M1_ARMS:
            self.assertEqual(ARMS[name][1], "m1")
        for name in replay.CONTROLS:
            self.assertEqual(ARMS[name][1], "baseline")

    @unittest.skipUnless(STORED.is_dir(), "the stored run is only on the author's machine")
    def test_toml_values_are_those_of_the_stored_run(self):
        summary = json.loads((STORED / "summary.json").read_text(encoding="utf-8"))
        for name, stored in self.job["controls"].items():
            self.assertTrue(replay.control_matches(summary["arms"][name], stored), name)
        points = summary["sweeps"]["entropy-b1-m1"]["points"]
        self.assertEqual([point["threshold"] for point in points], self.job["t0"]["thresholds"])
        self.assertEqual(summary["sweeps"]["entropy-b1-m1"]["chosen"]["percentile"], self.job["t0"]["stored_percentile"])
        policies = replay.stored_policies(self.job, STORED)
        for name, (_, _, key) in ARMS.items():
            if key:
                self.assertEqual(policies[key].threshold, summary["arms"][name]["policy"]["threshold"])

    def test_check_job_refuses_another_pair_or_a_missing_control(self):
        for change in (dict(pair="P2"), dict(same_tokenizer=False), dict(controls={}), dict(policies={}),
                       dict(preflight_minutes=6)):
            with self.assertRaises(ValueError):
                replay.check_job({**copy.deepcopy(self.job), **change})

    def test_stored_policies_are_checked_by_hash(self):
        thresholds = self.job["t0"]["thresholds"]
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for key, policy in (("entropy-b1-m1", EntropyKPolicy(thresholds[2], 8)), ("entropy-t2", EntropyKPolicy(2.0, 8)),
                                ("logistic-t2", LogisticKPolicy(0.4, 8, WEIGHTS))):
                path = root / f"policy-{key}.json"
                save_policy(policy, path)
                self.job["policies"][key] = hashlib.sha256(path.read_bytes()).hexdigest()
            policies = replay.stored_policies(self.job, root)
            self.assertEqual({key: policy.name for key, policy in policies.items()},
                             {"entropy-b1-m1": "entropy", "entropy-t2": "entropy", "logistic-t2": "logistic"})
            save_policy(EntropyKPolicy(2.5, 8), root / "policy-entropy-t2.json")
            with self.assertRaisesRegex(JobAborted, "policy-entropy-t2.json"):
                replay.stored_policies(self.job, root)

    def test_t0_diagnostic_reports_and_selects_nothing(self):
        points = [dict(percentile=q, modeled_cost_per_token=cost) for q, cost in ((30, 0.60), (50, 0.61), (70, 0.62))]
        report = replay.t0_diagnostic(points, 50)
        self.assertEqual((report["cheapest_percentile"], report["stored_is_cheapest"]), (30, False))
        self.assertTrue(replay.t0_diagnostic(points, 30)["stored_is_cheapest"])

    def run_job(self, changed_control=None):
        """run() with a fake replay: controls return their stored counts, M1 arms some cache rounds."""
        calls = []

        class Progress:
            def once(self, *args, **kwargs):
                pass

        def fake_replay(model, draft, target, prompts, name, progress, **options):
            calls.append((name, model, options))
            total = dict(self.job["controls"].get(name, dict(accepted=40, proposed=80, rounds=40, draft_steps=80)))
            if name == changed_control:
                total["accepted"] += 1
            rows = []
            for task in TASKS:
                first = task == TASKS[0]
                row = {key: value - 3 * (value // 4) if first else value // 4 for key, value in total.items()}
                rows.append(dict(row, task=task, prompt_id=task, generated_tokens=50, cache_rounds=0,
                                 draft_tokens=row["draft_steps"]))
                if options["mode"] == "m1":
                    rows[-1]["cache_by_match"] = {"2": dict(rounds=1, proposed=3, accepted=1)}
            return rows

        summary = dict(arms={}, controls_exact={})
        assets = (dict(B1="b1", T2="t2"), "draft", "target", None, None, [])
        policies = {"entropy-b1-m1": EntropyKPolicy(3.0, 8), "entropy-t2": EntropyKPolicy(2.0, 8),
                    "logistic-t2": LogisticKPolicy(0.4, 8, WEIGHTS)}
        with tempfile.TemporaryDirectory() as folder, \
                patch.object(replay, "ARTIFACTS", Path(folder)), patch.object(replay, "write_json"), \
                patch.object(replay, "with_oracles", lambda rows, record, target: rows), \
                patch.object(replay, "select_subset", lambda rows, per_task: rows), \
                patch.object(replay, "replay_arm", fake_replay):
            try:
                replay.run(self.job, summary, Progress(), assets, policies)
                error = None
            except JobAborted as aborted:
                error = str(aborted)
        return summary, calls, error

    def test_run_replays_controls_then_m1_arms_then_the_diagnostic(self):
        summary, calls, error = self.run_job()
        self.assertIsNone(error)
        self.assertEqual([name for name, _, _ in calls],
                         [*replay.CONTROLS, *replay.M1_ARMS, "t0-p10", "t0-p30", "t0-p50", "t0-p70", "t0-p90"])
        self.assertEqual(summary["controls_exact"], dict.fromkeys(replay.CONTROLS, True))
        self.assertEqual(list(summary["arms"]), list(ARMS))
        for name, model, options in calls:
            self.assertIs(options["same_tokenizer"], True, name)
            if "policy" in options:
                self.assertEqual(options["k"], 8, name)
                self.assertEqual(options.get("cache_k"), 8 if options["mode"] == "m1" else None, name)
            else:
                self.assertEqual(options["k"], 3, name)
        for name, arm in summary["arms"].items():
            self.assertIn("cost_vs_b1_k3", arm)
            self.assertIn("cost_vs_b1_k3", arm["per_task"]["code"])
            self.assertEqual("cache" in arm, name in replay.M1_ARMS)
            self.assertEqual("policy" in arm, ARMS[name][2] is not None)
        self.assertEqual(len(summary["t0_threshold_diagnostic"]["points"]), 5)

    def test_a_control_that_differs_aborts_before_any_m1_arm(self):
        summary, calls, error = self.run_job(changed_control="T2-entropy")
        self.assertIn("T2-entropy", error)
        self.assertFalse(summary["controls_exact"]["T2-entropy"])
        self.assertEqual([name for name, _, _ in calls], ["B1-k3", "T2-k3", "T2-entropy"])


if __name__ == "__main__":
    unittest.main()
