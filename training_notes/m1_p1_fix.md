# Orchestration: the bridge damages draft tokens on P1

2026-12-04, Fable. Worker: OPUS. Two sessions (A: code and Kaggle, B: collect, gate and thesis). The user starts session B once the Kaggle job has finished. This note is self-contained: a worker reads this file and what its block names, nothing else in `training_notes/`.

**How to run it.** Paste the block of session A into Opus. It ends by printing a run card with a timestamp. When the Kaggle job has finished, paste the block of session B with that timestamp in place of `<ts>`. Opus collects the run and checks the gate itself, then revises the thesis or stops. The user collects nothing by hand.

## The bug (confirmed, do not re-investigate)

P1 (`llama_68m` → `vicuna_7b`) shares one tokenizer, so its draft tokens are already valid target tokens. In mode `m1`, `generate()` still sends them through `VocabularyBridge.map`, which decodes them to text and re-encodes them. `same_tokenizer=True` is passed by the job but ignored when a bridge exists (`src/specadapt/decoding.py`, the `if bridge: ... elif same_tokenizer:` branch).

The round trip is lossy with the Llama/Vicuna SentencePiece tokenizer. When the 16-token tail of the target context starts inside a word or at a punctuation mark, it does not re-encode to itself, so `text_proposal` falls back to encoding the appended characters in isolation, and the tokenizer puts its dummy prefix in front: `red` comes back as `▁red`, `,` as `▁,`. The first proposed token is then wrong and the whole proposal is rejected.

Evidence:

- Through the exact call `generate()` makes, with the pinned tokenizers, feeding the target's own next 3 tokens as the draft at every position of every 8th P1 validation response: 1,011 of 6,272 proposals come back changed (16.1%), always in the first token. The condition "tail does not round-trip and the first draft token has no leading space" explains all 1,011 and nothing else.
- Stored P1 run `20261127T021809418137Z`, LoRA drafter, fixed `K = 3`: acceptance in drafter rounds falls from 38.7% without M1 to 27.5% with M1 (29% relative, similar on all four tasks). On P2 the same comparison loses 9% relative, which is what the cache taking the easy rounds explains.
- On the two fixture rows of `tests/p1_val_rows.py`: 34 of 168 positions damaged.

Affected: the three P1 arms that use M1 (`T0-b1-m1-entropy`, `T2-k3-m1`, `T2-logistic-m1`) in run `20261127T021809418137Z`, and everything the thesis derives from them. Not affected: every arm without M1, all of P2 and P3 (tokenizers differ, so the text route is the method), every trained weight, every label, the fitted logistic rule.

## Hard rules

1. **Commit first.** Before any other change, session A commits the whole working tree as it stands (thesis revisions included) and tags it `pre-p1-bridge-fix`. This is the rollback point. It is the one exception to "workers do not stage `thesis/` or `.claude/`".
2. **M1 only.** The fix lives in `src/specadapt/bridge.py`, plus one pass-through argument where `generate()` constructs the bridge. Nothing else in `decoding.py` changes.
3. **M2 and M3 are frozen, and nothing is trained or fitted.** Do not edit `src/specadapt/alignment.py`, `src/specadapt/adaptive_k.py`, `training/kaggle/train_pair.py`, `training/kaggle/k_policy.py` or `training/kaggle/m1_combo.py` (importing from them is fine). Do not rerun `p1`, `p1-k` or any training kernel. No new LoRA or output-adapter weights, no new labels, no logistic fit, no threshold selection. The T2 weights, the fitted logistic rule and all three chosen thresholds are loaded from the stored runs, pinned by SHA-256.
4. **The drafter's context is not touched.** It is still built by decoding the committed tokens and re-encoding them, on every pair and in every mode. The adapters were trained on that encoding.
5. **P2 and P3 behaviour is byte-identical.** With `same_tokenizer=False` no code path changes. No P2 or P3 job is rerun.
6. **Old results are never overwritten.** `results/runs/20261127T021809418137Z/` stays as it is. The new run gets its own timestamp.
7. Fire and forget, validation only, lossless replay, no push, no Overleaf sync: the "Rules for every worker" of `iteration.md` apply, except where rule 1 above overrides them.
8. If anything cannot be done as written, or a gate fails, stop and report. Do not improvise around a gate.

## Decisions (settled)

