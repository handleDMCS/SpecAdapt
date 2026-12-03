#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Introduction <ch:intro>

== Problem statement <sec:motivation>

A large language model writes its answer one token at a time, and every new token costs a full forward pass through the model. A long answer is therefore a long chain of expensive passes, each waiting for the one before it.

Speculative decoding @leviathan2023fast shortens this chain. A small _draft_ model quickly guesses the next few tokens, and the large _target_ model checks all of the guesses in a single pass. It keeps the longest run of guesses that agrees with what it would have written itself, plus one token of its own. When the guesses are good, one expensive pass produces several tokens. When they are poor, the pass produces a single token and the drafting time is wasted.

@fig:guesses: The drafter (orange) makes three guesses and the target (blue) checks them in one pass. In (a) all three are accepted (green), and in (b) the first is already wrong, so only the target's own token is left.

#figure(fig-guesses, caption: [Good and poor guesses in one round of speculative decoding]) <fig:guesses>

The method works best when the drafter is a close relative of the target: a small model of the same family, which splits text into the same tokens and has learned from similar data. Such a relative is not always at hand. The family of the target may offer no model small enough, or one small drafter may be meant to serve targets of several families. The drafter then comes from another family, and it is incompatible with the target in two ways.

The first incompatibility is the vocabulary. The drafter splits text into different tokens with different numbers, so the target cannot read its guesses at all until they are translated into the target's own tokens. The second is the preference over the next token. Even a correctly translated guess is rejected whenever the drafter's sense of what comes next differs from the target's. In this project, a 68-million-parameter Llama drafter @miao2024specinfer paired with the Qwen2.5-7B-Instruct target @qwen2024qwen25 through a plain text translation has fewer than one in five of its proposed tokens accepted. Most of the drafting work is thrown away.

The problem this thesis takes up is whether such a foreign drafter can be made to fit a fixed target cheaply: not by training a new drafter for the target, and not by changing the target, but by attaching a small adapter to the drafter's side.

== Related work <sec:intro-related>

Three works are closest to this thesis. The wider families of methods follow in @sec:rw-families. DistillSpec @zhou2024distillspec makes a separate drafter agree better with its target by distilling the target into the whole drafter before decoding. It shows that agreement can be trained. But drafter and target share one vocabulary, and aligning a drafter with another target means training the whole drafter again.

Timor et al. @timor2025heterogeneous remove the need for a shared vocabulary. Their algorithms let an off-the-shelf model draft for a target with another tokenizer, for example by passing the guesses through plain text, and the target's output distribution stays the same. Nothing is trained, so the drafter keeps its own preferences, and a guess that is translated correctly can still be rejected.

OmniDraft @ramakrishnan2025omnidraft is the closest, because it works on both sides of the incompatibility. One small drafter serves targets of several families through a cache of vocabulary translations, and it keeps learning from the target while the answers are being written, so its training runs alongside decoding. What is missing is a study of how far a drafter from another family can be made compatible with very little training, or none, when the target is fixed.

== Objectives and scope <sec:problem>

The objective of this thesis is to make a drafter from another model family usable for a fixed target by attaching a draft adapter to it, as @fig:intro-adapter shows. The target is never changed. Its weights, its tokenizer and its outputs stay as they are, and every proposal is still checked by it, so the final text is always the target's own. All changes happen on the small model's side, in the drafter itself and in the code that translates and caches its proposals.

#figure(fig-intro-adapter, caption: [A drafter from another family, off the shelf and with a draft adapter]) <fig:intro-adapter>

@fig:intro-adapter: In the upper row, the drafter (orange) is used off the shelf: its guesses are written in its own tokens, which the target (blue) cannot read, and its preferences are its own. In the lower row, the draft adapter (green) is attached to it.

