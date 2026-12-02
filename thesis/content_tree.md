# Thesis content tree

The plan of the thesis: the chapter tree, what goes in each chapter, the references and the open items. Built on 2026-11-28 from the mentor's review notes (`mentor_note.md`) and revised by the author the same day. Where this file and `mentor_note.md` disagree, this file wins. The experiments are finished: the rest is writing.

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
   4.1 Datasets
   4.2 The oracle: a static replay of the target
   4.3 Model pairs and training
   4.4 Measures
   4.5 Results (replay validity and baseline, logit alignment, bridge, adaptive draft length, answer to the research question)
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
| 1.5 | One paragraph per chapter, Chapter 4 included (author, 2026-11-30). |
| 2.1 | Short (author, 2026-11-29: "we shouldn't talk too long about speculative decoding"). One greedy round and why the output is the target's own (round figure), the colour convention, and our counted measures: acceptance (block, not per token, with the one conversion α = 0.6 → 39% at K = 3) and modeled cost per token. The cost model itself is in 2.5. |
| 2.2 to 2.5 | Prior techniques that motivate draft-side adaptation, each in its general form (revised 2026-11-29). 2.2 "Cross-tokenizer" (renamed 2026-11-30): what a tokenizer is, why different vocabularies break speculative decoding (tokenizer figure), then cross-tokenizer decoding: the string-level bridge of Timor et al. (can lose to plain decoding, leaving open bottlenecks) and OmniDraft in one sentence. 2.3: prompt lookup (Spec-Bench numbers) and OmniDraft's cross-vocabulary n-gram cache, with OmniDraft's overview figure cropped to the cache (author, 2026-11-30). 2.4: knowledge distillation on the teacher's greedy answers, OmniDraft's online distillation, LoRA with its equation (moved here from 3.3), folding without latency. 2.5: Leviathan et al.'s expected tokens per round and best K, entropy (equation), AdaEDL, OmniDraft's trained stopping head. |
| 2.6 | The survey's taxonomy (target-only, EAGLE, separate drafter with Spec-Bench's baseline), the requirements table, OmniDraft as the closest work (it combines three of the techniques above, one acceptance table), and the position of the thesis. |
| 3.1 to 3.4 | The method only: round flow, configurations table, bridge and caches with the pseudo-code figure, the two adapters, the two stopping rules. |
| 4.1 | The four task sources, how a dataset row becomes a prompt (format table), the target's recorded answers, the five prompt sets per task and source (splits table), the deduplication and split procedure. |
| 4.2 | The oracle, defined before any use, as important as the data layout (author, 2026-11-28): what it is, that it came out of the hardware (free T4 for all training and replay, capped rented A10s for the 7B targets only, replay cut T4 job time by about 90%), why greedy replay is exact, that it is static (same answers for every drafter, drafter-side changes need no new recording), and its limits (no timing, greedy only, no live-correctness check). |
| 4.3 | The three pairs, the training grid and shared settings, adapter sizes, run time, the stopping-rule protocol. |
| 4.4 | Measures and resources. |
| 4.5 | Results, reported first and read after. Ends with the answer to the research question and the relation to Chapter 2. |
| 5.1 to 5.3 | What was shown, the limits of the evidence (incl. the unmeasured run-time cost of the bridge and the rule), the two paragraphs of future work. |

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
- Answer to the research question: the draft gives both readings (acceptance: lightweight changes do not recover most of the gain; modeled cost: the training-free tier recovers a third to seven tenths). If the headline changes, edit the abstract, 1.4, the end of 4.5 and 5.1.
- Title "Improving Speculative Decoding via Draft Adapters": does it still fit, with the bridge and the stopping rule as contributions?
- `skeleton.md` still uses the old seven-chapter numbering. Renumber it, or keep it as the evidence index only.

**Numbers from other papers to re-read in the PDFs** (read through a machine summary, not verbatim): OmniDraft Table 1 (Qwen2 rows), Timor et al. Table 1 (6 of 24 configurations below 1x, lowest 0.63x), AdaEDL Table 1 (the 2% to 10% at static length 3 is derived). Spec-Bench is cited from its leaderboard (1.79x); the paper's Table 5 gives 1.77x for the same baseline. Confirm that Spec-Bench's mean accepted tokens counts the target's own token, as our tokens per target call does.

**Claims checked on 2026-11-29 in the arXiv HTML pages, through a fetch agent** (re-read in the PDFs): Leviathan et al. Eq. 1, Theorem 3.8 and §3.5 (expected tokens per round, improvement factor, best γ depends on α and c), LoRA §4.1 and §5.1 (B starts at zero, α/r scaling, merged weights, W_q and W_v in most experiments), OmniDraft §3.1 to §3.3 (n-gram cache of target-draft translations filled online, online distillation from accepted and corrected outputs, stopping head predicting acceptance from the proposed token's embedding), AdaEDL §1 to §3 (bound 1 − √(γH), "training-free").

**References.** Entries without a stated venue are given as arXiv preprints (LoRA, EAGLE). Upgrade to the published venue after checking (LoRA appeared at ICLR 2022).

**Evidence notes.**

- The replay-vs-live agreement (within half a point on all three pairs) is stated as "recorded in the project log": its result file `results/submission-20261123T144002663579Z.json` is not on disk. Re-collect with `uv run python -m demo.kaggle_run --resume 20261123T144002663579Z` to cite the file.
- `skeleton.md` says "Modal A10" for oracle recording. The manifests say A10 for test prompts and A10G for training and validation prompts. The PDF follows the manifests.
- `results/` and `build/` are git-ignored: back them up.

**Front matter.** Settled on 2026-11-28 from UET's regulation for standard and high-quality (CLC) programmes and the author:
- the major reads "K66CB - Information Technology" (given by the author);
- the signed authorship page stays, and the supervisor's approval page is dropped;
- the length rule is at least about 35 to 50 pages.

Still to confirm with the supervisor:
- whether the English thesis also needs the Vietnamese title page and abstract that the regulation lists;
- the university block.

The acknowledgement was drafted from the author's brief: author to read.

**Format points to confirm with the supervisor.** IEEE format numbered by relevance rather than first citation, no thesis-type line on the cover, `Figure 2.1.` label form, Roman page numbers counted from the cover, how colours are counted in a figure (tints, hatching), no appendix, and a body shorter than the university's 50-page guideline.

