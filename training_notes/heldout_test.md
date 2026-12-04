# Orchestration: one held-out evaluation on the 400 test prompts

2026-12-04, Fable. Worker: OPUS. Two sessions (A: lock, code and Kaggle; B: collect, gate and thesis). The user starts session B once the three Kaggle jobs have finished. This note is self-contained: a worker reads this file and what its block names, nothing else in `training_notes/`.

**How to run it.** Paste the block of session A into Opus. It ends by printing three run cards. When all three jobs have finished, paste the block of session B with the three timestamps in place of `<ts-p1>`, `<ts-p2>` and `<ts-p4>`. Opus collects the runs, prints the gate, then writes the thesis section or stops.

**Names.** `P4` in the code, the job files and the kernels is `P3` in the thesis. This note uses the code name for jobs and files and the thesis name for anything written into the thesis.

## Why

Every result so far is on the 320 validation prompts, which also selected the adapter hyperparameters and, for 80 of them, the stopping thresholds. The 400 test prompts per target (`test/core` and `test/expansion`, 100 per task, code split 50 HumanEval and 50 MBPP) were recorded on 2026-11-23 and no job has read them. This plan replays the fixed configurations on them once. The only question is whether the gains measured on validation persist on prompts that chose nothing.

## Hard rules

1. **Commit first.** Before any other change, session A commits the whole working tree as it stands (thesis revisions included) and tags it `pre-heldout-test`. This is the rollback point, and the one exception to "workers do not stage `thesis/` or `.claude/`".
2. **Nothing is trained, fitted or selected.** No new weights, labels, logistic fit, threshold sweep or threshold choice, on any split. Every setting is loaded from the stored runs and pinned by SHA-256.
3. **Lock before test.** `checkpoints_frozen.toml` is committed before any job is fired. The job refuses to run without it and aborts if its own TOML differs from it. After the lock commit, nothing it pins changes.
4. **One pass.** The test rows are read only by the three jobs below. Debugging uses validation rows and the tiny CPU models. The worker does not open, print or summarise test rows beyond counts and checksums.
5. **Whatever comes out is reported.** No arm is dropped, added, rerun or re-tuned because of its result. A job that fails for a technical reason may be refired with the lock untouched (failure prompt).
6. **The frozen code stays frozen.** Do not edit `src/specadapt/alignment.py`, `adaptive_k.py`, `bridge.py`, `decoding.py`, `training_inputs.py`, or `training/kaggle/train_pair.py`, `k_policy.py`, `m1_combo.py`, `p1_m1_replay.py`. Importing from them is fine. New files only, plus tests.
7. **Old results are never overwritten.** Every run gets its own timestamp, and the report refuses to overwrite an existing file.
8. Fire and forget, lossless replay, no push, no Overleaf sync: the "Rules for every worker" of `iteration.md` apply. Its line "Validation only. Nothing reads the test oracle" is lifted for the three jobs of this note and for nothing else.
9. If anything cannot be done as written, or a gate fails, stop and report. Do not improvise around a gate.

## Decisions (settled)

- **Settings are final as stored.** The lock pins what the thesis reports today, including the learning rate at the edge of its grid and P1's T0 threshold chosen before the bridge fix. Both stay stated as limits.
- **Nine configurations on all 400 test prompts of each pair.** The seven arms of `k_policy.ARMS`, plus `T1-k3` (output adapter, fixed `K = 3`, mode baseline) and `B1-k3-m1` (untrained drafter with the full bridge, fixed `K = 3`). No `K = 8` label pass: the oracle lower bound and the AUC stay validation results.
- **Controls on validation come first.** `B1-k3` and `T2-k3` must reproduce the stored counts exactly. `T1-k3` is loaded by new code, so it must land within 0.1 percentage points of its stored acceptance, the tolerance `k_policy` uses for a reloaded adapter.
- **Separate private dataset.** The test rows go to `<owner>/specadapt-heldout-inputs`. The training inputs dataset is not changed, so no training job can ever see a test row.
- **Confidence intervals come from a paired bootstrap**, computed offline from the per-prompt counts: prompts resampled with replacement inside each task, the same draw for every arm, 10,000 resamples, seed 42, 2.5th and 97.5th percentiles, statistics recomputed from pooled counts. They cover the choice of prompts, not retraining.
- **In the thesis the test numbers are the final result.** Sections 4.3.2 to 4.3.6 keep their validation numbers as development results. A new Section 4.3.7 reports the test set, and the headline numbers of the abstract, 1.4 and 5.1 are taken from it.

