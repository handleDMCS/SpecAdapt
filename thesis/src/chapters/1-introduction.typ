#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Introduction <ch:intro>

== Problem statement <sec:motivation>

A large language model generates its response one token at a time, and every new token costs a full forward pass through the model. A long response is therefore a long chain of expensive passes, each waiting for the one before it.

Speculative decoding @leviathan2023fast shortens this chain. A small draft model, the drafter, quickly proposes the next few tokens, the draft tokens, and the large target model verifies all of them in a single pass. It keeps the longest accepted prefix, which is every draft token up to the first mismatch with its own predictions, plus one token of its own. When the draft is accurate, one expensive pass yields several tokens. When it is not, the pass yields a single token and the drafting time is wasted.

@fig:guesses: The drafter (orange) proposes 3 draft tokens and the target (blue) verifies them in 1 pass. In (a) all 3 are accepted (green), and in (b) the first is rejected, so only the target's own token is left.

#figure(fig-guesses, caption: [Accepted and rejected draft tokens in one round of speculative decoding]) <fig:guesses>

The method works best with a same-family drafter: a small model that shares the target's tokenizer and has learned from similar data. Such a model is not always available. The target's family may offer no model small enough, or one small drafter may be meant to serve targets of several families. The drafter is then a cross-family drafter, and it is incompatible with the target in two ways.

The first incompatibility is the tokenizer. The drafter segments text differently and has its own vocabulary, so its token IDs are invalid for the target until they are mapped into the target vocabulary. The second is the output distribution, the probabilities a model assigns to the next token. Even a correctly mapped draft token is rejected whenever the drafter's prediction differs from the target's. In this project, a 68-million-parameter Llama drafter @miao2024specinfer paired with the Qwen2.5-7B-Instruct target @qwen2024qwen25 through a plain text translation has only about one in five of its proposed tokens accepted. Most of the drafting work is thrown away.

The problem this thesis takes up is whether a cross-family drafter can be aligned with a fixed target cheaply: not by training a new drafter for the target, and not by changing the target, but by attaching a small adapter to the drafter's side.

== Related work <sec:intro-related>

Three works are closest to this thesis. @sec:related describes them in more detail. DistillSpec @zhou2024distillspec aligns a separate drafter with its target by distilling the target into the whole drafter before decoding. It shows that alignment can be trained. But drafter and target share one tokenizer, and aligning a drafter with another target means training the whole drafter again.

Timor et al. @timor2025heterogeneous remove the need for a shared vocabulary. Their algorithms let an off-the-shelf model draft for a target with another tokenizer, for example by re-encoding the draft tokens through plain text, and the target's output distribution is preserved. Nothing is trained, so the drafter keeps its own output distribution, and a correctly mapped draft token can still be rejected.

OmniDraft @ramakrishnan2025omnidraft is the closest, because it addresses both incompatibilities. One small drafter serves targets of several families through a cache of cross-vocabulary token mappings, and it is distilled from the target online, so its training runs alongside decoding. What is missing is a study of how far a cross-family drafter can be aligned with very little training, or none, when the target is fixed.

== Objectives and scope <sec:problem>

The objective of this thesis is to make a cross-family drafter usable for a fixed target by attaching a draft adapter to it, as @fig:intro-adapter shows. The adapter is called SpecAdapt, short for speculative decoding with a draft adapter. The target is never changed. Its weights and its tokenizer stay as they are, and it verifies every proposal, so under exact greedy verification the generated text is the target's own. In live runs, rounding in half precision (FP16) can occasionally change a response (@sec:exp-live). All changes happen on the small model's side, in the drafter itself and in the code that maps and caches its proposals.

#figure(fig-intro-adapter, caption: [A cross-family drafter, off the shelf and with a draft adapter]) <fig:intro-adapter>

@fig:intro-adapter: In the upper row, the drafter (orange) is used off the shelf: its draft tokens are IDs from its own vocabulary, which are invalid for the target (blue). In the lower row, SpecAdapt (green) is attached to it, and the target receives draft tokens from its own vocabulary.

