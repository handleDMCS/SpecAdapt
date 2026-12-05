#import "../uet-thesis.typ": *

= Conclusion <ch:conclusion>

== Summary of findings <sec:conclusion>

This thesis asked how far speculative decoding with a cross-family drafter can be improved on the drafter's side alone, with the target fixed and seen only through the tokens it generates. Its answer is the draft adapter SpecAdapt. Replaying the targets' recorded responses allowed comparing more than a dozen configurations on 3 pairs with 1 free GPU and a few dollars of rented time. The main findings follow, with test values. Costs are modeled and omit the time of the caches and stopping rules (@sec:limitations).

- A LoRA adapter of 0.57 to 3.4 million parameters, trained in a run of 22 to 97 minutes and merged into the drafter, raised acceptance from #box[20–26%] to #box[32–40%] across the pairs, about 3 times the gain of the output adapter.
- A stopping rule lowered the LoRA drafter's modeled cost on every pair, most on P3, and an entropy threshold nearly matched the learned rule.
- The vocabulary bridge with its caches saved drafter steps and lowered the modeled cost on every pair, and the full method was the cheapest on each.
- The answer to the research question is that training-free changes save drafting work, and lightweight training makes the drafts more accurate. Without training, the bridge and the entropy rule recover #box[52–75%] of the largest saving in modeled cost, but acceptance stays at #box[23–26%]. A LoRA adapter raises it on every pair.
- Set against published numbers, without a matched run, the trained drafter is level with a two-model baseline and promising next to OmniDraft.

== Limitations <sec:limitations>

The first group of limits concerns the evaluation. The development results are on validation prompts that also served to select the adapter hyperparameters and, for 80 of the 320 prompts, the stopping thresholds, which may make them somewhat optimistic. The test set was replayed once, after everything was fixed. Apart from HumanEval, its prompts come from the same datasets as the training prompts, so transfer to new kinds of text is largely unknown. Each configuration was trained once with 1 seed, the confidence intervals, given only for the test results, do not cover retraining, and several differences are small, such as the 2 stopping rules, which differ by less than 0.005 in modeled cost.

The second group concerns what is measured. Acceptance and modeled cost are proxy metrics for wall-clock latency, which was not measured for the trained drafters. Modeled cost rests on a step ratio measured once, on 40 prompts with untrained drafters and a different GPU, and every cost depends on it, most of all on P3. The merged adapters add nothing at run time. Modeled cost includes B1’s simple text bridge but not M1’s caches or M3’s stopping rules, which were not timed, so their savings are likely optimistic. A target call also costs the same for 1 token or 8, which favours longer proposals. The bridge runs once per drafter round, but $c$ spreads its time over 3 draft tokens, which understates the cost of drafting less, as T0 does on P3. Replay counts the steps the continuation cache saves, not the latency the translation cache may save.

The third group concerns the scope. The 3 pairs differ in more than one thing: P3 differs from P2 in drafter, adapter and batch size, and P1 from P2 in the target model and the tokenizer. Replay follows the responses recorded on one kind of GPU, and a few live responses per pair differed from the target's own. Only greedy decoding was studied. The logistic rule was fitted on the drafter's training prompts. The chosen learning rate is the largest tried on all 3 pairs, and the overlap checks at loading time skip the smoke set.

== Future work <sec:future>

Beyond completing the evaluation (@sec:limitations), the results open three directions.

The first is what a drafter is trained for. Here it imitates the target, which is only a surrogate objective for the real goal, the lowest latency per token: on P3, the untrained drafter with the bridge and a stopping rule was cheaper than the trained one with a fixed draft length. Drafter, stopping rule and cache could be trained together as one policy for that goal, with the oracle evaluating every decision without running the target.

The second is one drafter for any target. A small adapter was enough to move a drafter towards one target, but each pair needs its own training run. A model that predicts the adapter from a few responses of a new target would remove that run, and a drafter that generates directly in the target vocabulary would remove the translation through text.

The third is speculation between machines. The method sees the target only through its tokens, so the drafter could run on a personal device and the target in a data centre. Every target call then also pays for the network, which rewards longer and more accurate drafts. Sampled decoding would also need probabilities carried across vocabularies.
