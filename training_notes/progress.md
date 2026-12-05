# Progress against the training plan

Snapshot from 2026-11-24 at base commit `640c25f`, with uncommitted Modal scripts. [Training plan](training.md) · [Kaggle handoff](kaggle_training_handoff.md)

Wave 1 test and training oracle recordings are complete for P1, P2, and P4. Kaggle passed both the same-prompt smoke replay and the validation replay. Stage 4 fitting and selection is pending, and the stage 5 live sweep remains outstanding.

## Work items (§2)

| # | Status | Evidence |
|---|---|---|
| W1 Vicuna prompt fallback | ✅ Verified | The [template test](../tests/test_bridge.py) covers Vicuna with `chat_template = None`. |
| W2 Bridge exact-piece / `direct` | ⚠️ Implemented, P1 check pending | The [bridge](../src/specadapt/bridge.py) has exact-piece matching and a `direct_hits` counter. The P1 smoke used the same-tokenizer baseline, so it did not exercise that path. |
| W3 Oracle FP16, splits, recording/replay GPU | ✅ Verified | Both targets have FP16 test and train manifests. Kaggle T4 replayed the A10G validation oracle with provenance checks. [Replay result](../results/submission-20261124T014249246739Z.json) |
| W4 Remove T4 / `/kaggle/input` hard-codes | ❌ **Still present** | `src/demo/benchmark.py:18` and `:99` |
| W5 `build_splits.py` + `splits.toml` | ⚠️ Partial | The builder and committed split manifest exist. The manifest matches the oracle dump checksum. The `test_splits.py` gate is missing. |
| W6 Modal harness + ledger | ✅ Operational | The Modal runs used the Volume, spend guard, and spend accounting in the [harness](../modal/modal_app.py). |
| W7 Recorders with resume | ⚠️ Implemented, resume test pending | Both [overnight](../modal/overnight_oracles.py) and [stage 2](../modal/stage2_test_oracle.py) recorders skip existing prompt IDs and stop before timeout. A passing resume test is still unverified. |
| W8 `adaptive_k.py` (Entropy/Logistic K policies) | ❌ | File does not exist |
| W9 `alignment.py` (adapters, `M2Trainer`) | ❌ | File does not exist |
| W10 Ratio bootstrap and breakdowns | ⚠️ Early version only | A paired bootstrap exists in `src/demo/compare_demo.py:49`. There is no ratio bootstrap or breakdown report for the new splits. |
| W11 Stochastic verification | ❌ | Not started |

## Stages (§5), Wave 1

