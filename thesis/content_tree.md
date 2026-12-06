# Thesis content tree

The single source of truth for the thesis: the chapter tree, what goes in each chapter, the evidence behind every number, the references and the open items. Built on 2026-11-28 from the mentor's review notes (`mentor_note.md`) and revised by the author the same day. Chapter 4 was re-planned, rewritten and reorganised to the mentor's layout on 2026-12-02: "Chapter 4 as written" below describes it as it stands, with the evidence for every number. The supervisor consultation of 2026-12-03 changed Chapter 2 (a bottom-up foundation, new Section 2.1) and the references (20 to 30): both are written as described below. Where this file and `mentor_note.md` disagree, this file wins. The experiments are finished: the rest is writing.

## Writing rules

From the mentor (2026-11-28):

1. Short abstract, at most about 360 words. It first explains speculative decoding for a reader who does not know it, then says that the usual setup takes two models of one family because that works best, then that the thesis targets incompatible pairs (a drafter from another family), the ones that need an adapter (author, 2026-12-04). The problem is framed as two mismatches, vocabulary and output distribution, then SpecAdapt's three modules, then the results module by module, each metric defined where it first appears. Values are in %, as ranges over the pairs, and acceptance is given as before and after, not as a gain in percentage points (author, 2026-12-04). P1 is the control pair.
2. Introduction not too long.
3. Short methodology.
4. At least 3 paragraphs per section, never one long paragraph.
5. Paragraphs, not bullet lists. Three exceptions (author, 2026-12-03), each a short lead-in and items with a hyphen: 1.4 (contributions), 1.5 (chapters) and 5.1 (findings).
6. Every figure is explained (annotated).
7. Figures in colour, at most 3 colours each.
8. No em dash and no semicolon, except a semicolon between listed values inside a table cell (author, 2026-12-05: `3.9; 3.8; 2.9`, `8; 16`, `4,096 entries; cleared when full`). Confidence intervals keep the comma, `[3.31, 4.19]`. Table notes over about 150 characters are bullet lists (`items`), one fact per bullet, capitalised, no full stop (author, 2026-12-05); shorter notes stay prose. A table with confidence intervals (Tables 4.19 and 4.20) explains them in its note in plain words, the range the value would most likely fall in on a fresh set of prompts of the same kind, with one worked example from the table. Table 4.20 is set at 12 pt like Table 4.19.

From the author's review (2026-11-28), on top of the mentor's. Rules 10, 12 and 17 were replaced after the supervisor consultation of 2026-12-03:

9. Concise: no over-explanation, each thing said once.
10. 20 to 30 references in total, the repository included (2026-12-03, was 6 to 10). Named architectures, algorithms, pretrained models, datasets and core frameworks are cited at their first substantive mention in the prose, and again in Chapter 2 where formally defined or where a specific equation, figure or baseline number is used. The citation stands directly after the name or concept it belongs to, not at the end of the sentence. One source per concept, the same one throughout, never two markers side by side, and at most one marker per work in a numbered section, source lines and table notes aside (author, 2026-12-03). Never on every occurrence of a keyword, never in the abstract, a heading or a caption, and not for textbook primitives (softmax, entropy, cross-entropy, logistic regression, ROC-AUC).
11. Every caption is one line. What a figure depicts and how to read it goes in its reading guide, a short paragraph directly above or below it that opens with "Figure X.Y:" (author, 2026-12-03). The analysis stays in the paragraphs around it. A table's setting goes in the note under it.
12. Background and related work are one chapter, written bottom-up (2026-12-03, was "a brief survey, shorter than Methodology"). It does not assume that the reader knows Transformers, key-value caching, the cost of autoregressive decoding or speculative decoding. It stays concise: only the building blocks used later in the thesis, no textbook material. Its length is not tied to Methodology, which stays short.
13. No appendix. Run register, environment, revisions and full tables are in the GitHub repository, cited once.
14. Caption labels end with a full stop: "Figure 2.1. Caption", no dash.
15. No figure or table directly after another down the page: a paragraph of explanation always sits between them. Side by side is allowed.
16. Pseudo-code is an algorithm with its own number (`Algorithm 3.1`), not a figure and in no list (author, 2026-12-03, was a figure), set like pseudo-code in a paper and referenced in the text. Its inputs and outputs are rows of its legend, not separate "Input:" and "Output:" lines.
17. References are numbered by first citation, the standard IEEE order (2026-12-03, was by relevance).

For Chapter 4 (2026-12-02), on top of the above:

18. Prerequisites first. Whatever an experiment relies on (datasets, oracle, model pairs, hardware, toolchain, shared measures, reporting conventions) is in 4.1, before the first experiment. An experiment relies on 4.1 and on earlier experiments only, never on a later one.
19. Seven experiments (author, 2026-12-03: 4.3.5 split into 4.3.5 and 4.3.6. 2026-12-05: 4.3.7 added), ordered from basic to advanced. Each has its own subsection and the same four parts in the same order: purpose, setup and measures, results, conclusion. The parts are plain paragraphs: no bold run-in labels such as "Purpose." or "Conclusion." (author, 2026-12-02).
20. Every measure is defined by a displayed formula with its symbol legend (the cheat-sheet format of the `thesis-pdf` skill), at the place where it is first used, and only once. In Chapter 4 this overrides the skill's "display only the equations the thesis uses later".
21. A conclusion states only what its own tables show, with its scope (which pairs, how many prompts, live or replay). A cause that was not tested is labelled a hypothesis or left out.
22. Revisions move text and do not cut it: every table, figure, number and caveat of the chapter is kept, except what rule 23 removes.
23. No earlier iteration of the project in the thesis (mentor, 2026-12-02: the reviewer only sees the latest version). The October live pilot of the bridge (4-bit target, 12 maths prompts, its table, paired gain, speed and bridge timing) and the development set are removed. The one fact kept from that setup is the roughly 90% cut in job time by replay, stated undated in 4.1.2.
24. Experiments are not numbered ("Experiment 1"): their section number is the index (mentor, 2026-12-02). Titles are plain, references go through the section label, and the roadmap table has a Section column.
25. Quantities are in numerals throughout the thesis, 1 to 9 included, and narration is in words (author, 2026-12-04, before that numerals only in Chapter 4). The details are in the `thesis-pdf` skill, "Writing style". The notes in this file keep their own wording.

26. An informal term is motivated and defined formally before it is used (author, 2026-12-03). The oracle: 4.1.1 first says why it is needed, then where the term comes from, then defines it by `eq:oracle`, then says what it is in practice. Chapters 1 to 3 and the abstract do not use the word. They say that the targets' recorded answers are replayed.

**Terminology (author, 2026-12-04).** The PDF uses the standard terms of the table "Terminology" in the `thesis-pdf` skill. The evidence below may keep older working names (guess, fold, ceiling, translation memory, setting, 16-bit) where it mirrors notes, code or result keys. Never copy such a name into the PDF.

**The name SpecAdapt (author, 2026-12-04).** SpecAdapt, short for "speculative decoding with a draft adapter", is the name of the thesis's draft adapter: all three modules, M1 to M3. "Draft adapter" is the kind of thing, SpecAdapt is ours. It is named in the abstract, introduced with its expansion in 1.3, proposed against the related work in 2.3, and then used in Chapters 3 to 5. 2.1 and 2.2 do not use it, apart from the chapter overview. The configuration T2 + logistic rule + M1 is always "the full method", never "full configuration" or "full combination". A result belongs to its configuration (T0, T2, the full method), never to SpecAdapt as a whole: the 11 to 14 points (test, 13 to 17 on validation) are LoRA's. The rows of `tab:rw-omnidraft` use "SpecAdapt" (author, 2026-12-04).

**Lightweight (author, 2026-12-04).** "Lightweight", never "very lightweight", means an alignment adapter of at most a few million parameters, as 1.3 defines it. LoRA and the output adapter are both lightweight. Training-free means the bridge and the stopping rule on an untrained drafter. The gain is the one measured here: no fully trained drafter was run, and 4.4 says so. The abstract, 1.4 and 5.1 give LoRA's acceptance as 20–26% to 32–40%, the test values. **Headline numbers (author, 2026-12-05):** those of the abstract, 1.4, 4.4 and 5.1 are the test values of pack E7. 4.3.2 to 4.3.6 keep their validation values as development results.

## Facts and evidence

This file is the only source of facts for the thesis (author, 2026-12-03). It took over the evidence of the earlier outline file, which is deleted and stays in git history.

1. A fact goes into the thesis only if this file lists it with an evidence file. Open that file and re-read the number before typing it. If the two disagree, stop and report.
2. A result file beats a note. Notes say where to look. Where notes disagree, `training_notes/training.md` is the plan that was followed, and `notes/experiment.md` describes the earlier October setup only.
3. What has no evidence is not written. No estimates, no numbers carried over from another pair or setup. It becomes a limitation or future work if the reader needs to know.
4. New evidence goes into this file first, then into the thesis.
5. `build/` is git-ignored. Of `results/`, the runs the thesis reports are published (list in `results/.gitignore`, since 2026-12-06), the rest stays on the author's machine. `thesis/verify_thesis.py` checks every table and quoted number of the thesis against them, and `thesis/EVIDENCE.md` is its manifest.

Where the evidence of each chapter is:

| Chapter | Evidence |
| --- | --- |
| 1 | "Chapters 1 to 3: evidence", first table |
| 2 | "Section 2.1.1 as written", "References", "Rules for every number from another paper" |
| 3 | "Chapters 1 to 3: evidence", packs M0 to M3 |
| 4 | "Chapter 4 as written", packs D1 and D2, packs E1 to E7 and 4.4 |
| 5 | The same packs, "Limits behind 5.2", "Future work behind 5.3" |
| Every run | "Run register" |

### Do not claim

- A test-set result that is not in pack E7. The 400 test prompts per target were replayed once, by the three runs of that pack, after everything was locked. Nothing on the test set was tuned, and nothing may be tuned on it now.
- That the smaller gains on the test set measure how optimistic the validation results were (2026-12-05). The test code prompts are half HumanEval, which the validation set does not contain, and on the sources both sets share LoRA's gain is within 1.5 pp of validation, in both directions (pack E7).
- The amount spent on rented GPUs, in any form (a sum, "a few dollars") (author, 2026-12-05). It invites the question why the rest of the cap was not used. The cap of 25 US dollars may be stated.
- A speed-up of any configuration. Nothing with a trained drafter has been timed, and modeled cost is not time.
- A cost saving in the abstract, 1.4 or 5.1 that is not called modeled, or without saying once there that the modeled cost leaves out the overhead of the caches and stopping rules (2026-12-05). Word that caveat differently in each place rather than repeat "likely optimistic", which stays in 5.2.
- That the budget of 10% of a drafter step is met, or that the time of the bridge or the stopping rule is negligible. Neither is timed in the present setup. The only bridge timing on file is the October pilot (`results/pair2_comparison.json`, `bridge_fraction_of_draft_step`): 41% of a drafter step for the simple bridge and 28% with the full bridge, far above the budget. It is not printed (rule 23).
- That the modeled cost leaves out the bridge altogether, or includes all of it (author, 2026-12-04). The step ratio c was timed on B1, so it includes B1's simple text bridge. The caches of M1 and the stopping rules of M3 were not timed and are excluded.
- Any gain from the translation cache. A hit returns the translation that would be computed anyway, so it can only save latency. Every M1 gain in replay comes from the continuation cache (4.3.4, 4.3.6, 5.2).
- That the output is always identical (author, 2026-12-04). It is identical under exact greedy verification, and by construction in replay. Live FP16 runs differed on 1, 6 and 4 of 40 prompts (4.3.1).
- That memory bandwidth limits decoding on this project's hardware, or what checking a block costs there. Section 2.1.1 states both as general background from the cited papers.
- That 31.46%, or any other acceptance, is the best achievable: the chosen learning rate is the largest tried.
- That P3 gains more because its drafter is larger. Its LoRA adapter is six times larger and its batch smaller as well.
- Why maths and code gain more than the other tasks, or that a minimum match length would help the cache. Neither was tested.
- That the output adapter is a new idea, or that it is prior work. It is described as a design choice of this project: no work is cited for a low-rank correction of the output layer alone.
- That the method outperforms OmniDraft, or any matched comparison with it. The allowed wording is "promising" and "indicative", next to the reasons in "4.4 Discussion of results". Also not that OmniDraft is irreproducible: its code is not released, which is what its own checklist says.
- A token-for-token comparison of P1 with P2 and P3: the targets wrote different answers.
- An untrained top-1 agreement. The 0.433 in the smoke run of 2026-11-24 was measured after a few training steps.
- The pairs the project's code and notes call P3 and P5 (drafters with a Llama-3.1-8B target) as evaluated. The target was never recorded.

## The tree

```
1. Introduction
   1.1 Problem statement
   1.2 Related work
   1.3 Objectives and scope
   1.4 Contributions of the thesis
   1.5 Thesis structure
2. Background and related work
   2.1 Background
       2.1.1 Autoregressive language models
       2.1.2 Speculative decoding
       2.1.3 Cross-tokenizer
       2.1.4 N-gram caches
       2.1.5 Distillation and low-rank adaptation
       2.1.6 Adaptive draft length
   2.2 Related work
       2.2.1 DistillSpec
       2.2.2 Heterogeneous vocabularies
       2.2.3 OmniDraft
   2.3 Proposed approach
3. Methodology
   3.1 Introduction
   3.2 Inference configuration
   3.3 Vocabulary bridge and continuation caches
   3.4 Logit alignment
       3.4.1 Output adapter (T1)
       3.4.2 LoRA adapter (T2)
   3.5 Adaptive draft length
       3.5.1 Entropy rule
       3.5.2 Logistic rule
4. Experiments and results
   4.1 Experimental configuration
       4.1.1 Datasets
       4.1.2 Toolchain
       4.1.3 Setup configuration
       4.1.4 Scenarios
   4.2 Evaluation methods
   4.3 Experiments
       4.3.1 Live check of the 3 pairs
       4.3.2 Untrained baseline
       4.3.3 Logit alignment
       4.3.4 The bridge with a trained drafter
       4.3.5 Adaptive draft length
       4.3.6 Full method comparison
       4.3.7 Final evaluation
   4.4 Discussion of results
5. Conclusion
   5.1 Summary of findings
   5.2 Limitations
   5.3 Future work (a lead sentence and 3 short paragraphs)
```

## Chapter plan

