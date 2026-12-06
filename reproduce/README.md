# Running the experiments again

Checking the numbers of the thesis needs none of this: `uv run python thesis/verify_thesis.py` does it on a
CPU in a minute (see the [README](../README.md)). This guide is for running the experiments themselves again,
on your own Kaggle and Modal accounts. Nothing here uses the author's accounts or tokens.

Pair names are those of the code: **P4 here is P3 in the thesis** (Llama-160M -> Qwen2.5-7B-Instruct).

## Three routes

| Route | What runs again | Where | Recorded cost | What must come back |
| --- | --- | --- | --- | --- |
| **A. Replay** | The final evaluation and the replays, with the published adapters and rules | Kaggle T4, free | 6.2 GPU hours | The same counts. Each job stops if its control counts differ |
| **B. Train again** | A, and before it the training of the adapters and the fitting of the stopping rules | Kaggle T4, free | 15.6 GPU hours in all | New adapters. Equal numbers are not guaranteed (see step 6) |
| **C. Record again** | The target's responses (the oracle) and the live check | Modal A10, paid | 3.52 US dollars | The same oracle files, if the recording is deterministic (not tested) |

Route A is the one that checks the thesis. Routes B and C produce the inputs that route A takes from this
repository: the adapters and rules in `results/runs/`, and the oracle in `results/modal/`.

The commands are for a POSIX shell (Git Bash on Windows). On Windows, set `PYTHONUTF8=1` first.

## Check scripts

Each prints one line per item with the fix for anything missing, and exits with code 1 if a required item is
missing. They only read; none prints a token.

| Script | Checks | Contacts |
| --- | --- | --- |
| `uv run python reproduce/check_local.py` | Tools, packages, `kernel-metadata.json`, the token in `.env`, prompts, inputs, published adapters against the lock | Nothing |
| `uv run python reproduce/check_kaggle.py` | The token signs in as the account of `kernel-metadata.json`; which caches, inputs and notebooks your account has; that none of the datasets is public | Kaggle, read-only |
| `uv run --with modal python reproduce/check_modal.py` | Login, the Volume, the prompts on it, the pinned models, the secret, the spend so far | Modal, read-only, no container |

Run the first two before any step, and again whenever a step fails.

## Setup (all routes)

1. Clone the repository with git and install: `uv sync --locked`. Work from `main`. Since the tag
   `thesis-2026-12-06`, nothing has changed under `src/`, `modal/`, `training/jobs/` or `training/kaggle/`.
2. Kaggle account: verify your phone number (Kaggle requires it for GPU sessions and internet access) and
   create an API token (Settings, API).
3. Write the token into a file named `.env` in the repository root: `KAGGLE_API_TOKEN=<token>`. The file is
   git-ignored. Never commit it.
4. Copy the notebook settings and put your Kaggle username in `"id"`:

   ```sh
   cp reproduce/kernel-metadata.example.json kernel-metadata.json
   ```

   The file pins the Docker image the thesis ran on. If Kaggle no longer offers that image, delete the two
   `docker_image` lines; the run then uses Kaggle's current image.
5. `uv run python reproduce/check_local.py` and `uv run python reproduce/check_kaggle.py`.

In the commands below, `ME` is your Kaggle username: `ME=<your username>`.

## Step 1. Model caches on Kaggle (once)

```sh
uv run python -m demo.kaggle_run --cpu src/demo/prepare_data.py --dataset $ME/specadapt-run-credentials
```

The job downloads the models at the revisions pinned in `asset_plan.toml` and saves each as a private Kaggle
dataset of yours. Later jobs attach them automatically. It is the only job that needs a Kaggle token on
Kaggle's side, because it creates datasets. A job submitted from the command line cannot use Kaggle's own
secrets, so the token comes from a private dataset that you create by hand on kaggle.com:

- name `specadapt-run-credentials`, private, with one file `specadapt-credentials.json`:
  `{"KAGGLE_API_TOKEN": "<token>"}`.

Keep that dataset private, and delete it (or revoke the token) once `check_kaggle.py` lists the four model
caches. No other step attaches it. The message that Llama 3.1 is pending is expected: it is a gated model
that no reported run uses, and no Hugging Face token is needed on Kaggle.

## Step 2. Prompts

The prompt files are not in the repository; only their manifest `training/dataset/splits.toml` is. Rebuild
them from the public datasets at the pinned revisions:

```sh
uv run --with huggingface-hub python -m training.download_datasets
uv run --with "transformers==4.57.1" --with sentencepiece --with protobuf --with pyarrow \
  python -m training.build_splits --output-dir build/dataset
cmp build/dataset/splits.toml training/dataset/splits.toml && cp -r build/dataset/. training/dataset/
```

