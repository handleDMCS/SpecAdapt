# Thesis content tree

The plan of the thesis: the chapter tree, what goes in each chapter, the references and the open items. Built on 2026-11-28 from the mentor's review notes (`mentor_note.md`) and revised by the author the same day. Chapter 4 was re-planned on 2026-12-02: see "Chapter 4 plan" below, which is the brief for whoever rewrites that chapter. Where this file and `mentor_note.md` disagree, this file wins. The experiments are finished: the rest is writing.

## Writing rules

From the mentor (2026-11-28):

1. Short abstract, focused on the results.
2. Introduction not too long.
3. Short methodology.
4. At least 3 paragraphs per section, never one long paragraph.
5. Paragraphs, not bullet lists.
6. Every figure is explained (annotated).
7. Figures in colour, at most 3 colours each.
8. No em dash and no semicolon.

From the author's review (2026-11-28), on top of the mentor's:

9. Concise: no over-explanation, each thing said once.
10. 6 to 10 references in total, the repository included.
11. Every caption is one line. A figure's explanation goes in the text, a table's setting in the note under it.
12. Background and related work are one chapter, a brief survey of the field, shorter than Methodology.
13. No appendix. Run register, environment, revisions and full tables are in the GitHub repository, cited once.
14. Caption labels end with a full stop: "Figure 2.1. Caption", no dash.
15. No figure or table directly after another down the page: a paragraph of explanation always sits between them. Side by side is allowed.
16. Pseudo-code is a figure, listed with the figures and referenced in the text. Its inputs and outputs are rows of its legend, not separate "Input:" and "Output:" lines.
17. References are numbered by relevance to the thesis, in the order of the reference table below.

For Chapter 4 (2026-12-02), on top of the above:

18. Prerequisites first. Whatever an experiment relies on (datasets, oracle, model pairs, hardware, toolchain, shared measures, reporting conventions) is in 4.1, before the first experiment. An experiment relies on 4.1 and on earlier experiments only, never on a later one.
19. Six experiments, the same six as before, ordered from basic to advanced. Each has its own subsection and the same four parts in the same order: purpose, setup and measures, results, conclusion.
20. Every measure is defined by a displayed formula with its symbol legend (the cheat-sheet format of the `thesis-pdf` skill), at the place where it is first used, and only once. In Chapter 4 this overrides the skill's "display only the equations the thesis uses later".
21. A conclusion states only what its own tables show, with its scope (which pairs, how many prompts, live or replay). A cause that was not tested is labelled a hypothesis or left out.
22. The re-plan moves text. It does not cut it: every table, figure, number and caveat of the chapter as it stood on 2026-12-02 is kept.

## The tree

```
1. Introduction
   1.1 Problem statement
   1.2 Related research
   1.3 Objectives and scope
   1.4 Contributions
   1.5 Thesis structure
2. Background and related work
   2.1 Speculative decoding
   2.2 Cross-tokenizer
   2.3 N-gram caches
   2.4 Distillation and low-rank adaptation
   2.5 Adaptive draft length
   2.6 Related work and the position of this thesis
3. Methodology
   3.1 Overview and configurations
   3.2 Vocabulary bridge and continuation caches
   3.3 Logit alignment
   3.4 Adaptive draft length
4. Experiments and results
   4.1 Experimental setup
       4.1.1 Datasets
       4.1.2 The oracle: a static replay of the target
       4.1.3 Model pairs and configurations
       4.1.4 Infrastructure and toolchain
       4.1.5 Measures and conventions
   4.2 Experiments
       4.2.1 Experiment 1: live pilot of the bridge
       4.2.2 Experiment 2: live check of the three pairs
       4.2.3 Experiment 3: untrained baseline
       4.2.4 Experiment 4: logit alignment
       4.2.5 Experiment 5: the bridge with a trained drafter
       4.2.6 Experiment 6: adaptive draft length and the full method
   4.3 Answer to the research question
5. Conclusion
   5.1 Contributions of the thesis
   5.2 Limitations
   5.3 Future work (2 short paragraphs)
```

## Chapter plan

| Node | Holds |
| --- | --- |
| 1.1 | Why decoding is slow, what speculative decoding offers, and the central problem (author, 2026-11-30): the drafter comes from another model family, so it is incompatible with the target in vocabulary and in preferences, and the thesis attaches a draft adapter to fix it. Section headings in Chapter 1 have at most three words (author, 2026-11-30). |
| 1.2 | The three families of Chapter 2 and the gap, no numbers. |
| 1.3 | The objective (attach a draft adapter to a drafter from another family, adapter figure), the design constraint (target fixed, draft side only), the research question as plain text (no italics, no quote block), the scope. |
| 1.4 | The contributions, as paragraphs. |
| 1.5 | One paragraph per chapter, Chapter 4 included (author, 2026-11-30). The Chapter 4 paragraph follows the new layout: setup, six experiments from basic to advanced, answer (2026-12-02). |
| 2.1 | Short (author, 2026-11-29: "we shouldn't talk too long about speculative decoding"). One greedy round and why the output is the target's own (round figure), the colour convention, and our counted measures: acceptance (block, not per token, with the one conversion α = 0.6 → 39% at K = 3) and modeled cost per token. The cost model itself is in 2.5. |
| 2.2 to 2.5 | Prior techniques that motivate draft-side adaptation, each in its general form (revised 2026-11-29). 2.2 "Cross-tokenizer" (renamed 2026-11-30): what a tokenizer is, why different vocabularies break speculative decoding (tokenizer figure), then cross-tokenizer decoding: the string-level bridge of Timor et al. (can lose to plain decoding, leaving open bottlenecks) and OmniDraft in one sentence. 2.3: prompt lookup (Spec-Bench numbers) and OmniDraft's cross-vocabulary n-gram cache, with OmniDraft's overview figure cropped to the cache (author, 2026-11-30). 2.4: knowledge distillation on the teacher's greedy answers, OmniDraft's online distillation, LoRA with its equation (moved here from 3.3), folding without latency. 2.5: Leviathan et al.'s expected tokens per round and best K, entropy (equation), AdaEDL, OmniDraft's trained stopping head. |
| 2.6 | The survey's taxonomy (target-only, EAGLE, separate drafter with Spec-Bench's baseline), the requirements table, OmniDraft as the closest work (it combines three of the techniques above, one acceptance table), and the position of the thesis. |
| 3.1 to 3.4 | The method only: round flow, configurations table, bridge and caches with the pseudo-code figure, the two adapters, the two stopping rules. |
| 4.1 | Everything the experiments rely on and nothing that is measured: the datasets and prompt sets, the oracle (defined before any use, as important as the data layout, author, 2026-11-28), the three pairs and the configurations, the hardware and toolchain, the shared measures and the reporting conventions. Detail in "Chapter 4 plan". |
| 4.2 | A one-table roadmap of the six experiments, then the experiments from basic to advanced, each as purpose, setup and measures, results, conclusion. The protocol of an experiment (training grid, selection, stopping-rule stages, ceiling) and its own measures sit inside that experiment, next to its results. Detail in "Chapter 4 plan". |
| 4.3 | The answer to the research question, read both ways (acceptance, modeled cost), and the relation to Chapter 2. |
| 5.1 to 5.3 | What was shown, the limits of the evidence (incl. the unmeasured run-time cost of the bridge and the rule), the two paragraphs of future work. |

## Chapter 4 plan (2026-12-02)

The brief for rewriting `thesis/src/chapters/4-experiments.typ`. It is a reorganisation: same facts, same six experiments, new order. "Current" below means the chapter file as it stood on 2026-12-02 (sections 4.1 Datasets, 4.2 The oracle, 4.3 Model pairs and training, 4.4 Measures, 4.5 Results).

### What was wrong with the order

The current chapter describes every protocol in 4.3 and 4.4 and every result in 4.5. A reader meets top-1 agreement, the five stages of the stopping-rule job, the ceiling and the AUC several pages before the first number they apply to, and three different experiments share one results subsection (4.5.1). The new order fixes this in two moves. Shared prerequisites go first and are stated once (4.1). Everything that belongs to one experiment, its protocol, its measures, its tables and its conclusion, sits together in that experiment (4.2.x).

### The four parts of every experiment

Each experiment is one subsection with four parts, in this order, each opening with its name as a bold run-in word followed by ordinary paragraphs (no fourth-level headings, no lists):

1. **Purpose.** One short paragraph: the question the experiment answers, why it is asked now (what the earlier experiments leave open), and what later experiments take from it.
2. **Setup and measures.** Pairs, prompts, live or replay, the configurations by their names in the configurations table of Chapter 3, what is varied and what is held fixed, and how anything is selected. Then every measure that is new in this experiment, as a displayed formula with its legend. The setup must be complete enough to repeat the experiment without reading another section, apart from 4.1.
3. **Results.** The existing tables and figures, each read in the text, in the current wording wherever it still fits.
4. **Conclusion.** Two to four sentences. The first answers the purpose question. Then the scope and the limit of the evidence, and what the next experiment takes from it. Only what the tables above it show (rule 21).