## Stored inputs

| Pair | Training run (T1 and T2 weights, kernel) | Policy run (rules and thresholds, kernel) | Validation reference for the seven arms |
| --- | --- | --- | --- |
| P1 | `20261126T144529500687Z`, `specadapt-p1` | `20261127T021809418137Z`, `specadapt-p1-k` | `20261204T050520390252Z` |
| P2 | `20261124T052050221490Z`, `specadapt-p2` | `20261126T142508996346Z`, `specadapt-p2-k` | the policy run |
| P4 | `20261126T143216954422Z`, `specadapt-p4` | `20261127T021748338460Z`, `specadapt-p4-k` | the policy run |

Step ratios: P1 `0.0575`, P2 `0.0623`, P4 `0.2315`. P1 has `same_tokenizer = true`. Test oracle: `results/modal/20261123T154925641802Z/oracle-dump/{vicuna_7b,qwen_7b}/test/`. Test prompts: `training/dataset/test/core.jsonl` and `expansion.jsonl`.

## Claims the test set checks

Per pair, on the test point estimates. `acc` is acceptance, `cost` is modeled cost per token.

| # | Claim in the thesis | Holds when | Applies to |
| --- | --- | --- | --- |
| C1 | LoRA raises acceptance | `acc(T2-k3) > acc(B1-k3)` | all pairs |
| C2 | LoRA gains more than the output adapter | `acc(T2-k3) > acc(T1-k3) > acc(B1-k3)` | all pairs |
| C3 | A stopping rule lowers the trained drafter's cost | `cost(T2-logistic)` and `cost(T2-entropy)` both below `cost(T2-k3)` | all pairs |
| C4 | The 2 rules are nearly level | reported: `cost(T2-logistic) − cost(T2-entropy)` | no condition |
| C5 | The bridge lowers the trained drafter's cost | `cost(T2-k3-m1) < cost(T2-k3)` and `cost(T2-logistic-m1) < cost(T2-logistic)` | all pairs |
| C6 | The full method is the cheapest | `T2-logistic-m1` has the lowest cost of the nine | all pairs |
| C7 | Training-free T0 is cheaper than the baseline | `cost(T0-b1-m1-entropy) < cost(B1-k3)`, share recovered reported | all pairs |
| C8 | The bridge helps the untrained drafter | `acc(B1-k3-m1) > acc(B1-k3)` and lower cost | P2 only, reported for P1 and P4 |

## A · Lock, build, fire · OPUS