- **The fix:** `VocabularyBridge` takes `same_tokenizer` (default `False`). When it is true, `map` returns the draft tokens unchanged, cut to `k` when `k` is not `None`, without the text route and without the translation cache. The request cache is unaffected and stays on. `generate()` passes its existing `same_tokenizer` argument to the constructor.
- **The rerun is a replay, not the `p1-k` job.** `p1-k` would relabel, refit and reselect, which rule 3 forbids. A new replay-only job loads the stored policies and replays the arms.
- **All seven arms are replayed, not three.** The four arms without M1 are controls: they must reproduce the stored counts exactly, which proves that weights, policies and every non-M1 path are untouched.
- **T0's threshold on P1 stays as stored** (entropy 3.0709, the 50th percentile), although it was chosen with the old bridge on. The job replays the five stored candidates on the same 80-prompt subset as a diagnostic only and reports whether the stored choice is still the cheapest. It selects nothing.
- **The thesis shows only the corrected numbers.** No mention of the bug, the old numbers or this note in the PDF (content tree, rule 23).

## What is rerun

Frozen means not retrained, refitted or reselected. It does not mean not rerun: every P1 configuration that chains M1 with M2 or M3 is replayed with the fixed bridge.

| P1 configuration | Chains | Rerun | With |
| --- | --- | --- | --- |
| `T0-b1-m1-entropy` | M1 + M3 (entropy rule) | yes, 320 prompts | stored threshold |
| `T2-k3-m1` | M1 + M2 (LoRA) | yes, 320 prompts | stored weights |
| `T2-logistic-m1` (full method) | M1 + M2 + M3 | yes, 320 prompts | stored weights, rule and threshold |
| `B1-k3`, `T2-k3`, `T2-entropy`, `T2-logistic` | no M1 | yes, as controls | must match the stored counts exactly |
| T0 threshold sweep, 5 candidates on 80 prompts | M1 + M3 | yes, as a diagnostic | reported, not used to reselect |
| CPU suite, including every test that chains M1 with a policy or a trained drafter | all | yes, in full | |

Not rerun, because the fix cannot reach them: the threshold sweeps of the two T2 rules and the label collection (both run without M1 by design), all training, and everything on P2 and P3 (the fix acts only when `same_tokenizer` is true).

## A · Fix, prove, fire · OPUS