| Node | Holds |
| --- | --- |
| 1.1 | Why decoding is slow, what speculative decoding offers, and the central problem (author, 2026-11-30): the drafter comes from another model family, so it is incompatible with the target in vocabulary and in preferences, and the thesis attaches a draft adapter to fix it. `fig:guesses` contrasts good and poor guesses, drawn for the thesis after the idea of Figure 2 of Y. Hu et al. and kept simpler than the worked round of 2.2. It has no "Adapted from" line (author, 2026-12-03). Section headings in Chapter 1 have at most three words (author, 2026-11-30). |
| 1.2 | "Related work" (advisor, 2026-12-03, was "Related research" with the three families). The three closest works, one per paragraph and the only ones cited: DistillSpec (trains the whole drafter, one shared vocabulary), Timor et al. (no shared vocabulary, nothing trained), OmniDraft (both sides, learns during decoding). Then the gap, no numbers. The statements were checked in the three arXiv PDFs on 2026-12-03. 2.2 describes the same three works in more detail. |
| 1.3 | The objective (attach a draft adapter to a drafter from another family, adapter figure), the name SpecAdapt with its expansion, the design constraint (target fixed, draft side only), the research question as plain text (no italics, no quote block), the scope. |
| 1.4 | "Contributions of the thesis" (renamed 2026-12-03). A lead-in sentence, then one item with a hyphen per contribution. |
| 1.5 | An introductory paragraph, then one item with a hyphen per chapter (author, 2026-12-03), Chapter 4 included (author, 2026-11-30). The Chapter 2 paragraph announces its three parts (2026-12-04). The Chapter 4 paragraph follows the new layout: setup, six experiments (named, without a remark on their order or parts, author, 2026-12-04) with 4.3.5 and 4.3.6 named, discussion of the results (2026-12-03). |
| Opening of 2, 3 and 4 | One short paragraph that maps the sections, under the unnumbered heading "Chapter overview", which is not in the table of contents (author, 2026-12-03). |
| Chapter 2 | Three groups (author, 2026-12-04): 2.1 Background, the techniques the draft adapter is built from. 2.2 Related work, the three closest works as in 1.2 but with their mechanism, result and limit. 2.3 Proposed approach, the draft adapter compared with those three. The background explains techniques, so what a related paper does with them belongs to 2.2. |
| 2.1.1 | New (supervisor, 2026-12-03). How a language model writes text and why it is slow, for a reader who has not met a Transformer. Described in "Section 2.1.1 as written" below. |
| 2.1.2 | Short (author, 2026-11-29: "we shouldn't talk too long about speculative decoding"), and opens with the definition (author, 2026-12-03). In order: what speculative decoding is, how a round works (greedy here, rejection sampling in general), how it speeds up an inference pipeline (one target pass yields several tokens, only the decoding loop changes, 2X to 3X with T5-XXL in Leviathan et al., abstract and §4.1), the round figure (`fig:spec-round`), and our counted measures: acceptance (block, not per token, with the one conversion α = 0.6 → 39% at K = 3) and modeled cost per token. The cost model itself is in 2.6. `fig:spec-round` is Figure 1 of Xia et al. (arXiv 2401.07851v3, page 1), cropped at 600 DPI to `thesis/assets/speculative_round.png`. It replaced the diagram drawn for the thesis because it also shows autoregressive decoding next to the round. |
| 2.1.3 to 2.1.6 | Techniques in their general form. 2.1.3 "Cross-tokenizer": what a tokenizer is (byte-pair encoding and SentencePiece in a sentence), why different vocabularies break speculative decoding (tokenizer figure), translation through text (Timor et al.) and the two costs it leaves. 2.1.4: prompt lookup (Spec-Bench numbers), and the same idea for translations with OmniDraft's overview figure cropped to the cache (`fig:omnidraft-cache`, kept in the background, author, 2026-12-04). 2.1.5: knowledge distillation, sequence-level distillation on the teacher's greedy answers, teacher forcing, LoRA with its equation, folding without latency. 2.1.6: Leviathan et al.'s expected tokens per round and best K, entropy (equation), AdaEDL, the trained classifier as the alternative. |
| 2.2 | The taxonomy of Xia et al. in two short paragraphs (methods without a second model, with Medusa and EAGLE, and the separate drafter with its weakness). Then one subsection per closest work, each with what it does, its result in its own setting and its limit. DistillSpec: abstract, §3 to §5.1 (white-box distillation on text the drafter writes, T5-Small 77M with T5-XL 3B, 10 to 45% over standard speculative decoding, one T5 tokenizer). Timor et al.: three algorithms (SLEM, TLI, SLRS), Table 1 (24 drafter settings, 6 below 1.0x, lowest 0.63x), up to 2.8x, the quotation from their Limitations. OmniDraft: §3.1 to §3.3, Table 1 (cross-vocabulary rows 1.22x to 1.70x after and 0.91x to 1.04x before), with a reference to the cache figure of 2.1.4. Its stopping head is evaluated with Vicuna only, "focusing on the same vocab setting" (§3.3), and the cross-vocabulary head is future work (§4.4). All read in the arXiv PDFs on 2026-12-04. |
| 2.3 | What each of the three leaves open, SpecAdapt in one sentence, the comparison with each work, the requirements table `tab:rw-position` (advisor, 2026-12-04: this table stays in Chapter 2, now with one row per closest work and one for this thesis. The rows for target-only and modified-model methods were removed by the author the same day), and the baseline the improvement is claimed over. |
| 3.1 to 3.5 | The method only. 3.1 "Introduction" (2026-12-03, was "Overview"): the three modules (M1 bridge, M2 logit alignment, M3 adaptive draft length) with the module tree and the round flow. 3.2 the ladder of configurations (`tab:tiers`). 3.3 (restructured by the author, 2026-12-04) a short opening on the two components and the shared-tokenizer case, then 3.3.1 the vocabulary bridge (text bridge, translation cache), 3.3.2 the continuation caches (request cache, and the optional seed cache with the reason it is off) and 3.3.3 one full round, `alg:round`, with `tab:m1-settings`. The algorithm and the table show what the experiments run, so the seed cache is in neither. 4.1.2 cites line 11 of `alg:round`, the target's pass. 3.4 the two adapters, one subsection each (author, 2026-12-03), after what they share: the training example, `fig:adapters` and the folding. `fig:adapter-t1` (3.4.1) and `fig:adapter-t2` (3.4.2) repeat each half of `fig:adapters` on its own, from the same drawing code (author, 2026-12-04). 3.5 the two stopping rules, one subsection each (author, 2026-12-03), after what they share: the signals (`eq:signals`), the bounds on a round and the unchanged output. 3.5.1 has `eq:entropy-rule`, its relation to the bound of AdaEDL and `fig:stop-rule`. 3.5.2 has `eq:logistic-rule`, the labels with `eq:logistic-fit`, and `tab:m3-settings`. |
| 4.1 | The mentor's layout (2026-12-02). Everything the experiments rely on and nothing that is measured. 4.1.1 Datasets: the prompts, the oracle as part of the dataset (why it is needed, its formal definition, its practical form, its role as labels), and the prompt sets. 4.1.2 Toolchain, one concise subsection with no sub-subsections: how the oracle is synthesised (one greedy 16-bit pass per target, provenance stored, rented A10s under a cap), how replay uses it and why it is exact and cheap, what being static allows and costs, the free T4, the pipeline and oracle figures, pinned versions and tests. 4.1.3 Setup configuration: pairs, how far they compare, the configurations. 4.1.4 Scenarios: one sentence introducing the roadmap table (no framing that repeats it), then the experiments walked through in plain words, each pointing to its subsection of 4.3. |
| 4.2 | Evaluation methods: the shared measures by reference to Chapter 2, the gain and relative cost (`eq:relative`), why acceptance alone can mislead, and the reporting conventions. A measure used by one experiment only is defined in that experiment. |
| 4.3 | The seven experiments in detail, from basic to advanced, unnumbered (4.3.1 to 4.3.7 are their index). Each runs purpose, setup and measures, results, conclusion, as plain paragraphs with no run-in labels. The protocol of an experiment and its own measures sit inside it, next to its results. |
| 4.4 | "Discussion of results" (author, 2026-12-03, was "Answer to the research question"). The closing synthesis of Chapter 4: the answer to the research question, read both ways (acceptance, modeled cost), and the relation to Chapter 2, with the acceptance table next to OmniDraft, `tab:rw-omnidraft` (advisor, 2026-12-04: moved here from Chapter 2). |
| 5.1 to 5.3 | 5.1 "Summary of findings" (2026-12-03, was "Contributions of the thesis"): what was shown, as a lead-in paragraph and one item with a hyphen per finding. The LoRA size and job time there are ranges over the three pairs (565,248 to 3,391,488 parameters, 22 to 97 minutes for the whole training and replay job, packs E3 and E4): only on the 68M drafter is LoRA as small as the output adapter. Then the limits of the evidence (incl. the unmeasured run-time cost of the bridge and the rule), and the three research directions of "Future work behind 5.3". |

## Section 2.1.1 as written (2026-12-03)