`cmp` must print nothing: the rebuilt manifest is byte for byte the committed one (5,460 prompts in 7 files).

## Step 3. Training and test inputs

```sh
uv run python -m training.build_training_inputs --upload
uv run python -m training.build_heldout_inputs --upload
```

Each joins the prompts with the published oracle (`results/modal/20261123T154925641802Z/oracle-dump/`),
checks every hash, and creates a private dataset: `specadapt-train-inputs` (1,440 training and 320 validation
prompts per target) and `specadapt-heldout-inputs` (400 test prompts per target). Without `--upload` they
only build under `build/`. The test inputs must hash to `checkpoints_frozen.toml`, which `check_local.py`
confirms.

## Step 4. The published adapters and rules (route A)

```sh
uv run python reproduce/publish_stored_checkpoints.py --upload
```

It copies the two adapters and three stopping rules of each pair from `results/runs/` into
`build/specadapt-stored-<pair>/`, checks each against `checkpoints_frozen.toml`, and creates three private
datasets. A job finds a checkpoint by file name and SHA-256 among its attached inputs, so these datasets
stand in for the author's notebooks. Without `--upload` it only stages and verifies.

## Step 5. Unit tests on Kaggle

```sh
uv run python -m demo.kaggle_run --cpu --no-cache tests/run_tests.py
```

The record of the thesis is 137 tests with 2 skipped (`results/submission-20261204T140934502024Z.json`).

## Step 6. The jobs

Every job is submitted the same way and returns at once with a run card and a timestamp:

```sh
uv run --locked python -m demo.kaggle_run training/kaggle/<script> --detach --kernel <job> \
  --job training/jobs/<job>.toml --dataset $ME/specadapt-train-inputs <more inputs> --expected-minutes <minutes>
```

| Thesis | `<job>` | `<script>` | `<more inputs>`, route A | Minutes | Published run |
| --- | --- | --- | --- | --- | --- |
| 4.3.4 | `p2-m1-combo` | `m1_combo.py` | `--dataset $ME/specadapt-stored-p2` | 7 | `20261124T063633692969Z` |
| 4.3.6 | `p1-m1fix` | `p1_m1_replay.py` | `--dataset $ME/specadapt-stored-p1` | 32 | `20261204T050520390252Z` |
| 4.3.7 | `p1-test` | `heldout_test.py` | `--dataset $ME/specadapt-heldout-inputs --dataset $ME/specadapt-stored-p1` | 51 | `20261204T141206916194Z` |
| 4.3.7 | `p2-test` | `heldout_test.py` | `--dataset $ME/specadapt-heldout-inputs --dataset $ME/specadapt-stored-p2` | 77 | `20261204T141156340929Z` |
| 4.3.7 | `p4-test` | `heldout_test.py` | `--dataset $ME/specadapt-heldout-inputs --dataset $ME/specadapt-stored-p4` | 207 | `20261204T141142498639Z` |

Route B runs these first, each pair's training before its rules:

| Thesis | `<job>` | `<script>` | `<more inputs>` | Minutes | Published run |
| --- | --- | --- | --- | --- | --- |
| 4.3.2, 4.3.3 | `p1`, `p2`, `p4` | `train_pair.py` | none | 21, 30, 97 | `20261126T144529500687Z`, `20261124T052050221490Z`, `20261126T143216954422Z` |
| 4.3.5, 4.3.6 | `p1-k`, `p2-k`, `p4-k` | `k_policy.py` | `--kernel-source $ME/specadapt-<pair>` | 67, 97, 249 | `20261127T021809418137Z`, `20261126T142508996346Z`, `20261127T021748338460Z` |

`--kernel-source` attaches the output of your own earlier notebook, which is how the thesis chained its
jobs. In route B the jobs of the first table take `--kernel-source $ME/specadapt-<pair>` in place of the
`specadapt-stored-<pair>` dataset, and all but `p2-m1-combo` also `--kernel-source $ME/specadapt-<pair>-k`.

**Route B and hashes.** A job that loads an adapter looks for the SHA-256 written in its job file, and the
final evaluation refuses a job file that differs from `checkpoints_frozen.toml`. Whether training again on
another T4 session returns the same weights bit for bit was not tested. If your `t2.safetensors` has another
hash, put it and your training run's validation counts into `<pair>-k.toml`. A final evaluation of those
adapters needs a lock of its own, and it is then a new experiment and not a check of the thesis.

Kaggle limits: two GPU sessions at a time and 30 GPU hours a week. The minutes are those of the author's
runs on one T4.

## Step 7. Follow, collect, compare

```sh
uv run python -m demo.kaggle_watch <timestamp>          # live log; read-only, stop with Ctrl+C
uv run python -m demo.kaggle_run --resume <timestamp>   # download the result when the run has ended
uv run python reproduce/compare_runs.py <your timestamp> <published run>
```

