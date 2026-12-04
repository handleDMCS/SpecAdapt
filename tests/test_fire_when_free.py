"""CPU checks for the cloud trigger: it waits, retries while the GPU slots are full, and fires once."""

import contextlib
import io
from pathlib import Path
import tempfile
import tomllib
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from demo.kaggle_runtime import JobAborted
from training.kaggle import fire_when_free as trigger

ROOT = Path(__file__).resolve().parents[1]
FULL = "Maximum batch GPU session count of 2 reached."


class TriggerTests(unittest.TestCase):
    def run_trigger(self, states, errors):
        states, errors, pushes = iter(states), iter(errors), []

        class Api:
            def kernels_status(self, kernel):
                return SimpleNamespace(status=SimpleNamespace(name=next(states)))

            def kernels_push(self, folder):
                pushes.append(folder)
                return SimpleNamespace(error=next(errors), ref="owner/p1", version_number=1, invalid_dataset_sources=[],
                                       invalid_kernel_sources=[], invalid_competition_sources=[], invalid_model_sources=[])

        job = dict(watch=["owner/p2"], poll_seconds=0, check_only=False, kaggle_version="x", staged_timestamp="t",
                   metadata=dict(id="owner/p1"))
        summary = dict(polls=0, fired=False)
        with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()), \
                patch.object(trigger, "stage", lambda *args: (Path(folder), {})), \
                patch.object(trigger, "kaggle_api", lambda version: Api()), patch.object(trigger, "write_json"):
            (Path(folder) / "submission.py").write_text("")
            try:
                trigger.run(job, summary, {})
            except JobAborted:
                summary["aborted"] = True
        return summary, pushes

    def test_waits_then_retries_full_slots_and_fires_once(self):
        summary, pushes = self.run_trigger(["RUNNING", "COMPLETE", "COMPLETE"], [FULL, ""])
        self.assertEqual((summary["fired"], summary["refused"], summary["polls"], len(pushes)), (True, 1, 3, 2))

    def test_another_rejection_aborts(self):
        summary, pushes = self.run_trigger(["ERROR"], ["Invalid dataset"])
        self.assertEqual((summary["fired"], summary.get("aborted"), len(pushes)), (False, True, 1))

    def test_the_heldout_trigger_pins_the_locked_job(self):
        job = tomllib.loads((ROOT / "training/jobs/p1-test-trigger.toml").read_text(encoding="utf-8"))
        for key in ("script", "job"):
            self.assertEqual(trigger.sha256(ROOT / job[key]), job[f"{key}_sha256"])
        self.assertEqual(job["metadata"]["id"], "dungg1810/specadapt-p1-test")
        self.assertEqual(job["metadata"]["kernel_sources"], ["dungg1810/specadapt-p1", "dungg1810/specadapt-p1-k"])


if __name__ == "__main__":
    unittest.main()
