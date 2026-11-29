# Thesis skeleton

Snapshot: 2026-11-28, repo at `145c4b5`, results merged up to iteration 7 of `training_notes/iteration.md` (adaptive `K` on P2, training on P1 and P4, the seven-arm comparison on all three pairs). Language: **English**. First PDF due 2026-12-06, final PDF due 2027-01-04.

This file is the content tree for the thesis and the only source of facts for whoever writes the PDF. Format and build rules are in the `thesis-pdf` skill (`.claude/skills/thesis-pdf/`).

## How to use this file

1. Write only what a section's **Facts** and **Evidence** support. Open the evidence file and re-read the number before putting it in the PDF.
2. Every section has a status:
   - `READY`: evidence exists; write it.
   - `PARTIAL`: write the supported part; leave the rest out of the PDF and list it in `thesis/pending.md`.
   - `BLANK`: no evidence yet. Leave the section out of the PDF and list it in `thesis/pending.md` (author rule, 2026-11-24: no gap markers in the PDF). Do not estimate, extrapolate or borrow numbers from other pairs.
3. Never copy a number from a note when a result file exists. Notes say where to look; result files are the evidence.
4. Citations: only works listed under [Literature](#literature) may be cited, and each still needs its bibliographic record checked against the source. Do not cite from memory.
5. `results/` and `build/` are **git-ignored**. The evidence files below exist only on this machine. Back them up before the first PDF.
6. Where notes disagree, `training_notes/training.md` is the current plan. `notes/experiment.md` is the earlier plan (4-bit targets on Kaggle, `max_new_tokens = 128`) and describes only the October/21 Nov demos.

## Structure

The thesis follows the standard English thesis structure, set by the author on 2026-11-24. The university's fixed pages sit inside it.

| Part | In this thesis |
| --- | --- |
| Front matter | cover, title page, authorship declaration, supervisor's approval, acknowledgement, abstract, table of contents, lists of figures, tables and algorithms, abbreviations |
| Introduction | Chapter 1 |
| Literature review | Chapter 2, a full chapter |
| Methodology | Chapter 3, a full chapter: the method (3.2) and the experimental design (3.3) |
| Results | Chapter 4 (baselines and logit alignment, three pairs) and Chapter 5 (vocabulary bridge, adaptive draft length and decoding cost) |
| Discussion | Chapter 6 |
| Conclusion and future work | Chapter 7 |
| References | IEEE style, before the appendices |
| Appendices | A to D |

Results chapters state what was measured and what the tables show. Interpretation, relation to prior work and limits go in the Discussion. Keep the two apart.

## Front matter (to fill by the author)

Do not guess any of these. Leave the template placeholder if unknown.

| Field | Value | Source |
| --- | --- | --- |
| Thesis title | `[TO CONFIRM]`. Working title in the notes: "SpecAdapt: Lightweight Draft-Side Adaptation for Speculative Decoding" | `notes/idea.md` |
| Author, student ID | `[TO FILL]` | |
| Major (exact programme name) | `[TO FILL]` | |
| Supervisor, co-supervisor | `[TO FILL]` | |
| University block | As printed in the format documents: "VIETNAM NATIONAL UNIVERSITY, HANOI / UNIVERSITY OF ENGINEERING AND TECHNOLOGY". `[CONFIRM this is the right institution]` | `thesis/sample/format.md` links |
| Defense year on the cover | `[TO FILL]` | |
| Acknowledgement, funding line | `[TO FILL]` | |
| Related publications | None recorded in the repo. Omit the page unless the author supplies one. | |

## Results at a glance (verified 2026-11-28)

All acceptance and cost numbers are **oracle replay on validation prompts**, greedy, `max_new_tokens = 256`, fixed `K = 3` unless the row names a policy. Acceptance is target tokens accepted ÷ target tokens proposed. None is a test-set number and none is a measured speed.

| Result | Value | Evidence |
| --- | --- | --- |
| P2 untrained drafter (B1), 320 val prompts | 18,316 / 98,317 = 18.63% | `results/runs/20261124T052050221490Z/summary.json` → `tiers.B1` |
| P2 LoRA (T2), same prompts | 24,772 / 78,735 = 31.46%, **+12.83 pp** | same file → `tiers.T2`, `t2_gain_pp` |
| P2 output adapter (T1), same prompts | 20,836 / 89,120 = 23.38%, **+4.75 pp** | same file → `tiers.T1`, `t1_gain_pp` |
| P1, 320 val prompts: B1, T2, T1 | 24.90%, 38.73% (**+13.83 pp**), 29.66% (**+4.76 pp**) | `results/runs/20261126T144529500687Z/summary.json` → `tiers`, `t2_gain_pp`, `t1_gain_pp` |
| P4, 320 val prompts: B1, T2, T1 | 23.93%, 40.48% (**+16.55 pp**), 30.19% (**+6.26 pp**) | `results/runs/20261126T143216954422Z/summary.json` → same keys |
| Adaptive draft length on the LoRA drafter, modeled cost per token against fixed `K = 3`, 320 val prompts | logistic policy: P2 0.644 → 0.615, P1 0.547 → 0.518, P4 0.813 → 0.727 (cuts of 4.5%, 5.4%, 10.6%) | `summary.json` → `arms`, `decision` in `results/runs/20261126T142508996346Z/` (P2), `20261127T021809418137Z/` (P1), `20261127T021748338460Z/` (P4) |
| Full method (LoRA + logistic policy + M1), modeled cost relative to B1 | P2 0.752, P4 0.657 (the cheapest arm on both); P1 0.804, where the same arm **without** M1 is cheaper (0.771) | same three files → `arms.*.cost_vs_b1_k3` |
| Training-free tier T0 (untrained drafter + M1 + entropy rule), modeled cost relative to B1 | P2 0.885, P1 0.924, P4 0.754 | same three files → `arms.T0-b1-m1-entropy` |
| P2, 80-prompt subset: vocabulary bridge + caches (M1) on the untrained drafter | acceptance 18.73% → 20.28%; tokens per target call 1.512 → 1.564 | `results/runs/20261124T063633692969Z/summary.json` → `arms` |
| P2, 80-prompt subset: M1 on top of LoRA | tokens per target call 1.824 (T2) vs 1.821 (T2 + M1); draft steps 24,514 → 19,662 | same file |
| Stage 1 live check, 40 smoke prompts, A10 FP16 | live B1 acceptance P1 25.2%, P2 20.2%, P4 26.4%; draft-to-target step ratio 0.057 / 0.062 / 0.231 | `results/modal/20261123T141520817523Z/smoke-{vicuna_7b,qwen_7b}.json` → `pairs` |

---

## Chapter 1. Introduction

### 1.1 Motivation · `PARTIAL`

- **Content:** large language models decode one token per forward pass; speculative decoding (SpD) lets a small draft model propose `K` tokens that the target verifies in one pass; the gain depends on how many proposals are accepted; with different tokenizers or mismatched distributions acceptance collapses.
- **Facts available from this project (use as the concrete motivation):** with an untrained 68M drafter and a 7B target using a different tokenizer (P2), only 18.63% of proposed tokens are accepted at `K = 3` on 320 validation prompts.
- **Evidence:** `results/runs/20261124T052050221490Z/summary.json`; problem framing in `notes/idea.md` ("Core Idea").
- **Pending:** every general claim about SpD (speed-ups reported in the literature, why heterogeneous pairs matter in deployment) needs a citation from the [Literature](#literature) list. Nothing in the repo supports those sentences yet.

### 1.2 Problem statement and research question · `READY`

- **Content:** draft-side-only adaptation; the target is never modified; adapters must be cheap at run time.
- **Research question (verbatim from the notes):** "How much of the acceptance-rate and speedup improvement of adaptive speculative decoding can be recovered using training-free or very lightweight draft-side adaptation?"
- **Design constraint:** adapter overhead at most 10% of one draft step.
- **Evidence:** `notes/idea.md` ("Research Hypothesis", "Proposed Adapter"); `training_notes/training.md` §1.
- **Framing decision for the author (do not resolve silently):** the notes hypothesise that training-free and lightweight tiers recover most of the gain. The evidence now points two ways, depending on the measure.
  - *Acceptance:* the hypothesis is not supported on any pair. T1 recovers about a third of T2's gain on all three (4.75 of 12.83 points on P2, 4.76 of 13.83 on P1, 6.26 of 16.55 on P4).
  - *Modeled cost:* the training-free tier T0 recovers a real share of the best arm's saving: roughly 46% on P2, 33% on P1 and 72% on P4 (recompute from `cost_vs_b1_k3` before printing). On P4, T0 (0.772) is even cheaper than the LoRA drafter at fixed `K = 3` (0.813). The saving comes from drafting less, not from more tokens per target call, and modeled cost leaves out bridge and cache time.
  - Until the author decides, the draft reports both and calls neither "most of the gain". T1 is trained offline with gradients; only T0 is training-free. §6.1 is where the thesis answers the question.

### 1.3 Contributions · `READY` (five contributions; all are validation-replay results)

Claim only what exists:

1. A draft-only **oracle replay** evaluation method: record the target's greedy output once, then measure acceptance for any drafter without loading the target. `READY`. Evidence: `src/specadapt/oracle.py`, `src/specadapt/decoding.py` (`generate(..., oracle=...)`), `notes/oracle-replay.md`.
2. A **vocabulary bridge with continuation caches** (M1) for cross-tokenizer SpD. `READY`; results in §5.1, §5.2 and §5.3. Say where it helps (the cross-tokenizer pairs) and where it does not (the same-tokenizer pair).
3. **Draft-side logit alignment** in two sizes (T1 output adapter, T2 LoRA), merged into the drafter so they add no run-time cost. `READY` on validation for P1, P2 and P4.
4. **Adaptive draft length** (M3): a stopping rule that decides after each drafted token whether to draft another, as an entropy threshold and as a three-feature logistic model, chosen by modeled cost. `READY` on validation for P1, P2 and P4. Evidence: `src/specadapt/adaptive_k.py`, `training/kaggle/k_policy.py`, §5.3.
5. A reproducible, low-cost experiment pipeline (pinned revisions, provenance in every result, fire-and-forget Kaggle jobs). `READY`. Evidence: `asset_plan.toml`, `src/demo/kaggle_run.py`, `src/demo/kaggle_runtime.py`, `training_notes/progress.md` Log.

### 1.4 Thesis overview · `READY`

One paragraph per chapter, written last from the final chapter list.

---

## Chapter 2. Literature review

A full chapter, and all of it needs literature: the repo holds code and measurements, not a literature review. Sections marked `PARTIAL` can describe a mechanism from the code but still need citations.

### 2.1 Autoregressive decoding and its cost · `BLANK` (needs citations)



### 2.2 Speculative decoding · `PARTIAL`

- **Supported by the code (can be described exactly):** the greedy draft-then-verify round. The drafter proposes up to `K` tokens; the target scores them in one pass; the longest prefix matching the target's own greedy choice is accepted; the target's token at the first mismatch is appended; both KV caches roll back.
- **Evidence:** `src/specadapt/decoding.py` (`accepted_prefix`, `CachedModel`, `generate`); `notes/psuedo_code.md` (Algorithm 1: one speculative round).
- **Pending:** the original SpD formulation, stochastic (sampling) verification and the standard speed-up model need citations. The stochastic path is not implemented here (W11 not started, `training_notes/progress.md`).

### 2.3 Heterogeneous pairs: tokenizer and distribution mismatch · `PARTIAL`

- **Supported:** which pairs share a tokenizer (P1) and which do not (P2, P4); why a draft token sequence cannot be verified directly by a target with another vocabulary.
- **Evidence:** `first_principle_notes/vocab_bridge/vocabulary-bridge.md`; `asset_plan.toml`.
- **Pending:** citations for prior cross-vocabulary SpD.

### 2.4 Closest prior work: OmniDraft · `BLANK` (needs the paper)

- The notes name it as the main reference: Ramakrishnan et al., "OmniDraft: A Cross-vocabulary, Online Adaptive Drafter", arXiv:2507.02659 (`notes/idea.md`).
- Nobody has recorded its method details or numbers in this repo. Read the paper and fill this section from it. Do not write a numerical comparison: the setups differ and no matched run exists.

### 2.5 Parameter-efficient adaptation and distillation · `BLANK` (needs citations)

LoRA, low-rank output heads, knowledge distillation from teacher outputs.

### 2.6 Adaptive draft length · `BLANK` (needs citations)

The project's own stopping rule is now implemented and belongs in §3.2.5, not here. This section is prior work on choosing the draft length, and nothing in the repo records any.


---

## Chapter 3. Methodology

A full chapter in two parts: what the method is (3.2) and how it is evaluated (3.3).

### 3.1 Overview and tiers · `READY`

- **Content:** three modules on the draft side, all implemented (M1 vocabulary bridge, M2 logit alignment, M3 adaptive `K`), and the run ladder B0, B1, T0, T1, T2.
- **Facts:** tier table in `training_notes/training.md` §1. B1 = plain SpD for the same-tokenizer pair, naive text bridge for cross-tokenizer pairs, fixed `K = 3`.
- **Arms actually run, to list in the configurations table:** B1; B1 + M1 (80 prompts, P2 only); T1; T2; T2 + M1; **T0** = B1 + M1 + entropy rule (the training-free tier); T2 + entropy rule; T2 + logistic rule; T2 + logistic rule + M1 (the full method). T1 has no stopping rule: adaptive `K` was run on the LoRA drafter only (`training_notes/iteration.md` "Decisions").
- **Figure to draw:** system diagram (drafter → bridge → target verification → commit). No such figure exists; draw from `first_principle_notes/vocab_bridge/pipeline.md`.

### 3.2 The SpecAdapt method

#### 3.2.1 Notation and prompt formats · `READY`

- Target sees its own chat template; the drafter sees `"{prompt}\n\n"` followed by the decoded committed target text, re-encoded every round.
- Vicuna uses the v1.1 system prompt when the tokenizer has no chat template.
- **Evidence:** `src/specadapt/decoding.py` (`draft_prompt`, `target_prompt`, line 126); `training_notes/training.md` §2 (Vicuna prompt) and §3 (prompt formats per dataset).

#### 3.2.2 Baseline: naive text bridge (B1) · `READY`

- Decode the draft proposal to text with its left context, re-tokenize with the target tokenizer, keep up to `K` target tokens.
- **Evidence:** `src/specadapt/bridge.py` (`text_proposal`, `decode`); `first_principle_notes/vocab_bridge/text-proposal.md`.

#### 3.2.3 M1: vocabulary bridge and continuation caches · `READY`

Subsections and their sources:

| Part | What it does | Evidence |
| --- | --- | --- |
| Direct overlap map | Draft token → target token when the surface piece is identical (ASCII pieces) | `src/specadapt/bridge.py` `VocabularyBridge.__init__`; `first_principle_notes/vocab_bridge/vocabulary-bridge.md` |
| Contextual n-gram trie | Remembers draft-sequence → target-sequence conversions, keyed with boundary context | `TokenTrie`, `VocabularyBridge.map`; `first_principle_notes/vocab_bridge/token-trie.md` |
| Continuation cache | Longest-suffix lookup in the prompt and in already verified output; a hit proposes tokens without calling the drafter; proposals are still verified by the target | `ContinuationCache`; `first_principle_notes/vocab_bridge/continuation-caches.md` |
| Frozen seed cache | Optional read-only continuations built from target outputs on training questions | `FrozenContinuationCache`, `README.md` "Pair 2 M1 demo" |
| One full round | Order of the lookups and the fallback | `first_principle_notes/vocab_bridge/pipeline.md`; `notes/psuedo_code.md` |

- **Algorithm listing:** Algorithm 1 in `notes/psuedo_code.md` can be typeset as the thesis algorithm.
- **Caveat to state:** work item W2 (exact-piece matching resolving P1 proposals as `direct`) is implemented but its P1 check is still pending (`training_notes/progress.md`).

#### 3.2.4 M2: logit alignment · `READY`

- **Training signal:** the target's own greedy answer text for each training prompt (recorded once), not dataset reference answers. Training text is `draft_prompt(prompt) + answer_text`, re-tokenized with the draft tokenizer; cross-entropy on answer tokens only (prompt positions masked with `-100`); draft EOS appended only when the target stopped at EOS.
- **T1, output logit adapter:** frozen drafter; a learned vocabulary bias plus a low-rank delta on the LM head, `logits = W h + U(D h) + b`; rank 8 or 16; merged into a new LM-head weight (input embeddings stay untouched when tied).
- **T2, LoRA:** low-rank updates on all seven projections per layer (`q, k, v, o, gate, up, down`), rank 16, no scaling factor (`W + U D`), `U` initialised to zero; merged before replay.
- **Optimiser:** AdamW, no weight decay, linear warm-up over 5% of steps then cosine decay, FP32, length-sorted batches capped at 16 sequences / 16,000 tokens, seed 42.
- **Batch size differs for P4:** at most 8 sequences / 8,000 tokens for the 160M drafter; 16 / 16,000 for P1 and P2. Evidence: `training/jobs/p4.toml`, each `summary.json` → `gpu_config.batch_sequences`, `batch_tokens`.
- **Merge check:** merged and unmerged logits must differ by less than `1e-3` or the job aborts. Measured: P2 4.2e-05 (T2), 3.8e-05 (T1); P1 4.1e-05, 3.9e-05; P4 1.4e-04, 2.9e-05.
- **Adapter sizes (counted from the saved files):**

| Drafter | T2 (LoRA) | T1 (output adapter) |
| --- | --- | --- |
| `llama_68m` (P1, P2) | 28 tensors, 565,248 parameters | 3 tensors, 556,288 parameters |
| `llama_160m` (P4) | 168 tensors, 3,391,488 parameters | 3 tensors, 556,288 parameters |

- **Consequence to carry into §6.1:** the two adapters are the same size only on the 68M drafter. On P4 the LoRA adapter is about six times larger than the output adapter.
- **Evidence:** `src/specadapt/alignment.py` (`LowRankLinear`, `OutputLogitAdapter`, `LoRAAdapter`, `encode_example`, `M2Trainer.fit`); `training/kaggle/train_pair.py`; `training/jobs/{p1,p2,p4}.toml`; `artifacts/{t1,t2}.safetensors` and `summary.json` → `tiers.*.merge_error` under `results/runs/20261124T052050221490Z/` (P2), `20261126T144529500687Z/` (P1), `20261126T143216954422Z/` (P4); `training_notes/training.md` §6.

#### 3.2.5 M3: adaptive draft length · `READY`

- **Idea:** fixed `K` drafts the same number of tokens in every round. M3 asks, after each drafted token, whether to draft another, using how confident the drafter was about the token it just produced. The drafter is frozen: the rule is a separate small module, not jointly trained.
- **Signals (three, all from the drafter's next-token distribution, logits cast to FP32):** entropy, the probability of the top token, and the margin between the top two probabilities. A cache-hit signal was planned and left out, because it is constant when the drafter is run alone to collect labels.
- **Two rules:**
  - *Entropy rule:* keep drafting while the entropy of the token just drafted is at most a threshold. No training.
  - *Logistic rule:* keep drafting while a logistic model's estimate that the token will be accepted is at least a threshold. The model has three standardized inputs, an L2 penalty of 1.0 (none on the intercept), and is fitted on CPU by Newton steps.
- **Limits on both:** at least one token and at most `k_max = 8` are drafted per round. The token that triggers the stop is still proposed, since its draft step is already paid.
- **Losslessness:** a rule only shortens or lengthens the proposal. Every proposed token is still verified, so the output is unchanged whatever the rule decides.
- **Labels for the logistic rule:** the LoRA drafter is replayed alone (simple text bridge, no caches) at fixed `K = 8`, and each drafted token is labelled accepted or rejected. The label is defined on text so that it holds across tokenizers: drafted token *i* is accepted when the decoded text of drafted tokens 1 to *i* is no longer than the decoded text of the target tokens accepted in that round. Labels stop at the first rejected token.
- **Combining with M1:** the rule is fitted without M1 and M1 is switched on around it afterwards. In the arms with a rule, a continuation-cache hit proposes up to 8 tokens; in the fixed `K = 3` arm it proposes 3.
- **Scope:** fitted per pair, never reused across pairs. LoRA drafter only; the entropy rule is also run on the untrained drafter with M1, which gives the training-free tier T0.
- **Diagram to draw:** one round with the stop decision after each drafted token (illustrative values).
- **Evidence:** `src/specadapt/adaptive_k.py` (`token_features`, `EntropyKPolicy`, `LogisticKPolicy`, `LogisticKPolicy.fit`, `text_labels`); `src/specadapt/decoding.py` (`generate(..., policy, cache_k, trace)`); `training/kaggle/k_policy.py`; `training_notes/iteration.md` "Decisions" and block 5; fitted weights in each run's `summary.json` → `policy_fit.weights` and `artifacts/logistic-weights.json`.

#### 3.2.6 Run-time cost of the adapters · `PARTIAL`

- **Supported:** T1 and T2 are merged, so the drafter's architecture and step cost are unchanged by construction (merge check above).
- **Pending:** measured bridge overhead for the current setup against the 10% budget. The only bridge timing on file is the October demo (§5.2), where bridge time per draft step was 41% (baseline) and 28% (M1) of a draft step, far above the budget. State this as an open issue, not as met.
- **Also unmeasured:** the time the stopping rule adds per drafted token (an FP32 softmax over the vocabulary and, for the logistic rule, a three-term sum). It is not in the modeled cost. Do not call it negligible; say it has not been timed.

### 3.3 Experimental design

#### 3.3.1 Model pairs · `READY`

| Pair | Drafter → Target | Role | Status |
| --- | --- | --- | --- |
| P1 | `JackFram/llama-68m` → `lmsys/vicuna-7b-v1.5` | same tokenizer, control | trained (T1, T2), stopping rule fitted, seven arms replayed on validation |
| P2 | `JackFram/llama-68m` → `Qwen/Qwen2.5-7B-Instruct` | cross-tokenizer, primary | same |
| P4 | `JackFram/llama-160m` → `Qwen/Qwen2.5-7B-Instruct` | drafter size | same |
| P3, P5 | drafters → `meta-llama/Llama-3.1-8B-Instruct` | cross-tokenizer | target not recorded (Wave 2, conditional) |

- **Evidence:** `asset_plan.toml` (repositories and pinned revisions); `training_notes/training.md` §1; `training_notes/iteration.md` header.
- Write P3 and P5 as planned, not as evaluated.

#### 3.3.2 Datasets and splits · `READY`

- Four tasks: math (GSM8K), code (HumanEval, MBPP), instruction (Alpaca), summarization (XSum).
- Splits: `dev` 12, `smoke` up to 40, `train/fit/base` up to 1,440, `train/val` up to 320, `test/core` 200, `test/expansion` 200. Recorded sizes per target: 1,440 fit, 320 validation, 400 test.
- Build order: dedup by normalised hash, seed-42 shuffle, fix test rows first, near-duplicate filter (Jaccard ≥ 0.8 against same-task test rows), then slice.
- **Evidence:** `training_notes/training.md` §3; `training_notes/data_layout.md`; `training/build_splits.py`; `training/dataset/splits.toml`; oracle manifests under `results/modal/20261123T154925641802Z/oracle-dump/{qwen_7b,vicuna_7b}/`.
- **Caveats to state:** the split gate `test_splits.py` is missing (`training_notes/progress.md`, W5). The trainer does check at load time that fit and validation share no prompt ID (`src/specadapt/training_inputs.py`, `load_target`). `fit/extra` (3,254 prompts) was not recorded.

#### 3.3.3 Oracle recording and replay · `READY`

- **Recording:** each target generates greedily once per prompt, FP16 unquantised, `max_new_tokens = 256`, on a Modal A10; test prompts at batch 1, training prompts batched. Each record stores input IDs, output token IDs, text and stop reason; manifests store the target revision, tokenizer fingerprint, package versions, GPU and Git SHA.
- **Replay:** on a Kaggle T4 only the drafter is loaded. Each round's proposal is checked against the recorded output. The job aborts if the replayed sequence ever differs from the record, so the output is identical by construction and only the acceptance counts vary.
- **What replay does not measure:** wall-clock speed, speed-up, exact match with a live target. Those need the live sweep (§5.4).
- **Evidence:** `training_notes/training.md` §4 and §8 rule 5; `notes/oracle-replay.md`; `src/specadapt/oracle.py`; `training/kaggle/train_pair.py` (`replay`); `modal/overnight_oracles.py`, `modal/stage2_test_oracle.py`.

#### 3.3.4 Training and selection protocol · `READY`

**Adapters (P1, P2, P4, the same grid on each):**

- T2 rank 16 × learning rates {1e-4, 3e-4, 1e-3}, scored at epochs 2 and 4 of a 4-epoch schedule; T1 ranks {8, 16} × learning rates {1e-3, 3e-3, 1e-2}, 2 epochs. At most 6 configurations per tier.
- Selection metric: teacher-forced top-1 agreement with the target's answer tokens on the 320 validation prompts. The selected checkpoint is then merged and replayed on the same validation prompts.
- **State plainly:** selection and the reported acceptance use the same validation prompts. The test oracle has not been read.
- **Evidence:** `training/jobs/{p1,p2,p4}.toml`; `training/kaggle/train_pair.py` (`grid`, `fit_tier`); `summary.json` → `trials` in the three training runs (§4.3, §4.4).

**Stopping rule (per pair, one job, five stages):**

1. *Gates.* The job first replays B1 and T2 at fixed `K = 3` on all 320 validation prompts and aborts unless B1 reproduces the training run's counts exactly and T2 is within 0.1 points. All three runs passed with an exact B1 match and a T2 gap of 0.0 points.
2. *Labels.* The LoRA drafter is replayed alone at fixed `K = 8` on 720 fit prompts (the first 180 per task) and on the 320 validation prompts. The logistic rule is fitted on the fit labels only.
3. *Ceiling.* From the validation `K = 8` trace, without another replay: the modeled cost had drafting stopped right after the first rejected token of every round.
4. *Threshold choice.* Five candidate thresholds per rule, at the 10th, 30th, 50th, 70th and 90th percentile of that rule's score on the fit labels, each replayed on an 80-prompt validation subset (the first 20 per task). The threshold with the lowest modeled cost is kept. For the untrained drafter the entropy thresholds come from its own `K = 8` labels on 80 fit prompts (20 per task).
5. *Seven arms* on all 320 validation prompts with the chosen thresholds (§5.3).

- **Selection metric:** modeled cost per token, never acceptance. Acceptance rewards a rule that always stops after one token.
- **State plainly:**
  - The threshold is chosen on 80 validation prompts that are also among the 320 the arms are reported on.
  - The rule is fitted on prompts the drafter was trained on, where the drafter looks better than on validation (the gap is reported in §5.3).
- **Evidence:** `training/kaggle/k_policy.py`; `training/jobs/{p1,p2,p4}-k.toml`; each run's `summary.json` → `job`, `gates`, `prompts`, `sweeps`, `labels`.

#### 3.3.5 Metrics · `READY`

| Metric | Definition | Where computed |
| --- | --- | --- |
| Acceptance rate | accepted target tokens ÷ proposed target tokens, summed over prompts | `train_pair.py` `acceptance` |
| Tokens per target call | generated tokens ÷ verification rounds | `training/kaggle/m1_combo.py` `rates` |
| Modeled cost per token | (rounds + c · draft steps) ÷ generated tokens, with c the measured draft-to-target step ratio (P1 0.0575, P2 0.0623, P4 0.2315) | same; c from the stage 1 smoke files, copied into each `-k` job file |
| Top-1 agreement | share of the target's answer tokens the drafter ranks first under teacher forcing | `alignment.py` `M2Trainer.evaluate` |
| Mean draft length | drafted tokens ÷ rounds in which the drafter was called (cache rounds excluded) | `m1_combo.py` `rates` → `mean_k` |
| Share of rounds served by the cache | cache rounds ÷ rounds | same → `cache_round_share` |
| AUC of a stopping rule | how well the rule's score ranks accepted above rejected drafted tokens (0.5 is chance, 1 is perfect) | `adaptive_k.py` `auc` |

- **Reading acceptance under a stopping rule:** a rule changes how many tokens are proposed, so acceptance moves for reasons unrelated to quality. A rule that drafts short proposals scores high (P4, 56%), and a cache that proposes eight tokens at a time scores low (the full method, 27% to 35%). Compare arms by modeled cost and tokens per target call; report acceptance only as a description.
- **Target-only reference:** modeled cost is 1 for the target alone, so an arm above 1 is modeled as slower than not speculating. P4's untrained drafter at fixed `K = 3` is such an arm (1.025).

- Confidence intervals: planned as a paired bootstrap over prompt IDs (`training_notes/training.md` §7). `BLANK`: none has been computed for any run. Per-prompt counts are saved for every arm of the three stopping-rule runs (`artifacts/arm-*.json`) and for the 80-prompt run (`results/runs/20261124T063633692969Z/artifacts/*.json`), so the bootstrap needs no GPU. The three training runs saved totals and per-task counts only.

#### 3.3.6 Infrastructure and reproducibility · `READY`

- Kaggle T4 (16 GB), pinned Docker image digest, `torch 2.10.0+cu128`, `transformers 4.57.1`, `accelerate 1.11.0`, `sentencepiece 0.2.1`; replay in FP16 with SDPA attention, batch 1.
- Modal A10 for target passes; recorded spend $3.52 for asset sync, smoke and overnight recording.
- Every result records Git SHA, model and dataset revisions, tokenizer fingerprint, recording GPU and replay GPU.
- No GPU spend after 24 Nov: iterations 5 to 7 ran on free Kaggle T4 sessions only (`training_notes/iteration.md` header).
- Test suite: 105 CPU tests passed on Kaggle before the last GPU submissions (run `20261127T021620431278Z`, "Ran 105 tests ... OK"); 87 at the time of the 24 Nov runs (run `20261124T063355273658Z`).
- **Evidence:** `kernel-metadata.json`; `training_notes/iteration.md` "GPU config"; each `summary.json` → `gpu_config`, `provenance`; `training_notes/progress.md` ("Spend and open checks"); `results/submission-20261124T063355273658Z.json`, `results/submission-20261127T021620431278Z.json`; `tests/`.
- **Caveats:**
  - The P2 full run cites Git `f5f1767` with `git_dirty: true`. The only uncommitted file was a notes file (`training_notes/babysitter.md`); the trainer code is unchanged from `7004468`.
  - The 105-test run records Git `94474f5` with a dirty tree: it ran on the iteration 7 changes just before they were committed as `4bb505e`, the commit both iteration 7 GPU runs cite (clean).
  - The five runs of iterations 5 to 7 all record a clean tree.

---

## Chapter 4. Results: baselines and logit alignment

Reports the numbers and what the tables show. Interpretation belongs to Chapter 6.

### 4.1 Replay validity and cost ratios (stage 1) · `PARTIAL`

- **Facts (live, Modal A10, FP16, 40 smoke prompts, `K = 3`):**

| Pair | Live B1 acceptance | Draft-to-target step ratio | Prompts where live B1 output equals target-only output |
| --- | --- | --- | --- |
| P1 | 2,582 / 10,250 = 25.19% | 0.0575 | 39 / 40 |
| P2 | 2,454 / 12,146 = 20.20% | 0.0623 | 34 / 40 |
| P4 | 2,878 / 10,921 = 26.35% | 0.2315 | 36 / 40 |

- Target speed on the A10: 28.3 tok/s (Qwen) and 28.7 tok/s (Vicuna) at batch 1; 199.5 and 79.0 tok/s batched.
- **Evidence:** `results/modal/20261123T141520817523Z/smoke-qwen_7b.json`, `smoke-vicuna_7b.json`.
- **Pending evidence:** the replay-versus-live acceptance deltas (P1 0.00112, P2 0.00183, P4 0.00053, gate ≤ 0.005) are stated in `training_notes/progress.md`, but the result file `results/submission-20261123T144002663579Z.json` is **not on disk**. Re-collect it (`uv run python -m demo.kaggle_run --resume 20261123T144002663579Z`) or cite the numbers as "recorded in the project log" until it is.
- **Report here, discuss in §6.5:** live B1 output differed from target-only output on 1 to 6 of 40 prompts. The stage 5 gate asks for 99% (`training_notes/iteration.md`, "Not in this plan"). This is an open issue for the live sweep.

### 4.2 Untrained baseline (B1) · `READY`

All three pairs, 320 validation prompts, fixed `K = 3`:

| Pair | All | math | code | instruction | summarization |
| --- | --- | --- | --- | --- | --- |
| P1 | 19,817 / 79,588 = 24.90% | 5,155 / 18,152 = 28.40% | 6,454 / 33,313 = 19.37% | 4,667 / 15,174 = 30.76% | 3,541 / 12,949 = 27.35% |
| P2 | 18,316 / 98,317 = 18.63% | 7,000 / 31,948 = 21.91% | 6,006 / 36,951 = 16.25% | 4,118 / 22,468 = 18.33% | 1,192 / 6,950 = 17.15% |
| P4 | 21,411 / 89,483 = 23.93% | 8,001 / 29,205 = 27.40% | 7,123 / 33,685 = 21.15% | 4,896 / 20,205 = 24.23% | 1,391 / 6,388 = 21.78% |

- **What the table shows:** the cross-tokenizer pair with the small drafter (P2) is lowest overall and on every task. Code is the hardest task on all three pairs.
- **Evidence:** `tiers.B1` in `results/runs/20261126T144529500687Z/summary.json` (P1), `20261124T052050221490Z/summary.json` (P2), `20261126T143216954422Z/summary.json` (P4).
- **Replace, do not keep, the 40-prompt comparison table:** the earlier untrained replay on 40 prompts per pair (28.2%, 18.7%, 24.3%; `results/submission-20261124T014249246739Z.json`) is superseded by the 320-prompt rows. It may stay as one sentence if the text needs the history.
- **Do not compare P1 with P2 and P4 token for token:** P1's target is Vicuna, so its 320 answers are a different text (46,349 generated tokens against 54,075 for the Qwen pairs).

### 4.3 Logit alignment on P2 (T1, T2) · `READY`

Headline table (320 validation prompts, `K = 3`):

| Tier | Selected config | Accepted / proposed | Acceptance | Gain over B1 |
| --- | --- | --- | --- | --- |
| B1 | untrained | 18,316 / 98,317 | 18.63% | |
| T1 | rank 16, lr 1e-2, 2 epochs | 20,836 / 89,120 | 23.38% | +4.75 pp |
| T2 | rank 16, lr 1e-3, epoch 4 | 24,772 / 78,735 | 31.46% | +12.83 pp |

Per task:

| Tier | math | code | instruction | summarization |
| --- | --- | --- | --- | --- |
| B1 | 21.91% | 16.25% | 18.33% | 17.15% |
| T1 | 29.24% (8,173 / 27,956) | 22.22% (7,257 / 32,659) | 19.17% (4,162 / 21,707) | 18.30% (1,244 / 6,798) |
| T2 | 39.85% (9,634 / 24,173) | 32.91% (9,152 / 27,806) | 22.39% (4,580 / 20,452) | 22.30% (1,406 / 6,304) |

Sweep (top-1 agreement on validation answer tokens, 62,972 tokens):

| T2, rank 16 | epoch 2 | epoch 4 |
| --- | --- | --- |
| lr 1e-4 | 0.5049 | 0.5186 |
| lr 3e-4 | 0.5503 | 0.5638 |
| lr 1e-3 | 0.5889 | **0.5995** |

| T1, 2 epochs | lr 1e-3 | lr 3e-3 | lr 1e-2 |
| --- | --- | --- | --- |
| rank 8 | 0.4462 | 0.4695 | 0.4874 |
| rank 16 | 0.4546 | 0.4802 | **0.4995** |

- Run time on one T4: 29.8 minutes in total (B1 replay 6.6, T2 training 6.7, T2 replay 5.3, T1 training 3.7, T1 replay 6.2, preflight 1.3).
- **Evidence:** `results/runs/20261124T052050221490Z/summary.json` (`tiers`, `trials`, `minutes_per_phase`); figure `build/red-flag/20261124T052050221490Z.png` (regenerate with `uv run python -m training.training_red_flag 20261124T052050221490Z --visual`); smoke run `results/runs/20261124T050647634040Z/summary.json` (B1 gate 2,610 / 13,938 matched exactly).
- **Report the numbers and the sweep only.** Interpretation goes in §6.2.
- **Do not claim:** that these are test results; that 31.46% is the best achievable; any speed-up.
- **Untrained top-1 agreement reference:** the only value on file is 0.433 from the 40-prompt smoke after 10 training steps (`results/runs/20261124T050647634040Z/summary.json`), which is not a true untrained measurement. Do not print it as the untrained baseline.

### 4.4 Other pairs: P1 and P4 · `READY`

Same trainer, same grid and same selection rule as P2 (§3.3.4). 320 validation prompts, fixed `K = 3`.

Headline:

| Pair | Tier | Selected config | Accepted / proposed | Acceptance | Gain over B1 |
| --- | --- | --- | --- | --- | --- |
| P1 | B1 | untrained | 19,817 / 79,588 | 24.90% | |
| P1 | T1 | rank 16, lr 1e-2, 2 epochs | 21,614 / 72,883 | 29.66% | +4.76 pp |
| P1 | T2 | rank 16, lr 1e-3, epoch 4 | 24,732 / 63,853 | 38.73% | +13.83 pp |
| P4 | B1 | untrained | 21,411 / 89,483 | 23.93% | |
| P4 | T1 | rank 16, lr 1e-2, 2 epochs | 24,186 / 80,124 | 30.19% | +6.26 pp |
| P4 | T2 | rank 16, lr 1e-3, epoch 4 | 28,167 / 69,590 | 40.48% | +16.55 pp |

Per task (B1 rows are in §4.2):

| Pair | Tier | math | code | instruction | summarization |
| --- | --- | --- | --- | --- | --- |
| P1 | T1 | 33.28% (5,545 / 16,662) | 27.62% (7,925 / 28,698) | 31.12% (4,629 / 14,874) | 27.79% (3,515 / 12,649) |
| P1 | T2 | 43.33% (6,296 / 14,530) | 39.62% (9,509 / 24,003) | 33.67% (4,827 / 14,338) | 37.33% (4,100 / 10,982) |
| P4 | T1 | 36.53% (9,212 / 25,221) | 29.60% (8,596 / 29,045) | 25.46% (4,960 / 19,483) | 22.24% (1,418 / 6,375) |
| P4 | T2 | 51.04% (10,781 / 21,124) | 43.82% (10,523 / 24,013) | 28.50% (5,300 / 18,598) | 26.70% (1,563 / 5,855) |

Sweep (top-1 agreement on validation answer tokens: 46,387 tokens for P1, 62,972 for P4):

| T2, rank 16 | P1 epoch 2 | P1 epoch 4 | P4 epoch 2 | P4 epoch 4 |
| --- | --- | --- | --- | --- |
| lr 1e-4 | 0.5323 | 0.5415 | 0.6386 | 0.6494 |
| lr 3e-4 | 0.5693 | 0.5802 | 0.6629 | 0.6722 |
| lr 1e-3 | 0.6012 | **0.6140** | 0.6796 | **0.6850** |

| T1, 2 epochs | P1 lr 1e-3 | P1 lr 3e-3 | P1 lr 1e-2 | P4 lr 1e-3 | P4 lr 3e-3 | P4 lr 1e-2 |
| --- | --- | --- | --- | --- | --- | --- |
| rank 8 | 0.4841 | 0.4984 | 0.5048 | 0.5355 | 0.5554 | 0.5682 |
| rank 16 | 0.4878 | 0.5016 | **0.5167** | 0.5443 | 0.5660 | **0.5797** |

- **Run time on one T4:** P1 21.5 minutes in total (preflight 1.2, B1 replay 4.1, T2 training 5.8, T2 replay 3.4, T1 training 3.1, T1 replay 3.9); P4 96.8 minutes (1.2, 19.1, 29.9, 15.6, 13.4, 17.6). Replaying one prompt with the untrained drafter took 0.77 s on P1 and 3.58 s on P4. These are development times, not decoding speeds.
- **What the tables show (interpretation goes in §6.2):** the same configuration wins on all three pairs. Both adapters raise acceptance on both new pairs, and LoRA raises it between two and a half and three times as much as the output adapter.
- **Evidence:** `results/runs/20261126T144529500687Z/summary.json` (P1, Git `28e7f85`, clean) and `results/runs/20261126T143216954422Z/summary.json` (P4, Git `8f401c9`, clean): `tiers`, `trials`, `t2_gain_pp`, `t1_gain_pp`, `minutes_per_phase`, `seconds_per_replayed_prompt`. Weights under each run's `artifacts/`.
- **Do not claim:** that these are test results; any speed-up; that P4's larger gain is caused by the drafter's size (P4 also has a six times larger LoRA adapter and a smaller training batch, §3.2.4).

### 4.5 Held-out test results · `BLANK`

Planned: freeze selected checkpoints (`checkpoints_frozen.toml`), then replay the 400 test prompts per pair (`training_notes/training.md` §6 "Test lock", §7). The test oracle is recorded (`results/modal/20261123T154925641802Z/oracle-dump/*/test/`) and has not been read by any training or selection job.

### 4.6 Ablations · `BLANK`

Planned on P2: learning curve (25%, 50%, 100% of fit), leave-one-task-out, frozen-cache size, T0 without caches (`training_notes/training.md` §6). None has run.

---

## Chapter 5. Results: vocabulary bridge and decoding cost

Same rule as Chapter 4: report, do not interpret.

### 5.1 Combining the vocabulary bridge with LoRA (P2) · `READY`

80 validation prompts (first 20 per task), `K = 3`, no seed cache, 14,976 generated tokens per arm:

| Arm | Accepted / proposed | Acceptance | Rounds | Tokens per target call | Draft steps | Rounds served by cache | Modeled cost per token |
| --- | --- | --- | --- | --- | --- | --- | --- |
| B1, baseline bridge | 5,092 / 27,186 | 18.73% | 9,905 | 1.512 | 29,686 | 0 | 0.785 |
| B1 + M1 | 5,421 / 26,729 | 20.28% | 9,578 | 1.564 | 23,397 | 1,773 (18.5%) | 0.737 |
| T2, baseline bridge | 6,793 / 21,929 | 30.98% | 8,209 | 1.824 | 24,514 | 0 | 0.650 |
| T2 + M1 | 6,776 / 22,411 | 30.24% | 8,224 | 1.821 | 19,662 | 1,636 (19.9%) | 0.631 |

- **Evidence:** `results/runs/20261124T063633692969Z/summary.json` (`arms`, `vs_b1_baseline`, per task under `arms.*.per_task`); per-prompt counts in `artifacts/{B1-baseline,B1-m1,T2-baseline,T2-m1}.json`; job `training/jobs/p2-m1-combo.toml`; script `training/kaggle/m1_combo.py`; Git `1812446`, clean.
- **What the table shows (interpretation goes in §6.3):** M1 raises tokens per target call for the untrained drafter (1.512 → 1.564) but not for the trained one (1.824 vs 1.821). With either drafter it removes about a fifth of drafter calls, which lowers the modeled cost (0.650 → 0.631 for T2).
- **Limits to state:** 80 prompts, no confidence interval yet, no seed cache (it is built from GSM8K training answers, the same source as the math validation prompts), modeled cost is built from counts and a ratio measured on another GPU, not a timing.
- **Confirmed on all 320 prompts (rows `T2-k3` and `T2-k3-m1` of the P2 table in §5.3):** tokens per target call 1.841 with and without M1; draft steps 87,607 → 69,865; modeled cost 0.644 → 0.624. The untrained drafter with M1 at fixed `K = 3` was not rerun on 320 prompts, so this section keeps the 80-prompt four-arm table as the only place where M1 is isolated on the untrained drafter.

### 5.2 Early M1 demonstration (October setup) · `READY`, different setup

- P2, 12 GSM8K test prompts, 4-bit NF4 target on a T4, `K = 3`, `max_new_tokens = 128`, warm frozen cache from 16 training questions.
- Acceptance 21.88% (580 / 2,651) → 23.82% (623 / 2,615); paired mean gain 1.92 pp, bootstrap 95% CI [0.73, 3.15]; 8.94 → 9.36 tokens/s (ratio 1.048); all 12 outputs equal to target-only decoding.
- Replay check on the same 12 prompts with `max_new_tokens = 512`: replay acceptance 27.89% vs live 27.87%; all 3,423 target tokens reproduced.
- **Evidence:** `results/pair2_comparison.json`; `results/oracle_runtime_comparison.json`; `notes/oracle-replay.md` ("Validation and runtime comparison"); `README.md` "Pair 2 M1 demo".
- **Keep separate from §4.3 and §5.1:** different precision (4-bit), prompt set, token limit and cache. Do not put these numbers in the same table. It is the only measured wall-clock comparison in the project so far, on 12 prompts.

### 5.3 Adaptive draft length and the full method (P1, P2, P4) · `READY`

One job per pair (§3.3.4). 320 validation prompts unless stated, greedy, `k_max = 8`, no seed cache. All three runs: `verdict = pass`, gates exact.

**5.3.1 How well the rule separates accepted from rejected tokens**

| Pair | Labels (fit / val) | Accepted share of labels (fit / val) | Logistic AUC (fit / val) | Entropy AUC (fit / val) |
| --- | --- | --- | --- | --- |
| P1 | 106,321 / 45,320 | 64.60% / 60.85% | 0.855 / 0.842 | 0.843 / 0.832 |
| P2 | 128,996 / 56,872 | 59.05% / 55.85% | 0.844 / 0.831 | 0.834 / 0.823 |
| P4 | 129,830 / 57,342 | 75.34% / 65.34% | 0.874 / 0.849 | 0.865 / 0.847 |

- The logistic rule is at most 0.01 AUC above entropy alone on validation on every pair. The logistic rule's per-task validation AUCs run from about 0.82 to 0.87; on P4 summarization, entropy alone is slightly ahead (0.857 against 0.854).
- The drafter looks better on the prompts it was trained on: the accepted share of labels is 3.2 (P2), 3.8 (P1) and 10.0 (P4) points higher on fit than on validation.
- Drafting eight tokens every round is worse than three on every pair: modeled cost at fixed `K = 8` on validation is 0.587 (P1), 0.719 (P2), 1.119 (P4), against 0.547, 0.644, 0.813 at fixed `K = 3`.
- **Evidence:** `summary.json` → `policy_fit` (`fit`, `val`, `gap`, `per_task`), `labels`.

**5.3.2 Chosen thresholds** (percentile of the rule's score on the fit labels; 80-prompt validation subset)

| Rule | P1 | P2 | P4 |
| --- | --- | --- | --- |
| Entropy, untrained drafter with M1 | 50th | 30th | 10th |
| Entropy, LoRA drafter | 70th | 70th | 50th |
| Logistic, LoRA drafter | 30th | 30th | 50th |

- **Grid edge:** on P4 the untrained drafter's best threshold is the lowest one tried; the result is a mean draft length of 1.03, close to one token per round. A lower threshold was not tried.
- **Evidence:** `summary.json` → `sweeps.*.chosen`, `sweeps.*.points`.

**5.3.3 Seven arms.** One table per pair. Every arm of a pair generates the same tokens (P1 46,349; P2 and P4 54,075). Cost is modeled cost per token; the last column is cost relative to B1.

P2 (`c = 0.0623`):

| Arm | Accepted / proposed | Acceptance | Tokens per target call | Draft steps | Mean draft length | Rounds served by cache | Cost | vs B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| B1, fixed `K = 3` | 18,316 / 98,317 | 18.63% | 1.510 | 107,338 | 3.00 | 0 | 0.786 | 1.000 |
| T0: B1 + M1 + entropy | 18,876 / 85,608 | 22.05% | 1.534 | 37,669 | 1.30 | 6,283 (17.8%) | 0.695 | 0.885 |
| T2, fixed `K = 3` | 24,772 / 78,735 | 31.46% | 1.841 | 87,607 | 2.97 | 0 | 0.644 | 0.820 |
| T2, fixed `K = 3`, + M1 | 24,766 / 80,425 | 30.79% | 1.841 | 69,865 | 2.97 | 5,943 (20.2%) | 0.624 | 0.794 |
| T2 + entropy | 26,224 / 81,060 | 32.35% | 1.937 | 89,650 | 3.20 | 0 | 0.620 | 0.788 |
| T2 + logistic | 26,373 / 79,052 | 33.36% | 1.947 | 87,887 | 3.15 | 0 | 0.615 | 0.782 |
| T2 + logistic + M1 | 26,418 / 97,904 | 26.98% | 1.950 | 67,779 | 2.93 | 4,704 (17.0%) | **0.591** | **0.752** |

P1 (`c = 0.0575`, same tokenizer):

| Arm | Accepted / proposed | Acceptance | Tokens per target call | Draft steps | Mean draft length | Rounds served by cache | Cost | vs B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| B1, fixed `K = 3` | 19,817 / 79,588 | 24.90% | 1.745 | 79,689 | 3.00 | 0 | 0.672 | 1.000 |
| T0: B1 + M1 + entropy | 19,777 / 87,891 | 22.50% | 1.742 | 37,609 | 1.86 | 6,259 (23.5%) | 0.621 | 0.924 |
| T2, fixed `K = 3` | 24,732 / 63,853 | 38.73% | 2.140 | 64,487 | 2.95 | 0 | 0.547 | 0.814 |
| T2, fixed `K = 3`, + M1 | 22,480 / 70,701 | 31.80% | 1.939 | 51,110 | 2.95 | 6,669 (27.9%) | 0.579 | 0.862 |
| T2 + entropy | 25,845 / 62,550 | 41.32% | 2.256 | 63,318 | 3.06 | 0 | 0.522 | 0.776 |
| T2 + logistic | 25,967 / 61,586 | 42.16% | 2.270 | 62,268 | 3.02 | 0 | **0.518** | **0.771** |
| T2 + logistic + M1 | 24,116 / 89,970 | 26.80% | 2.082 | 48,356 | 2.82 | 5,159 (23.2%) | 0.540 | 0.804 |

P4 (`c = 0.2315`, larger drafter):

| Arm | Accepted / proposed | Acceptance | Tokens per target call | Draft steps | Mean draft length | Rounds served by cache | Cost | vs B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| B1, fixed `K = 3` | 21,411 / 89,483 | 23.93% | 1.652 | 98,032 | 3.00 | 0 | 1.025 | 1.000 |
| T0: B1 + M1 + entropy | 19,144 / 81,530 | 23.48% | 1.546 | 29,283 | 1.03 | 6,666 (19.1%) | 0.772 | 0.754 |
| T2, fixed `K = 3` | 28,167 / 69,590 | 40.48% | 2.081 | 77,582 | 2.98 | 0 | 0.813 | 0.793 |
| T2, fixed `K = 3`, + M1 | 27,561 / 72,843 | 37.84% | 2.034 | 62,238 | 2.97 | 5,729 (21.5%) | 0.758 | 0.740 |
| T2 + entropy | 26,735 / 47,728 | 56.02% | 1.973 | 51,081 | 1.86 | 0 | 0.725 | 0.708 |
| T2 + logistic | 26,654 / 47,521 | 56.09% | 1.967 | 51,000 | 1.85 | 0 | 0.727 | 0.709 |
| T2 + logistic + M1 | 26,702 / 76,715 | 34.81% | 1.971 | 38,779 | 1.74 | 5,161 (18.8%) | **0.673** | **0.657** |

- **What the tables show (interpretation goes in §6.3):**
  - A stopping rule lowers the modeled cost of the LoRA drafter on every pair: by 4.5% (P2), 5.4% (P1) and 10.6% (P4) with the logistic rule, and by 3.8%, 4.7% and 10.7% with the entropy rule.
  - The two rules are within 0.005 of each other in cost on every pair; logistic is ahead on P1 and P2, entropy on P4.
  - The rule works differently on the two drafter sizes. On P1 and P2 it keeps the mean draft length near three and raises tokens per target call. On P4 it shortens drafts to under two tokens: tokens per target call fall slightly (2.081 → 1.967) and the saving comes from a third fewer draft steps.
  - M1 lowers cost on the two cross-tokenizer pairs and raises it on the same-tokenizer pair. On P1, with or without a rule, adding M1 lowers tokens per target call (2.140 → 1.939 at fixed `K = 3`) and the cost goes up.
  - The cheapest arm is the full method on P2 and P4, and LoRA + logistic rule without M1 on P1.
  - P4's untrained drafter at fixed `K = 3` has a modeled cost above 1.
- **Evidence:** `summary.json` → `arms` (per task under `arms.*.per_task`), `decision`; per-prompt counts in `artifacts/arm-*.json`. Runs: `results/runs/20261126T142508996346Z/` (P2, Git `af62d20`), `20261127T021809418137Z/` (P1, `4bb505e`), `20261127T021748338460Z/` (P4, `4bb505e`); all clean.

**5.3.4 Ceiling.** The modeled cost the LoRA drafter would reach if every round stopped right after its first rejected token, computed from the validation `K = 8` trace:

| Pair | T2 fixed `K = 3` | T2 + logistic | Ceiling | Cut by the rule | Cut at the ceiling |
| --- | --- | --- | --- | --- | --- |
| P1 | 0.547 | 0.518 | 0.463 | 5.4% | 15.4% |
| P2 | 0.644 | 0.615 | 0.549 | 4.5% | 14.7% |
| P4 | 0.813 | 0.727 | 0.644 | 10.6% | 20.7% |

- The rule captures about a third of the available saving on P1 and P2 and about half on P4 (recompute the shares before printing).
- **Caveat:** the ceiling keeps the round structure of the `K = 8` trace and needs to know the first rejection in advance, so no rule can reach it. It is a bound, not a target.
- **Evidence:** `summary.json` → `ceiling`, `decision.ceiling_cost_cut_vs_k3`; `k_policy.py` `ceiling`.

**5.3.5 What the continuation cache proposes.** Acceptance of cache proposals by the length of the matched ending, LoRA drafter:

| Pair | Cache proposes | Match length 2: rounds, acceptance | Match length 8: acceptance | Drafter rounds in the same arm: acceptance |
| --- | --- | --- | --- | --- |
| P1 | 3 tokens (fixed `K = 3` + M1) | 3,331, 31.78% | 68.30% | 27.49% |
| P1 | 8 tokens (logistic + M1) | 3,344, 17.23% | 48.70% | 30.93% |
| P2 | 3 tokens | 2,875, 30.19% | 66.44% | 28.64% |
| P2 | 8 tokens | 2,951, 14.90% | 46.84% | 31.91% |
| P4 | 3 tokens | 2,575, 29.78% | 66.26% | 37.59% |
| P4 | 8 tokens | 3,095, 14.25% | 49.70% | 53.39% |

- Two-token matches are the shortest recorded and the most common: about half of the cache rounds when the cache proposes three tokens, about six in ten when it proposes eight. They are also the least accepted; acceptance is lowest at match length 2 and highest at 8 in all six rows, though it does not rise at every step in between.
- When the cache proposes eight tokens from a two-token match, 14% to 17% of them are accepted.
- **Evidence:** `summary.json` → `arms.{T2-k3-m1,T2-logistic-m1}.cache.by_match_length`, `.cache.draft_round_acceptance`. The full table for match lengths 2 to 8 goes in Appendix B.
- **Do not claim** that a minimum match length would help: that run (block 8 of `training_notes/iteration.md`) has not been done.

**Limits to state for all of §5.3:** validation prompts only; the threshold was chosen on 80 of the 320 prompts it is reported on; no confidence intervals; one seed; modeled cost is built from counts and a step ratio measured on another GPU, and leaves out the time of the bridge, the caches and the stopping rule itself.

### 5.4 Live speed-up and adapter overhead · `BLANK`

Planned: stage 5 live sweep on `test/core` (`training_notes/training.md` §5, §7). Nothing measured for trained drafters. The thesis may not state a speed-up for T1 or T2 until this runs.

---

## Chapter 6. Discussion

Interprets Chapters 4 and 5. Every statement points back to a table in those chapters. A cause that was not tested is left out, or written as a hypothesis and labelled as one.

### 6.1 Answer to the research question · `PARTIAL`

- **Supported (three pairs, validation prompts, replay):**
  - *Acceptance at fixed `K = 3`.* LoRA (T2) gains 12.83 pp (P2), 13.83 pp (P1) and 16.55 pp (P4). The output adapter (T1) gains 4.75, 4.76 and 6.26 pp: 37%, 34% and 38% of T2's gain. The lightweight tier recovers about a third on every pair.
  - *Adapter size.* On the 68M drafter (P1, P2) the two adapters are nearly the same size (565,248 and 556,288 parameters), so size does not explain the difference there. On P4 the LoRA adapter is about six times larger (3,391,488 against 556,288), so on P4 size is not ruled out. Placement and training schedule differ on every pair (T2: all projections, 4 epochs; T1: LM head only, 2 epochs), and the runs do not separate them.
  - *Modeled cost, training-free tier.* T0 (untrained drafter, M1, entropy rule) costs 0.885 (P2), 0.924 (P1) and 0.754 (P4) of B1. The best arm costs 0.752, 0.771 and 0.657. On P4, T0 is cheaper than the LoRA drafter at fixed `K = 3` (0.772 against 0.813).
  - *What each ingredient adds to the LoRA drafter:* a stopping rule lowers cost on all three pairs; M1 lowers it on the two cross-tokenizer pairs and raises it on the same-tokenizer pair (§5.3.3).
  - The training-free module alone (M1, fixed `K = 3`, no seed cache) adds 1.55 pp of acceptance on the untrained drafter, P2, 80 prompts (§5.1).
- **Author's framing decision:** see §1.2. On acceptance, the numbers do not support "most of the gain without gradient-based training" on any pair. On modeled cost, the training-free tier recovers roughly a third (P1), under a half (P2) and about seven tenths (P4) of the best arm's saving, by drafting less. Write both as measured and let the author choose the headline.
- **Pending:** the speed-up half of the question (§5.4) and confirmation on held-out test prompts (§4.5). Modeled cost is not time: it leaves out the bridge, the caches and the stopping rule (§3.2.6).
- **Evidence:** §4.3, §4.4, §5.1, §5.3, §3.2.4 (adapter sizes).

### 6.2 What the acceptance results show · `READY`

Patterns visible in the §4.3 tables:

- **Gain by task over B1, in pp.** T2: math +17.94, code +16.66, instruction +4.07, summarization +5.15. T1: math +7.32, code +5.97, instruction +0.85, summarization +1.15. These are differences of the per-task rates in §4.3; recompute them from the counts before printing.
- **Sweep.** For T2, agreement rises with the learning rate at both checkpoints and from epoch 2 to epoch 4 at every learning rate. For T1, it rises with the learning rate at both ranks, and rank 16 is above rank 8 at every learning rate.
- **Grid edge.** The selected learning rate is the largest one tried in both tiers, so the grid did not bracket the best value. A larger learning rate was not tried.
- **Do not explain** why math and code gain more than instruction and summarization. No experiment tested a cause.
- **Across pairs (§4.2, §4.4; recompute every difference from the counts before printing):**
  - The same configuration is selected on all three pairs (T2: rank 16, lr 1e-3, epoch 4; T1: rank 16, lr 1e-2), and the sweeps have the same shape as on P2. The grid-edge remark therefore applies to all three.
  - With LoRA, instruction gains least on every pair. On the two Qwen pairs (P2, P4) math and code gain far more than instruction and summarization. On P1 the gains are more even: code gains most and summarization also gains about ten points.
  - Higher top-1 agreement goes with higher acceptance within each pair (T2 above T1 on all three). That is now three consistent pairs, still not a tested correlation.
  - P4 starts higher than P2 and gains more. Do not attribute this to drafter size alone (larger adapter, smaller batch, §3.2.4).
- **Evidence:** `tiers`, `trials` in `results/runs/20261124T052050221490Z/summary.json` (P2), `20261126T144529500687Z/summary.json` (P1), `20261126T143216954422Z/summary.json` (P4).

### 6.3 Accepted tokens, drafter calls and modeled cost · `PARTIAL`

- **Supported (P2, 80 validation prompts, §5.1):**
  - With the trained drafter, M1 leaves tokens per target call unchanged (1.824 without, 1.821 with) and removes about 20% of drafter steps (24,514 → 19,662). Modeled cost per token falls from 0.650 to 0.631.
  - With the untrained drafter, M1 raises tokens per target call from 1.512 to 1.564 and removes about 21% of drafter steps (29,686 → 23,397). Modeled cost falls from 0.785 to 0.737.
  - Training alone (B1 to T2, baseline bridge) moves modeled cost from 0.785 to 0.650.
- **Now measured, no longer only a consequence of the cost model:** a drafter step weighs 0.0623 for P2 and 0.2315 for P4 (§4.1), about 3.7 times more. At fixed `K = 3` on 320 prompts, M1 cuts the LoRA drafter's modeled cost by 3.2% on P2 (0.644 → 0.624) and by 6.7% on P4 (0.813 → 0.758), although on P4 it loses some tokens per target call (2.081 → 2.034).
- **Supported (three pairs, 320 validation prompts, §5.3):**
  - *Where drafter steps matter, drafting less pays.* On P4 the stopping rule shortens drafts to under two tokens and cuts cost by about 10.6%, twice the cut on P1 and P2, where it keeps drafts near three tokens and gains by raising tokens per target call instead.
  - *Entropy is nearly as good as the fitted rule.* The two rules differ by less than 0.005 in cost and by at most 0.01 in validation AUC on every pair. The cheap, training-free signal carries most of what the three-feature model knows.
  - *Room left.* The rule captures about a third (P1, P2) to a half (P4) of the saving at the ceiling (§5.3.4).
  - *M1 on the same-tokenizer pair.* On P1, M1 raises cost with or without a rule. The table shows the mechanism only as far as counts go: more rounds served by the cache (27.9% at fixed `K = 3`) and fewer tokens per target call. Per the plan this is reported as a finding and the bridge was not tuned.
  - *Cache proposals from short matches are weak* (§5.3.5), and the full method's low acceptance comes from them, not from the drafter: in that arm the drafter's own rounds are accepted at 31% to 53%.
- **Hypotheses, to label as such:** that P1 loses with M1 because a same-tokenizer pair has no translation problem for the bridge to solve, so the cache only displaces good drafter proposals; that a minimum match length would recover it. Neither was tested.
- **Pending:** measured time. Modeled cost counts target calls and drafter steps only and leaves out bridge, cache and stopping-rule time. The one timing on file (§5.2, October setup) put bridge time at 41% (baseline) and 28% (M1) of a draft step.
- **Evidence:** `results/runs/20261124T063633692969Z/summary.json` → `arms`; `arms`, `decision`, `ceiling` in the three stopping-rule runs (§5.3); step ratios in `results/modal/20261123T141520817523Z/smoke-{qwen_7b,vicuna_7b}.json` → `pairs`.

### 6.4 Relation to prior work · `BLANK` (needs Chapter 2)

Compare with the literature only after Chapter 2 is written from the sources. No numerical comparison with OmniDraft: the setups differ and no matched run exists.

### 6.5 Threats to validity · `READY`

Each item is true of the current evidence:

1. Validation prompts were used both to select configurations and to report acceptance; held-out test numbers are pending. The same holds for the stopping rule: its threshold was chosen on 80 of the 320 validation prompts it is reported on.
2. Validation and training prompts come from the same four dataset families; transfer to unseen task types is untested.
3. Three pairs, two drafters, two targets. The pairs differ in more than one thing at a time where it matters: P4 differs from P2 in drafter size, adapter size and training batch; P1 differs from P2 in target model as well as tokenizer. Two further pairs were not run.
4. Acceptance and modeled cost are proxies for speed. No live timing exists for the trained drafters, and modeled cost leaves out the bridge, the caches and the stopping rule.
5. Replay follows the recorded greedy trajectory of an FP16 target on an A10; a live target on other hardware may diverge (§4.1 shows 1 to 6 of 40 prompts differ even for B1).
6. Greedy decoding only; sampling-based verification is not implemented.
7. Single seed (42) for training; no variance estimate.
8. No confidence intervals for any result yet. Several differences between arms are small (the two rules differ by under 0.005 in cost).
9. The split-overlap test gate is not committed.
10. The step ratio `c` that weighs drafter steps was measured once, on 40 smoke prompts with the untrained drafters on an A10. Every modeled cost depends on it, most of all on P4.
11. The stopping rule was fitted on prompts the drafter had been trained on, where the drafter is accepted more often than on validation (by 3 to 10 points of label acceptance).
12. Search edges: the selected learning rate is the largest tried on all three pairs, and on P4 the untrained drafter's entropy threshold is the lowest tried.

---

## Chapter 7. Conclusion and future work

### 7.1 Conclusion · `PARTIAL`

Write only from §4.3, §4.4, §5.1 and §5.3. Supported statements, all on validation prompts in replay:

- Draft-side LoRA raised acceptance on all three pairs (P2 18.63% → 31.46%, P1 24.90% → 38.73%, P4 23.93% → 40.48%); the output adapter recovered about a third of that gain on each.
- Once the drafter was trained, the bridge-plus-cache module mainly reduced drafter calls rather than adding accepted tokens. That lowered modeled cost on the two cross-tokenizer pairs and raised it on the same-tokenizer pair.
- A stopping rule on the drafter's confidence lowered the LoRA drafter's modeled cost on every pair, most on the pair with the expensive drafter, and a plain entropy threshold did nearly as well as the fitted rule.
- The full method (LoRA, stopping rule, bridge) is the cheapest arm on P2 and P4, at 0.752 and 0.657 of the untrained baseline's modeled cost; on P1 the cheapest arm leaves the bridge out (0.771).
- Still limited to validation prompts and modeled cost: no test-set result and no measured speed. The answer to the research question follows the author's decision in §1.2.

### 7.2 Future work · `READY`

Everything still marked `BLANK` above, in the order of `training_notes/iteration.md` and `training_notes/training.md` §5: test replay with confidence intervals, the live sweep (speed, bridge and stopping-rule overhead), ablations, Wave 2 targets, stochastic verification, a wider learning-rate grid. Added by the iteration 5 to 7 results, each already written down as a planned step:

- A minimum match length for cache proposals and a shorter cache proposal (block 8 of `training_notes/iteration.md`), prompted by §5.3.5.
- Closing the gap to the ceiling with features that are free at inference: position in the round, the previous token's confidence, the running product of confidences (prompt 5.c of the same note).
- A stopping rule for the output adapter (T1) and joint training of drafter and rule (same note, "Not in this plan").

P1, P4 and adaptive `K` are done; remove them from the future-work list.

---

## Back matter

- **References:** see [Literature](#literature).
- **Appendix A. Reproducibility:** run table (timestamp, kernel, Git SHA, job file) for every run cited above, including the seven added to the run register on 2026-11-28; exact commands from `training_notes/iteration.md` and `training_notes/babysitter.md`. `READY`.
- **Appendix B. Full sweep and per-task tables:** from the `summary.json` files. `READY`. Add for iterations 5 to 7: the P1 and P4 sweeps (§4.4), the seven arms per task for each pair (`arms.*.per_task`), the threshold sweeps (`sweeps.*.points`), the per-task AUCs (`policy_fit.*.per_task`), the fitted rule's weights, and cache acceptance for match lengths 2 to 8 (`arms.*.cache.by_match_length`). No file names in the PDF.
- **Appendix C. Environment and pinned revisions:** `asset_plan.toml`, `summary.json` → `gpu_config.packages`, dataset revisions under `provenance.dataset_revisions`. `READY`.
- **Appendix D. Prompt templates and split slices:** `training_notes/training.md` §3. `READY`.

## Figures and tables plan

| Item | Chapter | Source | Status |
| --- | --- | --- | --- |
| Fig. system overview (drafter, bridge, verification) | 3 | draw from `first_principle_notes/vocab_bridge/pipeline.md` | to draw |
| Fig. one speculative round with rollback | 2 or 3 | `notes/psuedo_code.md` | to draw |
| Fig. oracle record-then-replay pipeline | 3 | `notes/oracle-replay.md`, `training_notes/training_phases.md` | to draw |
| Fig. training loss per configuration, P2 | 4 | heartbeat log in `results/submission-20261124T052050221490Z.json` → `run_log`, as plotted by `training/red_flag_figure.py` | data ready |
| Fig. top-1 agreement per checkpoint, P2 | 4 | `summary.json` → `trials` | data ready |
| Fig. acceptance per task, B1 vs T1 vs T2 | 4 | `summary.json` → `tiers.*.per_task` | data ready |
| Fig. tokens per target call and cache share, four arms | 5 | combo `summary.json` → `arms` | drawn (`m1_arms.svg`) |
| Fig. acceptance B1 vs T1 vs T2 on the three pairs | 4 | `tiers` in the three training summaries | data ready; the existing per-task figure covers P2 only |
| Fig. top-1 agreement per checkpoint, P1 and P4 | 4 or Appendix B | `trials` in the P1 and P4 training summaries | data ready; optional, the tables in §4.4 carry it |
| Fig. modeled cost of the seven arms, one panel per pair | 5 | `arms.*.modeled_cost_per_token` in the three stopping-rule summaries | data ready; the main figure of §5.3 |
| Fig. modeled cost against threshold percentile, per rule and pair | 5 or Appendix B | `sweeps.*.points` | data ready; optional |
| Fig. cache acceptance by match length, cache proposing 3 vs 8 tokens | 5 | `arms.{T2-k3-m1,T2-logistic-m1}.cache.by_match_length` | data ready |
| Fig. the stop decision inside one round (diagram, illustrative values) | 3 | `src/specadapt/adaptive_k.py` | to draw |
| Table of pairs, datasets, splits, hyperparameters | 3 | sources in §3.3.1 to §3.3.4 | data ready |
| Tables in Chapters 4 and 5 | 4, 5 | as listed | data ready |
| Algorithm: one SpecAdapt round | 3 | `notes/psuedo_code.md` | ready to typeset |

Figures must be regenerated from the result files by a script kept under `thesis/figures/`; do not screenshot the red-flag PNG.

## Literature

The repo records one reference. Everything else must be found, read and added by the author before it is cited.

| Key | Work | Status |
| --- | --- | --- |
| OmniDraft | Ramakrishnan et al., "OmniDraft: A Cross-vocabulary, Online Adaptive Drafter", arXiv:2507.02659 | named in `notes/idea.md`; bibliographic details and content not verified here |
| Models | `JackFram/llama-68m`, `JackFram/llama-160m`, `lmsys/vicuna-7b-v1.5`, `Qwen/Qwen2.5-7B-Instruct` | cite their papers or model cards; revisions in `asset_plan.toml` |
| Datasets | GSM8K, HumanEval, MBPP, Alpaca, XSum | cite their papers; revisions in `summary.json` → `provenance.dataset_revisions` |
| To find | original speculative decoding papers, LoRA, knowledge distillation, prior cross-vocabulary and adaptive-`K` work | `[TO ADD]` |

## Run register

| Run | What | Git | Result |
| --- | --- | --- | --- |
| `20261123T141520817523Z` (Modal) | Stage 1 live smoke, P1, P2, P4 | `8c3dea7` | `results/modal/20261123T141520817523Z/` |
| `20261123T154925641802Z` (Modal) | Test and training oracles, Qwen and Vicuna | `640c25f` | `results/modal/20261123T154925641802Z/oracle-dump/` |
| `20261124T014249246739Z` | Validation replay, 40 prompts per pair | see file | `results/submission-20261124T014249246739Z.json` |
| `20261124T050647634040Z` | P2 smoke (64 fit, 40 val) | `7004468` clean | `results/runs/20261124T050647634040Z/` |
| `20261124T052050221490Z` | P2 full: B1, T2, T1 | `f5f1767` (notes-only dirty) | `results/runs/20261124T052050221490Z/` |
| `20261124T063355273658Z` | Kaggle CPU suite, 87 tests | `1812446` | `results/submission-20261124T063355273658Z.json` |
| `20261124T063633692969Z` | P2 M1 × T2, four arms, 80 prompts | `1812446` clean | `results/runs/20261124T063633692969Z/` |
| `20261013T070257913336Z` | October P2 M1 demo, 12 prompts | see archive | `results/pair2_comparison.json` |
| `20261126T142355623513Z` | Kaggle CPU suite, 102 tests (count from the project log) | `84fa79d` | `results/submission-20261126T142355623513Z.json` |
| `20261126T142508996346Z` | P2 stopping rule: labels, fit, ceiling, sweeps, seven arms | `af62d20` clean | `results/runs/20261126T142508996346Z/` |
| `20261126T143216954422Z` | P4 full: B1, T2, T1 | `8f401c9` clean | `results/runs/20261126T143216954422Z/` |
| `20261126T144529500687Z` | P1 full: B1, T2, T1 | `28e7f85` clean | `results/runs/20261126T144529500687Z/` |
| `20261127T021620431278Z` | Kaggle CPU suite, 105 tests | `94474f5` (dirty: the iteration 7 changes, committed next as `4bb505e`) | `results/submission-20261127T021620431278Z.json` |
| `20261127T021748338460Z` | P4 stopping rule, seven arms | `4bb505e` clean | `results/runs/20261127T021748338460Z/` |
| `20261127T021809418137Z` | P1 stopping rule, seven arms | `4bb505e` clean | `results/runs/20261127T021809418137Z/` |