The result lands in `results/runs/<timestamp>/` (git-ignored for runs of your own). `compare_runs.py`
compares every integer of the two `summary.json` files: the accepted, proposed and generated tokens, the
rounds and the drafter steps of every configuration. It leaves out times and the record of the submission.
For the three test runs, `uv run python training/heldout_report.py <p1> <p2> <p4> --output build/report.json`
also rebuilds the report with the bootstrap intervals.

What is enforced without you: each replay job compares its control configurations with the counts in its job
file and stops if they differ. For the test jobs those are the accepted and proposed tokens, the rounds and
the drafter steps of B1 and T2 on the 320 validation prompts. The test counts themselves are compared by
`compare_runs.py`.

## Route C. Recording the oracle again (Modal)

The targets (Vicuna-7B and Qwen2.5-7B in FP16) do not fit a Kaggle T4 unquantized, so their responses were
recorded once on a Modal A10. Recording again costs money. The scripts keep a ledger on the Volume and
refuse to start a stage that would pass 25 US dollars; the author's runs came to 3.52.

1. Account and Volume, with the prompts of step 2:

   ```sh
   uvx modal setup
   uvx modal volume create --env main --version 2 specadapt
   uvx modal volume put --env main specadapt training/dataset /dataset
   ```

2. In the Modal dashboard (Secrets, environment `main`), create the secret `huggingface-secret` with one key,
   `HF_TOKEN`, holding a Hugging Face read token.
3. Check, first locally and then on Modal (a CPU container for a few seconds):

   ```sh
   uv run --with modal python reproduce/check_modal.py
   uvx modal run modal/modal_app.py
   ```

4. Download the pinned models to the Volume (CPU): `uvx modal run modal/modal_app.py --sync`.
5. Live check of the three pairs on an A10, 40 prompts, followed by its replay on Kaggle (thesis 4.3.1):

   ```sh
   rm modal/smoke_replay_input.toml
   uvx modal run modal/stage1_smoke.py
   git checkout modal/smoke_replay_input.toml
   ```

   The script writes the file it removes first and stops if it exists; the committed copy is the input of
   the author's replay. Output: `results/modal/<run>/smoke-<target>.json` and a Kaggle submission record.
   If it stops halfway, `uvx modal run modal/stage1_smoke.py --run-id <run>` reuses the paid part.
6. Record the responses to the 400 test, 1,440 training and 320 validation prompts of both targets:

   ```sh
   uvx modal run --detach modal/overnight_oracles.py
   ```

   It reserves 7.65 US dollars against a cap of 8.00 for this stage and prints the run ID.
7. Download and verify the recording, then compare it with the published one:

   ```sh
   uv run --with modal python modal/dump_oracles.py <run ID>
   uv run python reproduce/compare_runs.py results/modal/<run ID>/oracle-dump \
     results/modal/20261123T154925641802Z/oracle-dump
   ```

`validation-prompts.jsonl` is listed as present on one side only: it is written by the optional
`--kaggle-smoke` of `dump_oracles.py`, which also replays 40 validation prompts per target on Kaggle. If the
eight oracle files are equal, your recording is the published oracle and everything downstream is unchanged.
If they differ, the inputs of step 3 built from your recording will not hash to `checkpoints_frozen.toml`,
and `RECORDING_RUN` in `src/specadapt/training_inputs.py` names the published run: evaluating on another
recording is a new experiment.

## What was tested for this guide

Tested on 2026-12-07, on the author's machine and accounts:

- The three check scripts, against a real Kaggle account and a real Modal Volume.
- Step 2: the datasets were downloaded again and the 7 prompt files and the manifest rebuilt byte for byte.
- Step 3: both builders, without `--upload`, reproduce the uploaded inputs byte for byte and the test
  inputs hash to the lock.
- Step 4 without `--upload`: 15 files staged, each matching the lock.
- Steps 1, 5 and 6: every command was staged with `--dry-run`, which builds the submission and validates the
  job file without contacting Kaggle.
- `compare_runs.py`, on the published runs and on the published oracle.

Not tested, because it costs GPU time or money or needs a second account:

- No job was run again. The published runs are the only executions.
- The uploads of steps 3 and 4 from a new account, and step 1 on a new account.
- Route A with the `specadapt-stored-<pair>` datasets in place of the author's notebooks. The jobs look up
  checkpoints by name and hash in any attached input, but the thesis ran with `--kernel-source`.
- The Modal commands of route C. They follow the entry points of the scripts that made the published
  recording, and the setup commands come from the project's notes, but the exact command lines of those runs
  were not recorded.
- Whether training (route B) or recording (route C) on other hardware sessions returns identical files.