```text
Session A. Read training_notes/m1_p1_fix.md in full, then "GPU config" and "Rules for every worker"
in training_notes/iteration.md, then src/specadapt/bridge.py, src/specadapt/decoding.py,
training/kaggle/k_policy.py, training/kaggle/m1_combo.py and tests/test_p1_bridge.py. The hard
rules of the note override everything else. Do the steps in order and stop at the first gate that
fails.

0. CHECKPOINT. `git status`. Confirm nothing that looks like a secret is untracked. Commit the whole
   working tree as it stands, thesis/ and .claude/ included, as
   "checkpoint: thesis revisions of 2026-12-04, before the P1 bridge fix", and tag it
   pre-p1-bridge-fix. Print the commit hash. No push. After this commit, never stage thesis/,
   .claude/ or notes/ again in this session: stage your own files by path.

1. RED. In tests/test_p1_bridge.py add a test class that needs the pinned tokenizers but not torch.
   For both rows of tests/p1_val_rows.py and every position i of the recorded response whose next 3
   tokens hold no EOS token: build the drafter context and the target context exactly as generate()
   does, give the recorded next 3 tokens to the bridge as the draft, and count the positions where
   the proposal differs from them. Run it against today's code first and report the count. Expected:
   34 of 168. If it is 0, stop: the bug is not reproduced.
   Local run without torch:
   uv run --no-project --python 3.12 --with "transformers==4.57.1" --with sentencepiece --with protobuf python -m unittest tests.test_p1_bridge -v
   (set PYTHONPATH=src; the tokenizer files of both pinned revisions are in the local Hugging Face cache).

2. FIX, as the note's "Decisions" says and nowhere else. Then the test of step 1, constructed with
   same_tokenizer=True, must count 0 of 168. Add to tests/test_bridge.py, with its fake tokenizers:
   same_tokenizer=True returns the draft tokens unchanged and cut to k, and same_tokenizer=False
   returns exactly what it returned before the fix.

3. INVARIANT (needs torch, so it runs in the Kaggle CPU suite). In tests/test_p1_bridge.py, with the
   TeacherDrafter: for both rows and for the settings K = 3, policy at k_max = 8, and trace at
   k = 8, generate(mode="m1", use_cache=False, same_tokenizer=True) returns the same accepted,
   proposed, rounds, draft_steps and draft_tokens as generate(mode="baseline", same_tokenizer=True).
   Give the existing lossless-replay test same_tokenizer=True as well. Do not edit any other existing
   test. If another existing test fails, the fix leaked outside its scope: stop.

4. REPLAY JOB. New files only: training/kaggle/p1_m1_replay.py and training/jobs/p1-m1fix.toml.
   Reuse load_assets, with_oracles, select_subset, replay_arm and arm_summary from m1_combo and ARMS,
   options and cache_table from k_policy by importing them.
   - Inputs: the T2 weights by hash as p1-k.toml does (kernel source dungg1810/specadapt-p1), and the
     three stored policy files policy-entropy-b1-m1.json, policy-entropy-t2.json and
     policy-logistic-t2.json from the output of kernel dungg1810/specadapt-p1-k, found under
     /kaggle/input and checked against SHA-256 values in the TOML. Compute those hashes from the
     local copies in results/runs/20261127T021809418137Z/artifacts/. Load them with load_policy.
     The job never fits, labels or selects.
   - Controls first: B1-k3, T2-k3, T2-entropy, T2-logistic on all 320 validation prompts. Each must
     reproduce accepted, proposed, rounds and draft_steps of the stored run exactly. Put those 16
     numbers in the TOML, read from results/runs/20261127T021809418137Z/summary.json. A mismatch
     aborts the job.
   - Then the three M1 arms on all 320 prompts with the stored policies: T2-k3-m1, T2-logistic-m1,
     T0-b1-m1-entropy. cache_k = 8 with a policy, as in p1-k.toml. No seed cache.
   - Then the diagnostic: the five stored T0 thresholds (sweeps["entropy-b1-m1"].points in the stored
     summary, values in the TOML) on the same 80-prompt subset, mode m1. Report the modeled cost of
     each and whether the stored 50th percentile is still the cheapest. Change nothing on that basis.
   - summary.json: verdict, pair, cost_ratio 0.0575, seed_cache false, provenance, gpu_config,
     controls_exact, t0_threshold_diagnostic, and "arms" with all seven arms in exactly the schema
     k_policy writes (cost_vs_b1_k3, per_task, policy, and "cache" for the M1 arms), so the thesis
     figure scripts can read it by changing one path. Per-prompt files under artifacts/ as k_policy
     writes them. Preflight of at most 5 minutes, heartbeats, max_minutes 120.
   Add a CPU test for the job's TOML and its control check, in the style of tests/test_m1_combo.py.

5. CPU SUITE on Kaggle, the command in "Rules for every worker". All tests pass. Report the count.

6. COMMIT locally, no push: "fix(m1): pass draft tokens through unchanged on a shared tokenizer",
   then the job files and tests. Print both hashes.

7. FIRE detached, one job:
   uv run --locked python -m demo.kaggle_run training/kaggle/p1_m1_replay.py --detach --kernel p1-m1fix --job training/jobs/p1-m1fix.toml --dataset dungg1810/specadapt-train-inputs --kernel-source dungg1810/specadapt-p1 --kernel-source dungg1810/specadapt-p1-k --expected-minutes 50
   Print the run card and the watch command, and this line for the user: "When the job has
   finished, paste session B of training_notes/m1_p1_fix.md with <ts> = <the timestamp>." Add at most 10 lines under
   "## Log" in training_notes/progress.md: the checkpoint hash, the red and green counts, the suite
   count, what is fired. End the session. Do not wait for the job.
```

**Gate A (the worker reports these at the end of session A):** checkpoint hash and tag exist, red count 34 of 168, green count 0 of 168, CPU suite all passed, `git diff pre-p1-bridge-fix --stat` shows only `src/specadapt/bridge.py`, `src/specadapt/decoding.py` (a few lines), `tests/`, the two new job files and `progress.md`.

## Collect and gate · OPUS, step 0 of session B

Session B starts only after the Kaggle job has finished (the run card of session A gives the expected time). The worker collects once and never waits or polls: if the job is still running, it says so and ends the session.

`uv run python -m demo.kaggle_run --resume <ts>`, then read `results/runs/<ts>/summary.json`. The gate is mechanical. The worker prints each value next to its pass condition and does not interpret them:

| Check | Pass | Otherwise |
| --- | --- | --- |
| `verdict` | `pass` | STOP. No thesis edit. Report the error and the log tail |
| `controls_exact` | true for all four arms | STOP. No thesis edit. The M1 numbers are not usable |
| `arms["T2-k3-m1"].cache.draft_round_acceptance` | at least 0.33 (was 0.275, and 0.387 without M1) | STOP. No thesis edit. The damage is not gone |
| `t0_threshold_diagnostic` | the stored 50th percentile is still the cheapest | continue with the stored threshold (author, 2026-12-04), and report the five costs in the final report and under "Open items" of the content tree |

A STOP is final for the session: no fix, no refire, no thesis edit. The user decides whether to paste the failure prompt.

The branch follows from one comparison, the modeled cost of the full method on P1 (`T2-logistic-m1`) against `T2-logistic` (0.5178):

- **B.a** the full method is now the cheapest P1 configuration.
- **B.b** `T2-logistic` is still cheaper.

