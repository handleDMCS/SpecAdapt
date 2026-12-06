"""Check the Modal side before recording the oracle again (route C): login, Volume, prompts, models, secret.

    uv run --with modal python reproduce/check_modal.py

Read-only and free: it starts no container. It reads names and file lists, never a token or a secret's value.
The last check, of the Hugging Face token inside Modal, is the remote dry run this script points to.
"""

import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import sys
import tomllib

from _report import Report

ROOT = Path(__file__).resolve().parents[1]
ENVIRONMENT = "main"
VOLUME = "specadapt"
SECRET = "huggingface-secret"
SPEND_CAP = 25.0
MODELS = ("llama_68m", "llama_160m", "vicuna_7b", "qwen_7b")
SETUP = "uvx modal setup"


def read(volume, path):
    return b"".join(volume.read_file(path))


def main():
    report = Report("Modal check for recording the SpecAdapt oracle again")
    report.section("Login")
    try:
        import modal
    except ImportError:
        report.missing("the modal package", "start this script with: uv run --with modal python reproduce/check_modal.py")
        return report.finish()
    report.ok("modal package", modal.__version__)
    if (Path.home() / ".modal.toml").is_file() or (os.environ.get("MODAL_TOKEN_ID") and os.environ.get("MODAL_TOKEN_SECRET")):
        report.ok("Modal token on this machine")
    else:
        report.missing("a Modal token", SETUP)
        return report.finish()

    report.section(f"Volume {VOLUME} (environment {ENVIRONMENT})")
    volume = modal.Volume.from_name(VOLUME, environment_name=ENVIRONMENT)
    try:
        entries = {PurePosixPath(entry.path).as_posix().lstrip("/") for entry in volume.listdir("/", recursive=False)}
    except modal.exception.NotFoundError:
        report.missing(f"the Volume {VOLUME}", f"uvx modal volume create --env {ENVIRONMENT} --version 2 {VOLUME}")
        return report.finish()
    except modal.exception.AuthError:
        report.missing("a Modal token that signs in", SETUP)
        return report.finish()
    report.ok("the Volume exists")

    lock = tomllib.loads((ROOT / "checkpoints_frozen.toml").read_text(encoding="utf-8"))
    manifest = tomllib.loads((ROOT / "training/dataset/splits.toml").read_text(encoding="utf-8"))
    expected = {"dataset/" + entry["path"] for entry in manifest["files"]} | {"dataset/splits.toml"}
    upload = f"uvx modal volume put --env {ENVIRONMENT} {VOLUME} training/dataset /dataset (after step 2 of the guide)"
    if "dataset" not in entries:
        report.missing("the prompts under /dataset", upload)
    else:
        found = {PurePosixPath(entry.path).as_posix().lstrip("/")
                 for entry in volume.listdir("/dataset", recursive=True)}
        files = {path for path in found if path.endswith((".jsonl", ".toml"))}
        if files != expected:
            report.missing(f"exactly the 7 prompt files and splits.toml under /dataset ({len(files & expected)} of "
                           f"{len(expected)} present, {len(files - expected)} unexpected)", upload)
        elif hashlib.sha256(read(volume, "dataset/splits.toml")).hexdigest() != lock["splits_sha256"]:
            report.missing("the split manifest of the thesis under /dataset (another SHA-256)", upload)
        else:
            report.ok("prompts", "7 files, and splits.toml has the SHA-256 of checkpoints_frozen.toml")

    plan = tomllib.loads((ROOT / "asset_plan.toml").read_text(encoding="utf-8"))
    absent = []
    for model in plan["models"]:
        if model["key"] not in MODELS:
            continue
        marker = f"assets/models/{model['key']}/{model['revision']}/specadapt-files.json"
        try:
            record = json.loads(read(volume, marker))
        except (modal.exception.NotFoundError, FileNotFoundError):
            absent.append(model["key"])
            continue
        if record.get("revision") != model["revision"] or set(record.get("files", {})) != set(model["files"]):
            absent.append(model["key"])
    if absent:
        report.later(f"pinned models on the Volume ({', '.join(absent)} absent)",
                     "uvx modal run modal/modal_app.py --sync (CPU; the author's run cost 0.02 US dollars)")
    else:
        report.ok("pinned models", ", ".join(MODELS))

    try:
        rows = [json.loads(line) for line in read(volume, "ledger.jsonl").decode("utf-8").splitlines() if line.strip()]
    except (modal.exception.NotFoundError, FileNotFoundError):
        report.ok("spend ledger", f"empty; the scripts stop at {SPEND_CAP:.2f} US dollars")
    else:
        spent = sum(float(row.get("usd", 0)) for row in rows)
        report.ok("spend ledger", f"{spent:.2f} of {SPEND_CAP:.2f} US dollars recorded by the scripts "
                                  "(the recording itself writes receipts next to its output)")

    report.section(f"Secret {SECRET}")
    try:
        modal.Secret.from_name(SECRET, environment_name=ENVIRONMENT).hydrate()
    except modal.exception.NotFoundError:
        report.missing(f"the secret {SECRET}", f"create it in the Modal dashboard (Secrets, environment {ENVIRONMENT}) "
                       "with one key, HF_TOKEN, holding a Hugging Face read token")
    else:
        report.ok("the secret exists", "its HF_TOKEN is tested by the remote dry run")
    report.note("Last check, on Modal itself (a CPU container for a few seconds): uvx modal run modal/modal_app.py")
    return report.finish()


if __name__ == "__main__":
    sys.exit(main())
