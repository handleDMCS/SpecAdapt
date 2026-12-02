# Mentor review notes (meeting of 2026-11-28)

Translated from the mentor's Vietnamese notes. Sections 1 and 2 are the mentor's. Sections 3 to 6 are the plan for acting on them.

**Superseded in part by the author's review of the same day** (see `content_tree.md`, which wins where the two disagree): Background and Related work are one chapter, shorter than Methodology, so the thesis has five chapters. 6 to 10 references in total, not one per paper. One-line captions. No appendix. Sections 3 to 6 below are kept as the record of the first plan.

## 1. Revision list

1. Rewrite the abstract: short, focused on the results.
2. Rewrite the introduction: not too long.
3. Shorten the methodology.
4. Add references and citations.
5. Every section has at least 3 paragraphs, instead of one long paragraph.
6. Write PARAGRAPHS, not bullet lists.
7. Every figure has an explanation (annotation).
8. Figures are in colour, no black-and-white figures, and at most 3 colours per figure.
9. Remove characters that read as an AI signature, such as the em dash and the semicolon.

## 2. Thesis structure

The mentor's tree, in English. Items marked `(added)` are not in the mentor's tree. They are where the existing method and discussion text goes.

```
Thesis structure
├── 1. Introduction
│   ├── 1.1. Problem statement
│   ├── 1.2. Overview of related research
│   ├── 1.3. Objectives and scope
│   ├── 1.4. Contributions of the thesis
│   └── 1.5. Structure of the thesis
├── 2. Background
│   ├── 2.1. Transformers
│   ├── 2.2. Speculative decoding
│   └── 2.3. Low-rank adaptation and distillation (added, short)
├── 3. Related work (read the survey papers, then write)
│   ├── 3.1. Target-only methods (mentor: "Only Target")
│   ├── 3.2. Methods that modify the model (mentor: "modify the model")
│   ├── 3.3. Separate drafter and draft-side alignment (the family of this thesis)
│   ├── 3.4. Choosing the draft length (added)
│   └── 3.5. Summary and position of this thesis (added)
├── 4. Methodology (added, short: the method only)
│   ├── 4.1. Overview and configurations
│   ├── 4.2. Vocabulary bridge and continuation caches
│   ├── 4.3. Logit alignment
│   └── 4.4. Adaptive draft length
├── 5. Experiments and results
│   ├── 5.1. Model pairs and data
│   ├── 5.2. Training
│   ├── 5.3. How the experiments are run
│   └── 5.4. Results
└── 6. Conclusion
    ├── 6.1. Contributions of the thesis
    ├── 6.2. Limitations
    └── 6.3. Future work (2 short paragraphs)
```

## 3. Where the current draft goes

| Current draft | New place | What changes |
| --- | --- | --- |
| 1.1 Motivation, 1.2 Problem statement | 1.1, 1.3 | Shorter. The research question and the design constraint move to 1.3. |
| (none) | 1.2 | New. Three short paragraphs that name the families of Chapter 3 and the gap. No numbers here. |
| 1.3 Contributions, 1.4 Overview | 1.4, 1.5 | Contributions as paragraphs, not a list. |
| 2.1 Speculative decoding (round, rollback, losslessness) | 2.2 | Kept, plus the original formulation, the cost model and citations. |
| 2.2 Heterogeneous pairs (tokenizers) | 2.1 (tokenization) and 3.3 (cross-vocabulary work) | Split. The mechanism is background, the prior solutions are related work. |
| 3.1 Overview and tiers | 4.1 | Kept, one system figure and one configurations table. |
| 3.2.1 Notation and prompt formats | Appendix | Out of the chapter. |
| 3.2.2 Baseline text bridge | 3.3 and 4.2 | Introduced in 3.3 as the known string-level baseline, one paragraph in 4.2. |
| 3.2.3 M1, 3.2.4 M2, 3.2.5 M3 | 4.2, 4.3, 4.4 | The idea, one figure or algorithm and the design choices. Optimiser settings, merge check values and adapter sizes move to 5.2. LoRA and distillation basics move to 2.3. |
| 3.2.6 Run-time cost of the adapters | 6.2 | It is an open measurement, so it is a limitation. |
| 3.3.1 Pairs, 3.3.2 Datasets and splits | 5.1 | |
| 3.3.4 Training and selection protocol | 5.2 | |
| 3.3.3 Oracle replay, 3.3.5 Metrics, 3.3.6 Infrastructure | 5.3 | The cost model itself is defined in 2.2, 5.3 only says how it is counted. |
| Chapter 4 and Chapter 5 (results) | 5.4 | One subsection per question: baseline and replay validity, logit alignment, bridge and caches, adaptive draft length and the full method. The October demonstration becomes one paragraph. |
| 6.1 to 6.3 (discussion) | End of 5.4 | Answer to the research question and relation to Chapter 3. |
| 6.4 Threats to validity | 6.2 | As paragraphs. |
| 7.1 Conclusion, 7.2 Future work | 6.1, 6.3 | Future work is cut to 2 short paragraphs. |

