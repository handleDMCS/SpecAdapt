"""Check the Kaggle side before submitting a job: the token works, and which inputs your account already has.

    uv run python reproduce/check_kaggle.py

Read-only: it signs in and lists your own datasets and notebooks. It never prints a token.
"""

import json
from pathlib import Path
import sys
import tomllib

from _report import Report

ROOT = Path(__file__).resolve().parents[1]
MODELS = ("llama_68m", "llama_160m", "vicuna_7b", "qwen_7b")
PAIRS = ("p1", "p2", "p4")
PREPARE = "step 1: uv run python -m demo.kaggle_run --cpu src/demo/prepare_data.py"


def listing(call, **options):
    """Every page of one of the Kaggle list calls."""
    found, page = [], 1
    while True:
        rows = [row for row in (call(page=page, **options) or []) if row is not None]
        if not rows:
            return found
        found.extend(rows)
        page += 1


def main():
    report = Report("Kaggle check for running the SpecAdapt experiments again")
    report.section("Account")
    metadata_path = ROOT / "kernel-metadata.json"
    if not metadata_path.is_file():
        report.missing("kernel-metadata.json", "run reproduce/check_local.py first and follow it")
        return report.finish()
    owner = json.loads(metadata_path.read_text(encoding="utf-8-sig")).get("id", "").split("/")[0]
    try:
        from demo.kaggle_run import get_api
        api = get_api()
        user = api.get_config_value(api.CONFIG_NAME_USER)
        datasets = {dataset.ref: dataset for dataset in listing(api.dataset_list, mine=True, search="specadapt")}
    except ImportError:
        report.missing("the project packages", "uv sync --locked, then start the script with `uv run`")
        return report.finish()
    except (Exception, SystemExit) as error:
        report.missing(f"a Kaggle token that signs in ({type(error).__name__})",
                       "put a valid KAGGLE_API_TOKEN=<token> into .env (kaggle.com, Settings, API)")
        return report.finish()
    report.ok("the token signs in", f"as {user}")
    if user != owner:
        report.missing(f"the same account in kernel-metadata.json (it names {owner})",
                       f"set \"id\" to {user}/specadapt in kernel-metadata.json")
    report.note("Kaggle gives GPU sessions and internet access only to phone-verified accounts, 30 GPU hours a "
                "week and two GPU sessions at a time. This script cannot read the quota that is left.")

    report.section("Datasets on your account")
    public = [ref for ref, dataset in datasets.items() if getattr(dataset, "is_private", True) is False]
    if public:
        report.missing(f"private datasets ({', '.join(sorted(public))} are public)",
                       "make them private on kaggle.com; the model caches must not be redistributed, and "
                       "specadapt-run-credentials holds a token")
    from demo.assets import cache_assets, load_plan
    for asset in cache_assets(load_plan(ROOT / "asset_plan.toml")):
        if asset["key"] not in MODELS:
            continue
        ref = f"{owner}/{asset['slug']}"
        if ref in datasets:
            report.ok(f"model cache {asset['key']}", ref)
        else:
            report.missing(f"model cache {asset['key']} ({ref})", PREPARE)
    report.note("The caches of Llama 3.1 and of the task datasets are not needed: no reported run attaches them.")
    for slug, fix in (("specadapt-train-inputs", "step 3: uv run python -m training.build_training_inputs --upload"),
                      ("specadapt-heldout-inputs", "step 3: uv run python -m training.build_heldout_inputs --upload")):
        ref = f"{owner}/{slug}"
        if ref in datasets:
            report.ok(slug, ref)
        else:
            report.later(slug, fix)
    stored = [pair for pair in PAIRS if f"{owner}/specadapt-stored-{pair}" in datasets]
    if len(stored) == len(PAIRS):
        report.ok("stored adapters and rules (route A)", ", ".join(f"specadapt-stored-{pair}" for pair in PAIRS))
    else:
        report.later("stored adapters and rules (route A)",
                     "step 4: uv run python reproduce/publish_stored_checkpoints.py --upload")
    if f"{owner}/specadapt-run-credentials" in datasets:
        report.ok("specadapt-run-credentials", "lets a job started from the command line publish the model caches")
    else:
        report.note("No specadapt-run-credentials dataset. Only step 1 needs a token on Kaggle's side; see the guide.")

    report.section("Notebooks on your account (route B attaches their outputs)")
    try:
        kernels = {kernel.ref.split("/")[-1] for kernel in listing(api.kernels_list, mine=True, search="specadapt",
                                                                   page_size=100)}
    except Exception as error:
        report.note(f"Could not list notebooks ({type(error).__name__}); this does not block anything.")
    else:
        for pair in PAIRS:
            for name, step in ((f"specadapt-{pair}", "training"), (f"specadapt-{pair}-k", "rule fitting")):
                if name in kernels:
                    report.ok(name)
                else:
                    report.later(name, f"created by the {step} job of step 6 (route B only)")
    lock = tomllib.loads((ROOT / "checkpoints_frozen.toml").read_text(encoding="utf-8"))
    report.note(f"The final evaluation only accepts the adapters and rules of checkpoints_frozen.toml "
                f"({len(lock['pairs'])} pairs), whichever account holds them.")
    return report.finish()


if __name__ == "__main__":
    sys.exit(main())