```text
Session A. Read training_notes/heldout_test.md in full, then "GPU config" and "Rules for every
worker" in training_notes/iteration.md, then training/kaggle/p1_m1_replay.py,
training/kaggle/k_policy.py, training/kaggle/m1_combo.py, training/kaggle/train_pair.py (attach,
checked_merge, fit_tier), src/specadapt/training_inputs.py, training/build_training_inputs.py and
tests/test_p1_m1_replay.py. The hard rules of the note override everything else. Do the steps in
order and stop at the first one that cannot be done as written.

0. CHECKPOINT. `git status`. Confirm nothing that looks like a secret is untracked. Commit the whole
   working tree as it stands, thesis/ and .claude/ included, as
   "checkpoint: before the held-out test evaluation", and tag it pre-heldout-test. Print the hash.
   No push. After this commit, never stage thesis/, .claude/ or notes/ again in this session.

1. HELD-OUT INPUTS. New files only: src/specadapt/heldout_inputs.py (the data contract and loader)
   and training/build_heldout_inputs.py (the builder), mirroring training_inputs.py and
   build_training_inputs.py and importing their helpers.
   - Dataset slug specadapt-heldout-inputs, its own manifest name, one file per target with 400
     joined rows (core then expansion). Each row carries prompt_id, task, source_dataset, prompt,
     prompt_sha256, text, input_ids, token_ids and stop_reason.
   - The builder joins training/dataset/test/*.jsonl with the test oracle files and checks, as the
     training builder does: prompt hashes, the oracle checksums and row counts recorded in the
     dump, the frozen split manifest, 100 rows per task, code as 50 humaneval and 50 mbpp, the
     256-token limit and stop reasons.
   - The loader verifies the manifest, checksums and counts, and takes the training-inputs rows as
     an argument to assert that no prompt_id or prompt_sha256 is shared with fit or validation.
   Build locally to build/specadapt-heldout-inputs without uploading. Print counts and checksums
   only.

2. JOB. New files: training/kaggle/heldout_test.py and training/jobs/p1-test.toml, p2-test.toml,
   p4-test.toml. Reuse replay_arm, arm_summary, with_oracles from m1_combo, ARMS, options and
   cache_table from k_policy, and the stored-policy loading of p1_m1_replay by importing them.
   - Arms: the seven of k_policy.ARMS plus "T1-k3" (T1, baseline, no policy) and "B1-k3-m1"
     (B1, m1, no policy). Replay order: B1-k3, T2-k3, T1-k3, T2-logistic-m1, T2-logistic,
     T2-entropy, T2-k3-m1, T0-b1-m1-entropy, B1-k3-m1.
   - Models: B1 and merged T2 as load_assets builds them. T1 is new: find t1.safetensors under
     /kaggle/input by name and SHA-256, attach it with train_pair.attach(model, "T1", config),
     check the parameter names, run checked_merge, cast to FP16. Record both merge errors.
   - Policies: the three stored policy files of the pair's policy run, by name and SHA-256, loaded
     with load_policy. cache_k = 8 with a policy, as in the k jobs. No seed cache.
   - Preflight (at most 5 minutes): read checkpoints_frozen.toml from the bundle and abort unless
     the pair's entry equals the job TOML value for value. Abort unless exactly one training-inputs
     and one held-out-inputs dataset are attached and the overlap check of step 1 passes.
   - Controls on the 320 validation prompts, before any test row is replayed: B1-k3 and T2-k3 must
     reproduce accepted, proposed, rounds and draft_steps of the validation reference run exactly.
     T1-k3 must land within 0.1 percentage points of the acceptance its training run stored. A
     failed control aborts the job. Per-prompt files as artifacts/control-<arm>.json.
   - Then the nine arms on all 400 test prompts. summary.json is rewritten after every arm.
   - summary.json: verdict, pair, split "test", prompts, cost_ratio, seed_cache false, provenance,
     gpu_config, lock_sha256, controls (counts and whether each passed), merge errors, and "arms"
     in exactly the schema k_policy writes (cost_vs_b1_k3, per_task, policy, "cache" for the m1
     arms), each arm with an extra "code_by_source" for humaneval and mbpp. Per-prompt files as
     artifacts/arm-<arm>.json with source_dataset in every row. Heartbeats as the other jobs.
   - TOMLs: the values of p1-m1fix.toml, p2-k.toml and p4-k.toml that still apply (pair,
     cost_ratio, same_tokenizer, k, k_max, cache_k, seed, t2_sha256), plus t1_sha256, the three
     policy hashes, the control counts and max_minutes (P1 150, P2 180, P4 420).

3. REPORT SCRIPT. New file training/heldout_report.py, CPU only, numpy only. Input: the three
   collected test runs and the stored validation runs of the note's table. Output: one JSON
   (default results/heldout_test_report.json, refuses to overwrite) and a printed gate table.
   Per pair and arm: acceptance, tokens per target call, drafter steps, mean draft length, cache
   hit rate, modeled cost and cost relative to B1 on test, and the same on validation where a
   stored run has it (T1's validation counts come from this job's control file). Per pair: the
   eight claims of the note with their value, its 95% interval and whether the condition holds,
   the T0 share recovered, and the gain of T1 and T2 over B1 per task with code split by source.
   The bootstrap is the one in the note's "Decisions". The gate table lists, per pair: verdict,
   controls, arms present, prompts, then C1 to C8.

4. LOCK. Write checkpoints_frozen.toml at the repository root, bundled as asset_plan.toml is. Per
   pair: draft and target keys, the SHA-256 of t1.safetensors and t2.safetensors (from the
   training summaries, verified against the local artifacts), the SHA-256 and the threshold of
   each of the three policy files (from the local artifacts of the policy run), cost_ratio,
   same_tokenizer, k, k_max, cache_k and seed. Globally: the SHA-256 of asset_plan.toml, of the
   split manifest, and of every file of the built held-out inputs. No result of any test replay
   can be in it, because none exists yet.

5. CPU TESTS, in the style of tests/test_p1_m1_replay.py and tests/test_m1_combo.py: the job
   TOMLs equal the lock file, a failed control aborts, the nine arms and their order, the T1
   loading path on the tiny Llama, the builder and loader on a tiny fixture (including a planted
   overlap that must be refused), the report's bootstrap on synthetic counts with a fixed seed,
   and the report's refusal to overwrite. Then the CPU suite on Kaggle, the command in "Rules for
   every worker". All tests pass. Report the count.

6. COMMIT locally, no push, two commits: "feat: held-out test replay, inputs and report", then
   "lock: adapters, rules and thresholds for the held-out evaluation" with checkpoints_frozen.toml
   alone. Print both hashes. Then `git status --porcelain` must show nothing under src/,
   training/, tests/ or for the lock file.

7. PUBLISH AND FIRE. Upload the built inputs as the private dataset (build_heldout_inputs.py
   --upload). Then submit the three jobs detached, P4 first, then P2, then P1:
   uv run --locked python -m demo.kaggle_run training/kaggle/heldout_test.py --detach --kernel <pair>-test --job training/jobs/<pair>-test.toml --dataset <owner>/specadapt-train-inputs --dataset <owner>/specadapt-heldout-inputs --kernel-source <owner>/specadapt-<pair> --kernel-source <owner>/specadapt-<pair>-k --expected-minutes <P4 200, P2 80, P1 60>
   If Kaggle refuses the third GPU session, do not wait: print the exact command for the user to
   run when a slot is free. Print the three run cards, the watch commands and this line: "When all
   three jobs have finished, paste session B of training_notes/heldout_test.md with the three
   timestamps." Add at most 10 lines under "## Log" in training_notes/progress.md: the checkpoint
   and lock hashes, the dataset, the suite count, what is fired. End the session. Do not wait.
```

