#import "../uet-thesis.typ": *

= Introduction <ch:intro>

== Problem statement <sec:motivation>

A large language model writes its answer one token at a time, and every new token costs a full forward pass through the model. A long answer is therefore a long chain of expensive passes, each waiting for the one before it.

Speculative decoding shortens this chain @leviathan2023fast. A small _draft_ model quickly guesses the next few tokens, and the large _target_ model checks all of the guesses in a single pass. It keeps the longest run of guesses that agrees with what it would have written itself, plus one token of its own. When the guesses are good, one expensive pass produces several tokens. When they are poor, the pass produces a single token and the drafting time is wasted.

The method works best when the two models are close relatives that split text into the same tokens. In practice the most convenient small model is often a stranger to the large one. Its vocabulary can differ, so its guesses must first be translated into the target's tokens, and its sense of what comes next can differ, so even well-translated guesses are rejected. In this project, a 68-million-parameter Llama drafter paired with the Qwen2.5-7B-Instruct target has fewer than one in five of its proposed tokens accepted. Most of the drafting work is thrown away.

== Overview of related research <sec:intro-related>

Research on speculative decoding has taken three broad directions @xia2024unlocking, surveyed in @ch:background. The first needs no second model at all: drafts are copied from the prompt, retrieved from a store, or produced by skipping some of the target's own layers. These methods are cheap and need no training, but their gains depend on how much the answer repeats text the system has already seen.

The second direction changes the target. Extra prediction heads or early-exit layers are trained on the target's internal states, and they give the largest speed-ups reported so far. The price is a module trained for one specific target, access to that target's internals, and a changed serving stack.

The third direction keeps a separate drafter and makes it agree better with the target, usually by distilling the target into the whole drafter, and more recently by bridging drafters and targets that use different vocabularies. Most of this work assumes a shared tokenizer, a full training run of the drafter, or both. What is missing is a study of how far the drafter can be improved with very little training, or none, when the target is fixed and the two models do not share a vocabulary.

== Objectives and scope <sec:problem>

This thesis studies draft-side adaptation. The target model is treated as fixed. Its weights, its tokenizer and its outputs are never changed, and every proposal is still checked by it, so the final text is always the target's own. All changes happen on the small model's side, in the drafter itself and in the code that translates and caches its proposals. Because that code runs in every drafting round, it must also be cheap, and the project set a budget of at most a tenth of one draft step for all of it.

The research question is:

#quote(block: true)[_How much of the acceptance-rate and speedup improvement of adaptive speculative decoding can be recovered using training-free or very lightweight draft-side adaptation?_]

The scope is set by the resources available. Three draft and target pairs are studied, one sharing a tokenizer and two not, on four kinds of task. All results are measured by replaying the targets' recorded answers on validation prompts, so they count accepted tokens and model the cost of each configuration rather than time it. Live speed measurements and the held-out test set are left for the next stage of the work.

== Contributions of the thesis <sec:contributions>

The first contribution is an evaluation method. The target writes its answer to every prompt once and the answer is stored. Any drafter can then be scored against the stored answer without running the target again, and the output text is identical in every replay, so only the acceptance counts change. This makes it cheap and exact to compare many drafters on one free GPU.

The second contribution is a set of three draft-side modules. A vocabulary bridge with continuation caches translates the drafter's guesses for targets with another tokenizer and proposes repeated text directly from a cache. Two alignment adapters, one on the drafter's output layer and one spread through all of its layers with LoRA, teach the drafter to imitate the target and are folded into it afterwards, so they cost nothing at run time. A stopping rule lets the drafter decide after every guessed token whether it is confident enough to guess another.

The third contribution is the measurement of these modules on three pairs. LoRA raises the share of accepted guesses by 13 to 17 percentage points on every pair, the stopping rule lowers the modeled cost of the trained drafter on every pair, and the full combination is the cheapest configuration on both pairs whose tokenizers differ, at two thirds to three quarters of the untrained baseline's cost. A training-free combination recovers a third to seven tenths of that saving. All of it runs on free or low-cost cloud GPUs, and the code is available in the project repository @specadapt-repo.

== Structure of the thesis <sec:overview>

@ch:background recalls briefly how speculative decoding works and what it costs, reviews the prior techniques that motivate draft-side adaptation (bridges between tokenizers, n-gram caches, distillation with low-rank adaptation and adaptive draft length), and places the thesis among related methods.

@ch:method describes the method: the vocabulary bridge and its caches, the two alignment adapters and the stopping rule. @ch:experiments describes the datasets, the oracle replay that stands in for the live target, the model pairs and their training, and the measures, then reports the results and answers the research question.

@ch:conclusion summarises the contributions, states the limitations of the evidence and outlines the remaining work. The code, the run register and the full result tables are in the project repository.