Methodology gets shorter because it no longer explains speculative decoding, tokenizers, LoRA, the cost model or the experimental design. It only states what this thesis adds.

## 4. Plan for Chapter 2, Background

Textbook material only. Nothing here is compared with our results.

**2.1 Transformers.** Three paragraphs. (1) The architecture and the decoder-only language model [Vaswani 2017]. (2) Autoregressive decoding: one forward pass per token, the key-value cache, and why the cost grows with the size of the model. (3) Subword tokenization [Sennrich 2016, Kudo 2018]: each model has its own vocabulary and numbering, which is why the token IDs of one model mean nothing to another. The existing tokenizer figure moves here.

**2.2 Speculative decoding.** Four paragraphs. (1) Origin of draft-then-verify: blockwise parallel decoding [Stern 2018], then speculative decoding and speculative sampling [Leviathan 2023, Chen 2023], with the earlier seq2seq form [Xia 2023]. (2) One greedy round and why the output equals the target's own output. The two existing figures stay. (3) The cost model of Leviathan et al.: acceptance rate α, expected tokens per target run (1 − α^(γ+1)) / (1 − α), cost coefficient c, and the walltime factor (1 − α^(γ+1)) / ((1 − α)(γc + 1)). Our "tokens per target call" and "modeled cost per token" are the counted versions of these two formulas, with c measured per pair. (4) What decides the gain: acceptance and drafter latency. Yan et al. find that drafter latency matters more than drafter quality, which is what the pair with the larger drafter shows in our results.

Two points this section must make, because they protect every later comparison:

- Our acceptance is block acceptance (accepted ÷ proposed, where every token after the first rejection counts as rejected). The literature's α is per token. Under the model above, α = 0.60 gives a block acceptance of (0.60 + 0.36 + 0.22) / 3 = 39% at K = 3 and 2.18 tokens per target run. So our 39% is the same drafter quality as a published α near 0.6, not a low value. State the conversion once.
- Published reference values for the reader: T5-small drafting for T5-XXL has α from 0.53 to 0.75 and measured speed-ups from 2.3 to 3.4, at c below 0.05 and γ of 5 or 7 [Leviathan 2023, Table 2]. That is a same-family, same-tokenizer pair trained on the same data, which is the easy case our problem statement departs from.

**2.3 Low-rank adaptation and distillation (short).** Three paragraphs. (1) Distillation from a teacher's outputs [Hinton 2015]. (2) LoRA [Hu 2022]: low-rank updates that are merged into the weights, so they add no inference latency. (3) Why both fit a drafter: the target is the teacher, and a merged adapter keeps the drafter's step cost unchanged.

## 5. Plan for Chapter 3, Related work

Organised after the taxonomy of the survey by Xia et al. (ACL 2024 Findings): drafting is either self-drafting inside the target or independent drafting by a second model. The mentor's two headings are the two halves of self-drafting. Each subsection is at least 3 paragraphs: what the family does, what its papers report, and what it costs or requires.

### 5.1 Rules for every number in this chapter

1. One cross-family benchmark only: Spec-Bench (Xia et al. 2024). It is third-party, it runs every method on one GPU with one target, and that target is Vicuna-7B, the target family of our same-tokenizer pair. Its drafter for the two-model baseline is a 68M model, the size of ours.
2. For each paper, its own headline number is quoted once, with its own setting (models, hardware, baseline). Ranges are quoted in full.
3. Same-family work is compared with ours on the quantity both report: gain over the paper's own standard speculative decoding baseline, or block acceptance, or tokens per target run. Never on speed-up over autoregressive decoding, because we have no measured speed-up.
4. No table puts a measured speed-up next to our modeled cost.
5. Every comparison with our numbers says: ours are validation prompts in replay, not a matched run.

