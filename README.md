# SpecAdapt

Code and results of the graduation thesis *Improving Speculative Decoding via Draft Adapters*
(University of Engineering and Technology, VNU Hanoi, 2026). SpecAdapt adapts a small drafter from
another model family to a 7B target with three drafter-side modules: a vocabulary bridge with
continuation caches, logit alignment (an output-layer adapter or LoRA) and an adaptive draft length.
The target is never modified.

The thesis states that every reported number is verifiable with the code and results in this
repository. This page shows how.

> [!IMPORTANT]
> **The thesis's P3 is P4 in this repository** (Llama-160M -> Qwen2.5-7B-Instruct). Code, job files and
> result files keep the names of the project's first list of five pairs, chosen to match the targets
> that OmniDraft reports. Two of those pairs, with a Llama-3.1-8B target, were never run, because that
> target was never recorded. The thesis numbers the three pairs it reports P1, P2 and P3.

| Name in the code | Drafter -> target | Counterpart in OmniDraft | Run | Name in the thesis |
| --- | --- | --- | --- | --- |
| P1 | Llama-68M -> Vicuna-7B-v1.5 | Vicuna target, the same-tokenizer case (stopping head tested only there) | yes | **P1** |
| P2 | Llama-68M -> Qwen2.5-7B-Instruct | Llama-68M -> Qwen2-7B on the 4 tasks (Table 1); Qwen2.5-7B on GSM8K and code only (Table 3) | yes | **P2** |
| P3 | Llama-68M -> Llama-3.1-8B-Instruct | Llama3-8B target, GSM8K subset (Table 5) | no | – |
| P4 | Llama-160M -> Qwen2.5-7B-Instruct | Llama-160M -> Qwen2.5-7B, GSM8K and code only (Table 3) | yes | **P3** |
| P5 | Llama-160M -> Llama-3.1-8B-Instruct | not one of the pairs matched to OmniDraft | no | – |

The OmniDraft column is as read in its NeurIPS 2025 paper; no OmniDraft result is reproduced here
(its code is not released). The original list and its roles are in `notes/experiment.md`.

## Check the numbers (CPU, about a minute)

```sh
git clone https://github.com/handleDMCS/SpecAdapt
cd SpecAdapt
git checkout thesis-2026-12-06   # the state of the submitted thesis
uv sync --locked
uv run python thesis/verify_thesis.py
```

The last line should read `112 of 112 checks passed`. No GPU, model or network access is needed after
`uv sync`. The script runs five groups of checks and exits with code 1 if any fails:

1. **Tables.** Each of the 20 tables of Chapter 4 that print a measured number or setting is read
   from the thesis source (`thesis/src/chapters/4-experiments.typ`) and compared, number by number, with
   the same cells recomputed from the result files: 602 numbers in all.
2. **Text.** 42 sentences of the abstract and Chapters 1, 4 and 5 that quote a number are rebuilt from
   the result files and must appear in the thesis word for word. Approximate wording ("about 90%",
   "within 0.005") is checked against the exact values.
3. **Provenance.** The adapter weights and the stopping rules hash to the values in
   `checkpoints_frozen.toml`, the lock committed before the test prompts were replayed. The oracle files
   hash to the values each run recorded. Every run passed its own gate and names a commit of this
   repository. Per-prompt counts add up to each run's totals, and every modeled cost equals
   (rounds + c × drafter steps) / generated tokens.
4. **Final evaluation.** `training/heldout_report.py` is run again on the three test runs (paired
   bootstrap, 10,000 draws, seed 42) and must reproduce `results/heldout_test_report.json`.
5. **Figures.** Each chart of the thesis is drawn again from the result files by its script in
   `thesis/figures/` and must carry the same labels as the SVG in the thesis.

[`thesis/EVIDENCE.md`](thesis/EVIDENCE.md) lists every check with the thesis section, the result file
and the derivation. To browse without running anything, start there.

The tests that read the published runs also run on CPU:

```sh
uv run python -m unittest tests.test_heldout tests.test_p1_m1_replay
```

The full suite needs PyTorch on Linux and runs on Kaggle
(`uv run python -m demo.kaggle_run --cpu --no-cache tests/run_tests.py`). Its record before the final
evaluation, 137 tests with 2 skipped, is `results/submission-20261204T140934502024Z.json`.

## Where each result comes from

Run names are UTC timestamps. Kaggle runs are in `results/runs/<run>/` (`summary.json`, and per-prompt
counts, adapter weights and labels in `artifacts/`) with their submission record in
`results/submission-<run>.json`: the scripts, their SHA-256 and the run log. The two Modal runs, which
ran the 7B targets, are in `results/modal/<run>/`. The commit is the code state each run recorded.