### Where the current text goes

| Current location | Content | New location |
| --- | --- | --- |
| Chapter opening | paragraph announcing the sections | chapter opening, rewritten for the new layout (4.1 setup, 4.2 six experiments, 4.3 answer), text only |
| Chapter opening | pipeline figure (`fig:pipeline`) and its reading | 4.1.4 |
| 4.1 | all four paragraphs, `tab:formats`, `tab:splits` | 4.1.1, unchanged |
| 4.2 | all four paragraphs, `fig:oracle` | 4.1.2, unchanged apart from its two pointers, which now name Experiment 1 (the 90%) and Experiment 2 (the validity check) |
| 4.3 ¶1 | the three pairs, `tab:pairs` | 4.1.3 |
| 4.3 ¶2 to ¶6 | top-1 agreement and `eq:top1`, `tab:grid`, `tab:training`, `tab:adapters`, run times, the "same prompts choose and report" caveat | Experiment 4, setup and measures |
| 4.3 ¶7 to ¶9 | the five stages of the stopping-rule job, the ceiling, the threshold choice, its two consequences | Experiment 6, setup and measures |
| 4.4 ¶1 | the shared measures, why acceptance alone can mislead | 4.1.5. The three values of the step ratio move to Experiment 2, where they are measured |
| 4.4 ¶2 | mean draft length, share of rounds served by the cache, AUC | share of rounds served by the cache: Experiment 5. Mean draft length and AUC: Experiment 6. Each now with a formula |
| 4.4 ¶3 | resources, cost, pinned versions, test suite, repository | 4.1.4 |
| 4.5 opening | "unless stated otherwise" conventions | 4.1.5 |
| 4.5.1 ¶1, ¶2 | live check, `tab:stage1`, answers that differed, replay against live | Experiment 2 |
| 4.5.1 ¶3 | untrained baseline, `tab:b1-task` | Experiment 3 |
| 4.5.1 ¶4 | early demonstration, `tab:october`, the 512-token replay check | Experiment 1 |
| 4.5.2 | all of it: `fig:acceptance-pairs`, `tab:alignment-headline`, `fig:acceptance-task`, `tab:gains`, `fig:top1` | Experiment 4, results and conclusion |
| 4.5.3 | all of it: `tab:m1-arms`, `fig:m1-arms`, the hypothesis | Experiment 5 |
| 4.5.4 | all of it: `tab:k-auc`, `fig:k-arms`, `tab:k-arms-p1`, `-p2`, `-p4`, `tab:k-ceiling`, `fig:cache-match`, `tab:k-cache` | Experiment 6, results and conclusion |
| 4.5.5 | answer to the research question, relation to Chapter 2 | 4.3 |

Nothing is dropped: 8 figures, 18 tables and `eq:top1` all reappear. New material is limited to one roadmap table (4.2 opening), the formulas listed below, and the purpose and conclusion paragraphs. Most conclusion sentences already exist in the current text and only move to the end of their experiment.

### 4.1 Experimental setup

A two-sentence opening says that this section holds what every experiment relies on and that nothing in it is a result.

- **4.1.1 Datasets.** As the current 4.1. The sentence on answer lengths (54,075 tokens for the Qwen target against 46,349 for Vicuna on the validation prompts) stays here and is the one place it is said.
- **4.1.2 The oracle.** As the current 4.2, hardware motivation included (author, 2026-11-28). Its "about 90%" keeps the words "running time of the job on the T4" and points forward to Experiment 1. Its last sentence points forward to Experiment 2. These are two of the four forward pointers the chapter is allowed (see the checks).
- **4.1.3 Model pairs and configurations.** The three pairs and what each comparison changes (`tab:pairs`), the models and the primary pair, and how far the pairs can be compared: P2 and P4 are scored on the same answers, P1 on other and shorter ones, so P1 is not comparable with them token for token. That remark is currently made in the baseline paragraph. It is made here once and the experiments refer to it. The configurations are those of the table in Chapter 3 and are not re-listed.
- **4.1.4 Infrastructure and toolchain.** The pipeline figure and its reading (which step runs the 7B target, which run the drafter alone, the held-back test set). Then the resources paragraph of the current 4.4: paid GPUs only for recording, 16-bit greedy answers of at most 256 tokens, recorded cost 3.52 US dollars, everything else on the free T4, exact versions pinned, provenance in every result, 105 tests passing before the last experiments, the repository cited. The hardware itself is described in 4.1.2 and is not repeated. One sentence may name the main pinned packages (in pack E3 and E4). The full environment stays in the repository (rule 13).
- **4.1.5 Measures and conventions.** Three paragraphs. First, the three shared measures by reference to their equations in Chapter 2 (acceptance, tokens per target call, modeled cost per token), not displayed again (rule 9), with the pooling convention (counts are summed over all prompts before dividing) and the statement that the step ratio is measured per pair in Experiment 2. Second, the two derived quantities every later table uses, as formula F1, with the reading rule that already exists: acceptance misleads when configurations propose different numbers of tokens, so such configurations are compared by tokens per target call and modeled cost. Third, the conventions of the current 4.5 opening (replay, 320 validation prompts, greedy, three guesses, at most 256 tokens, no test-set result, no measured speed, identical answers within a pair), with the two stated exceptions: Experiments 1 and 2 are live runs.

The build counts paragraphs per second-level section, so 4.1 passes rule 4 as a whole. A subsection aims for three paragraphs by splitting what it has and is left at two rather than padded.

### 4.2 Experiments: opening and roadmap

One paragraph says how the six experiments are ordered (by scale and by the number of modules involved) and that each uses only what the earlier ones established. Then the roadmap, a new table (`tab:experiments`), with this content:

| No. | Experiment | Question | Pairs | Prompts | Mode | Takes from |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Live pilot of the bridge | Does the full bridge help a live cross-tokenizer run, and can a replay stand in for it? | P2 | 12 maths test prompts | live, 4-bit target on the T4, plus two replays | nothing |
| 2 | Live check of the three pairs | Are the untrained pairs usable, what does a drafter step cost, and does replay agree with live? | P1, P2, P4 | 40 smoke prompts | live, 16-bit target on the A10, plus replay | nothing |
| 3 | Untrained baseline | Where does each pair start? | P1, P2, P4 | 320 validation | replay | 2: replay validity |
| 4 | Logit alignment | How much does each adapter raise acceptance? | P1, P2, P4 | 1,440 training, 320 validation | replay | 3: the baseline |
| 5 | The bridge with a trained drafter | Does the bridge still help once the drafter is trained? | P2 | 80 validation | replay | 2: step ratio. 4: the LoRA drafter |
| 6 | Adaptive draft length and the full method | Does a stopping rule lower the cost, and which configuration is cheapest? | P1, P2, P4 | 720 training for labels, 320 validation | replay | 2, 4 and 5 |

Why this order counts as basic to advanced: one pair and 12 prompts with no training, then three pairs live with no adaptation, then the same pairs at full scale in replay, then one trained module, then two modules together, then all three. The two live experiments come first, so everything in replay comes after the evidence that replay is valid.

### Experiment 1: live pilot of the bridge

- **Purpose.** The first, small test of the idea, before the pipeline existed: on a pair with different tokenizers, does the full bridge with its caches beat the simple text bridge in a live run, with a measured speed? Its second question prepares 4.1.2 in practice: does a replay of recorded answers reproduce the live counts, and how much job time does it save?
- **Setup.** Pair P2, untrained drafter, 12 maths test prompts, 4-bit target on a T4, live, three guesses per round, at most 128 tokens, seed cache from 16 training questions. Two arms: simple bridge, full bridge with seed cache. Replay check: the same 12 prompts with at most 512 tokens, one live run and two replays. State once that this setup differs from all later experiments (precision, prompts, token limit, seed cache), so its numbers are never set beside theirs.
- **Measures.** Acceptance (Chapter 2). Generation speed, in words: generated tokens divided by decoding seconds. Bridge time as a share of one draft step, in words: bridge time per round divided by the time of one drafter step. The paired gain with its interval, formula F2. The cut in job time, inline: one minus replay job time over live job time.
- **Results.** `tab:october` and the current paragraph.
- **Conclusion may state.** The full bridge raised acceptance from 21.88% to 23.82% (mean paired gain 1.92 pp, 95% interval 0.73 to 3.15) and generation speed by about 5% (8.94 to 9.36 tokens per second, one run each, no interval on speed), with all 12 answers identical to the target alone. The bridge took 41% (simple) and 28% (full) of a draft step. Replay reproduced the 3,423 recorded tokens with acceptance 27.89% against 27.87% live, and the job on the T4 ran in about a tenth of the time. Scope: one pair, one task, 12 prompts, a 4-bit target. It is the only measured speed in the thesis.
- **Hands on.** The reason to record the target once and replay it, and the reason to test at scale.
- **Evidence.** Pack E1. See W1 and W2 below.