## B · Thesis revision · OPUS

This session does not touch `src/`, `training/` or `tests/`.

```text
Session B. Read training_notes/m1_p1_fix.md. The run to collect is <ts>.

0. COLLECT AND GATE, exactly as the note's "Collect and gate" section says. Print the four values
   with their pass conditions and the branch (B.a or B.b). On a STOP, end the session there.

Then load the thesis-pdf skill and follow it. The new P1 run is results/runs/<ts>/summary.json.
Replace every number, claim, table row and figure that came from the three P1 arms with M1 in run
20261127T021809418137Z. Everything about P1's labels, AUC, logistic fit, threshold selection and
oracle lower bound stays on the old run, and so do the four P1 arms without M1 (the new run
reproduces them exactly). Nothing of P2 or P3 changes.

1. Evidence first. In thesis/content_tree.md: the P1 table of pack E6 (three rows and the cache
   table by match length), the T0 share table behind 4.4 (P1 row, with the new cheapest
   configuration as the denominator), "What each experiment shows" for 4.3.6, the run register (new
   row for <ts> with its commit), pack M1 (with M1, a shared tokenizer now passes draft tokens
   unchanged and only the request cache acts), and close the open item "The bridge on P1".
   Recompute every derived value from the summary. Do not carry one over.

2. Figures. Point the P1 entry of K_POLICY in thesis/figures/_style.py to the new run only if
   make_k_arms_cost.py and make_cache_match.py read nothing but "arms" from it. Otherwise add a
   separate constant for the P1 arms. Regenerate both figures and look at them.

3. Chapter 4, in this order, each sentence checked against the new summary:
   - 4.1.2: the test count (105) becomes the count of the CPU suite of session A, with its run in
     the run register.
   - 4.3.6: Table "The 7 configurations on pair P1" (the three M1 rows, all columns, and which row
     is bold), the paragraph that opens "The bridge helps only where the tokenizers differ" with its
     hypothesis and "was not tuned for P1", Figure "Modeled cost per token" and its reading guide,
     the cache paragraphs and Table "Acceptance of cache proposals" (P1 rows, and the sentences
     "about half", "about 6 in 10", "about 1 in 6", "accepted far more often"), and the closing
     summary paragraph.
   - 4.4: "stays within 4 points of the untrained baseline on every pair", the share recovered on
     P1, "its drafter steps drop by half or more", "tokens per target call stay close to the
     baseline's on P1 and P2".
   Branch B.a: the claim becomes that the bridge lowers the cost on all three pairs and the full
   method is the cheapest configuration on each, if and only if the table shows it for both M1
   comparisons on P1. Say how much smaller the effect is on P1 than on P2 and P3 if it is.
   Branch B.b: the claim "only where the tokenizers differ" stays, with the new numbers. Keep the
   displacement hypothesis labelled as a hypothesis.
   Either way state only what the tables show (rule 21), and nothing about a bug or earlier numbers
   (rule 23).

4. The same facts elsewhere: the abstract ("further only on cross-tokenizer pairs", "22-23%",
   "33-72%", and "25-34%" if P1 now belongs in that sentence), 1.4 third contribution, 5.1 third and
   fourth findings, 5.2 if it names the bridge on P1, and Section 3.3: the last sentence of its
   opening paragraph and the last sentence of 3.3.3 must now say that with a shared tokenizer the
   draft tokens pass unchanged in every configuration and M1 adds only the request cache.
   Search the whole of thesis/src for anything else that depends on P1 with M1.

5. Build, fix every warning the skill lists, keep the abstract within 360 words. Commit as
   "thesis: P1 with the corrected bridge". No Overleaf sync. Report: every changed sentence with old
   and new value, the branch taken, pages under 90%, and anything in Chapter 4 that no longer reads
   consistently. Start the report with the four gate values and the branch taken.
```

## Failure prompt (either session) · OPUS

```text
Session <A or B>.b. Read training_notes/m1_p1_fix.md, its hard rules first. This failed: <what, with
results/runs/<ts>/summary.json and the printed log tail if a job>. Find the cause, reproduce it in a
CPU test, fix it inside the scope of rule 2, rerun the red/green check of step 1 and the CPU suite,
commit, and refire once in a fresh kernel p1-m1fix-r2. If a control arm does not reproduce, or the
fix would need a change outside bridge.py and the one constructor line, stop and write up what you
found: that goes to Fable.
```

## Rollback

- Code: `git revert` the fix commits, or `git reset --hard pre-p1-bridge-fix` if nothing else was committed since.
- Thesis: `git revert` the commit of session B. The old numbers and figures come back with it.
- Results: nothing to undo. The old P1 run is untouched and nothing was pushed or synced.