| Thesis | What | Run | Commit |
| --- | --- | --- | --- |
| 4.1.1, every replay | Oracle: each target's greedy response to every prompt | `modal/20261123T154925641802Z/oracle-dump/` | `640c25f` |
| 4.1.2 | Replay against a live 4-bit target, 12 prompts | `oracle_runtime_comparison.json` | October pilot |
| 4.3.1 | Live check of the 3 pairs on an A10 | `modal/20261123T141520817523Z/` | `8c3dea7` |
| 4.3.1 | Replay of the live check | `submission-20261123T144002663579Z.json` | `8c3dea7` |
| 4.3.1 (table note) | Output match repeated on two T4s | `runs/20261203T144555190521Z/` | not recorded |
| 4.3.2, 4.3.3 | Training and selection of the adapters, P1 / P2 / P3 | `runs/20261126T144529500687Z/`, `runs/20261124T052050221490Z/`, `runs/20261126T143216954422Z/` | `28e7f85`, `f5f1767` (one notes file uncommitted), `8f401c9` |
| 4.3.4 | The bridge with a trained drafter, P2 | `runs/20261124T063633692969Z/` | `1812446` |
| 4.3.5 | Labels, rule fit, ceiling, thresholds, P1 / P2 / P3 | `runs/20261127T021809418137Z/`, `runs/20261126T142508996346Z/`, `runs/20261127T021748338460Z/` | `4bb505e`, `af62d20`, `4bb505e` |
| 4.3.6 | The 7 configurations on validation, P1 / P2 / P3 | `runs/20261204T050520390252Z/`, and the P2 and P3 runs of 4.3.5 | `73d4dab`, `af62d20`, `4bb505e` |
| 4.3.7, 4.4 | Final evaluation on 400 test prompts, P1 / P2 / P3 | `runs/20261204T141206916194Z/`, `runs/20261204T141156340929Z/`, `runs/20261204T141142498639Z/` | `392ced2`, `57c134a`, `57c134a` |
| 4.3.7, 4.4 | Report with the bootstrap intervals | `heldout_test_report.json` | `ad8cfff` |

Paths are under `results/`. Only the runs above are published; pilots, smoke runs and probes stay out.
The full run register, with the runs left out of the thesis, is in `thesis/content_tree.md`.

## Re-running an experiment (GPU)

Not needed to check the numbers. Every job that produced a run is in `training/jobs/` (settings) and
`training/kaggle/` (script), and its submission record names both. Replays load only the drafter, on a
free Kaggle T4, and check every step against the published oracle. The setup (Kaggle token, model and
dataset caches, the job runner) is in [notes/kaggle-workflow.md](notes/kaggle-workflow.md), and the
oracle replay in [notes/oracle-replay.md](notes/oracle-replay.md). The prompt sets are rebuilt from the
public datasets at the revisions pinned in `training/dataset/splits.toml` by `training/build_*.py`, and
the test inputs must hash to `checkpoints_frozen.toml` or the test job refuses to start. Recording the
oracle and the live check run the 7B targets on a rented A10 (`modal/`).

## What the result files do not cover

- **Speed.** No configuration with a trained drafter was timed. The thesis reports acceptance and a
  modeled cost, not wall-clock speed-up.
- **Numbers from other papers.** The OmniDraft rows of `tab:rw-omnidraft`, Spec-Bench's 2.28 tokens per
  step and AdaEDL's 2% to 10% are quoted from those papers, not measured here.
- **Platform limits.** The 30 GPU-hours a week on Kaggle and the cap of 25 US dollars on Modal come from
  the project notes (`training_notes/training.md`), not from a result file.
- **The T4 repeat of the output match.** Its script, `exactness_probe.py`, is not in the repository; its
  SHA-256 is in `results/submission-20261203T144555190521Z.json`. The mismatches of the A10 live check
  were not examined, as the thesis states.
- **Tables of the method and the setup.** The settings of Chapter 3 (`tab:m1-settings`,
  `tab:m3-settings`) are constants of `src/specadapt/` and of the job files in `training/jobs/`.
  `tab:formats`, `tab:pairs`, `tab:tiers`, `tab:experiments`, `tab:rw-position` and `tab:rw-setup`
  describe the setup in words. The script does not check these tables.

## Repository

| Path | Contents |
| --- | --- |
| `src/specadapt/` | The library: vocabulary bridge, caches, decoding loop, oracle replay, adapters, stopping rules |
| `src/demo/` | Kaggle job runner, asset preparation, benchmarks |
| `training/` | Split builder, input builders, job scripts and settings, the final-evaluation report |
| `modal/` | Oracle recording and live check on Modal |
| `tests/` | Unit and workflow tests |
| `results/` | The published runs (see above) |
| `thesis/` | Typst source of the thesis (`src/`), figure scripts, `verify_thesis.py`, `EVIDENCE.md` and `content_tree.md` |
| `checkpoints_frozen.toml` | Lock of the final evaluation: adapters, rules, thresholds, inputs |
| `asset_plan.toml` | Pinned revisions of the models and datasets |