### 5.2 Section by section

**3.1 Target-only methods.** No second model and no training. The draft comes from the target's own context or its own layers.

| Work | Idea | Reported by the authors | Spec-Bench, Vicuna-7B, RTX 3090 |
| --- | --- | --- | --- |
| Prompt lookup decoding (Saxena 2023) | copy the continuation of a matching n-gram from the prompt | 2x to 4x on input-grounded tasks | 1.64x overall, 2.46x summarization, 1.15x translation |
| LLMA (Yang et al. 2023) | copy spans from a reference document | over 2x | not listed |
| REST (He et al., NAACL 2024) | retrieve continuations from a datastore | 1.62x to 2.36x | 1.28x |
| Lookahead decoding (Fu et al. 2024) | n-gram pool from parallel guesses | up to 1.8x on MT-bench | 1.13x |
| Token Recycling (Luo et al., ACL 2025) | reuse candidate tokens, under 2 MB of storage | about 2x | 1.40x |
| Draft & Verify (Zhang et al., ACL 2024) | skip target layers to draft | up to 1.99x | not listed |
| SWIFT (Xia et al., ICLR 2025) | skip layers chosen on the fly | 1.3x to 1.6x | not listed |

Use in the thesis: this is the origin of our continuation cache (prompt lookup and LLMA). The honest contrast is that these methods replace the drafter, and their gain depends on how much the output repeats the input (2.46x on summarization against 1.15x on translation). Our cache is a supplement inside a drafter pipeline. It serves about a fifth of the rounds, and its effect is reported as drafter steps saved.

**3.2 Methods that modify the model.** Extra heads or early-exit layers are trained on the target's hidden states.

| Work | What is trained | Reported by the authors | Spec-Bench, Vicuna-7B, RTX 3090 |
| --- | --- | --- | --- |
| Medusa (Cai et al. 2024) | extra decoding heads on the target | over 2.2x (frozen target), 2.3x to 3.6x (joint) | 1.44x |
| Hydra (Ankner et al. 2024) | sequentially dependent heads | 2.70x, and 1.31x over Medusa | 1.91x |
| EAGLE (Li et al. 2024) | an autoregression head on target features, 0.24B parameters for a 7B target, 1 to 2 days on an RTX 3090 | 2.7x to 3.5x on LLaMA2-Chat 70B | 2.03x |
| EAGLE-2 (Li et al. 2024) | the same head with a dynamic draft tree | 3.05x to 4.26x | 2.19x |
| LayerSkip (Elhoushi et al., ACL 2024) | the target itself, with layer dropout and an early-exit loss | up to 2.16x | not listed |
| Kangaroo (Liu et al. 2024) | a 67M adapter on a shallow sub-network | up to 1.68x on Spec-Bench | not listed |

Use in the thesis: say plainly that this family is the fastest. Its price is what our problem statement excludes. Each method needs the target's hidden states, a module trained for that one target (hundreds of millions of parameters and days of GPU time for EAGLE), and a changed serving stack. Our setting treats the target as fixed and only reads its output tokens. This family is a different trade, so its higher numbers do not contradict our claim.

**3.3 Separate drafter and draft-side alignment.** The family of this thesis. Four groups of paragraphs.

*(a) The plain two-model baseline.* On Spec-Bench the two-model baseline (a 68M drafter for Vicuna-7B) reaches 1.79x on an RTX 3090 and 1.52x on an A100, with 2.28 mean accepted tokens per step. The survey states that it "necessitates extra effort to either train or identify a draft model that closely aligns with the target". That drafter was trained for Vicuna. Ours next to it: on our same-tokenizer pair (68M drafter, Vicuna-7B v1.5) tokens per target call go from 1.75 untrained to 2.14 with LoRA and 2.27 with the stopping rule, after minutes of training on one T4.

*(b) Aligning the drafter by distillation.*

