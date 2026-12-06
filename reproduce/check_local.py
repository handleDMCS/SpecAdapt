"""Check this machine before running an experiment again: tools, packages, settings files and inputs.

    uv run python reproduce/check_local.py

Reads local files only and contacts no service. It never prints a token.
"""

import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tomllib

from _report import Report

ROOT = Path(__file__).resolve().parents[1]
RECORDING_RUN = "20261123T154925641802Z"
PLACEHOLDER = "YOUR_KAGGLE_USERNAME"
# The adapters and rules of the thesis: (training run, rule-fitting run) per pair, as named in the lock.
STORED = {"P1": ("20261126T144529500687Z", "20261127T021809418137Z"),
          "P2": ("20261124T052050221490Z", "20261126T142508996346Z"),
          "P4": ("20261126T143216954422Z", "20261127T021748338460Z")}


def sha256_file(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def git(*arguments):
    return subprocess.run(["git", *arguments], cwd=ROOT, capture_output=True, text=True)


def env_file_keys(path):
    keys = set()
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        name, separator, value = line.partition("=")
        if separator and value.strip().strip("\"'") and not name.lstrip().startswith("#"):
            keys.add(name.strip().removeprefix("export "))
    return keys


def check_tools(report):
    report.section("Tools")
    if sys.version_info >= (3, 12):
        report.ok("Python", sys.version.split()[0])
    else:
        report.missing(f"Python 3.12 or newer (this is {sys.version.split()[0]})", "run the script with `uv run`")
    for tool, why in (("uv", "runs every command of the guide"), ("git", "each run records the commit it came from")):
        if shutil.which(tool):
            report.ok(tool)
        else:
            report.missing(f"{tool} ({why})", f"install {tool} and reopen the terminal")
    head = git("rev-parse", "HEAD")
    if head.returncode:
        report.missing("a git checkout", "clone the repository with git; a downloaded ZIP has no commit to record")
    else:
        dirty = git("status", "--porcelain").stdout.strip()
        report.ok("git checkout", head.stdout.strip()[:7] + (" (uncommitted changes: runs will record a dirty tree)" if dirty else ""))


def check_packages(report):
    report.section("Python packages")
    for module, package in (("kaggle", "kaggle"), ("dotenv", "python-dotenv"), ("numpy", "numpy"), ("matplotlib", "matplotlib")):
        if importlib.util.find_spec(module):
            report.ok(package)
        else:
            report.missing(package, "uv sync --locked, then start the script with `uv run`")
    absent = [name for module, name in (("huggingface_hub", "huggingface-hub"), ("transformers", "transformers"),
                                        ("sentencepiece", "sentencepiece"), ("pyarrow", "pyarrow"))
              if not importlib.util.find_spec(module)]
    if absent:
        report.note(f"not installed: {', '.join(absent)}. Only step 2 (rebuilding the prompts) needs them, "
                    "and its commands add them with --with.")
    if not importlib.util.find_spec("modal"):
        report.note("modal is not installed. Only route C needs it, and its commands use `uvx modal`.")


def check_settings(report):
    report.section("Settings files")
    metadata_path = ROOT / "kernel-metadata.json"
    if not metadata_path.is_file():
        report.missing("kernel-metadata.json (the Kaggle notebook settings; not in the repository)",
                       "copy reproduce/kernel-metadata.example.json to kernel-metadata.json and put your Kaggle "
                       "username in \"id\"")
    else:
        try:
            metadata = json.loads(metadata_path.read_text(encoding="utf-8-sig"))
        except ValueError:
            metadata = {}
        identifier = metadata.get("id", "")
        if not re.fullmatch(r"[\w-]+/[\w-]+", identifier) or identifier.startswith(PLACEHOLDER):
            report.missing("your Kaggle username in kernel-metadata.json",
                           f"set \"id\" to <your username>/specadapt (it is {identifier or 'unreadable'!r})")
        else:
            report.ok("kernel-metadata.json", f"jobs run as {identifier.split('/')[0]}")
        if str(metadata.get("is_private", "")).lower() != "true":
            report.missing("private notebooks", "set \"is_private\" to \"true\" in kernel-metadata.json")

    env_path = ROOT / ".env"
    keys = env_file_keys(env_path) if env_path.is_file() else set()
    stored = [path for path in (Path.home() / ".kaggle" / "access_token", Path.home() / ".kaggle" / "kaggle.json")
              if path.is_file()]
    if "KAGGLE_API_TOKEN" in keys:
        report.ok("Kaggle token", "KAGGLE_API_TOKEN in .env")
    elif os.environ.get("KAGGLE_API_TOKEN") or (os.environ.get("KAGGLE_USERNAME") and os.environ.get("KAGGLE_KEY")):
        report.ok("Kaggle token", "in the environment")
    elif stored:
        report.ok("Kaggle token", f"~/.kaggle/{stored[0].name}")
    else:
        report.missing("a Kaggle API token", "create one at kaggle.com (Settings, API) and write "
                       "KAGGLE_API_TOKEN=<token> into a file named .env in the repository root")
    if env_path.is_file():
        if git("ls-files", "--error-unmatch", ".env").returncode == 0:
            report.missing(".env is tracked by git", "git rm --cached .env, and revoke the tokens in it")
        elif git("check-ignore", "-q", ".env").returncode == 0:
            report.ok(".env is ignored by git")
        else:
            report.missing(".env is not ignored by git", "restore the .env line of .gitignore")


def check_inputs(report):
    report.section("Inputs")
    lock = tomllib.loads((ROOT / "checkpoints_frozen.toml").read_text(encoding="utf-8"))
    dump = ROOT / "results/modal" / RECORDING_RUN / "oracle-dump"
    if (dump / "budget.json").is_file():
        report.ok("published oracle", f"results/modal/{RECORDING_RUN}/oracle-dump")
    else:
        report.missing("the published oracle", "check out the repository again; results/ is part of it")

    wrong = []
    for pair, (training_run, rules_run) in STORED.items():
        entry = lock["pairs"][pair]
        files = [(training_run, "t1.safetensors", entry["t1_sha256"]), (training_run, "t2.safetensors", entry["t2_sha256"])]
        files += [(rules_run, f"policy-{key}.json", policy["sha256"]) for key, policy in entry["policies"].items()]
        for run, name, expected in files:
            path = ROOT / "results/runs" / run / "artifacts" / name
            if not path.is_file() or sha256_file(path) != expected:
                wrong.append(f"{pair}/{name}")
    if wrong:
        report.missing(f"published adapters and rules that match the lock ({', '.join(wrong)})",
                       "check out the repository again; the files under results/runs/ must be the committed ones")
    else:
        report.ok("published adapters and rules", "15 files match checkpoints_frozen.toml")

    dataset = ROOT / "training/dataset"
    manifest = tomllib.loads((dataset / "splits.toml").read_text(encoding="utf-8"))
    absent = []
    for entry in manifest["files"]:
        path = dataset / entry["path"]
        if not path.is_file():
            absent.append(entry["path"])
            continue
        with path.open("rb") as stream:
            if sum(1 for _ in stream) != len(entry["rows"]):
                absent.append(entry["path"] + " (row count)")
    if sha256_file(dataset / "splits.toml") != lock["splits_sha256"]:
        report.missing("training/dataset/splits.toml as committed", "git checkout training/dataset/splits.toml")
    elif absent:
        report.later(f"prompt files under training/dataset ({len(absent)} of {len(manifest['files'])} absent)",
                     "step 2 of reproduce/README.md rebuilds them from the public datasets")
    else:
        report.ok("prompt files", f"{len(manifest['files'])} files with the row counts of splits.toml")

    train = ROOT / "build/specadapt-train-inputs/specadapt-train-inputs.json"
    if train.is_file():
        report.ok("training inputs", "build/specadapt-train-inputs")
    else:
        report.later("training inputs", "step 3: uv run python -m training.build_training_inputs")
    heldout = ROOT / "build/specadapt-heldout-inputs"
    if not heldout.is_dir():
        report.later("test inputs", "step 3: uv run python -m training.build_heldout_inputs")
    else:
        differing = [name for name, expected in lock["heldout_inputs"].items()
                     if not (heldout / name).is_file() or sha256_file(heldout / name) != expected]
        if differing:
            report.missing(f"test inputs that match the lock ({', '.join(differing)})",
                           "delete build/specadapt-heldout-inputs and build it again from the published oracle")
        else:
            report.ok("test inputs", "build/specadapt-heldout-inputs matches checkpoints_frozen.toml")
    staged = [pair for pair in STORED if (ROOT / f"build/specadapt-stored-{pair.lower()}/t2.safetensors").is_file()]
    if len(staged) == len(STORED):
        report.ok("staged adapters and rules", "build/specadapt-stored-p1, -p2, -p4")
    else:
        report.later("staged adapters and rules (route A)", "step 4: uv run python reproduce/publish_stored_checkpoints.py")


def main():
    report = Report("Local check for running the SpecAdapt experiments again")
    check_tools(report)
    check_packages(report)
    check_settings(report)
    check_inputs(report)
    return report.finish()


if __name__ == "__main__":
    sys.exit(main())