"Autoregressive language models" (renamed and tightened by the author's review, 2026-12-03), under two pages: eight paragraphs, one displayed equation, two figures. Every claim was read in the source named here before it was written.

| Paragraph | Says | Needed by | Source |
| --- | --- | --- | --- |
| 1. One token at a time | Tokens, the probability of every vocabulary entry, the autoregressive loop, EOS, the chat template. | 2.1.2, 2.1.3, 3.1, 4.1.1 | general description |
| 2. The Transformer and its block | Decoder-only form, the stack of blocks, the hidden state, self-attention with q, k, v and o, the feed-forward part with gate, up and down, the seven projections as the place to adapt. | 2.1.5, 3.4, `fig:adapters` | `vaswani2017attention`, `touvron2023llama` (SwiGLU) |
| 3. Guide of `fig:llm` | The stack (a), a block with its seven projections (b), the decoding loop (c). | 2.1.5, 3.4 | `hu2025speculative` (Figure 1) |
| 4. The output layer | LM head, logits, probabilities, greedy and sampled decoding (`eq:next-token`, in the symbols of `eq:t1` and `eq:entropy`). | 2.1.2, 2.1.5, 2.1.6, 3.4 | `vaswani2017attention` (§3.4) |
| 5. Key-value cache | Attention looks backwards, so one pass predicts after every position and earlier keys and values are reused. | 2.1.2, the modeled cost | `pope2023efficiently` (§1, which names the KV cache) |
| 6. Why it is slow | Each pass moves all the weights, memory bandwidth rather than arithmetic often sets its time, the passes are sequential. | 2.1.2, 4.3.1 | `leviathan2023fast` (§1) |
| 7. Guide of `fig:passes` | What the rows and colours of this figure are, and how the last row differs from the first three. | 2.1.2 | own diagram |
| 8. Several tokens in one pass | Why guessed tokens are cheap to check. | 2.1.2 | `chen2023accelerating` (abstract) |

Left out, because no later section uses it: the attention formula, multiple heads, position encodings and normalisation (visible in `fig:llm`, not explained), encoder-decoder models, how language models are pretrained. `fig:llm` is Figure 1 of Y. Hu et al. (arXiv 2502.19732v4, page 2), cropped at 600 DPI to `thesis/assets/llm_architecture.png`. It keeps its own colours, like the other two borrowed figures. The example tokens of `fig:passes` are those of `fig:round-example`. No speed or size in the section is a result of this project.

## Chapters 1 to 3: evidence

Merged on 2026-12-03 from the earlier outline and checked that day against the code and the result files.

| Place | Fact | Evidence |
| --- | --- | --- |
| 1.1 | Fewer than one in five proposals accepted with the untrained 68M drafter and the Qwen target: 18.63% on 320 validation prompts | pack E3 and E4, P2, B1 |
| 1.3 | The research question, in the words of the notes | `notes/idea.md` |
| 1.3 | Design constraint: target never modified. The overhead budget of 10% of a drafter step is no longer in the thesis (author, 2026-12-04): it was never verified, and the only timing on file is far above it ("Do not claim") | `notes/idea.md`, `training_notes/training.md` §1 |
| 1.4, first | Oracle replay | `src/specadapt/oracle.py`, `src/specadapt/decoding.py` (`generate` with `oracle`), `notes/oracle-replay.md` |
| 1.4, others | Bridge with caches, two adapters, stopping rules | packs M1 to M3 |
| 2.1.2 | The greedy round: longest accepted prefix, then the target's own token, both caches cut back | `src/specadapt/decoding.py` (`accepted_prefix`, `CachedModel`, `generate`), `notes/psuedo_code.md` |
| 2.1.2 | Sampled verification is described from the literature only and is not implemented | `training_notes/progress.md` (W11) |
| 2.1.5 | Sequence-level distillation: Kim and Rush train on the teacher's beam search output, this project on the target's greedy answers, so they are cited for the idea and not for the setting. DistillSpec's own result (10% to 45%) is quoted in 2.2.1 only | the papers, pack M2 |

#### Pack M0. Pairs, prompts seen by the models, configurations (3.1, 3.2, 4.1.3)

- Pairs: P1 `JackFram/llama-68m` with `lmsys/vicuna-7b-v1.5` (same tokenizer, control), P2 `JackFram/llama-68m` with `Qwen/Qwen2.5-7B-Instruct` (primary), P3 `JackFram/llama-160m` with the same Qwen target (drafter size). Pinned revisions: `asset_plan.toml`. **Naming (author, 2026-12-03):** the thesis numbers its pairs P1, P2, P3. The thesis's P3 is P4 in the code, the job files, the run records and the training notes, where P3 is the Llama-3.1-8B pair that was never recorded. Those files keep their names.
- The target reads its own chat template, and Vicuna the v1.1 system prompt when its tokenizer has no template. The drafter reads the plain prompt, a blank line and the committed answer, decoded from target tokens and re-encoded every round. Code: `src/specadapt/decoding.py` (`target_prompt`, `draft_prompt`, `generate`).
- The configurations actually run are those of `tab:tiers`. `training_notes/training.md` §1 defines T1 and T2 differently (with bridge and rule included): that was the plan. T1 was never run with a stopping rule, and B1 + M1 at three fixed guesses only on 80 prompts of P2.

#### Pack M1. Vocabulary bridge and caches (3.3)

Explanations in plain words: `first_principle_notes/vocab_bridge/` (one note per part, `pipeline.md` for the whole round). Pseudo-code: `notes/psuedo_code.md`, Algorithm 1.

| Part | What it does | Code |
| --- | --- | --- |
| Simple text bridge (B1) | Decodes the draft tokens with the whole draft context and keeps the appended characters (empty proposal if the context text changes), re-encodes them after the last 16 tokens of the target's context (chat prompt included), falls back to encoding them in isolation if that prefix is not reproduced, never rewrites committed tokens. Keeps up to K tokens with a fixed draft length. With a stopping rule or a label trace the translation is not cut | `src/specadapt/bridge.py` (`text_proposal`), `generate` (`cut`) |
| Direct map | Draft piece to target piece when the plain ASCII text is identical. Only a counter: it is compared with the finished text translation and never changes or skips it. Removed from the thesis (2026-12-04) | `VocabularyBridge.__init__`, `VocabularyBridge.map` |
| Translation cache | Draft tokens to target tokens, exact key of the last 16 target tokens, the last 4 draft context tokens and the draft tokens. One per request, empty translations stored too, written before verification, 4,096 entries, cleared when full | `TokenTrie`, `VocabularyBridge.map` |
| Request cache | One per request, filled from the plain prompt in target tokens, then from committed tokens. N-grams of 2 to 8 tokens to up to K following tokens, a new continuation replaces the stored one unless shorter, 32,768 entries, least recently written evicted. The lookup reads the response only, so it needs two response tokens | `ContinuationCache`, `generate` |
| Seed cache | Optional, read-only, no size limit, n-grams of 3 to 8 tokens with the most frequent full continuation of K tokens, from the target's responses to separate GSM8K training questions, wins only with a strictly longer match. Off in every experiment (`seed_cache` is false in the run summaries) | `FrozenContinuationCache`, `generate` (`seed_cache`), `src/demo/benchmark.py` |

- With a stopping rule a cache hit proposes up to 8 tokens, with a fixed draft length 3 (`cache_k`).
- Shared tokenizer (P1): the draft tokens pass unchanged in every configuration (`same_tokenizer` in `generate` and `VocabularyBridge`). With M1 only the request cache acts, without the text route and the translation cache.

#### Pack M2. Logit alignment (3.4, settings in 4.3.3)

Code: `src/specadapt/alignment.py`, `training/kaggle/train_pair.py`, jobs `training/jobs/{p1,p2,p4}.toml`.

- Signal: the target's recorded greedy answer, not the dataset's. The text is the drafter's view of the prompt plus that answer, in the drafter's tokens. Cross-entropy on answer tokens only. The drafter's end token is added only when the target stopped on its own (`encode_example`).
- Output adapter (T1): frozen drafter, learned bias plus low-rank correction of the output weights, `z = W h + U (D h) + b`. Folding writes new output weights and leaves tied input embeddings untouched (`OutputLogitAdapter`, `merged_linear`).
- LoRA (T2): `W + U D` on the seven projections of every block (q, k, v, o, gate, up, down), rank 16, no extra scaling factor, `U` starts at zero (`LoRAAdapter`, `LowRankLinear`).
- Optimisation: AdamW without weight decay, linear warm-up over 5% of the steps, then cosine decay, 32-bit, batches sorted by length, seed 42 (`M2Trainer.fit`).
- Teacher forcing: training and top-1 agreement both score each answer token given the correct tokens before it (`M2Trainer.fit`, `M2Trainer.evaluate`).
- Folding check: the job aborts if folded and unfolded outputs differ by 0.001 or more (`MERGE_TOLERANCE`, `checked_merge`). Measured values, adapter sizes, batch sizes, the grid and the sweeps: pack E3 and E4. Saved weights: `artifacts/t1.safetensors` and `artifacts/t2.safetensors` of each training run.

#### Pack M3. Adaptive draft length (3.5, protocol in 4.3.5)

Code: `src/specadapt/adaptive_k.py`, `src/specadapt/decoding.py` (`CachedModel.propose`, `generate` with `policy`, `cache_k`, `trace`), `training/kaggle/k_policy.py`, jobs `training/jobs/{p1,p2,p4}-k.toml`. Decisions: `training_notes/iteration.md`, "Decisions".

- Signals: entropy, probability of the first choice, margin between the first two, from the drafter's prediction cast to 32-bit (`token_features`). A cache-hit signal was planned and left out: it is constant when the drafter runs alone to collect labels.
- Entropy rule: continue while the entropy is at most the threshold (`EntropyKPolicy`). Logistic rule: continue while the estimated chance of acceptance is at least the threshold, three standardised inputs, L2 penalty 1.0 without the intercept, fitted on CPU by Newton steps (`LogisticKPolicy.fit`). Objective behind the gradient in the code: summed log loss plus λ/2 times the squared weights, λ = 1.0. Signals are standardised with the mean and the population standard deviation of the labelled guesses.
- AdaEDL's bound 1 − √(γH) falls as H grows, so for a fixed threshold θ its test equals γH > (1 − θ)². This is algebra on the formula quoted in 2.1.6, not a claim about AdaEDL's own threshold, which it adjusts while running ("Improving λ via dynamic updates" and Algorithm 1 of the paper, read on arXiv on 2026-12-03).
- At least 1 and at most 8 tokens per round. The token on which the rule stops is still proposed (`should_continue`).
- Labels: the LoRA drafter replayed alone with the simple text bridge at eight fixed guesses. Guess i counts as accepted when the text of guesses 1 to i is no longer than the text the target accepted in that round. Labels stop at the first rejection (`text_labels`).
- The rule is fitted per pair without the bridge, which is switched on around it afterwards. The output never depends on the rule, because every proposed token is still verified.

#### Pack D1. Datasets and splits (4.1.1)

Files: `training/dataset/splits.toml` (every row with its source, index and hash), `training/build_splits.py`, `training_notes/training.md` §3, `training_notes/data_layout.md`.

| Set | Prompts | Per task | Recorded by both targets |
| --- | --- | --- | --- |
| Training (`train/fit/base`) | 1,440 | 360 | yes |
| Validation (`train/val`) | 320 | 80 | yes |
| Test (`test/core` and `test/expansion`) | 200 and 200 | 50 and 50 | yes, read only by the three test runs of pack E7 |
| Smoke (`smoke`) | 40 | 10 | live check only |
| Development (`dev`) | 12 | maths only | not in the thesis (rule 23) |
| Extra training (`train/fit/extra`) | 3,248 | 1,080, code 8 | no, never used. The plan's "up to 3,254" is an upper limit, not the count |

- Upstream splits (`tab:splits`, counted from `splits.toml` and the saved prompt files on 2026-12-05): training `train` everywhere. Test `test`, Alpaca `train`. Validation `train`, MBPP `validation`. Smoke `train` for GSM8K and Alpaca, `validation` for XSum, `prompt` for MBPP. HumanEval is in the test set only.
- Build order: deduplicate by normalised hash, shuffle with seed 42, fix the test rows first, drop training and validation candidates with a Jaccard similarity of 0.8 or more to a test row of the same task, then slice.
- Overlap checks: the builder stops if two sets share a row (`validate_splits`), and the trainer stops if training and validation share a prompt (`src/specadapt/training_inputs.py`, `load_target`). The test run checks the test prompts against the 1,440 training and 320 validation prompts (`src/specadapt/heldout_inputs.py`). The smoke set is in none of these checks, which 5.2 states.

#### Pack D2. Oracle recording, replay and toolchain (4.1.2)

- Recording: one greedy pass per target, 16-bit, at most 256 tokens, SDPA attention. Test prompts one at a time on an A10, training and validation prompts in batches of 16 on an A10G. Files: the four `manifest.json` under `results/modal/20261123T154925641802Z/oracle-dump/{qwen_7b,vicuna_7b}/{test,train}/`. Code: `modal/overnight_oracles.py`, `modal/stage2_test_oracle.py`.
- Each record keeps prompt tokens, answer tokens, text and stop reason. Each manifest keeps the model revision, tokenizer fingerprint, package versions, GPU and Git commit.
- Replay: only the drafter is loaded, on a Kaggle T4 in 16-bit, batch 1. Each proposal is checked against the record, and the job stops if the replayed answer ever differs from it. Code: `src/specadapt/oracle.py`, `training/kaggle/train_pair.py` (`replay`), `notes/oracle-replay.md`.
- Environment: pinned Docker image (`kernel-metadata.json`), torch 2.10.0+cu128, transformers 4.57.1, accelerate 1.11.0, sentencepiece 0.2.1 (`gpu_config` of each run summary). Dataset revisions: `provenance.dataset_revisions` of each run summary and `asset_plan.toml`.
- Job pipeline: `src/demo/kaggle_run.py` (submits and collects), `src/demo/kaggle_runtime.py` (runs inside the job), one job file per run in `training/jobs/`.
- 137 tests: `results/submission-20261204T140934502024Z.json`, sources in `tests/`. 135 passed there, and the 2 that read stored runs passed on the author's machine (116 before the final evaluation). Recorded GPU spend: `training_notes/progress.md`, not written in the thesis ("Do not claim"). Every run after 2026-11-24 used free Kaggle sessions (`training_notes/iteration.md`).

## Chapter 4 as written (state of 2026-12-02)

What Chapter 4 holds, section by section, for whoever edits or fact-checks it. Figures and tables are listed in reading order, and every number is backed by the evidence packs below. The brief that produced this chapter (the re-plan of 2026-12-02, with its mapping from the older chapter and its formula drafts) is in git history: commit `d000377` and `thesis/archive/2026-12-02-chapter4-replan.patch`.

### Layout

| Section | Holds | Labels |
| --- | --- | --- |
| Chapter overview (unnumbered) | One paragraph announcing 4.1 to 4.4. | |
| 4.1 Experimental configuration | Two sentences: the prerequisites of every experiment, nothing in it is a result. | |
| 4.1.1 Datasets | Order (author, 2026-12-05): the prompts first, then the oracle and how it is merged into the dataset. Why the prompts mix 5 datasets: a drafter may match its target better on one style of text than another, and the 4 kinds of task are OmniDraft's, so 4.4 can compare. `tab:formats` has the columns Task, Source (with the citations) and How the prompt is formed (author, 2026-12-05). The four prompt sets and their jobs (training, validation, test reserved for 4.3.7, smoke for the live check, `tab:splits`). The deterministic split (deduplication, test prompts first, Jaccard 0.8 filter, fixed seed, train and validation checked disjoint). The datasets' reference answers are never used. Why an oracle: the right label for a drafter is its own target's answer, greedy decoding fixes that answer by the prompt, and running a 7B target again for every drafter and setting recomputes the same tokens at the largest cost. What it is: the term from computability theory (a black box that answers one fixed kind of question in a single step, textbook knowledge, not cited) and the definition `eq:oracle`. In practice: a table of each target's greedy answer to every prompt, at most 256 tokens, recorded once, and why knowing only the target's own answer is enough. Its role: the labels the drafters are trained on (training prompts) and scored against (validation prompts), 54,075 answer tokens on the validation prompts for the Qwen target against 46,349 for Vicuna. The merge: each response joined to its prompt by prompt ID, a hash mismatch stops the build. `fig:oracle-data`, caption "How the oracle is merged into the dataset": prompt sets, each target, oracle record, a Merge step, then the training, validation and test uses. | `tab:formats`, `tab:splits`, `eq:oracle`, `fig:oracle-data` |
| 4.1.2 Toolchain | One subsection, no sub-subsections. How the oracle is recorded: one greedy 16-bit pass per target, provenance stored (model, tokenizer and software versions, prompt tokens, hardware), apart from the live check the only step that runs a 7B target and the only one on rented GPUs (A10s on Modal, cap of 25 US dollars; the amount spent is not in the thesis, author 2026-12-05), everything else on the free Kaggle T4 (16 GB, 30 GPU-hours a week). How replay uses it, why it is exact (greedy decoding) and cheap (about 90% less job time on a 12-prompt check against a 4-bit target). What being static allows and costs: drafter-side changes replay freely, a new target, prompt or limit needs a new recording and mismatches are refused, replay counts and never times, covers greedy only, and cannot show that a live target writes the same text (tested in 4.3.1). Pinned versions (PyTorch 2.10, Transformers 4.57.1), 137 tests, the repository. | `fig:pipeline`, `fig:oracle` |
| 4.1.3 Setup configuration | The three pairs and what each comparison mainly changes, with a pointer to 5.2 for what else changes (2026-12-05: never "changes one thing"), P2 as the primary pair, how far the pairs compare (P2 and P3 share recorded answers, P1 is not comparable token for token), the configurations by their names in `tab:tiers`. | `tab:pairs` |
| 4.1.4 Scenarios | One sentence introducing the roadmap, the roadmap (columns Section, Experiment, Question, Setup; no Builds on column and no pair list, the note says all 3 pairs unless stated otherwise, author 2026-12-05), then three plain paragraphs walking through the experiments, each pointing to its subsection. | `tab:experiments` |
| 4.2 Evaluation methods | The three shared measures by reference to Chapter 2 (`eq:acceptance`, `eq:cost`), counts pooled over prompts, c measured in 4.3.1, a single-experiment measure defined in its experiment. Gain and relative cost. Why acceptance alone misleads. The conventions: replay, 320 validation prompts, greedy, three guesses, at most 256 tokens, no confidence intervals, 4.3.7 as the exception to both (400 test prompts, 95% intervals), no measured speed, identical answers within a pair, the live check the one exception. | `eq:relative` |
| 4.3 Experiments | One opening paragraph, then the seven experiments. | |
| 4.3.1 Live check of the 3 pairs | | `eq:step-ratio`, `tab:stage1` |
| 4.3.2 Untrained baseline | | `tab:b1-task` |
| 4.3.3 Logit alignment | | `eq:top1`, `tab:grid`, `tab:training`, `tab:adapters`, `fig:acceptance-pairs`, `tab:alignment-headline`, `fig:acceptance-task`, `tab:gains`, `fig:top1` |
| 4.3.4 The bridge with a trained drafter | | `eq:cache-share`, `tab:m1-arms`, `fig:m1-arms` |
| 4.3.5 Adaptive draft length | | `eq:auc`, `eq:ceiling`, `tab:k-auc`, `tab:k-ceiling` |
| 4.3.6 Full method comparison | | `eq:mean-k`, `fig:k-arms`, `tab:k-arms-p1`, `tab:k-arms-p2`, `tab:k-arms-p3`, `fig:cache-match`, `tab:k-cache` |
| 4.3.7 Final evaluation | | `eq:interval`, `tab:heldout-acceptance`, `tab:heldout-tasks`, `tab:heldout-cost` (2026-12-05: the section ends on `tab:heldout-cost` and its summary, the T0 breakdown is in 4.4) |
| 4.4 Discussion of results | The acceptance reading, the modeled-cost reading with the share recovered by T0, why the two readings differ and why the cost reading has the weaker footing, the relation to Chapter 2 under the rules for numbers from other papers. | `eq:recovered`, `tab:heldout-t0` (2026-12-05: T0 against B1 on test, acceptance, tokens per call and drafter steps with changes from B1, no relative cost, which is in `tab:heldout-cost`. Placed after the paragraph on how T0 drafts less, and cited for the T0 claims), `tab:rw-omnidraft`, `tab:rw-setup` |

In all: 9 figures (`fig:oracle-data` in 4.1.1 since 2026-12-05, after `eq:oracle`), 24 tables (`tab:rw-setup` and `tab:heldout-t0` since 2026-12-05) and 10 displayed formulas. The section labels of the experiments are `sec:exp-live`, `sec:exp-baseline`, `sec:exp-alignment`, `sec:exp-bridge`, `sec:exp-adaptive`, `sec:exp-full` and `sec:exp-heldout`. Chapter 2 points to `sec:exp-alignment` (a table note), Chapter 3 to `sec:exp-alignment` (adapter sizes and folding check), Chapter 5 to `sec:discussion`, and 1.5 to `sec:exp-adaptive` and `sec:exp-full`.

### Every experiment

Four parts in this order, as plain paragraphs with no run-in labels (rule 19): the purpose (the question, why it is asked now), the setup and the measures new in this experiment with their formulas, the results with every table and figure read in the text, and a closing paragraph that answers the purpose, gives the scope and the limit of the evidence, and says what the next experiment takes from it (rule 21).

### What each experiment shows

**4.3.1 Live check of the 3 pairs.** P1, P2, P3, untrained drafters (B1), 40 smoke prompts, 16-bit targets live on an A10, three guesses per round, the target alone as reference, then a replay of the same prompts. Measures: live acceptance, the step ratio (`eq:step-ratio`), output match out of 40, replay against live with a tolerance of half a point set in advance. Shows: the untrained drafters are usable (25.19%, 20.20%, 26.35% live acceptance). A drafter step costs 0.058, 0.062 and 0.231 of a target step, bridge time included, the values of c of every later modeled cost. The targets wrote about 28 tokens per second one prompt at a time. Replay agreed with live within the tolerance on all three pairs, as recorded in the project log, and every later experiment relies on it. Live answers differed from the target alone on 1, 6 and 4 of 40 prompts, short of the 99% requirement, carried to the limitations. A repeat on T4 GPUs traces its own mismatches to near-ties under 16-bit rounding: one sentence in the note of `tab:stage1`, an accepted trade-off and not a finding (author, 2026-12-03). Limit: c is one measurement on 40 prompts with untrained drafters on one GPU. Evidence: pack E2.

**4.3.2 Untrained baseline.** P1, P2, P3, B1, replay on the 320 validation prompts (80 per task), three guesses. No new measure. Shows: 24.90% (P1), 18.63% (P2) and 23.93% (P3) of proposals accepted. P2 is lowest overall and on every task, code is the hardest task on all three pairs. These rows are the reference for every gain and relative cost. Limit: validation prompts, replay, one configuration. Evidence: packs E3 and E4, rows B1.

**4.3.3 Logit alignment.** Each adapter trained on every pair with the same grid (`tab:grid`) and recipe (`tab:training`), the best setting chosen by top-1 agreement (`eq:top1`) on the validation answers, folded and replayed on the same 320 prompts. Adapter sizes and the folding check (largest output change far below 0.001) in `tab:adapters`. Job times of about 22, 30 and 97 minutes on one T4, development times and not decoding speeds. The same validation prompts choose and report, stated plainly. Shows: LoRA gains 13.83, 12.83 and 16.55 pp (P1, P2, P3), the output adapter 4.76, 4.75 and 6.26 pp. Gains are concentrated in maths and code on the Qwen pairs and spread more evenly on P1, and instruction following gains least with LoRA on every pair. The chosen setting is the largest learning rate tried on all three pairs, so these are the best settings tried. The adapter with the higher top-1 agreement has the higher acceptance on every pair, a consistent pattern, not a demonstrated correlation. Limits: one seed, selection and report on the same prompts, no test-set result. P3's larger gain is not attributed to drafter size (its adapter is six times larger and its batch smaller), and why tasks differ was not tested. Evidence: packs E3 and E4.

**4.3.4 The bridge with a trained drafter.** P2 only, replay on 80 validation prompts (the first 20 per task), three guesses, no seed cache, four arms: untrained and LoRA drafter, each with the simple text bridge and with the full bridge (M1). All four produce the same 14,976 tokens. Measures: tokens per target call, drafter steps, modeled cost, and the share of rounds served by the cache (`eq:cache-share`). Shows: with the untrained drafter the bridge helps on both fronts (acceptance 18.73% to 20.28%, tokens per call 1.512 to 1.564, drafter steps down about a fifth, cost 0.785 to 0.737). With the LoRA drafter tokens per call do not move (1.824 against 1.821) while drafter steps still fall about a fifth, so the cost falls less (0.650 to 0.631): the bridge saves drafter work, not target work. Training alone lowers the cost more (0.785 to 0.650). The LoRA half is confirmed on 320 prompts in 4.3.5. Limits: one pair, 80 prompts, no confidence interval. That the cache and a trained drafter compete for the same easy tokens is labelled a hypothesis and was not tested. Evidence: pack E5.

**4.3.5 Adaptive draft length.** M3 alone on the LoRA drafter, without the full bridge. One job per pair in five stages: two gates reproducing the counts of 4.3.3 (all passed), labels from an eight-guess replay of the LoRA drafter on 720 training and the validation prompts with the logistic rule fitted on training labels only, the ceiling, the threshold choice (10th to 90th percentile of the rule's signal, 80-prompt validation subset, lowest modeled cost kept), and the replay of the configurations on all 320 validation prompts, of which this section reads those that add a rule to the LoRA drafter. Kept thresholds: 30th or 50th percentile for the logistic rule, 50th or 70th for entropy. Thresholds are chosen by cost, never by acceptance. Stated consequences: the 80 threshold prompts are among the 320 reported, and the rule is fitted on prompts the drafter was trained on. Measures: AUC (`eq:auc`), the ceiling and the share of the gap closed (`eq:ceiling`), cuts against three fixed guesses. Shows: validation AUCs of 0.82 to 0.85, logistic ahead of entropy by at most 0.01, and labels accepted more often on the training prompts (3 to 4 pp on P1 and P2, 10 on P3). A stopping rule lowers the LoRA drafter's cost on every pair, by 5.4%, 4.5% and 10.6% (logistic) and 4.7%, 3.8% and 10.7% (entropy), the two rules within 0.005 in cost. It closes about a third of the gap to the ceiling on P1 and P2 and about half on P3, and the ceiling cannot be reached. Eight fixed guesses are worse than three on every pair. Limits: validation prompts in replay, thresholds chosen on 80 of the 320 reported prompts, one seed, no confidence intervals, and a modeled cost that leaves out the rule and rests on c measured once. Evidence: pack E6.

**4.3.6 Full method comparison.** The final replay of the same job: seven configurations on all 320 validation prompts, with the thresholds of 4.3.5. T0 has its own entropy thresholds, from the untrained drafter's labels on 80 training prompts, and on P3 the kept one is the 10th percentile, the edge of the grid. Measures: cache acceptance by match length, mean draft length (`eq:mean-k`, tokens and not the steps S of the cost). Shows: on P3 the untrained baseline is modeled as slower than the target alone. The bridge lowers the cost on every pair, with a fixed draft length and with the logistic rule. On P1, where nothing is translated and only the request cache acts, it saves about a quarter of the drafter steps at nearly the same tokens per call. Its effect there is close to that on P2 and smaller than on P3. The full method is cheapest on every pair (0.737 of B1 on P1, 0.752 on P2, 0.657 on P3). The LoRA half of 4.3.4 is confirmed on 320 prompts. The rule keeps proposals near three tokens where drafter steps are cheap (P1, P2) and cuts them below two on P3, saving about a third of the drafter's steps there. Two-token matches are the most common cache proposals and the least accepted, and with eight-token proposals the drafter's own rounds are accepted far more often. Limits: those of 4.3.5, and the modeled cost also leaves out the bridge and the caches. Evidence: pack E6.

**4.3.7 Final evaluation.** (Author, 2026-12-05: the PDF says "final evaluation" and "test prompts", never "held-out" or "held back". Labels, code and file names keep `heldout`.) P1, P2, P3, nine configurations (the seven of 4.3.6, T1 and B1 + M1 with K = 3), one replay of the 400 test prompts per pair, 100 per task, code 50 MBPP and 50 HumanEval. Adapters, rules, thresholds and step ratios locked before the run, and B1, T1 and T2 first reproduced on validation. Measure: the 95% interval of a paired bootstrap (`eq:interval`), prompts resampled inside each task, 10,000 repetitions, seed 42. It covers the prompts, not retraining. Shows: every claim of the plan holds on every pair it applies to. LoRA gains 12.02, 11.13 and 14.24 pp, the output adapter 3.74, 3.94 and 5.05 pp. LoRA's acceptance is within 0.6 pp of validation and the untrained drafter's is 1.2 to 2.0 pp higher, so LoRA's gain is 1.7 to 2.3 pp smaller. On the sources both sets share its gain is within 1.5 pp of validation, and on HumanEval it is clearly smaller than on MBPP. The full method is cheapest on every pair (0.760, 0.769, 0.670 of B1). T0 recovers 52%, 52% and 75% of that saving. Does not carry over: T1's gain on instruction following and summarization on P1 (intervals contain zero), and B1 on P3 as slower than the target alone (0.994, validation 1.025). Limits: one replay, adapters trained once, the same modeled cost. Evidence: pack E7.

**4.4 Discussion of results.** (Since 2026-12-05 the section gives the test values of pack E7: the output adapter recovers 31% to 36% of LoRA's gain, T0 recovers 52%, 52% and 75% of the saving, the rules cut 3.7% to 10.5%, and `tab:rw-omnidraft` has test rows for P2. The tokens per call against Spec-Bench stay validation values and say so. The values below are the validation ones.) By acceptance, LoRA does most of the work, the output adapter recovers about a third of LoRA's gain (34.4%, 37.0%, 37.8%), and the training-free bridge raises only the untrained drafter's acceptance. By modeled cost, T0 recovers a little under half (P1 and P2) and about seven tenths (P3) of the cheapest configuration's saving (`eq:recovered`), and on P3 it is cheaper than the LoRA drafter with three fixed guesses. T0 gets there by drafting less: drafter steps fall by half or more, tokens per call rise somewhat on P1, stay close on P2 and fall somewhat on P3. Relation to Chapter 2: P1 tokens per call 1.75 to 2.14 with LoRA and 2.27 with the rule, against Spec-Bench's 2.28, LoRA's acceptance at or above OmniDraft's published one (`tab:rw-omnidraft`), the rule's 3.8% to 10.7% against AdaEDL's 2% to 10%, the P3 baseline in line with Timor et al.'s warning, none of them a matched run. Evidence: pack 4.4. Comparison with OmniDraft, read in the proceedings PDF (NeurIPS 2025, papers.nips.cc) on 2026-12-04: code not released (checklist item 5, answer No, legal review pending), 3 runs with different seeds (A.2), test sets of 200, 228, 100 and 100 prompts (Table 9), temperature 0.01 and acceptance averaged over decoding steps (§4), draft length of Table 1 not stated. Table 5 (Llama3-8B, GSM8K subset, full method): acceptance 0.46 at k = 3 and 0.41 at k = 4. Ours: 80 validation prompts per task, also used for selection, one seed, code from MBPP only, K = 3, acceptance pooled over all guesses.

### Formulas

Every formula uses the `#formula(...)` cheat-sheet form. Symbols follow the two equations of Chapter 2 (A accepted, P proposed, G generated tokens, R rounds, S drafter steps, c step ratio).

| Label | Section | Measure | Code |
| --- | --- | --- | --- |
| `eq:oracle` | 4.1.1 | the oracle O(x, t): the next token of the target's greedy answer to x after its first t tokens, 0 ≤ t < N, N at most 256 (a definition, not a measure) | `src/specadapt/oracle.py` |
| `eq:relative` | 4.2 | gain Δ in pp and relative cost ρ against B1 | `training/kaggle/train_pair.py` (`t2_gain_pp`), `training/kaggle/k_policy.py` (`cost_vs_b1_k3`) |
| `eq:step-ratio` | 4.3.1 | step ratio c, B1's simple text bridge included, M1's caches and M3's rules not | `modal/stage1_smoke.py` |
| `eq:top1` | 4.3.3 | top-1 agreement M / T, with T counted in the drafter's own tokenization (62,972 for P2 and P3, 46,387 for P1, not the answer-token counts of 4.1.1) | training run summary, key `trials` |
| `eq:cache-share` | 4.3.4 | share of rounds served by the cache | `training/kaggle/m1_combo.py` (`rates`) |
| `eq:auc` | 4.3.5 | AUC, Mann-Whitney form with ties counted half | `src/specadapt/adaptive_k.py` (`auc`), scores in `training/kaggle/k_policy.py` |
| `eq:ceiling` | 4.3.5 | oracle lower bound C_oracle and fraction of the gap closed | `training/kaggle/k_policy.py` (`ceiling`) |
| `eq:mean-k` | 4.3.6 | mean draft length D / (R − R_cache), D the proposed tokens without an end-of-sequence guess, not the steps S (P2 baseline: 107,433 tokens against 107,338 steps) | `training/kaggle/m1_combo.py` (`rates`, `mean_k`), `src/specadapt/decoding.py` (`draft_tokens`) |
| `eq:interval` | 4.3.7 | 95% confidence interval, percentiles 2.5 and 97.5 of 10,000 paired bootstrap repetitions | `training/heldout_report.py` (`draw_weights`, `estimate`) |
| `eq:recovered` | 4.4 | share of the cheapest configuration's saving recovered by T0 | derived, pack 4.4 |

Inline, not displayed: output match, the replay-against-live difference, the folding check, the threshold choice, the percentage cut against three fixed guesses, and the ratio of the two adapters' gains.

### Forward pointers

The chapter is linear apart from these: the chapter opening and the Scenarios roadmap and walk-through, which announce what follows by design, 4.1.1 to 4.1.2 (how the oracle is made), 4.1.2 to 4.3.1 (replay checked against live), 4.2 to 4.3.1 (the values of c), 4.3.4 to 4.3.6 (the LoRA half confirmed on 320 prompts), and 4.3.5 to 4.3.6 (the full set of configurations from the same replay). Any other reference points back.

### Checks before an edit of Chapter 4 is done

1. **Labels.** The 8 figures, 18 tables and 8 formulas above still exist, and no reference is undefined.
2. **Numbers.** Each number in the chapter matches its evidence pack. Rule 23 is the only reason a number leaves the chapter.
3. **Linear.** No forward pointer beyond the list above.
4. **Same template.** All seven experiments have the four parts, in order, with no run-in labels and no experiment numbers (rule 24).
5. **Grounded.** Each closing sentence points to a table cell of the same experiment or to its pack. Hypotheses are labelled.
6. **Build.** The `thesis-pdf` build passes (captions, stacked figures, paragraphs per section, page fill). Loose pages are reported, not padded.
7. **Overleaf.** The LaTeX mirror is synced only when the author asks.

### Evidence packs

Extracted by script from the result files on 2026-12-02, for fact-checking Chapter 4. The files named here are published in `results/` (since 2026-12-06). Where a pack and the thesis disagree, re-open the file named in the pack. Percentages and costs are rounded here to more digits than the thesis prints.

#### Pack E1. The replay saving of 4.1.2

File: `results/oracle_runtime_comparison.json` (12 maths test prompts, 512 tokens, one live run with a 4-bit target on the T4 against two replays). Prose record: `notes/oracle-replay.md`, "Validation and runtime comparison". The rest of the October pilot this run belonged to is removed from the thesis (rule 23). Its full pack is in commit `d000377`.

| `measurements[]` | Job seconds on the T4 (`submission_seconds`) | Decoding seconds | Acceptance | Generated tokens | Models loaded | Cut in job time |
| --- | --- | --- | --- | --- | --- | --- |
| full | 807.0 | 571.2 | 27.87% | 3,424 | qwen_7b, llama_68m | reference |
| replay1 | 80.2 | 12.6 | 27.89% | 3,423 | llama_68m | 90.06% |
| replay2 | 71.4 | 12.6 | 27.89% | 3,423 | llama_68m | 91.15% |

- Live run (`phase = full`): `live_exact_matches` = 11 of 12. Both replays: `counter_differences_vs_live` = [10] (prompt index 10). The command-to-result saving seen from the author's machine is smaller and unstable (`client_time_reduction_percent` 59.6% and 7.4%), because it includes queueing: the 90% is the job's own running time.

#### Pack E2. Live check of the 3 pairs (4.3.1)

Files: `results/modal/20261123T141520817523Z/smoke-vicuna_7b.json` (P1) and `smoke-qwen_7b.json` (P2, P3), key `pairs`. Code: `modal/stage1_smoke.py`.

| Pair | `accepted` / `proposed` | `acceptance` | `ratio` (c) | `same_output_count` | Target tokens per second, one prompt at a time | Recording GPU |
| --- | --- | --- | --- | --- | --- | --- |
| P1 | 2,582 / 10,250 | 25.19% | 0.0575 | 39 / 40 | 28.7 | NVIDIA A10 |
| P2 | 2,454 / 12,146 | 20.20% | 0.0623 | 34 / 40 | 28.3 | NVIDIA A10 |
| P3 | 2,878 / 10,921 | 26.35% | 0.2315 | 36 / 40 | 28.3 | NVIDIA A10 |

- How `ratio` is computed (`stage1_smoke.py`): drafter step = (drafter seconds + bridge seconds) ÷ drafter steps, over the 40 prompts decoded with B1; target step = target model seconds ÷ target steps, in the target-alone run of the same prompts.
- Replay against live, same 40 prompts: gaps of 0.00112 (P1), 0.00183 (P2) and 0.00053 (P3) in acceptance, against a limit of 0.005 set in advance. Source: `results/submission-20261123T144002663579Z.json`, `outputs.smoke_replay.json` (collected on 2026-12-06; the same values as `training_notes/progress.md`, stage 1 row). The thesis says "recorded in the project log" and prints no gap per pair.
- Repeat of the output match on two Kaggle T4s, 16-bit, same 40 prompts (`results/runs/20261203T144555190521Z/summary.json`, key `targets`): 38 (P1), 38 (P2) and 36 (P3, `P4` in the file) of 40. At the first difference of each of the 8 mismatches, the two tokens written are the target's two best, and a 32-bit pass puts them 0.004 to 0.024 apart (`mismatches[].fp32.top`). No cache-state errors, no invalid token IDs, and changing the proposed tokens never changed the scores before them (40 of 40 prompts per target). The A10 mismatches themselves were not examined, so the thesis states the cause for the repeat only. The script (`exactness_probe.py`) is not in the repository, its hash is in the submission file.

#### Pack E3 and E4. Untrained baseline and logit alignment (4.3.2, 4.3.3)

Files: `results/runs/<run>/summary.json`, keys `tiers`, `trials`, `t2_gain_pp`, `t1_gain_pp`, `minutes_per_phase`, `gpu_config`. Runs: P1 `20261126T144529500687Z`, P2 `20261124T052050221490Z`, P3 `20261126T143216954422Z`. All three: 1,440 training prompts, 320 validation prompts, verdict pass.

| Pair | Drafter | Accepted / proposed | Acceptance | Gain (pp) | Top-1 agreement (`matched_answer_tokens` / `answer_tokens`) | `merge_error` | Parameters in the saved weights |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | B1 | 19,817 / 79,588 | 24.90% |  |  |  |  |
| P1 | T1 | 21,614 / 72,883 | 29.66% | +4.76 | 0.5167 (23,970 / 46,387) | 3.91e-05 | 556,288 in 3 tensors |
| P1 | T2 | 24,732 / 63,853 | 38.73% | +13.83 | 0.6140 (28,482 / 46,387) | 4.10e-05 | 565,248 in 28 tensors |
| P2 | B1 | 18,316 / 98,317 | 18.63% |  |  |  |  |
| P2 | T1 | 20,836 / 89,120 | 23.38% | +4.75 | 0.4995 (31,456 / 62,972) | 3.81e-05 | 556,288 in 3 tensors |
| P2 | T2 | 24,772 / 78,735 | 31.46% | +12.83 | 0.5995 (37,753 / 62,972) | 4.20e-05 | 565,248 in 28 tensors |
| P3 | B1 | 21,411 / 89,483 | 23.93% |  |  |  |  |
| P3 | T1 | 24,186 / 80,124 | 30.19% | +6.26 | 0.5797 (36,506 / 62,972) | 2.86e-05 | 556,288 in 3 tensors |
| P3 | T2 | 28,167 / 69,590 | 40.48% | +16.55 | 0.6850 (43,134 / 62,972) | 1.39e-04 | 3,391,488 in 168 tensors |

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
| P3 | B1 | 8,001 / 29,205 = 27.40% | 7,123 / 33,685 = 21.15% | 4,896 / 20,205 = 24.23% | 1,391 / 6,388 = 21.78% |
| P3 | T1 | 9,212 / 25,221 = 36.53%, +9.13 | 8,596 / 29,045 = 29.60%, +8.45 | 4,960 / 19,483 = 25.46%, +1.23 | 1,418 / 6,375 = 22.24%, +0.47 |
| P3 | T2 | 10,781 / 21,124 = 51.04%, +23.64 | 10,523 / 24,013 = 43.82%, +22.68 | 5,300 / 18,598 = 28.50%, +4.27 | 1,563 / 5,855 = 26.70%, +4.92 |

Selection sweep, top-1 agreement of all twelve candidates per pair (`trials`):

| Pair | T2 lr 1e-4, epochs 2 / 4 | T2 lr 3e-4, epochs 2 / 4 | T2 lr 1e-3, epochs 2 / 4 | T1 rank 8, lr 1e-3 / 3e-3 / 1e-2 | T1 rank 16, lr 1e-3 / 3e-3 / 1e-2 |
| --- | --- | --- | --- | --- | --- |
| P1 | 0.5323 / 0.5415 | 0.5693 / 0.5802 | 0.6012 / 0.6140 | 0.4841 / 0.4984 / 0.5048 | 0.4878 / 0.5016 / 0.5167 |
| P2 | 0.5049 / 0.5186 | 0.5503 / 0.5638 | 0.5889 / 0.5995 | 0.4462 / 0.4695 / 0.4874 | 0.4546 / 0.4802 / 0.4995 |
| P3 | 0.6386 / 0.6494 | 0.6629 / 0.6722 | 0.6796 / 0.6850 | 0.5355 / 0.5554 / 0.5682 | 0.5443 / 0.5660 / 0.5797 |

| Pair | Ratio of gains, T2 ÷ T1 | Share of T2's gain reached by T1 | Job minutes (`minutes_per_phase`, summed) | Batch (`gpu_config`) | Git state |
| --- | --- | --- | --- | --- | --- |
| P1 | 2.91 | 34.4% | 21.5 | 16 sequences, 16,000 tokens | 28e7f85, clean |
| P2 | 2.70 | 37.0% | 29.8 | 16 sequences, 16,000 tokens | f5f1767, dirty (a notes file only, see the run register) |
| P3 | 2.64 | 37.8% | 96.8 | 8 sequences, 8,000 tokens | 8f401c9, clean |

Shared recipe (`gpu_config`, identical on the three runs except the batch): optimiser adamw, weight decay 0.0, warm-up fraction 0.05, schedule cosine, training precision float32, replay precision float16, seed 42. Packages: torch 2.10.0+cu128, transformers 4.57.1, accelerate 1.11.0, sentencepiece 0.2.1.

#### Pack E5. The bridge with a trained drafter (4.3.4)

File: `results/runs/20261124T063633692969Z/summary.json`, keys `arms`, `vs_b1_baseline`. Per-prompt counts: `artifacts/{B1-baseline,B1-m1,T2-baseline,T2-m1}.json`. Job: `training/jobs/p2-m1-combo.toml`, script `training/kaggle/m1_combo.py`. P2, 80 validation prompts (the first 20 per task), `cost_ratio` = 0.0623, `seed_cache` = False, Git clean.

| Arm | Accepted / proposed | Acceptance | Rounds | Generated | Tokens per call | Drafter steps | Cache rounds (share) | Modeled cost | Relative to B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `B1-baseline` | 5,092 / 27,186 | 18.73% | 9,905 | 14,976 | 1.5120 | 29,686 | 0 (0.0%) | 0.7849 | 1.0000 |
| `B1-m1` | 5,421 / 26,729 | 20.28% | 9,578 | 14,976 | 1.5636 | 23,397 | 1,773 (18.5%) | 0.7369 | 0.9388 |
| `T2-baseline` | 6,793 / 21,929 | 30.98% | 8,209 | 14,976 | 1.8243 | 24,514 | 0 (0.0%) | 0.6501 | 0.8283 |
| `T2-m1` | 6,776 / 22,411 | 30.24% | 8,224 | 14,976 | 1.8210 | 19,662 | 1,636 (19.9%) | 0.6309 | 0.8039 |

- Bridge on the untrained drafter: acceptance +1.55 pp, tokens per call +3.4%, drafter steps -21.2%, modeled cost -6.1%.
- Bridge on the LoRA drafter: acceptance -0.74 pp, tokens per call -0.2%, drafter steps -19.8%, modeled cost -3.0%.
- Training alone (B1 to T2, simple bridge): modeled cost -17.2%.

#### Pack E6. Adaptive draft length and the full method (4.3.5 and 4.3.6)

Files: `results/runs/<run>/summary.json`, keys `gates`, `prompts`, `labels`, `policy_fit`, `ceiling`, `sweeps`, `arms`, `decision`. Per-prompt counts: `artifacts/arm-*.json`. Runs: P1 `20261127T021809418137Z` (`gates`, `labels`, `policy_fit`, `ceiling`, `sweeps` of the two T2 rules) and `20261204T050520390252Z` (`arms`, and `t0_threshold_diagnostic` for T0's thresholds, with the weights, rule and thresholds of the first), P2 `20261126T142508996346Z`, P3 `20261127T021748338460Z`. All: verdict pass, Git clean, `gates.b1_exact` true, `gates.t2_gap_pp` 0.0, prompts 320 validation, 80 threshold subset, 720 training for labels, 80 training for the untrained drafter's thresholds.

Labels and rule quality (`policy_fit.fit`, `policy_fit.val`, `policy_fit.gap`):

| Pair | Labels, training / validation | Share accepted, training / validation (gap) | Logistic AUC, training / validation | Entropy AUC, training / validation | Logistic − entropy, validation |
| --- | --- | --- | --- | --- | --- |
| P1 | 106,321 / 45,320 | 64.60% / 60.85% (3.75 pp) | 0.8548 / 0.8417 | 0.8432 / 0.8324 | 0.0093 |
| P2 | 128,996 / 56,872 | 59.05% / 55.85% (3.20 pp) | 0.8439 / 0.8309 | 0.8335 / 0.8231 | 0.0078 |
| P3 | 129,830 / 57,342 | 75.34% / 65.34% (10.00 pp) | 0.8741 / 0.8490 | 0.8649 / 0.8466 | 0.0024 |

Per-task validation AUC, logistic / entropy (`policy_fit.val.per_task`):

| Pair | Maths | Code | Instruction | Summarization |
| --- | --- | --- | --- | --- |
| P1 | 0.827 / 0.817 | 0.835 / 0.825 | 0.840 / 0.831 | 0.874 / 0.868 |
| P2 | 0.820 / 0.808 | 0.824 / 0.818 | 0.821 / 0.814 | 0.852 / 0.847 |
| P3 | 0.841 / 0.838 | 0.844 / 0.840 | 0.840 / 0.839 | 0.854 / 0.857 |

Fitted logistic rule (`policy_fit.weights`; inputs standardised, order entropy, probability of the first choice, margin):

| Pair | Coefficients | Intercept | L2 | Samples |
| --- | --- | --- | --- | --- |
| P1 | -0.405, 0.522, 0.703 | 0.904 | 1.0 | 106,321 |
| P2 | -0.408, 0.627, 0.529 | 0.540 | 1.0 | 128,996 |
| P3 | -0.520, 0.174, 0.937 | 1.621 | 1.0 | 129,830 |

Threshold choice on the 80-prompt validation subset (`sweeps.*.points`, `sweeps.*.chosen`): modeled cost at the 10th / 30th / 50th / 70th / 90th percentile of the rule's score on the training labels, chosen percentile in bold:

| Pair | Entropy rule, untrained drafter with the bridge (T0) | Entropy rule, LoRA drafter | Logistic rule, LoRA drafter |
| --- | --- | --- | --- |
| P1 | 0.6001 / 0.5874 / **0.5810** / 0.5914 / 0.6400 (chosen: 50th, mean draft length 1.91) | 0.6344 / 0.5748 / 0.5288 / **0.5074** / 0.5250 (chosen: 70th, mean draft length 3.15) | 0.5229 / **0.5032** / 0.5267 / 0.5762 / 0.6343 (chosen: 30th, mean draft length 3.10) |
| P2 | 0.7031 / **0.6972** / 0.7025 / 0.7259 / 0.7971 (chosen: 30th, mean draft length 1.30) | 0.7236 / 0.6732 / 0.6320 / **0.6277** / 0.6664 (chosen: 70th, mean draft length 3.12) | 0.6664 / **0.6232** / 0.6330 / 0.6737 / 0.7240 (chosen: 30th, mean draft length 3.09) |
| P3 | **0.7727** / 0.7766 / 0.8223 / 0.9387 / 1.2137 (chosen: 10th, mean draft length 1.04) | 0.8004 / 0.7623 / **0.7272** / 0.7483 / 0.8975 (chosen: 50th, mean draft length 1.82) | 0.8977 / 0.7444 / **0.7269** / 0.7622 / 0.8006 (chosen: 50th, mean draft length 1.81) |

The seven configurations on all 320 validation prompts (`arms`). Modeled cost recomputed here as (rounds + c × drafter steps) ÷ generated tokens and equal to the stored value on all 21 rows:

P1, c = 0.0575, generated tokens 46,349 in every arm:

| Arm | Accepted / proposed | Acceptance | Rounds | Tokens per call | Drafter steps | Drafted tokens | Mean draft length | Cache rounds (share) | Modeled cost | Relative to B1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `B1-k3` | 19,817 / 79,588 | 24.90% | 26,563 | 1.7449 | 79,689 | 79,689 | 3.000 | 0 (0.0%) | 0.6720 | 1.0000 |
| `T0-b1-m1-entropy` | 21,082 / 81,443 | 25.89% | 25,300 | 1.8320 | 36,114 | 36,118 | 1.851 | 5,787 (22.9%) | 0.5907 | 0.8790 |
| `T2-k3` | 24,732 / 63,853 | 38.73% | 21,656 | 2.1402 | 64,487 | 63,948 | 2.953 | 0 (0.0%) | 0.5472 | 0.8144 |
| `T2-k3-m1` | 24,335 / 65,239 | 37.30% | 22,047 | 2.1023 | 47,708 | 47,310 | 2.951 | 6,016 (27.3%) | 0.5349 | 0.7960 |
| `T2-entropy` | 25,845 / 62,550 | 41.32% | 20,543 | 2.2562 | 63,318 | 62,776 | 3.056 | 0 (0.0%) | 0.5218 | 0.7765 |
| `T2-logistic` | 25,967 / 61,586 | 42.16% | 20,421 | 2.2697 | 62,268 | 61,763 | 3.024 | 0 (0.0%) | 0.5178 | 0.7706 |
| `T2-logistic-m1` | 26,007 / 80,003 | 32.51% | 20,375 | 2.2748 | 45,065 | 44,686 | 2.815 | 4,501 (22.1%) | 0.4955 | 0.7374 |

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

P3, c = 0.2315, generated tokens 54,075 in every arm:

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
| P1 | 5.37% | 4.65% | 0.0039 (logistic ahead) | -2.26% | -4.31% | -3.4% | 2.140 → 2.270 | `T2-logistic-m1` (0.7374 of B1) |
| P2 | 4.54% | 3.80% | 0.0048 (logistic ahead) | -3.16% | -3.90% | +0.3% | 1.841 → 1.947 | `T2-logistic-m1` (0.7518 of B1) |
| P3 | 10.58% | 10.72% | 0.0012 (entropy ahead) | -6.71% | -7.31% | -34.3% | 2.081 → 1.967 | `T2-logistic-m1` (0.6571 of B1) |

Ceiling (`ceiling`, `decision`, and `labels.T2-k8-val` for the eight-guess replay):

| Pair | Eight fixed guesses | Three fixed guesses | Logistic rule | Ceiling | Cut by the rule | Cut at the ceiling | Share of the gap closed | Drafter steps the ceiling saves from the eight-guess replay |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | 0.5873 | 0.5472 | 0.5178 | 0.4628 | 5.37% | 15.43% | 0.348 | 68.6% |
| P2 | 0.7195 | 0.6441 | 0.6148 | 0.5494 | 4.54% | 14.71% | 0.309 | 72.0% |
| P3 | 1.1191 | 0.8126 | 0.7266 | 0.6441 | 10.58% | 20.73% | 0.510 | 65.7% |

Cache proposals by the length of the matched ending (`arms.<arm>.cache.by_match_length`, `.cache.draft_round_acceptance`). Cells are rounds, acceptance:

| Pair | Arm (cache proposes) | 2 | 3 | 4 | 5 | 6 | 7 | 8 | Share of cache rounds at length 2 | Drafter rounds, acceptance |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | `T2-k3-m1` (3 tokens) | 2,608, 32.94% | 888, 40.92% | 538, 45.69% | 503, 52.39% | 381, 56.98% | 169, 56.61% | 929, 68.86% | 43.4% | 34.51% |
| P1 | `T2-logistic-m1` (up to 8) | 2,641, 18.18% | 879, 23.23% | 323, 25.89% | 134, 29.06% | 65, 40.16% | 43, 29.74% | 416, 49.59% | 58.7% | 39.75% |
| P1 | `T0-b1-m1-entropy` (up to 8, untrained drafter) | 3,618, 17.14% | 1,222, 22.70% | 330, 23.07% | 145, 31.74% | 46, 39.89% | 34, 27.92% | 392, 51.42% | 62.5% | 31.28% |
| P2 | `T2-k3-m1` (3 tokens) | 2,875, 30.19% | 1,071, 38.99% | 659, 38.81% | 253, 44.93% | 325, 46.80% | 182, 49.63% | 578, 66.44% | 48.4% | 28.64% |
| P2 | `T2-logistic-m1` (up to 8) | 2,951, 14.90% | 906, 19.13% | 362, 26.62% | 122, 21.87% | 67, 22.94% | 42, 34.17% | 254, 46.84% | 62.7% | 31.91% |
| P2 | `T0-b1-m1-entropy` (up to 8, untrained drafter) | 4,249, 15.60% | 1,340, 19.23% | 307, 22.66% | 86, 21.47% | 49, 20.52% | 17, 14.29% | 235, 52.56% | 67.6% | 27.24% |
| P3 | `T2-k3-m1` (3 tokens) | 2,575, 29.78% | 1,122, 38.38% | 714, 39.00% | 268, 47.26% | 278, 45.36% | 192, 52.44% | 580, 66.26% | 44.9% | 37.59% |
| P3 | `T2-logistic-m1` (up to 8) | 3,095, 14.25% | 1,200, 18.58% | 375, 24.76% | 149, 23.96% | 70, 28.34% | 37, 28.47% | 235, 49.70% | 60.0% | 53.39% |
| P3 | `T0-b1-m1-entropy` (up to 8, untrained drafter) | 4,398, 14.39% | 1,662, 20.45% | 245, 22.37% | 72, 21.09% | 40, 22.04% | 15, 12.62% | 234, 51.16% | 66.0% | 33.97% |

#### Pack E7. Final evaluation (4.3.7)

`tab:heldout-t0` (2026-12-05, in 4.4) prints the `B1-k3` and `T0-b1-m1-entropy` test rows below without the relative cost, with T0's change from B1: acceptance +0.15, +2.78, −1.71 pp, tokens per call +5.7%, +2.1%, −6.6%, drafter steps −53.7%, −64.6%, −70.6% (P1, P2, P3). Pack 4.4 below holds validation values; the 4.4 text uses these test values.

Files: `results/heldout_test_report.json` (written by `training/heldout_report.py`), and the summaries and per-prompt counts in `results/runs/20261204T141206916194Z/` (P1), `20261204T141156340929Z/` (P2) and `20261204T141142498639Z/` (P3, called P4 in code). Plan and claims: `training_notes/heldout_test.md`. Lock: `checkpoints_frozen.toml`, commit `57c134a`, SHA-256 `037072a3...`, committed before any submission. Gate: verdict, controls, nine arms, 400 prompts and lock pass on every pair, branch B.a (every condition holds). Controls on the 320 validation prompts: B1, T1 and T2 reproduce the stored accepted and proposed counts exactly. Generated tokens on the test prompts: 60,283 (P1), 70,064 (P2 and P3). Validation values of T1 come from the control of the same run.

| Pair | Arm | Validation: accepted / proposed, acceptance, modeled cost, relative cost | Test: accepted / proposed | Acceptance | Tokens per call | Drafter steps | Mean draft length | Cache hit rate | Modeled cost | Relative cost [95% interval] |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | `B1-k3` | 19,817 / 79,588, 24.90%, 0.6720, 1.0000 | 26,481 / 101,401 | 26.12% | 1.7808 | 101,552 | 3.000 | 0.0% | 0.6584 | 1.0000 [1.0000, 1.0000] |
| P1 | `T1-k3` | 21,614 / 72,883, 29.66%, 0.6258, 0.9314 | 28,193 / 94,439 | 29.85% | 1.8760 | 95,614 | 2.944 | 0.0% | 0.6242 | 0.9481 [0.9413, 0.9546] |
| P1 | `T2-k3` | 24,732 / 63,853, 38.73%, 0.5472, 0.8144 | 31,950 / 83,773 | 38.14% | 2.1238 | 84,563 | 2.956 | 0.0% | 0.5515 | 0.8377 [0.8278, 0.8476] |
| P1 | `B1-k3-m1` | none | 27,444 / 98,526 | 27.85% | 1.8327 | 71,525 | 3.000 | 27.5% | 0.6139 | 0.9324 [0.9225, 0.9411] |
| P1 | `T0-b1-m1-entropy` | 21,082 / 81,443, 25.89%, 0.5907, 0.8790 | 28,304 / 107,763 | 26.27% | 1.8817 | 47,049 | 1.937 | 24.2% | 0.5763 | 0.8753 [0.8625, 0.8872] |
| P1 | `T2-k3-m1` | 24,335 / 65,239, 37.30%, 0.5349, 0.7960 | 31,478 / 85,511 | 36.81% | 2.0886 | 61,601 | 2.955 | 28.3% | 0.5375 | 0.8164 [0.8052, 0.8274] |
| P1 | `T2-entropy` | 25,845 / 62,550, 41.32%, 0.5218, 0.7765 | 33,059 / 81,412 | 40.61% | 2.2095 | 82,358 | 2.994 | 0.0% | 0.5311 | 0.8067 [0.7956, 0.8177] |
| P1 | `T2-logistic` | 25,967 / 61,586, 42.16%, 0.5178, 0.7706 | 33,255 / 80,692 | 41.21% | 2.2256 | 81,535 | 2.988 | 0.0% | 0.5271 | 0.8006 [0.7894, 0.8115] |
| P1 | `T2-logistic-m1` | 26,007 / 80,003, 32.51%, 0.4955, 0.7374 | 33,439 / 105,311 | 31.75% | 2.2403 | 56,841 | 2.727 | 23.1% | 0.5006 | 0.7603 [0.7467, 0.7737] |
| P2 | `B1-k3` | 18,316 / 98,317, 18.63%, 0.7859, 1.0000 | 25,126 / 123,186 | 20.40% | 1.5562 | 134,917 | 3.000 | 0.0% | 0.7626 | 1.0000 [1.0000, 1.0000] |
| P2 | `T1-k3` | 20,836 / 89,120, 23.38%, 0.7302, 0.9291 | 27,570 / 113,264 | 24.34% | 1.6455 | 127,055 | 2.977 | 0.0% | 0.7207 | 0.9451 [0.9395, 0.9507] |
| P2 | `T2-k3` | 24,772 / 78,735, 31.46%, 0.6441, 0.8195 | 32,024 / 101,586 | 31.52% | 1.8376 | 113,745 | 2.975 | 0.0% | 0.6453 | 0.8463 [0.8385, 0.8539] |
| P2 | `B1-k3-m1` | none | 26,819 / 121,045 | 22.16% | 1.6168 | 103,368 | 3.000 | 20.4% | 0.7104 | 0.9316 [0.9265, 0.9365] |
| P2 | `T0-b1-m1-entropy` | 18,876 / 85,608, 22.05%, 0.6954, 0.8848 | 26,066 / 112,458 | 23.18% | 1.5894 | 47,707 | 1.342 | 19.2% | 0.6716 | 0.8807 [0.8735, 0.8877] |
| P2 | `T2-k3-m1` | 24,766 / 80,425, 30.79%, 0.6237, 0.7936 | 32,166 / 103,786 | 30.99% | 1.8446 | 88,194 | 2.970 | 22.1% | 0.6205 | 0.8138 [0.8062, 0.8211] |
| P2 | `T2-entropy` | 26,224 / 81,060, 32.35%, 0.6196, 0.7884 | 33,861 / 104,825 | 32.30% | 1.9303 | 116,485 | 3.199 | 0.0% | 0.6216 | 0.8152 [0.8059, 0.8243] |
| P2 | `T2-logistic` | 26,373 / 79,052, 33.36%, 0.6148, 0.7823 | 34,040 / 102,125 | 33.33% | 1.9399 | 114,118 | 3.150 | 0.0% | 0.6170 | 0.8091 [0.8000, 0.8181] |
| P2 | `T2-logistic-m1` | 26,418 / 97,904, 26.98%, 0.5908, 0.7518 | 34,305 / 127,381 | 26.93% | 1.9541 | 84,095 | 2.864 | 18.4% | 0.5865 | 0.7691 [0.7600, 0.7782] |
| P3 | `B1-k3` | 21,411 / 89,483, 23.93%, 1.0249, 1.0000 | 29,034 / 112,168 | 25.88% | 1.7039 | 123,184 | 3.000 | 0.0% | 0.9939 | 1.0000 [1.0000, 1.0000] |
| P3 | `T1-k3` | 24,186 / 80,124, 30.19%, 0.9365, 0.9138 | 31,762 / 102,673 | 30.94% | 1.8249 | 114,508 | 2.973 | 0.0% | 0.9263 | 0.9320 [0.9259, 0.9379] |
| P3 | `T2-k3` | 28,167 / 69,590, 40.48%, 0.8126, 0.7929 | 36,299 / 90,460 | 40.13% | 2.0692 | 101,129 | 2.982 | 0.0% | 0.8174 | 0.8224 [0.8139, 0.8309] |
| P3 | `B1-k3-m1` | none | 29,489 / 113,328 | 26.02% | 1.7230 | 96,493 | 3.000 | 20.8% | 0.8992 | 0.9047 [0.8997, 0.9096] |
| P3 | `T0-b1-m1-entropy` | 19,144 / 81,530, 23.48%, 0.7723, 0.7536 | 26,108 / 108,000 | 24.17% | 1.5910 | 36,180 | 1.037 | 20.8% | 0.7481 | 0.7527 [0.7460, 0.7592] |
| P3 | `T2-k3-m1` | 27,561 / 72,843, 37.84%, 0.7581, 0.7397 | 35,638 / 94,694 | 37.63% | 2.0295 | 78,670 | 2.977 | 23.7% | 0.7527 | 0.7573 [0.7489, 0.7655] |
| P3 | `T2-entropy` | 26,735 / 47,728, 56.02%, 0.7255, 0.7079 | 34,123 / 61,479 | 55.50% | 1.9446 | 65,784 | 1.824 | 0.0% | 0.7316 | 0.7361 [0.7291, 0.7430] |
| P3 | `T2-logistic` | 26,654 / 47,521, 56.09%, 0.7266, 0.7090 | 34,046 / 61,234 | 55.60% | 1.9405 | 65,633 | 1.816 | 0.0% | 0.7322 | 0.7367 [0.7296, 0.7437] |
| P3 | `T2-logistic-m1` | 26,702 / 76,715, 34.81%, 0.6735, 0.6571 | 34,488 / 101,965 | 33.82% | 1.9644 | 47,440 | 1.670 | 20.5% | 0.6658 | 0.6699 [0.6626, 0.6770] |

The claims of `training_notes/heldout_test.md`, test value [95% interval], validation value in brackets after it. Gains in pp, the rest as fractions:

| Claim | Holds (P1 / P2 / P3) | Quantity | P1 | P2 | P3 |
| --- | --- | --- | --- | --- | --- |
| C1 | yes / yes / yes | `lora_gain_pp` | 12.02 [11.24, 12.83] (13.83) | 11.13 [10.55, 11.72] (12.83) | 14.24 [13.51, 14.99] (16.55) |
| C2 | yes / yes / yes | `output_adapter_gain_pp` | 3.74 [3.31, 4.19] (4.76) | 3.94 [3.60, 4.30] (4.75) | 5.05 [4.64, 5.46] (6.26) |
| C2 | yes / yes / yes | `lora_over_output_adapter_pp` | 8.29 [7.67, 8.90] (9.08) | 7.18 [6.76, 7.62] (8.08) | 9.19 [8.66, 9.73] (10.29) |
| C3 | yes / yes / yes | `logistic_cost_cut` | 0.0443 [0.0395, 0.0492] (0.0537) | 0.0439 [0.0400, 0.0481] (0.0454) | 0.1042 [0.1006, 0.1079] (0.1058) |
| C3 | yes / yes / yes | `entropy_cost_cut` | 0.0370 [0.0322, 0.0416] (0.0465) | 0.0367 [0.0326, 0.0410] (0.0380) | 0.1050 [0.1013, 0.1087] (0.1072) |
| C4 | reported / reported / reported | `logistic_minus_entropy_cost` | -0.0041 [-0.0052, -0.0029] (-0.0039) | -0.0047 [-0.0059, -0.0034] (-0.0048) | 0.0006 [-0.0003, 0.0016] (0.0012) |
| C5 | yes / yes / yes | `bridge_cut_fixed_k` | 0.0253 [0.0183, 0.0332] (0.0226) | 0.0384 [0.0338, 0.0435] (0.0316) | 0.0792 [0.0742, 0.0845] (0.0671) |
| C5 | yes / yes / yes | `bridge_cut_logistic` | 0.0503 [0.0406, 0.0609] (0.0431) | 0.0494 [0.0435, 0.0557] (0.0390) | 0.0907 [0.0841, 0.0976] (0.0731) |
| C6 | yes / yes / yes | `full_method_cut_vs_b1` | 0.2397 [0.2263, 0.2533] (0.2626) | 0.2309 [0.2218, 0.2400] (0.2482) | 0.3301 [0.3230, 0.3374] (0.3429) |
| C6 | yes / yes / yes | `full_method_cut_vs_next_cheapest` | 0.0503 [0.0406, 0.0609] (0.0431) | 0.0494 [0.0435, 0.0557] (0.0390) | 0.0899 [0.0833, 0.0968] (0.0717) |
| C7 | yes / yes / yes | `t0_cut_vs_b1` | 0.1247 [0.1128, 0.1375] (0.1210) | 0.1193 [0.1123, 0.1265] (0.1152) | 0.2473 [0.2408, 0.2540] (0.2464) |
| C7 | yes / yes / yes | `t0_share_recovered` | 0.5201 [0.4864, 0.5541] (0.4608) | 0.5168 [0.4934, 0.5401] (0.4641) | 0.7492 [0.7372, 0.7609] (0.7187) |
| C8 | reported / yes / reported | `bridge_gain_untrained_pp` | 1.74 [1.24, 2.32] | 1.76 [1.51, 2.02] | 0.14 [-0.07, 0.35] |
| C8 | reported / yes / reported | `bridge_cut_untrained` | 0.0676 [0.0589, 0.0775] | 0.0684 [0.0635, 0.0735] | 0.0953 [0.0904, 0.1003] |

Gain over B1 per task in pp, test [95% interval], validation in brackets. The validation code prompts are MBPP only:

| Pair | Adapter | Maths | Instruction | Summarization | Code, all | Code, MBPP | Code, HumanEval |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | T1 | +5.09 [+4.20, +6.01] (+4.88) | −0.19 [−1.04, +0.75] (+0.36) | +0.17 [−0.45, +0.83] (+0.44) | +6.39 [+5.68, +7.12] (+8.24) | +8.25 [+7.30, +9.28] | +4.51 [+3.70, +5.36] |
| P1 | T2 | +15.43 [+13.95, +16.96] (+14.93) | +2.83 [+1.74, +4.08] (+2.91) | +11.48 [+9.87, +13.09] (+9.99) | +15.64 [+14.28, +17.11] (+20.24) | +20.76 [+18.78, +22.93] | +10.95 [+9.73, +12.19] |
| P2 | T1 | +7.06 [+6.37, +7.74] (+7.32) | +0.68 [+0.17, +1.17] (+0.85) | +1.64 [+0.73, +2.53] (+1.15) | +4.32 [+3.74, +4.91] (+5.97) | +5.94 [+5.22, +6.67] | +2.72 [+1.97, +3.42] |
| P2 | T2 | +17.69 [+16.50, +18.90] (+17.94) | +3.98 [+3.35, +4.66] (+4.07) | +5.32 [+4.35, +6.30] (+5.15) | +12.73 [+11.67, +13.81] (+16.66) | +16.45 [+14.92, +18.02] | +9.27 [+8.30, +10.22] |
| P3 | T1 | +8.48 [+7.76, +9.21] (+9.13) | +0.61 [+0.01, +1.20] (+1.23) | +1.26 [+0.35, +2.15] (+0.47) | +6.30 [+5.55, +7.04] (+8.45) | +8.89 [+8.10, +9.67] | +3.75 [+2.90, +4.58] |
| P3 | T2 | +22.31 [+20.96, +23.70] (+23.64) | +4.16 [+3.26, +5.13] (+4.27) | +5.27 [+4.03, +6.47] (+4.92) | +17.89 [+16.54, +19.27] (+22.68) | +22.22 [+20.42, +24.16] | +13.83 [+12.33, +15.29] |

Acceptance per task on test (B1 / T1 / T2):

| Pair | Maths | Instruction | Summarization | Code, all |
| --- | --- | --- | --- | --- |
| P1 | 29.60% / 34.70% / 45.03% | 28.76% / 28.57% / 31.60% | 29.66% / 29.83% / 41.13% | 21.60% / 27.99% / 37.25% |
| P2 | 24.11% / 31.17% / 41.80% | 19.72% / 20.40% / 23.71% | 16.81% / 18.46% / 22.13% | 18.34% / 22.66% / 31.07% |
| P3 | 29.80% / 38.28% / 52.11% | 25.80% / 26.41% / 29.96% | 22.07% / 23.33% / 27.34% | 23.30% / 29.60% / 41.20% |

#### Pack 4.4. Discussion of results

Recomputed from the packs above:

| Pair | T1 gain ÷ T2 gain (acceptance) | T0, relative cost | Cheapest arm, relative cost | Share of the cheapest arm's saving reached by T0 | T0 against B1: drafter steps | T0 against B1: tokens per call | T0 cost against T2 at three fixed guesses |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P1 | 34.4% | 0.8790 | 0.7374 | 46.1% | -54.7% | 1.745 → 1.832 (+5.0%) | 0.5907 against 0.5472 |
| P2 | 37.0% | 0.8848 | 0.7518 | 46.4% | -64.9% | 1.510 → 1.534 (+1.6%) | 0.6954 against 0.6441 |
| P3 | 37.8% | 0.7536 | 0.6571 | 71.9% | -70.1% | 1.652 → 1.546 (-6.5%) | 0.7723 against 0.8126 |

## Chapter 5: evidence

### Limits behind 5.2

| Limit | Evidence |
| --- | --- |
| Validation prompts choose the settings and give the development results. The test set was replayed once, after everything was fixed (pack E7). The thresholds come from 80 of the 320 reported prompts | `training/kaggle/train_pair.py` (`fit_tier`), `training/kaggle/k_policy.py` (`sweep`), packs E3 to E6 |
| Same four datasets for training, validation and, HumanEval apart, test, so hardly any transfer result | packs D1 and E7 |
| One seed, confidence intervals only for 4.3.7 and not covering retraining, and several small differences (the two rules are within 0.005 in cost) | pack E6 |
| Acceptance and modeled cost stand in for speed. B1's simple text bridge is in the modeled cost through c, M1's caches and M3's rules are not, and the latency saved by the translation cache is in no result. The bridge runs once per drafter round, but c spreads its time over a fixed draft length of 3, so configurations that draft less (T0 on P3: 1.03 tokens per drafter round) are charged too little for it. The size is unknown, because the live runs did not record the bridge time separately (author, 2026-12-04) | "Do not claim", `eq:cost` |
| The step ratio c was measured once, on 40 prompts with untrained drafters on an A10, and weighs most on P3 | pack E2 |
| Modeled cost charges every target call 1 target step, whether it verifies 1 token or 8, which favours long proposals (cache hits and stopping rules propose up to 8). Not measured (2026-12-05) | `eq:cost`, pack M3 |
| Three pairs that differ in more than one thing at a time | packs M0, E3 and E4 |
| Replay follows one recording. Live answers differed from the target alone on 1, 6 and 4 of 40 prompts | pack E2 |
| Greedy decoding only | `training_notes/progress.md` (W11) |
| The logistic rule was fitted on prompts the drafter was trained on, where its guesses are accepted 3 to 10 points more often | pack E6, labels |
| Grid edges: largest learning rate on all three pairs, lowest entropy threshold for the untrained drafter on P3 | packs E3 to E6 |
| The overlap checks at loading time cover training, validation and test, not the smoke set | `src/specadapt/training_inputs.py` (`load_target`), `src/specadapt/heldout_inputs.py` (`check_disjoint`), pack D1 |

### Future work behind 5.3

Rewritten on 2026-12-03 after the author's review: 5.3 proposes high-level extensions of the research. It is not a list of remaining runs, and testing one more target or a wider grid is not a direction. What is missing from the evaluation is a limitation (5.2), and 5.3 refers to it once. None of this has run, and no outcome is promised.

| Direction | Says | Grounded in |
| --- | --- | --- |
| What a drafter is trained for | Drafter, stopping rule and cache trained together as one policy for the least time per token, with the oracle scoring every decision | On P3, T0 (0.772) is cheaper than the LoRA drafter with three fixed guesses (0.813), pack E6 |
| One drafter for any target | A model that predicts the adapter from a few answers of a new target, and a drafter that writes directly in the target's tokens | One small adapter per pair is enough to align a drafter, but each pair needs its own training run, packs E3 and E4 |
| Speculation between machines | The drafter on a personal device and the target in a data centre, where the network cost of a call rewards longer and better judged drafts. Sampled decoding would need probabilities carried across vocabularies | The target is seen only through its tokens (3.1), greedy decoding only (5.2) |

Left out of the thesis as remaining work of the project, not research directions (`training_notes/training.md` §5 to §7, `training_notes/iteration.md`): the live run on the test prompts, cache and rule tuning, a wider learning-rate grid, the ablations on P2, and the Llama-3.1-8B target.

## Run register

Result files are under `results/`, code states are Git commits of this repository. "Dirty" means uncommitted files at submission.

| Run | What | Git | Result | Used in |
| --- | --- | --- | --- | --- |
| `20261013T070257913336Z` | October pilot of the bridge on P2, 12 prompts | see the archive it names | `pair2_comparison.json` | not in the thesis (rule 23) |
| `20261123T141520817523Z` (Modal) | Live check of P1, P2 and P3 | `8c3dea7` | `modal/20261123T141520817523Z/` | 4.3.1 |
| `20261123T144002663579Z` | Replay of the live check | `8c3dea7` | `submission-20261123T144002663579Z.json` (collected 2026-12-06) | 4.3.1 |
| `20261123T154925641802Z` (Modal) | Oracle of both targets, test and training | `640c25f` | `modal/20261123T154925641802Z/oracle-dump/` | every replay |
| `20261124T014249246739Z` | Untrained replay, 40 validation prompts per pair | `640c25f` | `submission-20261124T014249246739Z.json` | superseded by the 320-prompt rows |
| `20261124T050647634040Z` | P2 training smoke, 64 training and 40 validation prompts | `7004468`, clean | `runs/20261124T050647634040Z/` | none |
| `20261124T052050221490Z` | P2 training: B1, T2, T1 | `f5f1767`, dirty (one notes file, trainer code unchanged since `7004468`) | `runs/20261124T052050221490Z/` | 4.3.2, 4.3.3 |
| `20261124T063355273658Z` | 87 tests | `1812446`, clean | `submission-20261124T063355273658Z.json` | none |
| `20261124T063633692969Z` | P2, bridge with and without LoRA, 80 prompts | `1812446`, clean | `runs/20261124T063633692969Z/` | 4.3.4 |
| `20261126T142355623513Z` | 102 tests | `84fa79d`, dirty | `submission-20261126T142355623513Z.json` | none |
| `20261126T142508996346Z` | P2 stopping rule, seven configurations | `af62d20`, clean | `runs/20261126T142508996346Z/` | 4.3.5, 4.3.6 |
| `20261126T143216954422Z` | P3 training: B1, T2, T1 | `8f401c9`, clean | `runs/20261126T143216954422Z/` | 4.3.2, 4.3.3 |
| `20261126T144529500687Z` | P1 training: B1, T2, T1 | `28e7f85`, clean | `runs/20261126T144529500687Z/` | 4.3.2, 4.3.3 |
| `20261127T021620431278Z` | 105 tests | `94474f5`, dirty (the changes committed next as `4bb505e`) | `submission-20261127T021620431278Z.json` | none |
| `20261127T021748338460Z` | P3 stopping rule, seven configurations | `4bb505e`, clean | `runs/20261127T021748338460Z/` | 4.3.5, 4.3.6 |
| `20261127T021809418137Z` | P1 stopping rule: labels, fit, thresholds, oracle lower bound | `4bb505e`, clean | `runs/20261127T021809418137Z/` | 4.3.5 |
| `20261203T144555190521Z` | Output match repeated live on two T4s, P1 to P3, 40 smoke prompts | none recorded | `runs/20261203T144555190521Z/` | 4.3.1 (table note) |
| `20261204T050353039972Z` | 116 tests | `ad2cfc0`, dirty (the changes committed next as `007594d` and `73d4dab`) | `submission-20261204T050353039972Z.json` | none |
| `20261204T050520390252Z` | P1 final replay, seven configurations | `73d4dab`, clean | `runs/20261204T050520390252Z/` | 4.3.6, 4.4 |
| `20261204T140934502024Z` | 137 tests (135 passed there, the 2 that read stored runs passed on the author's machine) | `467c78f`, dirty (the changes committed next as `4875cf3` and `57c134a`) | `submission-20261204T140934502024Z.json` | 4.1.2 |
| `20261204T141142498639Z` | P3 final evaluation, nine configurations, 400 test prompts | `57c134a`, clean | `runs/20261204T141142498639Z/` | 4.3.7 |
| `20261204T141156340929Z` | P2 final evaluation, nine configurations, 400 test prompts | `57c134a`, clean | `runs/20261204T141156340929Z/` | 4.3.7 |
| `20261204T141206916194Z` | P1 final evaluation, nine configurations, 400 test prompts, submitted by the cloud trigger `20261204T141627808570Z` | `392ced2`, clean | `runs/20261204T141206916194Z/` | 4.3.7 |
| none | Report of the three test runs, with the bootstrap | `ad8cfff` | `heldout_test_report.json` | 4.3.7 |

Held-out inputs: private Kaggle dataset `specadapt-heldout-inputs`, hashes in `checkpoints_frozen.toml`.

Charts are drawn from these files by one script each in `thesis/figures/` (`make_*.py`). The run each script reads is set once, in `thesis/figures/_style.py`. Diagrams are in `thesis/src/diagrams.typ`.

## Rules for every number from another paper

1. One cross-family benchmark only: Spec-Bench. Its target is Vicuna-7B, the target family of our same-tokenizer pair, and its two-model baseline uses a 68M drafter, the size of ours.
2. Each paper's number is quoted with its own setting.
3. Same-family work is compared with ours on the quantity both report: block acceptance, tokens per target call, or gain over the paper's own fixed-length baseline. Never on speed-up over autoregressive decoding.
4. No table puts a measured speed-up next to our modeled cost.
5. Every comparison says ours are validation prompts in replay, not a matched run.

## References

Twenty-six papers in one list (`refs.bib`), in the order of first citation, each entry with a checked link. Since 2026-12-05 (author) the 4 GitHub repositories are footnotes at their first mention, not references: the project repository (since 2026-12-06 not a footnote: the abstract ends with one sentence that every reported number is verifiable with the public code and results at its address, not counted in the 360 words, and 1.4 points there), prompt lookup decoding (2.1.4, and 3.3 points to 2.1.4), Stanford Alpaca (4.1.1, in `tab:formats`) and the Spec-Bench leaderboard (2.1.4 and 4.4, address and access date). The leaderboard numbers (prompt lookup 2.46x and 1.15x, the two-model baseline's 2.28 tokens per step) are cited to Xia et al., the paper that defines Spec-Bench, with the leaderboard in the footnote, because the paper does not print them: arXiv 2401.07851v3, the ACL camera-ready, gives prompt lookup 2.41x and 1.11x on a 3090 in Table 5 and no mean accepted tokens (checked 2026-12-05). Ten were checked on 2026-11-28, the other twenty on 2026-12-03 (Y. Hu et al. replaced PyTorch that day, at the author's request), when LoRA and EAGLE were also raised from preprints to their venues and page numbers were added to Leviathan et al., Xia et al. and Timor et al. All are in `refs.bib` and all are cited.

The table is in the order of first citation, which is the numbering of the PDF. "First" is the section of the first mention, "Again" the places with their own reason to cite (a definition, an equation, a figure, a number).

| Key | Work | Job in the thesis | First | Again | Source checked |
| --- | --- | --- | --- | --- | --- |
| leviathan2023fast | Leviathan et al., speculative decoding (ICML 2023) | the one source for speculative decoding, its cost model, memory bandwidth as the limit, the measured speed-up of 2X to 3X with T5-XXL (11B) and identical outputs | 1.1 | 2.1.1, 2.1.2, 2.1.6 | PMLR 202 |
| miao2024specinfer | SpecInfer (ASPLOS 2024) | source of the Llama-68M and Llama-160M drafters | 1.1 | 4.1.3 | Crossref (10.1145/3620666.3651335), arXiv 2305.09781, named by both model cards |
| qwen2024qwen25 | Qwen2.5 technical report (arXiv 2412.15115) | target of P2 and P3 | 1.1 | 2.1.3 (vocabulary size), 4.1.3 | arXiv |
| zhou2024distillspec | DistillSpec (ICLR 2024) | distilling the target into the whole drafter | 1.2 | 2.2.1 | ICLR proceedings and arXiv 2310.08461 |
| timor2025heterogeneous | Timor et al., heterogeneous vocabularies (ICML 2025) | the string-level bridge, our baseline | 1.2 | 2.1.3, 2.2.2, 3.3, 4.4 | PMLR 267 |
| ramakrishnan2025omnidraft | OmniDraft (NeurIPS 2025) | the closest work, compared on acceptance | 1.2 | 2.1.4 (figure source), 2.2.3, 4.4 | arXiv |
| hu2021lora | LoRA (ICLR 2022) | the adapter, folded without latency | 1.4 | 2.1.5, 3.4 | iclr.cc (ICLR 2022) |
| vaswani2017attention | Vaswani et al., the Transformer (NeurIPS 2017) | the architecture of every model used | 2.1.1 | none | NeurIPS proceedings |
| touvron2023llama | LLaMA (arXiv 2302.13971) | the block design the drafters follow | 2.1.1 | none | arXiv |
| hu2025speculative | Y. Hu et al., survey (arXiv 2502.19732). Written "Y. Hu et al." in the text, never "Hu et al.", which is LoRA | source of `fig:llm` | 2.1.1 | none | arXiv and the PDF |
| pope2023efficiently | Pope et al., efficient Transformer inference (MLSys 2023) | the key-value cache | 2.1.1 | none | MLSys proceedings, author list from the paper |
| chen2023accelerating | Chen et al., speculative sampling (arXiv 2302.01318) | scoring several tokens in parallel costs about one pass, modified rejection sampling. Never next to Leviathan et al. | 2.1.1 | 2.1.2 | arXiv |
| xia2024unlocking | Xia et al., survey and Spec-Bench (ACL 2024 Findings) | source of `fig:spec-round`, the taxonomy of the field, Spec-Bench (with the leaderboard in a footnote) | 2.1.2 | 2.1.4, 2.2, 4.4 | ACL Anthology |
| sennrich2016neural | Sennrich et al., byte-pair encoding (ACL 2016) | the principle of the target's tokenizer | 2.1.3 | none | ACL Anthology |
| kudo2018sentencepiece | SentencePiece (EMNLP 2018 demo) | the drafter's tokenizer | 2.1.3 | none | ACL Anthology |
| hinton2015distilling | Hinton et al., knowledge distillation (arXiv 1503.02531) | the student and teacher idea | 2.1.5 | none | arXiv |
| kim2016sequence | Kim and Rush, sequence-level distillation (EMNLP 2016) | training on the teacher's own text, as logit alignment does | 2.1.5 | none | ACL Anthology |
| agrawal2024adaedl | AdaEDL (NeurIPS 2024 workshop) | precedent of the entropy stopping rule | 2.1.6 | 3.5, 4.4 | arXiv |
| cai2024medusa | Medusa (ICML 2024) | extra prediction heads on the target | 2.2 | none | PMLR 235 |
| li2024eagle | EAGLE (ICML 2024) | the model-modifying family and its cost | 2.2 | none | PMLR 235 |
| cobbe2021training | GSM8K (arXiv 2110.14168) | maths prompts | 4.1.1 | none | arXiv |
| chen2021evaluating | HumanEval (arXiv 2107.03374) | code prompts | 4.1.1 | none | arXiv |
| austin2021program | MBPP (arXiv 2108.07732) | code prompts | 4.1.1 | none | arXiv |
| narayan2018dont | XSum (EMNLP 2018) | summarization prompts | 4.1.1 | none | ACL Anthology |
| wolf2020transformers | Hugging Face Transformers (EMNLP 2020 demo) | the library that loads and runs the models | 4.1.2 | none | ACL Anthology |
| zheng2023judging | Zheng et al., MT-Bench and Vicuna (NeurIPS 2023) | target of P1 | 4.1.3 | none | NeurIPS proceedings, the paper named by the model card |

Considered and left out, because the survey covers them or the thesis does not rely on them: REST, Draft & Verify and LayerSkip (target-only and early-exit methods), Online Speculative Decoding, DISCO, Llama 2, AdamW (replaced by Pope et al. on 2026-12-03: the adapters are trained without weight decay, the only thing that paper changes), PyTorch (replaced by Y. Hu et al. on 2026-12-03, still named with its version in 4.1.2).

## Open items

**Left from the Chapter 2 and references revision (2026-12-03).**

- The LaTeX mirror is behind: Chapters 1 to 5 (with the hyphenated lists of 1.4, 1.5 and 5.1, the first lists the mirror has to carry, and the pseudo-code as `alg:round`, an algorithm and no longer a figure, with the figures after it renumbered), `refs.bib`, `fig-guesses`, `fig-passes`, `fig-adapters`, the new `fig-adapter-t1` and `fig-adapter-t2`, `fig-pipeline`, the images of `fig:llm` and `fig:spec-round`, and `fig-round-example`, which no longer exists. Its `main.tex` also has the old forced order as a `\nocite{...}` line, and step 5 of the Typst to Overleaf part of the `thesis-overleaf-sync` skill says to keep that line up to date. Both go when the author next asks for a sync.

**Author decisions.**

- OmniDraft acceptance table: moved to 4.4 (advisor, 2026-12-04), framed as indicative and promising, not as a benchmark result (author, 2026-12-04), with the prompt counts of both works in the table and no bold. OmniDraft's Table 3 also reports Qwen2.5 7B, the target version of P2 and P3, with the 68M and the 160M drafter, but for GSM8K and MBPP+HumanEval only (68M: 0.15 to 0.401 and 0.10 to 0.27, 160M: 0.18 to 0.47 and 0.13 to 0.32). It would be the closer match on two tasks. Keep the Qwen2 rows on four tasks, or change.
- Answer to the research question (4.4, "Discussion of results"): the draft gives both readings (acceptance: training-free changes do not recover the gain, the lightweight LoRA adapter does (author, 2026-12-04); modeled cost: the training-free tier recovers nearly half to seven tenths). If the headline changes, edit the abstract, 1.4, 4.4 and 5.1.
- Title "Improving Speculative Decoding via Draft Adapters": does it still fit, with the bridge and the stopping rule as contributions?
- Chapter 4 as of 2026-12-02 (see "Chapter 4 as written"): the mentor's tree stops at 4.2, so the detailed experiments are 4.3 and the discussion is 4.4 (confirmed by the author, 2026-12-03).
- Table conventions (author, 2026-12-05): acceptance in %, also in `tab:rw-omnidraft` (whole percent); the setups of OmniDraft and SpecAdapt in their own table `tab:rw-setup` after the reasons, and 4.4 ends with it, after the "Within these limits" paragraph, so the pages before stay full; 95% confidence intervals smaller and grey on the line under their estimate (`ci` helper, `tab:heldout-acceptance`, `tab:heldout-tasks`); no "A / B" cell except accepted / proposed (`tab:k-auc` has a training and a validation row per pair); one metric per cell (`tab:k-cache`, which has no count column since 2026-12-05: the share of 2-token matches among cache hits, 43% to 48% and 59% to 63%, is in its note); cell padding at least about 4 pt top and bottom (3 to 3.5 pt in the smaller-type tables with interval lines); a qualifier of a header or row label goes in brackets, not after a comma ("P1 (validation)", "Gain (test)", "T2 (LoRA)", "B1 (fixed K = 3)", also the bar labels of `fig:k-arms`); table text is 12 pt by the template's `show table` rule, so a smaller table needs `show table.cell: set text(...)`, a plain `set text` inside the figure has no effect; a cell that lists separate items stacks them one per line with bullets (`items` helper in the template: `tab:experiments` questions and setups, `tab:training` batches, `tab:m3-settings` labels and drafters), a sentence or an ordered phrase keeps its commas; task columns in the order Maths, Code, Instruction, Summarization (`tab:heldout-tasks`); `tab:adapters` carries the selected learning rates and epochs; `tab:b1-task` gives percentages only.
- Build of 2026-12-05, after the 4.1.1 reorder: the definitions of `eq:cache-share`, `eq:mean-k` and `eq:interval` follow the first table or figure of their experiment, and the live-check setup follows `eq:step-ratio`, so pages stay full. 71 pages, 58 body pages, Chapter 1 5 pages, Chapter 2 11 pages, Chapter 3 12 pages, Chapter 4 28 pages, Chapter 5 2 pages. The only pages under 90% are the last pages of Chapters 1 to 4: 5 (46%), 16 (63%), 28 (46%) and 56 (87%). Reported, not padded.

**Numbers from other papers to re-read in the PDFs** (OmniDraft Table 1 and Timor et al. Table 1 were re-read and confirmed on 2026-12-04) (read through a machine summary, not verbatim): AdaEDL Table 1 (the 2% to 10% at static length 3 is derived). The 1.79x of Spec-Bench is no longer in the thesis. Confirm that Spec-Bench's mean accepted tokens counts the target's own token, as our tokens per target call does.

**Claims checked on 2026-11-29 in the arXiv HTML pages, through a fetch agent** (re-read in the PDFs): Leviathan et al. Eq. 1, Theorem 3.8 and §3.5 (expected tokens per round, improvement factor, best γ depends on α and c), LoRA §4.1 and §5.1 (B starts at zero, α/r scaling, merged weights, W_q and W_v in most experiments), OmniDraft §3.1 to §3.3 (n-gram cache of target-draft translations filled online, online distillation from accepted and corrected outputs, stopping head predicting acceptance from the proposed token's embedding), AdaEDL §1 to §3 (bound 1 − √(γH), "training-free").

**Evidence notes.**

- The replay-vs-live agreement (within half a point on all three pairs) is stated as "recorded in the project log". Its result file `results/submission-20261123T144002663579Z.json` was collected on 2026-12-06 (gaps 0.00112, 0.00183, 0.00053, all passed) and is published, so the thesis could cite the result file instead (author's call).
- `training_notes/training_phases.md` still says 3,254 extra training prompts. The file has 3,248 (pack D1). The thesis prints neither.
- `build/` and the unpublished part of `results/` are git-ignored: back them up.
- Checked on 2026-12-02 against the result files: every results and settings table of Chapter 4 (the two dataset tables excepted, see the next item), the selection sweeps, the adapter sizes (counted from the saved weights), the shared training recipe, the 105-test run and every derived share and percentage quoted in the chapter. The eight wording points found then are applied in the thesis. The P1 values of 4.3.6 and 4.4 were read from the run of 2026-12-04.
- Not backed by a result file, only by the project notes: the quota of 30 GPU-hours a week and the cap of 25 US dollars (`training_notes/training.md`). The set sizes per task in `tab:splits` were counted from the split files on 2026-12-03 (pack D1). `tab:formats` was not re-derived: its source is `training_notes/training.md` §3.

**Front matter.** Settled on 2026-11-28 from UET's regulation for standard and high-quality (CLC) programmes and the author:
- the major reads "K66CB - Information Technology" (given by the author);
- the signed authorship page stays, and the supervisor's approval page is dropped;
- the length rule is at least about 35 to 50 pages.

Still to confirm with the supervisor:
- whether the English thesis also needs the Vietnamese title page and abstract that the regulation lists;
- the university block.

The acknowledgement was drafted from the author's brief: author to read.

**Format points to confirm with the supervisor.** No thesis-type line on the cover, `Figure 2.1.` label form, Roman page numbers counted from the cover, how colours are counted in a figure (tints, hatching), no appendix, and a body shorter than the university's 50-page guideline.