| Work | Setting | Reported | Ours, same kind of quantity |
| --- | --- | --- | --- |
| DistillSpec (Zhou et al. 2023) | T5-Small for T5-XL, full drafter trained for 300,000 steps, same tokenizer | 10% to 45% faster than standard speculative decoding | LoRA lowers modeled cost to 0.79 to 0.82 of the untrained baseline, the cheapest configuration to 0.66 to 0.77 |
| Online Speculative Decoding (Liu et al. 2023) | LLaMA-160M for Vicuna-7B, drafter updated continuously on the query stream it serves, same tokenizer | per-token acceptance up by 0.1 to 0.65, latency down by 1.42x to 2.17x | block acceptance up by 0.13 to 0.17 from one offline pass, evaluated on mixed-task prompts |
| Direct alignment (Goel et al., ICLR 2024 workshop) | a 115M drafter pretrained from scratch on 600B tokens with 32 A100 GPUs, for Llama 2 Chat 7B | up to 2.3 block efficiency, up to 2.4x | 2.14 to 2.27 tokens per target call on the Vicuna pair, with 0.57M trained parameters |

What to write: all three train or pretrain the whole drafter, all three need a shared tokenizer, and the online method adapts to one task stream at a time (its upper range comes from single-domain streams). The thesis asks how far a merged low-rank update gets, on mixed tasks, without a shared tokenizer.

*(c) Different vocabularies.* Timor et al. (ICML 2025 oral) give lossless algorithms for heterogeneous vocabularies with no training. Their string-level exact match (SLEM) decodes draft tokens to text and re-tokenizes with the target tokenizer, which is our baseline text bridge. Name it as such. They report up to 2.8x, and their tables also contain pairs slower than plain decoding (the lowest value read is 0.63x). That is the motivation for adaptation: bridging the vocabulary is necessary, and with an unaligned drafter it is not sufficient.

*(d) Closest work: OmniDraft* (Ramakrishnan et al., NeurIPS 2025). Same drafter (Llama-68M), the same four task families (GSM8K, MBPP and HumanEval, Alpaca, XSum), targets Vicuna-7B, Qwen2-7B and Llama3-8B. It combines a cross-vocabulary n-gram cache, online distillation and a learned draft-length head. Its acceptance rate is accepted ÷ proposed tokens, the definition we use.

| Llama-68M drafter, Qwen 7B target | math | code | instruction | summarization |
| --- | --- | --- | --- | --- |
| OmniDraft before adaptation (Qwen2-7B) | 0.14 | 0.09 | 0.13 | 0.12 |
| OmniDraft after adaptation (Qwen2-7B) | 0.37 | 0.26 | 0.20 | 0.22 |
| Ours, untrained baseline (Qwen2.5-7B) | 0.22 | 0.16 | 0.18 | 0.17 |
| Ours, LoRA, fixed K = 3 (Qwen2.5-7B) | 0.40 | 0.33 | 0.22 | 0.22 |

What to write: offline LoRA on the drafter reaches acceptance in the same range as OmniDraft on the same drafter and task families, with a merged adapter and no online updates. Do not write that it outperforms OmniDraft. The differences that must be stated: Qwen2 against Qwen2.5, their test prompts against our validation prompts, their draft length is not stated for this table, and OmniDraft reports measured speed-ups (1.22x to 1.70x across vocabularies) while we report modeled cost. This table replaces the earlier skeleton rule "no numerical comparison with OmniDraft" and needs the author's decision (section 6).

**3.4 Choosing the draft length.**

| Work | Signal and training | Baseline | Reported gain over the baseline |
| --- | --- | --- | --- |
| BiLD (Kim et al., NeurIPS 2023) | threshold on the drafter's top probability, no training, not lossless | target alone | up to 1.85x without quality loss |
| SpecDec++ (Huang et al., COLM 2025) | trained acceptance head on the drafter, 7B drafter for a 70B target | best fixed K from a tuned grid | 7.2% to 11.1% |
| DISCO (Mamou et al. 2024) | trained classifier on top-10 probabilities, entropy and position | best static length | 4.9% to 13.6% lower latency, 10% on average |
| AdaEDL (Agrawal et al., NeurIPS 2024 workshop) | entropy bound on acceptance, no training | static length 3, 7 or 16 | 10% to 57% in the abstract. At static length 3, the baseline we use, 2% to 10% (derived from its Table 1) |
| This thesis | entropy threshold (no training) or a three-feature logistic model | fixed K = 3 | 3.8% to 10.7% lower modeled cost |