### Experiment 2: live check of the three pairs

- **Purpose.** Before any training: are the untrained drafters usable on all three pairs, how expensive is a drafter step relative to a target step, does live speculative decoding reproduce the target's own answers, and does replay give the same acceptance as the live run?
- **Setup.** P1, P2, P4, untrained drafters (B1), the 40 smoke prompts, 16-bit targets on an A10, live, three guesses per round. The target alone is run on the same prompts as the reference. Then the same prompts are replayed against the recorded answers.
- **Measures.** Live acceptance (Chapter 2). The step ratio, formula F3: this is where the value of c used by every later modeled cost is measured. Output match, in words: prompts whose speculative answer equals the target-alone answer token for token, out of 40. Replay against live, inline: the absolute difference of the two acceptances, with the limit of half a percentage point set in advance.
- **Results.** `tab:stage1`, and the current paragraphs on the answers that differed and on the agreement of replay with live.
- **Conclusion may state.** The untrained drafters are usable: about a quarter of proposals accepted on P1 and P4, a fifth on P2. A drafter step costs 0.0575 (P1), 0.0623 (P2) and 0.2315 (P4) of a target step, bridge time included. Replay acceptance agreed with live acceptance within half a point on all three pairs, as recorded in the project log. Live answers differed from the target alone on 1, 6 and 4 of 40 prompts, short of the 99% requirement, so exact agreement of a live run is not established and is carried to the limitations. Limit: the step ratio is one measurement on 40 prompts with untrained drafters on an A10.
- **Hands on.** The three values of c, and replay as the measuring instrument for Experiments 3 to 6.
- **Evidence.** Pack E2. The replay-against-live gaps exist only in the project log (Open items).

### Experiment 3: untrained baseline

- **Purpose.** The starting point of each pair at full scale: how often is an untrained drafter's proposal accepted, per pair and per task? Every later gain and every relative cost is measured against this row.
- **Setup.** P1, P2, P4, configuration B1, replay on the 320 validation prompts, three guesses per round, 80 prompts per task.
- **Measures.** Acceptance, overall and restricted to the prompts of one task. No new formula.
- **Results.** `tab:b1-task` and the current paragraph, minus the comparability remark that moved to 4.1.3.
- **Conclusion may state.** Without adaptation, 24.90% (P1), 18.63% (P2) and 23.93% (P4) of proposals are accepted. P2, the small drafter with a different tokenizer, is lowest overall and on every task. Code is the hardest task on all three pairs. Limit: validation prompts, replay, one configuration.
- **Hands on.** The reference for the gain and the relative cost of F1.
- **Evidence.** Pack E3 and E4, rows B1.

### Experiment 4: logit alignment

- **Purpose.** The first trained module: how much does each of the two adapters (output adapter T1, LoRA T2) raise acceptance over the baseline, on which tasks, and is the cheap selection score a fair guide to acceptance?
- **Setup.** The current 4.3 ¶2 to ¶6, moved here whole: the same grid on every pair (`tab:grid`), the shared recipe (`tab:training`), selection by top-1 agreement on the validation answers, folding and replay on the same 320 validation prompts, adapter sizes and the folding check (`tab:adapters`), run times, and the plain statement that the same validation prompts choose the setting and report the result while the test prompts stay untouched.
- **Measures.** Top-1 agreement, the existing `eq:top1`, with its legend corrected (W3). The gain in percentage points from F1. The folding check stays inline: the largest absolute difference between the outputs of the folded and the unfolded drafter, with the limit of 0.001.
- **Results.** The current 4.5.2 in its order: three pairs (`fig:acceptance-pairs`, `tab:alignment-headline`), per task (`fig:acceptance-task`, `tab:gains`), the sweep (`fig:top1`).
- **Conclusion may state.** Both adapters raise acceptance on every pair and every task. LoRA gains 13.83, 12.83 and 16.55 pp (P1, P2, P4), the output adapter 4.76, 4.75 and 6.26 pp, so LoRA gains 2.6 to 2.9 times as much. Gains are concentrated in maths and code on the two Qwen pairs and more even on P1, and instruction following gains least with LoRA on every pair. The same setting wins on all three pairs and it is the largest learning rate tried, so these are the best of the settings tried. The adapter with the higher top-1 agreement also has the higher acceptance on every pair, a consistent pattern over two adapters and three pairs, not a demonstrated correlation. Limits: selection and report on the same validation prompts, one seed, no test-set result, no speed. P4's larger gain is not attributed to drafter size, since its adapter is six times larger and its batch smaller. Why tasks differ was not tested.
- **Hands on.** The LoRA drafter used in Experiments 5 and 6.
- **Evidence.** Pack E3 and E4.

### Experiment 5: the bridge with a trained drafter

- **Purpose.** Experiment 1 showed the bridge helping an untrained drafter. Does it help in the same way once the drafter is trained, or do the two modules compete?
- **Setup.** P2 only, replay on 80 validation prompts (the first 20 of each task), three guesses per round, no seed cache. Four arms: untrained and LoRA drafter, each with the simple bridge and with the full bridge. All four produce the same 14,976 tokens. Modeled cost uses the P2 step ratio from Experiment 2.
- **Measures.** Tokens per target call and modeled cost (Chapter 2), drafter steps as a count, and the share of rounds served by the cache, formula F4.
- **Results.** `tab:m1-arms`, `fig:m1-arms`, the current three paragraphs, the hypothesis kept and labelled as one.
- **Conclusion may state.** With the untrained drafter the bridge helps on both fronts: acceptance +1.55 pp, tokens per target call 1.512 to 1.564, drafter steps down 21%, modeled cost 0.785 to 0.737. With the LoRA drafter it leaves tokens per target call unchanged (1.824 against 1.821) and still removes 20% of drafter steps, so modeled cost falls less (0.650 to 0.631): it saves drafter work, not target work. Training alone lowers the cost more than the bridge does (0.785 to 0.650). Limits: one pair, 80 prompts, no confidence interval, counts only. The competition between cache and trained drafter is a hypothesis.
- **Hands on.** The question Experiment 6 settles at full scale and on all pairs. The sentence that the LoRA half "was confirmed later on all 320 prompts" becomes a half-sentence pointer here, and the confirmation itself is stated in Experiment 6, where its table is.
- **Evidence.** Pack E5.

### Experiment 6: adaptive draft length and the full method

- **Purpose.** The last module and everything together: can a stopping rule on the drafter's confidence lower the cost of the LoRA drafter, is a fitted rule better than a plain entropy threshold, how far is either from the best a rule could do, and which of the seven configurations is cheapest on each pair?
- **Setup.** The current 4.3 ¶7 to ¶9, moved here whole and kept in the order of the job's five stages: the two gates that reproduce the training run's counts, the labels (LoRA drafter alone, eight guesses, 720 training prompts and the 320 validation prompts, rule fitted on training labels only), the ceiling, the threshold choice (five percentiles of the rule's own score, 80-prompt validation subset, lowest modeled cost wins, the untrained drafter's thresholds from its own labels on 80 training prompts), and the seven configurations on all 320 validation prompts. Then the two consequences, as now: the 80 threshold prompts are among the 320 reported, and the rule is fitted on prompts the drafter was trained on. The chosen thresholds may be given in one sentence or a table note (pack E6): they are part of the setup and are not in the current text.
- **Measures.** AUC, formula F5. Mean draft length, formula F6. The ceiling and the share of the gap closed, formula F7. The cut in modeled cost against three fixed guesses, inline. The acceptance of cache proposals by match length is acceptance restricted to the cache rounds of one match length, in words. Tokens per target call, modeled cost and relative cost are already defined.
- **Results.** The current 4.5.4 in its order: rule quality (`tab:k-auc`), the seven configurations (`fig:k-arms`, the three tables, the three bold finding sentences as they are), the ceiling (`tab:k-ceiling`), the cache proposals (`fig:cache-match`, `tab:k-cache`). The statement that the bridge leaves the LoRA drafter's tokens per target call unchanged on all 320 prompts of P2 (1.841 with and without, drafter steps 87,607 to 69,865, cost 0.644 to 0.624) is made here, as the confirmation of Experiment 5.
- **Conclusion may state.** A stopping rule lowers the LoRA drafter's modeled cost on every pair: by 5.4%, 4.5% and 10.6% with the logistic rule and 4.7%, 3.8% and 10.7% with the entropy rule (P1, P2, P4). The two rules are within 0.005 in cost and 0.01 in validation AUC, so plain entropy carries most of the information. The rule closes about a third of the gap to the ceiling on P1 and P2 and about half on P4, and the ceiling is a bound no rule can reach. The bridge lowers the cost where the tokenizers differ (P2, P4) and raises it where they are shared (P1). The full method is the cheapest configuration on P2 and P4, at 0.752 and 0.657 of the baseline's cost, and on P1 the cheapest is the LoRA drafter with the logistic rule and no bridge, at 0.771. Cache proposals built on two-token matches are the most common and the least accepted. Limits: validation prompts in replay, thresholds chosen on 80 of the 320 reported prompts, one seed, no confidence intervals, and a modeled cost that leaves out the time of the bridge, the caches and the rule and rests on a step ratio measured once. Why the bridge hurts on P1 is a hypothesis.
- **Hands on.** The two readings that 4.3 puts side by side.
- **Evidence.** Pack E6. See W4, W6, W7 and W8.