The adapter has three parts, one for each side of the incompatibility and one for the cost. A vocabulary bridge translates the guesses into the target's tokens and remembers recurring translations. An alignment adapter, trained on the target's own answers and folded into the drafter's weights, moves the drafter's preferences towards the target's. A stopping rule lets the drafter stop guessing when its next guess is unlikely to be accepted. Because the bridge and the rule run in every drafting round, they must be cheap, and the project set a budget of at most a tenth of one draft step for all of their work.

The research question of the thesis asks how much of the acceptance-rate and speed-up improvement of adaptive speculative decoding can be recovered using training-free or very lightweight draft-side adaptation. Training-free means the bridge and the stopping rule on an untrained drafter. Very lightweight means an alignment adapter of at most a few million parameters, trained once per pair in a single session on a free cloud GPU.

The scope is set by the resources available. Three draft and target pairs are studied, one sharing a tokenizer and two not, on four kinds of task. The pair that shares a tokenizer serves as a control, showing what each part of the adapter does when there is no vocabulary to translate. All results are measured by replaying the targets' recorded answers on validation prompts, so they count accepted tokens and model the cost of each configuration rather than time it. Live speed measurements and the held-out test set are left for the next stage of the work.

== Contributions <sec:contributions>

The first contribution is an evaluation method. The target writes its answer to every prompt once and the answer is stored. Any drafter can then be scored against the stored answer without running the target again, and the output text is identical in every replay, so only the acceptance counts change. This makes it cheap and exact to compare many drafters on one free GPU.

The second contribution is the draft adapter itself, built from three draft-side modules. A vocabulary bridge with continuation caches translates the drafter's guesses for targets with another tokenizer and proposes repeated text directly from a cache. Two alignment adapters, one on the drafter's output layer and one spread through all of its layers with LoRA @hu2021lora, teach the drafter to imitate the target and are folded into it afterwards, so they cost nothing at run time. A stopping rule lets the drafter decide after every guessed token whether it is confident enough to guess another.

The third contribution is the measurement of these modules on three pairs. LoRA raises the share of accepted guesses by 13 to 17 percentage points on every pair, the stopping rule lowers the modeled cost of the trained drafter on every pair, and the full combination is the cheapest configuration on both pairs whose tokenizers differ, at two thirds to three quarters of the untrained baseline's cost. A training-free combination recovers a third to seven tenths of that saving. All of it runs on free or low-cost cloud GPUs, and the code is available in the project repository @specadapt-repo.

== Thesis structure <sec:overview>

The thesis has five chapters. This first chapter has set out the problem of a drafter from another model family, the research question and the contributions. The four chapters that follow build the background, describe the draft adapter, measure it and draw the conclusions.

- @ch:background starts from how a language model writes text one token at a time and why this is slow, then explains how speculative decoding works and how its gain is counted. It then reviews the prior techniques that motivate the draft adapter, each in its general form: cross-tokenizer decoding through a string-level bridge, n-gram caches, distillation with low-rank adaptation, and adaptive draft length. It ends by placing the thesis among the families of related methods and comparing it with the closest work.
- @ch:method describes the method. It opens with the flow of one drafting round and the ladder of configurations that adds each module separately. It then explains the vocabulary bridge and its caches, the two alignment adapters with the data they are trained on, and the two stopping rules.
- @ch:experiments describes the experiments and reports their results. It first sets out the experimental configuration: the datasets and how a row becomes a prompt, the toolchain built around an oracle replay that stands in for the live target, the model pairs and configurations, and an overview of the experiment scenarios, followed by the evaluation methods. Six experiments follow, from basic to advanced, each with its purpose, setup, results and conclusion: a live check of the three pairs, the untrained baseline, logit alignment, the bridge with a trained drafter, adaptive draft length (@sec:exp-adaptive), and the full method comparison with the behavior of the cache (@sec:exp-full). The chapter closes with a discussion of the results and how they compare with prior work.
- @ch:conclusion summarises the contributions, states the limitations of the evidence and outlines the remaining work in two short paragraphs.