SpecAdapt has 3 parts, one for each incompatibility and one for the cost. A vocabulary bridge maps draft tokens into the target vocabulary and caches recurring translations. An alignment adapter, trained on the target's own responses and merged into the drafter's weights, moves the drafter's output distribution towards the target's. A stopping rule ends the draft when the next draft token is unlikely to be accepted. Because the bridge and the rule run in every drafting round, they are kept simple, but the latency of the caches and the rule was not measured (@sec:limitations).

The research question of the thesis asks how much of the acceptance-rate and speed-up improvement of adaptive speculative decoding can be recovered using training-free or lightweight draft-side adaptation. Training-free means the bridge and the stopping rule on an untrained drafter. Lightweight means an alignment adapter of at most a few million parameters, trained once per pair in a single session on a free cloud GPU.

The scope is set by the resources available. Three draft and target pairs are studied, 1 sharing a tokenizer and 2 not, on 4 kinds of task. The pair that shares a tokenizer serves as a control, showing what each part of the adapter does when no vocabulary mapping is needed. Apart from a live check of the untrained pairs (@sec:exp-live), all results are measured by replaying the targets' recorded responses, so they count accepted tokens and model the cost of each configuration rather than measure wall-clock latency. The configurations were developed on validation prompts and then evaluated once, unchanged, on a separate test set (@sec:exp-heldout). Wall-clock measurements are left for the next stage of the work.

== Contributions of the thesis <sec:contributions>

This thesis makes three contributions.

- The first contribution is an evaluation method. The target generates its response to every prompt once and the response is stored. Any drafter can then be evaluated against the stored response without running the target again, and the output text is identical in every replay, so only the acceptance counts change. This makes it cheap and exact to compare many drafters on 1 free GPU.
- The second contribution is SpecAdapt, a draft adapter with 3 modules on the drafter's side: (1) a vocabulary bridge that re-encodes draft tokens with the target's tokenizer, with n-gram caches for recurring translations and repeated text, (2) an alignment adapter, either on the LM head (the output layer) or in every block with LoRA @hu2021lora, distilled from the target's greedy responses and merged into the drafter's weights, and (3) an adaptive draft length, set by an entropy threshold or a logistic classifier.
- The third contribution is an evaluation of these modules on 3 pairs, with the final values on unseen test prompts: LoRA raises acceptance from #box[20–26%] to #box[32–40%], the stopping rule lowers the trained drafter's modeled cost on every pair, and the full method, with all 3 modules, reduces modeled cost to #box[67–77%] of the untrained baseline, depending on the pair. The training-free modules alone recover half to three quarters of the best modeled saving. These modeled savings leave out the overhead of the caches and the stopping rules (@sec:limitations). The code is in the project repository.#footnote[Code, experiment jobs and figure scripts: #web("https://github.com/handleDMCS/SpecAdapt").]

== Thesis structure <sec:overview>

The thesis has five chapters. This first chapter has set out the problem of a cross-family drafter, the research question and the contributions. The four chapters that follow build the background, describe the draft adapter, measure it and draw the conclusions.

- @ch:background has three parts. The background explains the building blocks: how a language model generates text and why this is slow, how speculative decoding works and how its gain is counted, and the techniques behind the draft adapter, which are cross-tokenizer decoding, n-gram caches, distillation with low-rank adaptation, and adaptive draft length. The related work presents the three closest works, and the last part introduces SpecAdapt, the proposed approach, and compares it with them.
- @ch:method describes SpecAdapt. It opens with the flow of one drafting round and the ladder of configurations that adds each module separately. It then explains the vocabulary bridge and its caches, the 2 alignment adapters with the data they are trained on, and the 2 stopping rules.
- @ch:experiments describes the experiments and reports their results. It first sets out the experimental configuration: the datasets and how a row becomes a prompt, the toolchain that replays the targets' recorded responses in place of the live target, the model pairs and configurations, and an overview of the experiment scenarios, followed by the evaluation methods. Seven experiments follow: a live check of the 3 pairs, the untrained baseline, logit alignment, the bridge with a trained drafter, adaptive draft length (@sec:exp-adaptive), the full method comparison (@sec:exp-full), and the final evaluation on the test prompts (@sec:exp-heldout). The chapter closes with a discussion of the results and how they compare with prior work.
- @ch:conclusion summarises the findings, states the limitations of the evidence and outlines directions for further research.