### 4.3 Answer to the research question

The current 4.5.5, three paragraphs, unchanged in content: the acceptance reading, the modeled-cost reading with its weaker footing, and the relation to Chapter 2 under the rules for numbers from other papers. Two shares carry the answer and are now defined: the share of LoRA's gain reached by the output adapter (inline, a ratio of two gains) and the share of the cheapest configuration's saving reached by the training-free tier, formula F8. Evidence: pack 4.3. See W5.

### Formulas to add

Written in the template's `#formula(...)` form. Symbols follow the two equations of Chapter 2 (A accepted, P proposed, G generated tokens, R rounds, S drafter steps, c step ratio). Check each legend against the code named beside it before typesetting, and keep every legend line to one line.

**F1, in 4.1.5.** Gain and relative cost. Code: `training/kaggle/train_pair.py` (`t2_gain_pp`), `training/kaggle/k_policy.py` (`cost_vs_b1_k3`).

```typst
#formula([$ Delta = a - a_"B1" #h(3em) rho = C / C_"B1" $ <eq:relative>],
  ($a$, [acceptance of a configuration, in percent]),
  ($a_"B1"$, [acceptance of the untrained baseline B1, same pair and prompts]),
  ($Delta$, [gain in acceptance, in percentage points (pp)]),
  ($C$, [modeled cost per token of a configuration]),
  ($C_"B1"$, [modeled cost per token of B1, same pair and prompts]),
  ($rho$, [relative cost, below 1 when cheaper than B1]),
)
```

**F2, in Experiment 1.** Paired gain. Code: `src/demo/compare_demo.py`. The interval is the 2.5th and 97.5th percentiles of the mean over resamples of the 12 prompts with replacement. Read the number of resamples from the archived run configuration before printing it.

```typst
#formula([$ overline(Delta) = 1 / n sum_(i = 1)^n (a_i^"full" - a_i^"simple") $ <eq:paired-gain>],
  ($n$, [prompts, 12 in this experiment]),
  ($a_i^"full"$, [acceptance on prompt $i$ with the full bridge and seed cache]),
  ($a_i^"simple"$, [acceptance on prompt $i$ with the simple bridge]),
  ($overline(Delta)$, [mean paired gain, in pp, with a bootstrap interval over prompts]),
)
```

**F3, in Experiment 2.** Step ratio. Code: `modal/stage1_smoke.py`.

```typst
#formula([$ c = t_"draft" / t_"target" $ <eq:step-ratio>],
  ($t_"draft"$, [seconds per drafter step, bridge time included, B1 on the 40 prompts]),
  ($t_"target"$, [seconds per target step, target alone on the same prompts]),
  ($c$, [step ratio, the weight of a drafter step in the modeled cost]),
)
```

**F4, in Experiment 5.** Share of rounds served by the cache. Code: `training/kaggle/m1_combo.py` (`rates`).

```typst
#formula([$ "share of rounds served by the cache" = R_"cache" / R $ <eq:cache-share>],
  ($R_"cache"$, [rounds whose proposal came from the continuation cache]),
  ($R$, [rounds, each one call of the target]),
)
```

**F5, in Experiment 6.** AUC, the Mann-Whitney form with ties counted half. Code: `src/specadapt/adaptive_k.py` (`auc`), scores in `training/kaggle/k_policy.py`.

```typst
#formula([$ "AUC" = 1 / (N_+ N_-) sum_(i in cal(L)_+) sum_(j in cal(L)_-) (bb(1)[s_i > s_j] + 1 / 2 thin bb(1)[s_i = s_j]) $ <eq:auc>],
  ($s$, [the rule's score of a labelled guess: $-H$ for entropy, the estimated chance for logistic]),
  ($cal(L)_+$, [labelled guesses that were accepted, $N_+$ of them]),
  ($cal(L)_-$, [labelled guesses that were rejected, $N_-$ of them]),
  ($bb(1)[dot]$, [1 if the condition holds, 0 otherwise]),
  ([AUC], [0.5 for a random ranking, 1 when every accepted guess outranks every rejected one]),
)
```

**F6, in Experiment 6.** Mean draft length. Code: `training/kaggle/m1_combo.py` (`rates`, `mean_k`). See W7 for D.

```typst
#formula([$ overline(K) = D / (R - R_"cache") $ <eq:mean-k>],
  ($D$, [tokens drafted by the drafter]),
  ($R$, [rounds, each one call of the target]),
  ($R_"cache"$, [rounds served by the cache, in which the drafter is not called]),
)
```

**F7, in Experiment 6.** Ceiling and share of the gap closed. Code: `training/kaggle/k_policy.py` (`ceiling`).

```typst
#formula([$ C_"ceil" = (R_8 + c dot S_"stop") / G #h(3em) "gap closed" = (C_3 - C_"rule") / (C_3 - C_"ceil") $ <eq:ceiling>],
  ($R_8$, [rounds of the eight-guess replay of the LoRA drafter]),
  ($S_"stop"$, [its drafter steps, counted in each round only up to the first rejection]),
  ($G$, [tokens generated in the answers]),
  ($c$, [step ratio of the pair]),
  ($C_3$, [modeled cost of the LoRA drafter with three fixed guesses]),
  ($C_"rule"$, [modeled cost of the LoRA drafter with the stopping rule]),
)
```

**F8, in 4.3.** Share of the saving recovered without training.

```typst
#formula([$ "share recovered" = (1 - rho_"T0") / (1 - rho_"best") $ <eq:recovered>],
  ($rho_"T0"$, [relative cost of the training-free tier T0]),
  ($rho_"best"$, [relative cost of the cheapest configuration of the same pair]),
)
```

Inline, not displayed: generation speed, bridge share of a draft step, cut in job time, output match, the replay-against-live difference, the folding check, the threshold choice (the candidate with the lowest modeled cost on the 80-prompt subset), the percentage cut against three fixed guesses, and the ratio of the two adapters' gains.

### Wording to tighten

Found on 2026-12-02 when the numbers of the chapter were re-read against the result files. Every results table of the current chapter matches its file. Eight points remain, where a sentence says slightly more or slightly less than the data:

- **W1, Experiment 1.** "Two replays up to 512 tokens reproduced all 3,423 recorded tokens, with replay acceptance (27.89%) matching live acceptance (27.87%)." True, but in that 512-token run the live decoder departed from the target-alone answer on one of the 12 prompts (11 of 12 identical, 3,424 tokens against the 3,423 recorded), which is why the two acceptances are close and not equal. Say so in a clause, and keep the "12 / 12" of `tab:october` tied to the 128-token runs.
- **W2, 4.1.2 and Experiment 1.** The "about 90%" is the job's own running time on the T4 (807 s live, 80 s and 71 s for the two replays). Keep "running time of the job". The saving seen from submitting the job to getting the result is smaller and unstable, and is not claimed.
- **W3, Experiment 4.** The legend of `eq:top1` calls T "tokens in the target's recorded answers". T is counted in the drafter's own tokenization of the answers: 62,972 for P2 and P4 and 46,387 for P1, not the 54,075 and 46,349 of 4.1.1. Word the legend so the two counts cannot be confused.
- **W4, Experiment 6.** "On P1 ... more than a quarter of the rounds are served by the cache" holds with three fixed guesses (27.9%) and not with the logistic rule (23.2%). Give both, or write "about a quarter".
- **W5, 4.3.** T0's "tokens per target call stay close to the baseline's" holds on P1 (1.745 to 1.742) and P2 (1.510 to 1.534). On P4 they fall by 6.5% (1.652 to 1.546). Say that P4 loses some.
- **W6, Experiment 6.** "The drafter's own proposals are accepted far more often" is true of the configuration where the cache proposes eight tokens (drafter rounds 31% to 53%, two-token matches 14% to 17%). With three-token proposals, two-token matches are accepted slightly more often than drafter rounds on P1 and P2. Keep the sentence tied to the eight-token case, as its context already implies.
- **W7, Experiment 6.** Mean draft length divides drafted tokens by drafter rounds. Drafted tokens are not the drafter steps S of the cost formula (P2 baseline: 107,433 tokens against 107,338 steps). Read `src/specadapt/decoding.py` for the reason before wording the legend of F6, and do not reuse the symbol S.
- **W8, Experiment 6.** On P4 the untrained drafter's entropy threshold is the lowest of the five tried (mean draft length 1.03, about one token per round), so that search stopped at the edge of its grid, like the learning rate in Experiment 4. One clause in the setup or the conclusion.