**Gate A (the worker reports these at the end of session A):** the checkpoint tag and the lock commit exist, the lock commit is older than every submission, the CPU suite passed in full, `git diff pre-heldout-test --stat` shows only new files, tests and `progress.md`, and no frozen file of rule 6 appears in it.

## Collect and gate · OPUS, step 0 of session B

Session B starts only after all three jobs have finished. The worker collects once and never waits or polls: if a job is still running, it says so and ends the session.

`uv run python -m demo.kaggle_run --resume <ts>` for each run, then `uv run python training/heldout_report.py` with the three runs. The gate is mechanical. The worker pastes the printed gate table and does not interpret it.

| Check, per pair | Pass | Otherwise |
| --- | --- | --- |
| `verdict` | `pass` | STOP. No thesis edit. Report the error and the log tail |
| Controls | `B1-k3` and `T2-k3` exact, `T1-k3` within 0.1 pp | STOP. No thesis edit. The test numbers are not usable |
| Arms and prompts | nine arms, 400 prompts each | STOP. No thesis edit |
| `lock_sha256` | equals the committed lock file | STOP. No thesis edit |

A STOP is final for the session: no fix, no refire, no thesis edit. The user decides whether to paste the failure prompt.

The branch follows from claims C1 to C8:

- **B.a** every condition holds on every pair it applies to.
- **B.b** at least one condition does not hold. The section is still written, and it says so.

## B · Thesis: the held-out evaluation · OPUS

This session does not touch `src/`, `training/` or `tests/`.