What to write: our stopping rule follows this line and is not presented as new. AdaEDL is the direct precedent for the entropy rule and DISCO for the logistic rule. Our finding agrees with theirs in size, and adds that the entropy threshold is within 0.005 of the fitted rule on all three pairs. Our baseline is fixed K = 3, not a tuned K, so say so. PEARL (Liu et al., ICLR 2025) gets a single sentence: it runs drafter and target in parallel on several GPUs, which is a different resource setting.

**3.5 Summary and position of this thesis.** One table and three paragraphs. The table compares families by requirement, not by speed:

| Family | Second model | Reads target internals | Training | Works across vocabularies |
| --- | --- | --- | --- | --- |
| Target-only | no | some (layer skipping) | none | not applicable |
| Modified model | no | yes | heads or the target, per target, GPU-days | not applicable |
| Separate drafter, full alignment | yes | no | whole drafter | no, except OmniDraft |
| This thesis | yes | no | 0.57M to 3.4M parameters, 22 to 97 minutes on one T4 for the whole job | yes |

The gap to state: a frozen target seen only through its tokens, a drafter with another tokenizer, and a training budget of one free GPU session. The improvement claimed is over the untrained two-model baseline in that setting, which is the string-level baseline of Timor et al.

## 6. References to add, and open items

Checked against the arXiv abstract page on 2026-11-28: title, authors, year and the abstract's headline number, for every entry below. Venue is given only where the page states it.

| Section | Entries (arXiv ID) |
| --- | --- |
| 2.1 | Vaswani 2017 (1706.03762), Sennrich 2016 (1508.07909, ACL 2016), Kudo 2018 (1808.06226, EMNLP 2018 demo) |
| 2.2 | Stern 2018 (1811.03115, NeurIPS 2018), Leviathan 2023 (2211.17192, ICML 2023 oral), Chen 2023 (2302.01318), Xia 2023 (2203.16487, EMNLP 2023 Findings), Yan 2025 (2402.01528, NAACL 2025) |
| 2.3 | Hinton 2015 (1503.02531), Hu 2022 (2106.09685) |
| 3 (surveys) | Xia 2024, survey and Spec-Bench (2401.07851, ACL 2024 Findings), Zhang 2024 (2404.14897, preprint) |
| 3.1 | Saxena 2023 (GitHub repository), Yang 2023 (2304.04487), He 2024 (2311.08252, NAACL 2024), Fu 2024 (2402.02057), Luo 2025 (2408.08696, ACL 2025), Zhang 2024 (2309.08168, ACL 2024), Xia 2025 (2410.06916, ICLR 2025) |
| 3.2 | Cai 2024 (2401.10774), Ankner 2024 (2402.05109), Li 2024a (2401.15077), Li 2024b (2406.16858), Elhoushi 2024 (2404.16710, ACL 2024), Liu 2024 (2404.18911) |
| 3.3 | Zhou 2023 (2310.08461), Liu 2023 (2310.07177), Goel 2024 (2403.00858, ICLR 2024 workshop), Timor 2025 (2502.05202, ICML 2025 oral), Ramakrishnan 2025 (2507.02659, NeurIPS 2025) |
| 3.4 | Kim 2023 (2302.07863, NeurIPS 2023), Huang 2025 (2405.19715, COLM 2025), Mamou 2024 (2405.04304), Agrawal 2024 (2410.18351, NeurIPS 2024 workshop), Liu 2025 (2408.11850, ICLR 2025) |

Open items before any of this is printed:

1. Re-read these tables in the papers themselves. They were read through a machine summary, not verbatim: OmniDraft Table 1 and Table 2, Timor et al. Table 1 and Table 6 (the 0.63x value), DistillSpec setup, the BiLD main table. The Spec-Bench rows are from its public leaderboard. The published paper gives 1.77x for the two-model baseline on the RTX 3090, so cite the paper's Table 5 and re-read each row.
2. Confirm the venue for the entries listed without one (Vaswani, Chen, Hinton, Hu, Yang, Fu, Cai, Ankner, Li 2024a and 2024b, Liu 2024, Zhou, Liu 2023, Mamou).
3. Author's decision: keep or drop the OmniDraft acceptance table in 3.3 (d). It relaxes the earlier rule of no numerical comparison with OmniDraft.
4. Check that Spec-Bench's "mean accepted tokens" counts the same thing as our tokens per target call before the two are named together.
5. The skeleton and the Typst sources still follow the old seven-chapter structure. They change after this plan is approved.