### Checks before the chapter is done

1. **Nothing lost.** Every label of the current chapter still exists (8 figures, 18 tables, `eq:top1`), and every number of the current file still occurs in the new one: extract the numeric tokens of both files and confirm the old set is contained in the new. The only numbers allowed to change wording are those of W1 to W8.
2. **Linear.** No experiment uses a quantity defined later. The chapter has exactly four forward pointers: 4.1.2 to Experiment 1, 4.1.2 to Experiment 2, 4.1.5 to Experiment 2 (the values of c), Experiment 5 to Experiment 6.
3. **Same template.** All six experiments have the four parts, in order, under the same four run-in words.
4. **Every measure has its formula.** F1 to F8 are in place with legends, each measure is defined once, and no table column is left without a definition in the text before it.
5. **Grounded.** Each conclusion sentence can be pointed to a cell of a table in the same experiment or to its evidence pack. Hypotheses are labelled.
6. **References from outside the chapter.** Chapter 3 points at the old `sec:res-baseline` (the early demonstration: now Experiment 1) and `sec:training` (now Experiment 4), a table note in Chapter 2 points at `sec:training`, Chapter 5 points at `sec:answer`, and the Chapter 4 paragraph of 1.5 describes the old order. Keep or re-point the labels and rewrite that paragraph.
7. **Build.** The `thesis-pdf` build passes its checks (captions, stacked figures, paragraphs per section, page fill). The chapter may grow by two to three pages. Nothing is cut elsewhere to make room.
8. **Overleaf.** The LaTeX mirror is not touched by this task. It is synced only when the author asks.

### Evidence packs

Extracted by script from the result files on 2026-12-02, for fact-checking the rewritten chapter. `results/` is git-ignored and exists on the author's machine. Where a pack and the thesis disagree, re-open the file named in the pack. Percentages and costs are rounded here to more digits than the thesis prints.

#### Pack E1. Live pilot of the bridge

Files: `results/pair2_comparison.json` (12 prompts, 128 tokens) and `results/oracle_runtime_comparison.json` (same 12 prompts, 512 tokens, live against two replays). Prose record: `notes/oracle-replay.md`, "Validation and runtime comparison".

| Key (`baseline.*` / `m1.*`) | Simple bridge | Full bridge with seed cache |
| --- | --- | --- |
| `accepted` | 580 | 623 |
| `proposed` | 2,651 | 2,615 |
| `acceptance_rate` | 21.88% | 23.82% |
| `mean_prompt_acceptance` | 22.27% | 24.19% |
| `generated_tokens` | 1,536 | 1,536 |
| `seconds` | 171.87 | 164.06 |
| `tokens_per_second` | 8.937 | 9.362 |
| `cache_rounds` | 0 | 317 |
| `exact_matches` | 12 / 12 | 12 / 12 |
| `bridge_ms_per_round` | 1.2489 | 0.8749 |
| `draft_ms_per_step` | 3.0487 | 3.1066 |
| `bridge_fraction_of_draft_step` | 40.96% | 28.16% |

- `paired_mean_acceptance_gain_pp` = 1.920 (the difference of the two `mean_prompt_acceptance` values, a mean over prompts, not the pooled 23.82 − 21.88 = 1.94), `paired_bootstrap_95_ci_pp` = [0.729, 3.153], `throughput_ratio_m1_over_baseline` = 1.0476.
- Bridge share of a draft step = `bridge_ms_per_round` ÷ `draft_ms_per_step`: 0.4096 and 0.2816.

| `measurements[]` | Job seconds on the T4 (`submission_seconds`) | Decoding seconds | Acceptance | Generated tokens | Models loaded | Cut in job time |
| --- | --- | --- | --- | --- | --- | --- |
| full | 807.0 | 571.2 | 27.87% | 3,424 | qwen_7b, llama_68m | reference |
| replay1 | 80.2 | 12.6 | 27.89% | 3,423 | llama_68m | 90.06% |
| replay2 | 71.4 | 12.6 | 27.89% | 3,423 | llama_68m | 91.15% |

- Live run (`phase = full`): `live_exact_matches` = 11 of 12. Both replays: `counter_differences_vs_live` = [10] (prompt index 10). The command-to-result saving seen from the author's machine is smaller and unstable (`client_time_reduction_percent` 59.6% and 7.4%), because it includes queueing: the 90% is the job's own running time.

#### Pack E2. Live check of the three pairs

Files: `results/modal/20261123T141520817523Z/smoke-vicuna_7b.json` (P1) and `smoke-qwen_7b.json` (P2, P4), key `pairs`. Code: `modal/stage1_smoke.py`.

| Pair | `accepted` / `proposed` | `acceptance` | `ratio` (c) | `same_output_count` | Target tokens per second, one prompt at a time | Recording GPU |
| --- | --- | --- | --- | --- | --- | --- |
| P1 | 2,582 / 10,250 | 25.19% | 0.0575 | 39 / 40 | 28.7 | NVIDIA A10 |
| P2 | 2,454 / 12,146 | 20.20% | 0.0623 | 34 / 40 | 28.3 | NVIDIA A10 |
| P4 | 2,878 / 10,921 | 26.35% | 0.2315 | 36 / 40 | 28.3 | NVIDIA A10 |

- How `ratio` is computed (`stage1_smoke.py`): drafter step = (drafter seconds + bridge seconds) ÷ drafter steps, over the 40 prompts decoded with B1; target step = target model seconds ÷ target steps, in the target-alone run of the same prompts.
- Replay against live, same 40 prompts: gaps of 0.00112 (P1), 0.00183 (P2) and 0.00053 (P4) in acceptance, against a limit of 0.005 set in advance. Source: `training_notes/progress.md`, stage 1 row. The result file of that run is not on disk (see Open items), so the thesis says "recorded in the project log" and prints no gap per pair.

#### Pack E3 and E4. Untrained baseline and logit alignment

Files: `results/runs/<run>/summary.json`, keys `tiers`, `trials`, `t2_gain_pp`, `t1_gain_pp`, `minutes_per_phase`, `gpu_config`. Runs: P1 `20261126T144529500687Z`, P2 `20261124T052050221490Z`, P4 `20261126T143216954422Z`. All three: 1,440 training prompts, 320 validation prompts, verdict pass.

| Pair | Drafter | Accepted / proposed | Acceptance | Gain (pp) | Top-1 agreement (`matched_answer_tokens` / `answer_tokens`) | `merge_error` | Parameters in the saved weights |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | B1 | 19,817 / 79,588 | 24.90% |  |  |  |  |
| P1 | T1 | 21,614 / 72,883 | 29.66% | +4.76 | 0.5167 (23,970 / 46,387) | 3.91e-05 | 556,288 in 3 tensors |
| P1 | T2 | 24,732 / 63,853 | 38.73% | +13.83 | 0.6140 (28,482 / 46,387) | 4.10e-05 | 565,248 in 28 tensors |
| P2 | B1 | 18,316 / 98,317 | 18.63% |  |  |  |  |
| P2 | T1 | 20,836 / 89,120 | 23.38% | +4.75 | 0.4995 (31,456 / 62,972) | 3.81e-05 | 556,288 in 3 tensors |
| P2 | T2 | 24,772 / 78,735 | 31.46% | +12.83 | 0.5995 (37,753 / 62,972) | 4.20e-05 | 565,248 in 28 tensors |
| P4 | B1 | 21,411 / 89,483 | 23.93% |  |  |  |  |
| P4 | T1 | 24,186 / 80,124 | 30.19% | +6.26 | 0.5797 (36,506 / 62,972) | 2.86e-05 | 556,288 in 3 tensors |
| P4 | T2 | 28,167 / 69,590 | 40.48% | +16.55 | 0.6850 (43,134 / 62,972) | 1.39e-04 | 3,391,488 in 168 tensors |

Selected setting on every pair (`tiers.*.config`): T1 rank 16, learning rate 0.01, 2 epochs. T2 rank 16, learning rate 0.001, epoch 4 of 4.

Per task, accepted / proposed and acceptance (`tiers.*.per_task`), with the gain over B1 in pp:

| Pair | Drafter | Maths | Code | Instruction | Summarization |
| --- | --- | --- | --- | --- | --- |
| P1 | B1 | 5,155 / 18,152 = 28.40% | 6,454 / 33,313 = 19.37% | 4,667 / 15,174 = 30.76% | 3,541 / 12,949 = 27.35% |
| P1 | T1 | 5,545 / 16,662 = 33.28%, +4.88 | 7,925 / 28,698 = 27.62%, +8.24 | 4,629 / 14,874 = 31.12%, +0.36 | 3,515 / 12,649 = 27.79%, +0.44 |
| P1 | T2 | 6,296 / 14,530 = 43.33%, +14.93 | 9,509 / 24,003 = 39.62%, +20.24 | 4,827 / 14,338 = 33.67%, +2.91 | 4,100 / 10,982 = 37.33%, +9.99 |
| P2 | B1 | 7,000 / 31,948 = 21.91% | 6,006 / 36,951 = 16.25% | 4,118 / 22,468 = 18.33% | 1,192 / 6,950 = 17.15% |
| P2 | T1 | 8,173 / 27,956 = 29.24%, +7.32 | 7,257 / 32,659 = 22.22%, +5.97 | 4,162 / 21,707 = 19.17%, +0.85 | 1,244 / 6,798 = 18.30%, +1.15 |
| P2 | T2 | 9,634 / 24,173 = 39.85%, +17.94 | 9,152 / 27,806 = 32.91%, +16.66 | 4,580 / 20,452 = 22.39%, +4.07 | 1,406 / 6,304 = 22.30%, +5.15 |
| P4 | B1 | 8,001 / 29,205 = 27.40% | 7,123 / 33,685 = 21.15% | 4,896 / 20,205 = 24.23% | 1,391 / 6,388 = 21.78% |
| P4 | T1 | 9,212 / 25,221 = 36.53%, +9.13 | 8,596 / 29,045 = 29.60%, +8.45 | 4,960 / 19,483 = 25.46%, +1.23 | 1,418 / 6,375 = 22.24%, +0.47 |
| P4 | T2 | 10,781 / 21,124 = 51.04%, +23.64 | 10,523 / 24,013 = 43.82%, +22.68 | 5,300 / 18,598 = 28.50%, +4.27 | 1,563 / 5,855 = 26.70%, +4.92 |

Selection sweep, top-1 agreement of all twelve candidates per pair (`trials`):

| Pair | T2 lr 1e-4, epochs 2 / 4 | T2 lr 3e-4, epochs 2 / 4 | T2 lr 1e-3, epochs 2 / 4 | T1 rank 8, lr 1e-3 / 3e-3 / 1e-2 | T1 rank 16, lr 1e-3 / 3e-3 / 1e-2 |
| --- | --- | --- | --- | --- | --- |
| P1 | 0.5323 / 0.5415 | 0.5693 / 0.5802 | 0.6012 / 0.6140 | 0.4841 / 0.4984 / 0.5048 | 0.4878 / 0.5016 / 0.5167 |
| P2 | 0.5049 / 0.5186 | 0.5503 / 0.5638 | 0.5889 / 0.5995 | 0.4462 / 0.4695 / 0.4874 | 0.4546 / 0.4802 / 0.4995 |
| P4 | 0.6386 / 0.6494 | 0.6629 / 0.6722 | 0.6796 / 0.6850 | 0.5355 / 0.5554 / 0.5682 | 0.5443 / 0.5660 / 0.5797 |

| Pair | Ratio of gains, T2 ÷ T1 | Share of T2's gain reached by T1 | Job minutes (`minutes_per_phase`, summed) | Batch (`gpu_config`) | Git state |
| --- | --- | --- | --- | --- | --- |
| P1 | 2.91 | 34.4% | 21.5 | 16 sequences, 16,000 tokens | 28e7f85, clean |
| P2 | 2.70 | 37.0% | 29.8 | 16 sequences, 16,000 tokens | f5f1767, dirty (a notes file only, see skeleton §3.3.6) |
| P4 | 2.64 | 37.8% | 96.8 | 8 sequences, 8,000 tokens | 8f401c9, clean |

Shared recipe (`gpu_config`, identical on the three runs except the batch): optimiser adamw, weight decay 0.0, warm-up fraction 0.05, schedule cosine, training precision float32, replay precision float16, seed 42. Packages: torch 2.10.0+cu128, transformers 4.57.1, accelerate 1.11.0, sentencepiece 0.2.1.

#### Pack E5. Bridge with a trained drafter

File: `results/runs/20261124T063633692969Z/summary.json`, keys `arms`, `vs_b1_baseline`. Per-prompt counts: `artifacts/{B1-baseline,B1-m1,T2-baseline,T2-m1}.json`. P2, 80 validation prompts (the first 20 per task), `cost_ratio` = 0.0623, `seed_cache` = False, Git clean.

| Arm | Accepted / proposed | Acceptance | Rounds | Generated | Tokens per call | Drafter steps | Cache rounds (share) | Modeled cost | Relative to B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `B1-baseline` | 5,092 / 27,186 | 18.73% | 9,905 | 14,976 | 1.5120 | 29,686 | 0 (0.0%) | 0.7849 | 1.0000 |
| `B1-m1` | 5,421 / 26,729 | 20.28% | 9,578 | 14,976 | 1.5636 | 23,397 | 1,773 (18.5%) | 0.7369 | 0.9388 |
| `T2-baseline` | 6,793 / 21,929 | 30.98% | 8,209 | 14,976 | 1.8243 | 24,514 | 0 (0.0%) | 0.6501 | 0.8283 |
| `T2-m1` | 6,776 / 22,411 | 30.24% | 8,224 | 14,976 | 1.8210 | 19,662 | 1,636 (19.9%) | 0.6309 | 0.8039 |

- Bridge on the untrained drafter: acceptance +1.55 pp, tokens per call +3.4%, drafter steps -21.2%, modeled cost -6.1%.
- Bridge on the LoRA drafter: acceptance -0.74 pp, tokens per call -0.2%, drafter steps -19.8%, modeled cost -3.0%.
- Training alone (B1 to T2, simple bridge): modeled cost -17.2%.

#### Pack E6. Adaptive draft length and the full method

Files: `results/runs/<run>/summary.json`, keys `gates`, `prompts`, `labels`, `policy_fit`, `ceiling`, `sweeps`, `arms`, `decision`. Per-prompt counts: `artifacts/arm-*.json`. Runs: P1 `20261127T021809418137Z`, P2 `20261126T142508996346Z`, P4 `20261127T021748338460Z`. All three: verdict pass, Git clean, `gates.b1_exact` true, `gates.t2_gap_pp` 0.0, prompts 320 validation, 80 threshold subset, 720 training for labels, 80 training for the untrained drafter's thresholds.

Labels and rule quality (`policy_fit.fit`, `policy_fit.val`, `policy_fit.gap`):

| Pair | Labels, training / validation | Share accepted, training / validation (gap) | Logistic AUC, training / validation | Entropy AUC, training / validation | Logistic − entropy, validation |
| --- | --- | --- | --- | --- | --- |
| P1 | 106,321 / 45,320 | 64.60% / 60.85% (3.75 pp) | 0.8548 / 0.8417 | 0.8432 / 0.8324 | 0.0093 |
| P2 | 128,996 / 56,872 | 59.05% / 55.85% (3.20 pp) | 0.8439 / 0.8309 | 0.8335 / 0.8231 | 0.0078 |
| P4 | 129,830 / 57,342 | 75.34% / 65.34% (10.00 pp) | 0.8741 / 0.8490 | 0.8649 / 0.8466 | 0.0024 |

Per-task validation AUC, logistic / entropy (`policy_fit.val.per_task`):

| Pair | Maths | Code | Instruction | Summarization |
| --- | --- | --- | --- | --- |
| P1 | 0.827 / 0.817 | 0.835 / 0.825 | 0.840 / 0.831 | 0.874 / 0.868 |
| P2 | 0.820 / 0.808 | 0.824 / 0.818 | 0.821 / 0.814 | 0.852 / 0.847 |
| P4 | 0.841 / 0.838 | 0.844 / 0.840 | 0.840 / 0.839 | 0.854 / 0.857 |

Fitted logistic rule (`policy_fit.weights`; inputs standardised, order entropy, probability of the first choice, margin):

| Pair | Coefficients | Intercept | L2 | Samples |
| --- | --- | --- | --- | --- |
| P1 | -0.405, 0.522, 0.703 | 0.904 | 1.0 | 106,321 |
| P2 | -0.408, 0.627, 0.529 | 0.540 | 1.0 | 128,996 |
| P4 | -0.520, 0.174, 0.937 | 1.621 | 1.0 | 129,830 |

Threshold choice on the 80-prompt validation subset (`sweeps.*.points`, `sweeps.*.chosen`): modeled cost at the 10th / 30th / 50th / 70th / 90th percentile of the rule's score on the training labels, chosen percentile in bold:

| Pair | Entropy rule, untrained drafter with the bridge (T0) | Entropy rule, LoRA drafter | Logistic rule, LoRA drafter |
| --- | --- | --- | --- |
| P1 | 0.6235 / 0.6136 / **0.6105** / 0.6237 / 0.6753 (chosen: 50th, mean draft length 1.92) | 0.6344 / 0.5748 / 0.5288 / **0.5074** / 0.5250 (chosen: 70th, mean draft length 3.15) | 0.5229 / **0.5032** / 0.5267 / 0.5762 / 0.6343 (chosen: 30th, mean draft length 3.10) |
| P2 | 0.7031 / **0.6972** / 0.7025 / 0.7259 / 0.7971 (chosen: 30th, mean draft length 1.30) | 0.7236 / 0.6732 / 0.6320 / **0.6277** / 0.6664 (chosen: 70th, mean draft length 3.12) | 0.6664 / **0.6232** / 0.6330 / 0.6737 / 0.7240 (chosen: 30th, mean draft length 3.09) |
| P4 | **0.7727** / 0.7766 / 0.8223 / 0.9387 / 1.2137 (chosen: 10th, mean draft length 1.04) | 0.8004 / 0.7623 / **0.7272** / 0.7483 / 0.8975 (chosen: 50th, mean draft length 1.82) | 0.8977 / 0.7444 / **0.7269** / 0.7622 / 0.8006 (chosen: 50th, mean draft length 1.81) |

The seven configurations on all 320 validation prompts (`arms`). Modeled cost recomputed here as (rounds + c × drafter steps) ÷ generated tokens and equal to the stored value on all 21 rows:

P1, c = 0.0575, generated tokens 46,349 in every arm:

| Arm | Accepted / proposed | Acceptance | Rounds | Tokens per call | Drafter steps | Drafted tokens | Mean draft length | Cache rounds (share) | Modeled cost | Relative to B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `B1-k3` | 19,817 / 79,588 | 24.90% | 26,563 | 1.7449 | 79,689 | 79,689 | 3.000 | 0 (0.0%) | 0.6720 | 1.0000 |
| `T0-b1-m1-entropy` | 19,777 / 87,891 | 22.50% | 26,604 | 1.7422 | 37,609 | 37,882 | 1.862 | 6,259 (23.5%) | 0.6207 | 0.9236 |
| `T2-k3` | 24,732 / 63,853 | 38.73% | 21,656 | 2.1402 | 64,487 | 63,948 | 2.953 | 0 (0.0%) | 0.5472 | 0.8144 |
| `T2-k3-m1` | 22,480 / 70,701 | 31.80% | 23,900 | 1.9393 | 51,110 | 50,834 | 2.950 | 6,669 (27.9%) | 0.5791 | 0.8617 |
| `T2-entropy` | 25,845 / 62,550 | 41.32% | 20,543 | 2.2562 | 63,318 | 62,776 | 3.056 | 0 (0.0%) | 0.5218 | 0.7765 |
| `T2-logistic` | 25,967 / 61,586 | 42.16% | 20,421 | 2.2697 | 62,268 | 61,763 | 3.024 | 0 (0.0%) | 0.5178 | 0.7706 |
| `T2-logistic-m1` | 24,116 / 89,970 | 26.80% | 22,266 | 2.0816 | 48,356 | 48,278 | 2.822 | 5,159 (23.2%) | 0.5404 | 0.8042 |

P2, c = 0.0623, generated tokens 54,075 in every arm:

| Arm | Accepted / proposed | Acceptance | Rounds | Tokens per call | Drafter steps | Drafted tokens | Mean draft length | Cache rounds (share) | Modeled cost | Relative to B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `B1-k3` | 18,316 / 98,317 | 18.63% | 35,811 | 1.5100 | 107,338 | 107,433 | 3.000 | 0 (0.0%) | 0.7859 | 1.0000 |
| `T0-b1-m1-entropy` | 18,876 / 85,608 | 22.05% | 35,256 | 1.5338 | 37,669 | 37,713 | 1.302 | 6,283 (17.8%) | 0.6954 | 0.8848 |
| `T2-k3` | 24,772 / 78,735 | 31.46% | 29,371 | 1.8411 | 87,607 | 87,285 | 2.972 | 0 (0.0%) | 0.6441 | 0.8195 |
| `T2-k3-m1` | 24,766 / 80,425 | 30.79% | 29,375 | 1.8409 | 69,865 | 69,555 | 2.968 | 5,943 (20.2%) | 0.6237 | 0.7936 |
| `T2-entropy` | 26,224 / 81,060 | 32.35% | 27,920 | 1.9368 | 89,650 | 89,294 | 3.198 | 0 (0.0%) | 0.6196 | 0.7884 |
| `T2-logistic` | 26,373 / 79,052 | 33.36% | 27,771 | 1.9472 | 87,887 | 87,564 | 3.153 | 0 (0.0%) | 0.6148 | 0.7823 |
| `T2-logistic-m1` | 26,418 / 97,904 | 26.98% | 27,727 | 1.9503 | 67,779 | 67,494 | 2.932 | 4,704 (17.0%) | 0.5908 | 0.7518 |

P4, c = 0.2315, generated tokens 54,075 in every arm:

| Arm | Accepted / proposed | Acceptance | Rounds | Tokens per call | Drafter steps | Drafted tokens | Mean draft length | Cache rounds (share) | Modeled cost | Relative to B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `B1-k3` | 21,411 / 89,483 | 23.93% | 32,725 | 1.6524 | 98,032 | 98,175 | 3.000 | 0 (0.0%) | 1.0249 | 1.0000 |
| `T0-b1-m1-entropy` | 19,144 / 81,530 | 23.48% | 34,985 | 1.5457 | 29,283 | 29,286 | 1.034 | 6,666 (19.1%) | 0.7723 | 0.7536 |
| `T2-k3` | 28,167 / 69,590 | 40.48% | 25,981 | 2.0813 | 77,582 | 77,389 | 2.979 | 0 (0.0%) | 0.8126 | 0.7929 |
| `T2-k3-m1` | 27,561 / 72,843 | 37.84% | 26,585 | 2.0340 | 62,238 | 62,040 | 2.975 | 5,729 (21.5%) | 0.7581 | 0.7397 |
| `T2-entropy` | 26,735 / 47,728 | 56.02% | 27,404 | 1.9733 | 51,081 | 51,000 | 1.861 | 0 (0.0%) | 0.7255 | 0.7079 |
| `T2-logistic` | 26,654 / 47,521 | 56.09% | 27,486 | 1.9674 | 51,000 | 50,926 | 1.853 | 0 (0.0%) | 0.7266 | 0.7090 |
| `T2-logistic-m1` | 26,702 / 76,715 | 34.81% | 27,441 | 1.9706 | 38,779 | 38,669 | 1.736 | 5,161 (18.8%) | 0.6735 | 0.6571 |

Derived from the rows above (recomputed from unrounded values):

| Pair | Cut by the logistic rule | Cut by the entropy rule | Cost gap between the two rules | Bridge at three fixed guesses | Bridge under the logistic rule | Drafter steps, logistic rule against three fixed guesses | Tokens per call, same comparison | Cheapest arm |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | 5.37% | 4.65% | 0.0039 (logistic ahead) | +5.81% | +4.35% | -3.4% | 2.140 → 2.270 | `T2-logistic` (0.7706 of B1) |
| P2 | 4.54% | 3.80% | 0.0048 (logistic ahead) | -3.16% | -3.90% | +0.3% | 1.841 → 1.947 | `T2-logistic-m1` (0.7518 of B1) |
| P4 | 10.58% | 10.72% | 0.0012 (entropy ahead) | -6.71% | -7.31% | -34.3% | 2.081 → 1.967 | `T2-logistic-m1` (0.6571 of B1) |

Ceiling (`ceiling`, `decision`, and `labels.T2-k8-val` for the eight-guess replay):

| Pair | Eight fixed guesses | Three fixed guesses | Logistic rule | Ceiling | Cut by the rule | Cut at the ceiling | Share of the gap closed | Drafter steps the ceiling saves from the eight-guess replay |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | 0.5873 | 0.5472 | 0.5178 | 0.4628 | 5.37% | 15.43% | 0.348 | 68.6% |
| P2 | 0.7195 | 0.6441 | 0.6148 | 0.5494 | 4.54% | 14.71% | 0.309 | 72.0% |
| P4 | 1.1191 | 0.8126 | 0.7266 | 0.6441 | 10.58% | 20.73% | 0.510 | 65.7% |

Cache proposals by the length of the matched ending (`arms.<arm>.cache.by_match_length`, `.cache.draft_round_acceptance`). Cells are rounds, acceptance:

| Pair | Arm (cache proposes) | 2 | 3 | 4 | 5 | 6 | 7 | 8 | Share of cache rounds at length 2 | Drafter rounds, acceptance |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | `T2-k3-m1` (3 tokens) | 3,331, 31.78% | 873, 40.02% | 504, 46.85% | 427, 52.73% | 447, 57.52% | 161, 56.64% | 926, 68.30% | 49.9% | 27.49% |
| P1 | `T2-logistic-m1` (up to 8) | 3,344, 17.23% | 868, 22.34% | 292, 25.51% | 126, 28.66% | 59, 35.00% | 41, 29.05% | 429, 48.70% | 64.8% | 30.93% |
| P1 | `T0-b1-m1-entropy` (up to 8, untrained drafter) | 4,202, 17.12% | 1,148, 22.46% | 304, 23.15% | 137, 31.12% | 40, 42.21% | 30, 24.89% | 398, 50.89% | 67.1% | 24.31% |
| P2 | `T2-k3-m1` (3 tokens) | 2,875, 30.19% | 1,071, 38.99% | 659, 38.81% | 253, 44.93% | 325, 46.80% | 182, 49.63% | 578, 66.44% | 48.4% | 28.64% |
| P2 | `T2-logistic-m1` (up to 8) | 2,951, 14.90% | 906, 19.13% | 362, 26.62% | 122, 21.87% | 67, 22.94% | 42, 34.17% | 254, 46.84% | 62.7% | 31.91% |
| P2 | `T0-b1-m1-entropy` (up to 8, untrained drafter) | 4,249, 15.60% | 1,340, 19.23% | 307, 22.66% | 86, 21.47% | 49, 20.52% | 17, 14.29% | 235, 52.56% | 67.6% | 27.24% |
| P4 | `T2-k3-m1` (3 tokens) | 2,575, 29.78% | 1,122, 38.38% | 714, 39.00% | 268, 47.26% | 278, 45.36% | 192, 52.44% | 580, 66.26% | 44.9% | 37.59% |
| P4 | `T2-logistic-m1` (up to 8) | 3,095, 14.25% | 1,200, 18.58% | 375, 24.76% | 149, 23.96% | 70, 28.34% | 37, 28.47% | 235, 49.70% | 60.0% | 53.39% |
| P4 | `T0-b1-m1-entropy` (up to 8, untrained drafter) | 4,398, 14.39% | 1,662, 20.45% | 245, 22.37% | 72, 21.09% | 40, 22.04% | 15, 12.62% | 234, 51.16% | 66.0% | 33.97% |

#### Pack 4.3. Answer to the research question

Recomputed from the packs above:

| Pair | T1 gain ÷ T2 gain (acceptance) | T0, relative cost | Cheapest arm, relative cost | Share of the cheapest arm's saving reached by T0 | T0 against B1: drafter steps | T0 against B1: tokens per call | T0 cost against T2 at three fixed guesses |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | 34.4% | 0.9236 | 0.7706 | 33.3% | -52.8% | 1.745 → 1.742 (-0.2%) | 0.6207 against 0.5472 |
| P2 | 37.0% | 0.8848 | 0.7518 | 46.4% | -64.9% | 1.510 → 1.534 (+1.6%) | 0.6954 against 0.6441 |
| P4 | 37.8% | 0.7536 | 0.6571 | 71.9% | -70.1% | 1.652 → 1.546 (-6.5%) | 0.7723 against 0.8126 |

## Rules for every number from another paper

1. One cross-family benchmark only: Spec-Bench. Its target is Vicuna-7B, the target family of our same-tokenizer pair, and its two-model baseline uses a 68M drafter, the size of ours.
2. Each paper's number is quoted with its own setting.
3. Same-family work is compared with ours on the quantity both report: block acceptance, tokens per target call, or gain over the paper's own fixed-length baseline. Never on speed-up over autoregressive decoding.
4. No table puts a measured speed-up next to our modeled cost.
5. Every comparison says ours are validation prompts in replay, not a matched run.

## References

Ten entries, each checked on 2026-11-28 against its arXiv abstract page or repository. Numbered in this order, by relevance to the thesis (author, 2026-11-28). `main.typ` fixes the order with invisible citations before Chapter 1: a new reference goes into both.

| No. | Key | Work | Job in the thesis |
| --- | --- | --- | --- |
| 1 | specadapt-repo | The project repository | code, run register, environment, full tables |
| 2 | ramakrishnan2025omnidraft | OmniDraft (NeurIPS 2025) | the closest work, compared on acceptance |
| 3 | timor2025heterogeneous | Timor et al., heterogeneous vocabularies (ICML 2025) | the string-level bridge, our baseline |
| 4 | leviathan2023fast | Leviathan et al., speculative decoding (ICML 2023) | the method and its cost model |
| 5 | hu2021lora | LoRA (arXiv 2106.09685) | the adapter, folded without latency |
| 6 | agrawal2024adaedl | AdaEDL (NeurIPS 2024 workshop) | precedent of the entropy stopping rule |
| 7 | saxena2023pld | Prompt lookup decoding (GitHub) | precedent of the continuation cache |
| 8 | xia2024unlocking | Xia et al., survey and Spec-Bench (ACL 2024 Findings) | the taxonomy of the field |
| 9 | specbench-leaderboard | Spec-Bench leaderboard | the two-model baseline numbers |
| 10 | li2024eagle | EAGLE (arXiv 2401.15077) | the model-modifying family and its cost |

## Open items

**Author decisions.**

- OmniDraft acceptance table (Chapter 2): kept, worded "same range" with every difference stated. OmniDraft's Vicuna table (joint distillation) has rows above our P1 acceptance, which is why the Qwen rows are used. Keep or drop.
- Answer to the research question: the draft gives both readings (acceptance: lightweight changes do not recover most of the gain; modeled cost: the training-free tier recovers a third to seven tenths). If the headline changes, edit the abstract, 1.4, 4.3 and 5.1.
- Title "Improving Speculative Decoding via Draft Adapters": does it still fit, with the bridge and the stopping rule as contributions?
- `skeleton.md` still uses the old seven-chapter numbering, and its Chapter 4 and 5 sections no longer match the thesis after the re-plan of 2026-12-02. Renumber it, or keep it as the evidence index only.
- Chapter 4 (2026-12-02): the four parts of an experiment open with bold run-in words (Purpose, Setup and measures, Results, Conclusion). If the supervisor prefers plain paragraphs, drop the words and keep the order.

**Numbers from other papers to re-read in the PDFs** (read through a machine summary, not verbatim): OmniDraft Table 1 (Qwen2 rows), Timor et al. Table 1 (6 of 24 configurations below 1x, lowest 0.63x), AdaEDL Table 1 (the 2% to 10% at static length 3 is derived). Spec-Bench is cited from its leaderboard (1.79x); the paper's Table 5 gives 1.77x for the same baseline. Confirm that Spec-Bench's mean accepted tokens counts the target's own token, as our tokens per target call does.

**Claims checked on 2026-11-29 in the arXiv HTML pages, through a fetch agent** (re-read in the PDFs): Leviathan et al. Eq. 1, Theorem 3.8 and §3.5 (expected tokens per round, improvement factor, best γ depends on α and c), LoRA §4.1 and §5.1 (B starts at zero, α/r scaling, merged weights, W_q and W_v in most experiments), OmniDraft §3.1 to §3.3 (n-gram cache of target-draft translations filled online, online distillation from accepted and corrected outputs, stopping head predicting acceptance from the proposed token's embedding), AdaEDL §1 to §3 (bound 1 − √(γH), "training-free").

**References.** Entries without a stated venue are given as arXiv preprints (LoRA, EAGLE). Upgrade to the published venue after checking (LoRA appeared at ICLR 2022).

**Evidence notes.**

- The replay-vs-live agreement (within half a point on all three pairs) is stated as "recorded in the project log": its result file `results/submission-20261123T144002663579Z.json` is not on disk. Re-collect with `uv run python -m demo.kaggle_run --resume 20261123T144002663579Z` to cite the file.
- `skeleton.md` says "Modal A10" for oracle recording. The manifests say A10 for test prompts and A10G for training and validation prompts. The PDF follows the manifests.
- `results/` and `build/` are git-ignored: back them up.
- Checked on 2026-12-02 against the result files: every results and settings table of Chapter 4 (the two dataset tables excepted, see the next item), the selection sweeps, the adapter sizes (counted from the saved weights), the shared training recipe, the 105-test run and every derived share and percentage quoted in the chapter. Eight points of wording remain (W1 to W8 in "Chapter 4 plan").
- Not backed by a result file, only by the project notes: the replay-against-live gaps of Experiment 2 (first item above), the recorded cost of 3.52 US dollars (`training_notes/progress.md`), and the quota of 30 GPU-hours a week and the cap of 25 US dollars (`training_notes/training.md`). `tab:formats` and `tab:splits` were not re-derived on 2026-12-02: their source is `training/dataset/splits.toml` and `training_notes/training.md` §3.

**Front matter.** Settled on 2026-11-28 from UET's regulation for standard and high-quality (CLC) programmes and the author:
- the major reads "K66CB - Information Technology" (given by the author);
- the signed authorship page stays, and the supervisor's approval page is dropped;
- the length rule is at least about 35 to 50 pages.

Still to confirm with the supervisor:
- whether the English thesis also needs the Vietnamese title page and abstract that the regulation lists;
- the university block.

The acknowledgement was drafted from the author's brief: author to read.

**Format points to confirm with the supervisor.** IEEE format numbered by relevance rather than first citation, no thesis-type line on the cover, `Figure 2.1.` label form, Roman page numbers counted from the cover, how colours are counted in a figure (tints, hatching), no appendix, and a body shorter than the university's 50-page guideline.