| Stage | Status |
|---|---|
| 0. Asset sync | ✅ Complete. Model and dataset revisions are pinned in the [run budget](../results/modal/20261123T154925641802Z/oracle-dump/budget.json). |
| 1. Smoke | ✅ Live smoke and same-prompt replay complete. Draft-plus-bridge to target time ratios were 0.057 for P1, 0.062 for P2, and 0.231 for P4, all below 0.5. Batched throughput was 199.5 tok/s for Qwen and 79.0 for Vicuna, both below 250. The [original Kaggle smoke replay](https://www.kaggle.com/code/dungg1810/specadapt), submission `20261123T144002663579Z`, passed the `≤ 0.005` acceptance-delta gate for all three pairs (P1 `0.00112`, P2 `0.00183`, P4 `0.00053`). |
| 2. Test oracle | ✅ Complete. Both targets have 400 test rows with verified counts and checksums. [Oracle dump](../results/modal/20261123T154925641802Z/oracle-dump) |
| 3. Train recording | ✅ Complete at the reduced recording size. Each target has 1,440 fit-base and 320 validation rows with verified counts and checksums. `fit/extra` is deferred. |
| ↳ Kaggle validation replay | ✅ Passed on 40 `train/val` prompts per pair. Untrained replay acceptance was 28.2% for P1, 18.7% for P2, and 24.3% for P4. [Replay result](../results/submission-20261124T014249246739Z.json) |
| 4. Fit and select (Kaggle) | ❌ Pending. The [Kaggle handoff](kaggle_training_handoff.md) starts with preparation of the training inputs. |
| 5. Live sweep | ❌ Pending. |
| Wave 2 (P3/P5) | ❌ Pending. Eligibility depends on approved model access and spend of at most $15.00 after Wave 1 stage 5. |
| 6. Stochastic check | ❌ Pending. Requires W11 and the stage 6 budget gate. |

## Spend and open checks

- **Modal spend.** Recorded spend for asset sync, smoke, and overnight oracle recording totals **$3.52**. The Volume ledger (`/vol/specadapt/ledger.jsonl`) records $0.47 for asset sync and smoke, including $0.45 for smoke. Four `spend-*.json` receipts under `/vol/specadapt/oracles/20261123T154925641802Z/` total $3.04. The overnight run reserved $7.65. [Run budget](../results/modal/20261123T154925641802Z/oracle-dump/budget.json) · [Spend accounting](../modal/modal_app.py)
- **Stage 4 prerequisites.** Prepare the Kaggle training inputs and implement W8 (`adaptive_k.py`) and W9 (`alignment.py`). W4, the split test gate, and the W2 and W7 verification checks are still open. [Kaggle handoff](kaggle_training_handoff.md)
- **Audit trail.** The live smoke reports record `8c3dea7`. The overnight budget and Kaggle validation result record `640c25f`. The overnight recorder checksum matches the current script. `modal/dump_oracles.py`, `modal/kaggle_oracle_smoke.py`, `modal/overnight_oracles.py`, and `kaggle_training_handoff.md` are still uncommitted.
- **CPU tests.** Three Kaggle CPU runs on 2026-11-23 passed 45 tests each. A test run for the current working tree is pending. [Latest passing result](../results/submission-20261123T141758931693Z.json)

## Log

**Iteration 1 · launch pad · 2026-11-24 · DONE** (`9bd7e58` baseline commit of the Modal scripts and notes, then `f2ac2f0`, `c011e7b`)
- `kaggle_run`: `--detach` (run card, exit 0), `--kernel <name>` → `<owner>/specadapt-<name>`, `--job training/jobs/<job>.toml` (validated locally, read in the job with `demo.kaggle_runtime.job_config()`), git SHA and dirty flag in every submission. `--resume <ts>` downloads `artifacts/` into `results/runs/<ts>/` with size and SHA-256 checks, and prints only `summary.json` (+ last 20 log lines on failure) when the job wrote one.
- `kaggle_runtime`: `heartbeat(phase, step, total, **metrics)` reaches the live Kaggle log, and auto-aborts on a NaN or infinite float metric and on any heartbeat after the job's `max_minutes`. `abort(reason)` fails the job. Files under relative `artifacts/` stay as kernel output files, listed and not embedded. A failed job always gets `verdict: fail` in `summary.json`.
- Watch from a terminal: `uv run python -m demo.kaggle_watch <ts>` (heartbeats, STALLED after 10 minutes of silence, end notice). It uses Kaggle's session-log stream through SDK internals, so a `kaggle` upgrade could break it; the kernel page is the fallback.
- Verified on Kaggle CPU: CPU suite 59/59 passed (`20261124T035728993070Z`). Probe `20261124T035729226906Z`: 12/12 heartbeats live, 1 MB artifact SHA-256 matched. Abort probe `20261124T035735874445Z`: NaN at step 3 aborted the job, `verdict: fail`, artifact still returned and verified. Watcher run `20261124T040051760583Z`: all heartbeats shown live, exit 0.
- Local Windows runs of `tests/test_workflow.py` fail 4 runner tests both before and after this change (8.3 temp paths, CRLF writes). Kaggle Linux is the reference.
- GPU-hours used: 0. Open: none for iteration 2.

**Iteration 2 · data and trainer · 2026-11-24 · DONE**
- Published [private training inputs](https://www.kaggle.com/datasets/dungg1810/specadapt-train-inputs). Qwen and Vicuna each have 1,440 fit and 320 validation rows. All five published files matched the verified local build byte for byte.
- P2 smoke, P2, P1 and P4 bundle successfully. T1 fits for two epochs. T2 scores at epochs two and four on a four-epoch schedule, with a two-epoch schedule in smoke. Both tiers select by validation answer-token top-1 agreement and save the unmerged winners as safetensors.
- Kaggle CPU suite passed 69/69 (`20261124T045042312564Z`). The pinned draft tokenizers fit every joined example in context, and both selected adapter checkpoints saved, reloaded and merged on tiny Llama models.
- GPU-hours used 0. Iteration 3 starts with the P2 T4 smoke and its B1 gate of 2,610 accepted out of 13,938 proposed tokens.

**Iteration 3 · LoRA first, smoke fired · 2026-11-24 · SMOKE RUNNING** (`7004468`)
- `tier_order` in the job TOML (default `T1, T2`; a one-element list runs that tier only). `p2-smoke`, `p2`, `p1`, `p4` now run T2 before T1. Preflight checks only the listed tiers.
- After each tier's replay, one live heartbeat line (not repeated by the keepalive): `phase=result tier=<T> acceptance= b1= gain_pp= math= code= instruction= summarization=`.
- New `training/jobs/p2-lora.toml`: T2 only, lr `3e-4`, checkpoints 2 and 4, `max_minutes = 60`, otherwise identical to `p2`.
- Kaggle CPU suite 72/72 (`20261124T050534261870Z`), including tier-order, short-path and result-line tests (the last builds T2 then T1 adapters on the tiny Llama).
- Fired: P2 smoke `20261124T050647634040Z` (kernel `specadapt-p2-smoke`, about 15 min, B1 gate 2,610/13,938). Not fired: full `p2`, because the agent's submit was refused by a permission check; the command is in the session hand-off.
- Open: fire `p2`; smoke verdict.

**Iteration 5 · adaptive K on P2 · 2026-11-26 · FIRED** (`af62d20`)
- `src/specadapt/adaptive_k.py`: entropy and logistic stopping policies (FP32 features `entropy`, `top1_prob`, `top1_top2_margin`; L2 logistic by Newton steps in numpy, JSON). `generate(policy, cache_k, trace)`, defaults unchanged; trace labels by decoded text length; the policy and trace paths never cut a `k_max` draft proposal. Every result now has `cache_by_match`.
- `training/kaggle/k_policy.py`, `training/jobs/p2-k.toml`: pair-generic (pair, `c`, weight hash, gates, `same_tokenizer` all in the TOML); reuses `m1_combo`'s loading and replay loop (factored, not copied). The fixed `K = 3` gate arms double as arms B1 and T2.
- Departures from the defaults: `max_minutes = 300` (estimate ~130 min: the K = 8 label pass over 1,040 prompts alone is ~50 min); B1's entropy thresholds come from B1's own K = 8 labels on 20 fit prompts per task; policy arms run with `cache_k = 8`, T2 fixed `K = 3` + M1 keeps `cache_k = 3`.
- `kaggle_run` excludes `thesis/` and `notes/` from bundles. Kaggle CPU suite 102/102 (`20261126T142355623513Z`).
- Fired: `20261126T142508996346Z`, kernel [specadapt-p2-k](https://www.kaggle.com/code/dungg1810/specadapt-p2-k), T4, about 130 min. Collect: `uv run python -m demo.kaggle_run --resume 20261126T142508996346Z`.
- Iteration 7 launch: `uv run --locked python -m demo.kaggle_run training/kaggle/k_policy.py --detach --kernel <pair>-k --job training/jobs/<pair>-k.toml --dataset dungg1810/specadapt-train-inputs --kernel-source dungg1810/specadapt-<pair> --expected-minutes <m>`.
- Open: the P2 verdict, then block 6 (P4 training can fire now beside this job).

**Iteration 6 · P1 and P4 LoRA training · 2026-11-26 · FIRED** (run by the agent on request; no code change)
- P4 fired beside `p2-k`: `20261126T143216954422Z`, kernel [specadapt-p4](https://www.kaggle.com/code/dungg1810/specadapt-p4), about 90 min. Collect: `uv run python -m demo.kaggle_run --resume 20261126T143216954422Z`.
- P1 is staged locally as `20261126T144529500687Z` and fired from the cloud: CPU kernel [specadapt-p1-trigger](https://www.kaggle.com/code/dungg1810/specadapt-p1-trigger) (`20261126T144817395163Z`, `28e7f85`, `training/kaggle/fire_when_free.py`, private credentials dataset attached) reads the status of `p2-k` and `p4` every minute and pushes P1 when either leaves the GPU. Check run `20261126T144717676288Z` logged in and read both statuses; the key is absent from its outputs. Collect P1: `uv run python -m demo.kaggle_run --resume 20261126T144529500687Z`.
- Open: collect all three, then the block 5 and block 6 "Next" tables.

**Iterations 5 and 6 · collected · 2026-11-27 · PASS**
- P2 adaptive K `20261126T142508996346Z` (~105 min): gates exact (B1 18,316/98,317, T2 gap 0.0 pp). Cost/token vs B1 K=3 0.786: T0 0.695, T2 K=3 0.644, T2 K=3+M1 0.624, T2+entropy 0.620, T2+logistic 0.615, T2+logistic+M1 0.591 (acceptance 26.98%). Logistic+M1 cuts 5.3% vs K=3+M1 (block 5 Next: go to 7); logistic beats entropy narrowly.
- Policy AUC fit 0.844 / val 0.831 (entropy alone 0.834 / 0.823), > 0.82 on every task. Ceiling (stop at first rejection) 0.549, 14.7% below T2 K=3: the policy captures about a third.
- Cache rows in T2+logistic+M1: match length 2 accepted 14.9% vs 31.9% for draft rounds, so block 8's condition holds.
- P4 training `20261126T143216954422Z` (~97 min): B1 23.93%, T2 40.48% (+16.55 pp), T1 30.19% (+6.26). P1 training `20261126T144529500687Z` (~22 min, fired by the cloud trigger after `p2-k`): B1 24.90%, T2 38.73% (+13.83 pp), T1 29.66% (+4.76). Both ready for 7.

**Iteration 7 · full method on P1 and P4 · 2026-11-27 · FIRED** (`4bb505e`)
- `training/jobs/p1-k.toml`, `p4-k.toml` from `p2-k.toml`: pair, `c`, T2 hash and gates from each training run; P1 `same_tokenizer = true`. No pair-specific code was left in `k_policy.py`.
- Departure: P4 `max_minutes = 480` (not 300); its drafter replayed 2.9x slower than P2's in training, so about 5 h is expected.
- `tests/test_p1_bridge.py`: two recorded P1 val rows replay losslessly in mode m1 with the pinned tokenizers (K=3, policy, trace). Kaggle CPU suite 105/105 (`20261127T021620431278Z`).
- Fired: P4 `20261127T021748338460Z` ([specadapt-p4-k](https://www.kaggle.com/code/dungg1810/specadapt-p4-k), ~5 h) and P1 `20261127T021809418137Z` ([specadapt-p1-k](https://www.kaggle.com/code/dungg1810/specadapt-p1-k), ~80 min).
- Open: collect both before the 17:00 cutoff; P4 is tight if Kaggle queues it.

**M1 fix on P1 · session A · 2026-12-04 · FIRED** (`73d4dab`, plan in `training_notes/m1_p1_fix.md`)
- Rollback point: `ad2cfc0`, tag `pre-p1-bridge-fix`. Fix `007594d`: with a shared tokenizer, `VocabularyBridge.map` returns the draft tokens unchanged; only the request cache acts.
- Recorded P1 tokens changed by the bridge: 34 of 168 before, 0 of 168 after (transformers 4.57.1). M1 without its cache now equals the baseline in every count.
- Kaggle CPU suite `20261204T050353039972Z`: 116 run, 115 passed, 1 skipped (needs the stored run, passes locally). A first run (`20261204T050030902812Z`) failed only on the new test's exact count of 34, which depends on the transformers version; it is now exact on 4.57.1 only.
- Fired: P1 replay `20261204T050520390252Z` ([specadapt-p1-m1fix](https://www.kaggle.com/code/dungg1810/specadapt-p1-m1fix), ~50 min). No training, no fitting, no threshold selection.
- Open: session B, collect and gate.

**Held-out evaluation · session A · 2026-12-04 · P4 AND P2 FIRED, P1 QUEUED BY A CLOUD TRIGGER** (plan in `training_notes/heldout_test.md`)
- Rollback point: `467c78f`, tag `pre-heldout-test`. Code `4875cf3`, lock `57c134a` (`checkpoints_frozen.toml`, SHA-256 `037072a3…`), committed before any submission.
- Private dataset [specadapt-heldout-inputs](https://www.kaggle.com/datasets/dungg1810/specadapt-heldout-inputs): 400 test rows per target, downloaded once after the upload and equal to the lock byte for byte.
- Kaggle CPU suite `20261204T140934502024Z`: 137 run, 135 passed, 2 skipped (they need the stored runs and pass locally).
- Fired: P4 `20261204T141142498639Z` ([specadapt-p4-test](https://www.kaggle.com/code/dungg1810/specadapt-p4-test), ~200 min) and P2 `20261204T141156340929Z` ([specadapt-p2-test](https://www.kaggle.com/code/dungg1810/specadapt-p2-test), ~80 min).
- P1 `20261204T141206916194Z` (~60 min) was refused at first (two GPU sessions at most). The CPU job [specadapt-p1-test-trigger](https://www.kaggle.com/code/dungg1810/specadapt-p1-test-trigger) (`20261204T141627808570Z`, `392ced2`) checks P2 and P4 every minute and submits P1 under that timestamp when either ends, retrying while the slots are full.
- Session B, 2026-12-05: P1 `20261204T141206916194Z`, P2 `20261204T141156340929Z` and P4 `20261204T141142498639Z` collected, every gate passed, every claim holds (branch B.a), report `results/heldout_test_report.json`. Thesis: Section 4.3.7, headline numbers from the test set.