```text
Session B. Read training_notes/heldout_test.md. The runs to collect are <ts-p1>, <ts-p2>, <ts-p4>.

0. COLLECT AND GATE, exactly as the note's "Collect and gate" section says. Paste the gate table
   and name the branch (B.a or B.b). On a STOP, end the session there.

Then load the thesis-pdf skill and follow it. The evidence is results/heldout_test_report.json and
the three summaries. P4 is P3 in the thesis. Every number is read from the report, never carried
over or computed by hand.

1. Evidence first, in thesis/content_tree.md: a new pack E7 (the three runs, the lock commit, the
   two tables below with every value, the eight claims with their intervals, the code split by
   source), the run register (three runs, the dataset, the report), pack D1 (the test set is now
   read by exactly these three jobs), "Do not claim" (replace the test-set line: test results are
   claimed only from pack E7, and nothing on the test set was tuned), rule 19 and the Chapter 4
   layout (seven experiments), "What each experiment shows" for 4.3.7, "Limits behind 5.2", and
   the line that lists the test replay as remaining work.

2. New Section 4.3.7 "Held-out evaluation", after "Full method comparison", in the four parts of
   rule 19, at most 2 pages:
   - Purpose: every earlier result is on prompts that also selected settings. This experiment asks
     whether the gains hold on prompts that selected nothing, among them code from HumanEval,
     which no adapter saw in training.
   - Setup: the adapters, rules, thresholds and step ratio were fixed and recorded before the run,
     400 test prompts per pair, 100 per task, nine configurations, 1 replay, nothing trained or
     chosen. One new measure, defined once with its legend (rule 20): the 95% confidence interval
     from the paired bootstrap of the note's "Decisions". State that it covers the choice of
     prompts and not retraining.
   - Table "Acceptance on validation and test prompts": per pair, B1, T1 and T2 with acceptance on
     both sets and the test gain over B1 with its interval.
   - Table "Relative cost on validation and test prompts": nine configurations by three pairs,
     validation and test side by side, the cheapest test value of each pair in bold, "–" where no
     validation run exists.
   - The code result by source (MBPP and HumanEval), in a third small table or in columns of the
     first one, whichever keeps the section within 2 pages. A paragraph sits between any two
     tables (rule 15). No new figure unless the skill's checks require one.
   - Conclusion: which of the eight claims hold on the test set and by how much the test values
     differ from the validation ones, with scope (replay, 1 run, 400 prompts). Rule 21 applies:
     state only what the tables show.
   Branch B.a: the gains persist, and the difference between the two sets is the measured size of
   the optimism that 4.3.3 and 5.2 warn about.
   Branch B.b: name each claim that does not hold, on which pair, with both numbers. Do not
   explain it by an untested cause.

3. The same facts elsewhere, each sentence checked against the report:
   - 4.1.1: the roles of the 4 sets (the test set is used once, in 4.3.7), and the pipeline
     figure in diagrams.typ with its reading guide (the test set is held back until the final
     evaluation).
   - 4.1.4: a seventh row in the experiments table, one sentence in the overview, and "6
     experiments" wherever it is written, in Chapter 4 and outside it.
   - 4.2: the sentence that opens "Unless stated otherwise" now excepts 4.3.7 and its intervals.
   - 4.3.3: the paragraph on the protocol points to 4.3.7 for the check on unseen prompts.
   - 4.4: one or two sentences on the test result in the answer to the research question. In the
     OmniDraft comparison, add the test rows of P2 (100 prompts per task, code from MBPP and
     HumanEval) and rewrite the paragraph on how the two evaluations differ. The comparison stays
     indicative: 1 run here, no matched run.
   - Abstract, 1.3 scope, 1.4 third contribution, 5.1: the headline numbers (acceptance before
     and after LoRA, the cost reductions, the T0 share) come from the test tables, with a clause
     that development used validation prompts. Branch B.b: a headline whose claim failed is
     reworded to what both sets show.
   - 5.2: the development results are on validation prompts that also selected settings, the test
     set was read once after everything was fixed, intervals exist only for 4.3.7 and cover the
     prompts only, and each adapter was still trained once.
   Search the whole of thesis/src for "validation", "held", "test set" and "confidence" and settle
   every hit.

4. Four clarifications found in review, each a few words: in 4.3.5 the 80-prompt validation subset
   is "the first 20 of each task" and the 720 training prompts are "the first 180 of each task",
   in 4.3.6 T0's 80 training prompts are "20 per task", and wherever "every result" is said to be
   on validation prompts, the live check on the smoke prompts is excepted.

5. Build, fix every warning the skill lists, keep the abstract within its word limit. Add "CI" to
   the abbreviations if the text uses it. Do not cut earlier content to make room (rule 22):
   report the page counts instead. Commit as "thesis: held-out evaluation on the test prompts".
   No Overleaf sync. Report: the gate table and the branch first, then every changed sentence with
   old and new value, the body page count against the length rule, pages under 90%, and anything
   in the thesis that no longer reads consistently.
```

## Failure prompt (either session) · OPUS

```text
Session <A or B>.b. Read training_notes/heldout_test.md, its hard rules first. This failed: <what,
with results/runs/<ts>/summary.json and the printed log tail if a job>. Find the cause and
reproduce it in a CPU test without reading any test row. Fix it in the new files of session A
only, rerun the CPU suite, commit, and refire that pair once in a fresh kernel <pair>-test-r2 with
all nine arms. checkpoints_frozen.toml does not change. If the fix would need a change to the lock,
to a frozen file of rule 6 or to any pinned value, or if a control does not reproduce, stop and
write up what you found: that goes to Fable.
```

## Rollback

- Code and lock: `git revert` the two commits of session A, or `git reset --hard pre-heldout-test` if nothing else was committed since.
- Thesis: `git revert` the commit of session B. The validation-only text comes back with it.
- Results: nothing to undo. No stored run is touched. The private dataset can stay.
- The test set cannot be un-read. After session A fires, any further tuning makes these results the last clean ones, so later changes are reported as development results only.
