#import "../uet-thesis.typ": *

= Conclusion <ch:conclusion>

== Contributions of the thesis <sec:conclusion>

This thesis asked how far speculative decoding between mismatched models can be improved by working on the drafter's side alone, with the target model fixed and seen only through the tokens it writes. To study the question it built an oracle replay method, which records each target's answers once and scores any number of drafters against them exactly, without running the target again. This made it possible to compare more than a dozen configurations on three pairs using one free GPU and a few dollars of rented time.

On this evidence, three findings stand out. A LoRA adapter of about half a million parameters, trained in minutes and folded into the drafter, raised acceptance by 13 to 17 percentage points on every pair, two and a half to three times as much as an output adapter of the same size on the same drafter. A stopping rule lowered the trained drafter's modeled cost on every pair, most of all where drafter steps are expensive, and a plain entropy threshold did almost as well as the learned rule. The vocabulary bridge with its caches saved drafter steps on every pair but lowered the modeled cost only where the tokenizers differ, and there the full combination was the cheapest configuration.

The answer to the research question depends on the measure (@sec:discussion). For acceptance, training-free or very lightweight changes do not recover most of the gain, and training throughout the drafter matters most. For modeled cost, the training-free combination of bridge and entropy rule recovers from about a third to about seven tenths of the best configuration's saving, by drafting less. Set against prior work on the same quantities, the trained drafter reaches the level of a full two-model baseline and of an online adaptive drafter with the same small model, after a fraction of their training.

== Limitations <sec:limitations>

The first group of limits concerns the evaluation. All results are on validation prompts that also served to choose the adapter settings and, for 80 of the 320 prompts, the stopping thresholds, which may make them somewhat optimistic. The held-out test set has not been used. Training and validation prompts come from the same four datasets, so how the adapters transfer to new kinds of text is unknown. Each setting was trained once with one seed, no confidence interval has been computed for the main experiments, and several differences between configurations are small, such as the two stopping rules, which differ by less than 0.005 in modeled cost.

The second group concerns what is measured. Acceptance and modeled cost are proxies for speed, and no live timing exists for the trained drafters. Modeled cost rests on a step ratio measured once, on 40 prompts with the untrained drafters and on a different GPU, and every cost depends on it, most of all on P3. The adapters themselves add nothing at run time, because they are folded into the drafter. The bridge and the stopping rule are different: the bridge is program logic between the two models. The stopping rule computes an entropy over the whole vocabulary after every guess. Neither has been timed, and modeled cost does not include them, so the savings attributed to them should be treated as optimistic.

The third group concerns the scope. Three pairs were studied, and where they differ they differ in more than one thing: P3 differs from P2 in drafter size, adapter size and batch size, and P1 differs from P2 in the target model as well as the tokenizer. Replay follows the answer the target gave on one kind of GPU, and even the untrained live runs disagreed with the target-only answer on a few prompts per pair. Only greedy decoding was studied. The logistic rule was fitted on prompts the drafter had been trained on. The chosen learning rate is the largest one tried on all three pairs, and an automated test that all prompt sets are disjoint has not been added, only the check between training and validation sets.

== Future work <sec:future>

The next step is to close the evaluation. The chosen adapters, rules and thresholds are frozen and evaluated once on the 400 untouched test prompts per pair, with bootstrap confidence intervals. Every configuration is then run live with the real target on the core test prompts, to measure the actual speed-up, the time spent in the bridge and the stopping rule against the budget, and how often the answer matches the target's own.

The method itself can be pushed further. The cache can require a longer matched ending before it proposes, since two-token matches give its weakest proposals, and the stopping rule can use further free signals such as the position in the round. A wider search beyond the edge of the current grid, ablations on training data and caches, a pair with a Llama-3.1-8B target and the verification rule for sampled decoding would show how far the results carry.
