#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Experiments and results <ch:experiments>

This chapter has four parts. @sec:setup describes the experimental configuration that every experiment relies on: the datasets, the toolchain built around the oracle that stands in for the live target, the model pairs and configurations, and an overview of the experiment scenarios. @sec:measures gives the evaluation methods shared by all experiments. @sec:experiments then reports the six experiments in detail, ordered from a live check of the three pairs to the full method. @sec:discussion closes the chapter with a discussion of the results, read against the research question and prior work.

== Experimental configuration <sec:setup>

This section holds the prerequisites of the experiments: the prompts, the toolchain that records and replays the targets' answers, the pairs of models and their configurations, and an overview of the experiments that use them. Nothing in it is a result.

=== Datasets <sec:data>

The prompts cover four kinds of task, so that the results are not tied to one style of text: grade-school maths word problems (GSM8K @cobbe2021training), programming (HumanEval @chen2021evaluating and MBPP @austin2021program), general instructions (Alpaca @taori2023alpaca) and one-sentence news summaries (XSum @narayan2018dont). Each dataset row is turned into a prompt in a fixed way (@tab:formats). The prompt is all the models see of a row: the reference answers that come with the datasets are never used.

#figure(
  {
  set text(size: 11pt)
  table(inset: (x: 5pt, y: 4pt), columns: (auto, 1fr), align: left,
    table.header[*Source*][*How the prompt is formed*],
    [GSM8K], [the question],
    [HumanEval], [the given code stub with its docstring],
    [MBPP], [the task description, a blank line, "Example test:" and the first test case],
    [Alpaca], [the instruction and, if the row has an input, a blank line, "Input:" and the input],
    [XSum], [the line "Summarize the following article in one sentence.", a blank line and the article],
  )
    tnote[The target reads the prompt in its own chat template (for Vicuna, the standard Vicuna v1.1 system prompt). The drafter reads the plain prompt, a blank line and the answer committed so far.]
  },
  caption: [How each dataset row becomes a prompt],
) <tab:formats>

The reference answers are replaced by the _oracle_, the part of the dataset that the targets write themselves: for every prompt, each target's greedy answer of at most 256 tokens, recorded once. It plays the role of the labels. The drafters are trained on the oracle answers of the training prompts and scored against those of the validation prompts, because a drafter is only useful if it predicts what its own target would write. The two Qwen pairs share one target and therefore one oracle: on the validation prompts, 54,075 answer tokens, against 46,349 for the shorter answers of Vicuna on P1. How the oracle is produced and used is described in @sec:toolchain.

The prompts of each task are split into four sets with distinct jobs (@tab:splits). The training set teaches the adapters and the stopping rule, the validation set chooses between settings and is the set on which every result in this thesis is reported, the test set is held back untouched, and the smoke set serves only for the live check.

#figure(
  {
    set text(size: 11pt)
    // Explicit widths summing to the 16 cm text width: fractional columns wrapped "80 validation" mid-cell.
    table(inset: (x: 4pt, y: 4pt), columns: (4.6cm, 2.6cm, 3.2cm, 2.4cm, 3.2cm), align: (left, center, center, center, center),
      table.header[*Task (source)*][*Training*][*Validation*][*Test*][*Smoke*],
      [Maths (GSM8K)], [360 train], [80 train], [100 test], [10 train],
      [Code (MBPP)], [360 train], [80 validation], [50 test], [10 prompt],
      [Code (HumanEval)], [none], [none], [50 test], [none],
      [Instruction (Alpaca)], [360], [80], [100], [10],
      [Summarization (XSum)], [360 train], [80 train], [100 test], [10 validation],
    )
    tnote[Prompts per task and set, with the dataset split they are drawn from. The code task takes its training, validation and smoke prompts from MBPP, and its test prompts from both sources. Within a source, the sets take disjoint slices of the deduplicated, shuffled rows. Alpaca has only a training split, so all its sets are disjoint slices of it.]
  },
  caption: [Prompt sets per task and their sources],
) <tab:splits>

The sets are built by a fixed, deterministic procedure. Exact duplicates are removed first. The test prompts are chosen next, and any other prompt too similar to a test prompt of the same task (a word-overlap Jaccard similarity of 0.8 or more) is discarded, so that near-copies of test questions cannot leak into training. The remaining prompts are shuffled with a fixed seed and sliced into the other sets, and the training job checks on loading that no prompt is in both the training and the validation set.

=== Toolchain <sec:toolchain>

The oracle is synthesised by running each target once over every prompt, with greedy decoding in 16-bit precision. Each answer is stored with what is needed to check later that nothing has changed: the model and tokenizer versions, the prompt's tokens, the software versions and the hardware. This is the only step that runs a 7B target and the only one on rented GPUs, A10s on Modal under a hard spending cap of 25 US dollars, at a recorded cost of 3.52 US dollars. Everything else (draft training, every replay and the tests) runs on a free NVIDIA T4 on Kaggle, with 16 GB of memory and a quota of 30 GPU-hours a week (@fig:pipeline).

#figure(fig-pipeline, caption: [The experimental pipeline]) <fig:pipeline>

@fig:pipeline: The recording step runs the target (blue), every later step runs the drafter alone (orange), and the test set is held back.

A drafter is evaluated by replaying it against the oracle: in each round its proposal is checked against the stored answer, the agreeing guesses and the next stored token are committed, and the next round starts. Replay is exact because, in greedy speculative decoding, the committed text is the target's own answer whatever the drafter proposes (@sec:lit-spd). It is also cheap. A 4-bit target would fit on the T4, but running it in every evaluation would compute the same answers again for every drafter, setting and stopping rule, and on a check of 12 prompts, replaying instead cut the running time of the job on the T4 by about 90%.

The oracle is static. Every replay must reproduce the stored answer and stops with an error if it does not, so only the counts of proposed and accepted tokens differ between drafters, and all drafters are judged on the same answers. Any change on the drafter's side (its weights, the bridge, the number of guesses or the stopping rule) is replayed without the target, while a new target, prompt or answer limit needs a new recording, and a recording whose versions or prompt tokens do not match is refused. The price is that replay counts tokens and times nothing, covers greedy decoding only, and cannot show that a live target would write the same text, which the live check of @sec:exp-live tests.

@fig:oracle: The target (blue) runs once per prompt, the drafter and bridge (orange) are replayed as often as needed, and each replay produces only counts (green).

#figure(fig-oracle, caption: [Oracle record-then-replay]) <fig:oracle>

Every model, dataset and software package is pinned to an exact version, with PyTorch 2.10 and Transformers 4.57.1 @wolf2020transformers at the core, every result records the code version and the hardware it ran on, and the automated test suite, 105 tests by the end, passed in full before the last experiments. The code, the run register, the environment, the full sweeps and per-task tables, and the scripts behind every figure are in the project repository @specadapt-repo.

=== Setup configuration <sec:pairs>

Three drafter and target pairs are studied (@tab:pairs), chosen so that each comparison changes one thing. P1 and P2 use the same drafter with two targets, one sharing its tokenizer and one not. P2 and P3 use the same target with two drafter sizes. The drafters are the 68M and 160M Llama-style models used in earlier speculative decoding work @miao2024specinfer, and the targets are Vicuna-7B v1.5 @zheng2023judging and Qwen2.5-7B-Instruct @qwen2024qwen25. P2, the cross-tokenizer pair with the smaller drafter, is the primary pair: it was run first, and the experiment that uses a single pair uses this one.

#figure(
  {
  table(columns: (auto, 1.6fr, 1fr, 1fr), align: left,
    table.header[*Pair*][*Drafter → target*][*Purpose*][*State*],
    [P1], [Llama-68M → Vicuna-7B v1.5], [same tokenizer, control], [trained and evaluated],
    [P2], [Llama-68M → Qwen2.5-7B-Instruct], [different tokenizers, primary], [trained and evaluated],
    [P3], [Llama-160M → Qwen2.5-7B-Instruct], [larger drafter], [trained and evaluated],
  )
    tnote[Exact model revisions are pinned in the project repository.]
  },
  caption: [Drafter and target pairs],
) <tab:pairs>

How far the pairs can be compared follows from their targets. P2 and P3 share a target, so their drafters are scored on the very same recorded answers and their counts can be set side by side. P1 has a different target, whose answers are different and shorter texts (@sec:data), so P1 is not directly comparable with the other two token for token.

The configurations are those of @tab:tiers in Chapter 3, under the same names throughout this chapter: B1 for the untrained drafter with three guesses per round, T1 and T2 for the drafter with the output adapter and with LoRA, M1 for the full bridge with its caches, and T0 for the training-free tier. Each experiment states which of them it runs.

=== Scenarios <sec:scenarios>

@tab:experiments lists the six experiments of @sec:experiments with the question each one answers, its setting and the experiments it builds on.

#figure(
  {
    set text(size: 10.5pt)
    table(inset: (x: 4pt, y: 3.5pt), columns: (1.5cm, 2.9cm, 4.75cm, 4.25cm, 2.6cm), align: (center, left, left, left, left),
      table.header[*Section*][*Experiment*][*Question*][*Setting*][*Builds on*],
      [#ref(<sec:exp-live>, supplement: none)], [Live check of the three pairs], [Are the untrained pairs usable, what does a drafter step cost, and does replay agree with live?], [P1, P2, P3, 40 smoke prompts, live with 16-bit targets on the A10, plus replay], [none],
      [#ref(<sec:exp-baseline>, supplement: none)], [Untrained baseline], [Where does each pair start?], [P1, P2, P3, 320 validation prompts, replay], [#ref(<sec:exp-live>, supplement: none): replay validity],
      [#ref(<sec:exp-alignment>, supplement: none)], [Logit alignment], [How much does each adapter raise acceptance?], [P1, P2, P3, 1,440 training and 320 validation prompts, replay], [#ref(<sec:exp-baseline>, supplement: none): the baseline],
      [#ref(<sec:exp-bridge>, supplement: none)], [The bridge with a trained drafter], [Does the bridge still help once the drafter is trained?], [P2, 80 validation prompts, replay], [#ref(<sec:exp-live>, supplement: none): step ratio, #ref(<sec:exp-alignment>, supplement: none): LoRA drafter],
      [#ref(<sec:exp-adaptive>, supplement: none)], [Adaptive draft length], [Does a stopping rule lower the cost, and how far is it from the best any rule could do?], [P1, P2, P3, 720 training prompts for labels, 320 validation prompts, replay], [#ref(<sec:exp-live>, supplement: none): step ratio, #ref(<sec:exp-alignment>, supplement: none): LoRA drafter],
      [#ref(<sec:exp-full>, supplement: none)], [Full method comparison and cache behavior], [Which configuration is cheapest, and which cache proposals are accepted?], [P1, P2, P3, 320 validation prompts, replay], [#ref(<sec:exp-live>, supplement: none), #ref(<sec:exp-alignment>, supplement: none), #ref(<sec:exp-bridge>, supplement: none) and #ref(<sec:exp-adaptive>, supplement: none)],
    )
    tnote[Greedy decoding throughout. Live runs decode with the real target. Replays check the drafter against the oracle of @sec:toolchain.]
  },
  caption: [The six experiments in the order they are reported],
) <tab:experiments>

The first experiment is the only live run: it uses the real target on all three pairs before any training. It checks whether the untrained drafters are usable, measures how expensive a drafter step is, and confirms that replay gives the same counts as a live run (@sec:exp-live). It comes first, so that every replay result follows the evidence for replay.

With replay established, the remaining experiments run on the recorded answers at full scale. The untrained drafters are measured first, to fix where each pair starts and what every later gain is measured against (@sec:exp-baseline). The drafter is then trained to imitate the target, and the next experiment measures how much each of the two adapters helps (@sec:exp-alignment).

The last three experiments bring in the other two modules. The bridge is added on top of the trained drafter, to see whether the two help in the same way or compete for the same easy tokens (@sec:exp-bridge). The stopping rule is then tried on the trained drafter alone, to see how much cost it saves and how far it is from the best any rule could do (@sec:exp-adaptive). Finally all three modules are combined, seven configurations are compared on the three pairs, and the cheapest is found for each (@sec:exp-full).

== Evaluation methods <sec:measures>

Three measures are shared by all experiments and defined in @sec:lit-spd: acceptance (@eq:acceptance), tokens per target call and modeled cost per token (@eq:cost). Counts are added up over all prompts before dividing, so long answers weigh more than short ones. The step ratio $c$ in the modeled cost is measured for each pair in @sec:exp-live. A measure that only one experiment uses, such as top-1 agreement or the AUC of a stopping rule, is defined in that experiment, where it is first needed.

Two derived quantities compare a configuration with the untrained baseline B1 of the same pair on the same prompts (@eq:relative). The gain is the difference in acceptance, in percentage points, and the relative cost is the ratio of the two modeled costs, below one when the configuration is cheaper than the baseline.

#formula([$ Delta = a - a_"B1" #h(3em) rho = C / C_"B1" $ <eq:relative>],
  ($a$, [acceptance of a configuration, in percent]),
  ($a_"B1"$, [acceptance of the untrained baseline B1, same pair and prompts]),
  ($Delta$, [gain in acceptance, in percentage points (pp)]),
  ($C$, [modeled cost per token of a configuration]),
  ($C_"B1"$, [modeled cost per token of B1, same pair and prompts]),
  ($rho$, [relative cost, below 1 when cheaper than B1]),
)

Acceptance alone can mislead when configurations propose different numbers of tokens, since a rule that proposes very short runs scores a high acceptance and a cache that proposes eight tokens at a time a low one. Configurations with different draft lengths are therefore compared by tokens per target call and modeled cost.

Unless stated otherwise, every number in the experiments is an oracle replay on the 320 validation prompts of a pair, with greedy decoding, three guesses per round and answers of up to 256 tokens. None is a test-set result and none is a measured speed. Within a pair, every configuration produced exactly the same answers, so counts can be compared directly. The one exception is the live check of @sec:exp-live, which runs the target live.

== Experiments <sec:experiments>

This section reports the six experiments of @sec:scenarios in the order of @tab:experiments. Each subsection first states the purpose of the experiment, then its setup and the measures it introduces, then its results, and closes with what they show and their limits.

=== Live check of the three pairs <sec:exp-live>

Before any training, three facts had to be established on all three pairs with the real 16-bit target: that the untrained drafters are usable, how expensive a drafter step is compared with a target step, and whether replay gives the same acceptance as a live run. The last is what allows every later experiment to run in replay.

All three pairs were run live with the untrained drafter (B1) on the 40 smoke prompts, with 16-bit targets on an NVIDIA A10 and three guesses per round. The target alone was run on the same prompts as the reference, and the same prompts were then replayed against the recorded answers.

The step ratio (@eq:step-ratio) compares the time of one drafter step, the bridge's time included, with that of one target step. It is the value of $c$ used by every modeled cost in this chapter. The output match counts the prompts whose speculative answer equals the target-alone answer token for token. Replay is compared with live by the absolute difference in acceptance, against a tolerance of half a percentage point set in advance.

#formula([$ c = t_"draft" / t_"target" $ <eq:step-ratio>],
  ($t_"draft"$, [seconds per drafter step, bridge time included, B1 on the 40 prompts]),
  ($t_"target"$, [seconds per target step, target alone on the same prompts]),
  ($c$, [step ratio, the weight of a drafter step in the modeled cost]),
)

@tab:stage1 gives the live counts. A drafter step is cheap on all three pairs, and markedly cheaper for the 68M drafter than for the 160M one. The targets themselves wrote about 28 tokens per second when answering one prompt at a time on this GPU.

#figure(
  {
  table(columns: (auto, 1.2fr, 1fr, 1.2fr), align: (left, right, right, right),
    table.header[*Pair*][*Live acceptance, untrained drafter*][*Drafter step ÷ target step*][*Prompts whose answer matched the target alone*],
    [P1], [25.19% (2,582 / 10,250)], [0.058], [39 / 40],
    [P2], [20.20% (2,454 / 12,146)], [0.062], [34 / 40],
    [P3], [26.35% (2,878 / 10,921)], [0.231], [36 / 40],
  )
    tnote[16-bit targets on an NVIDIA A10, three guesses per round. The step ratio includes the bridge's time.]
  },
  caption: [Live check on 40 smoke prompts],
) <tab:stage1>

A few prompts per pair ended with a different answer from the target alone (last column of @tab:stage1), short of the project's requirement of agreement on at least 99% of prompts for the later live evaluation. The same prompts were then replayed against the recorded answers, and the project log records that replay acceptance agreed with live acceptance to within half a percentage point on all three pairs, the tolerance set in advance.

The untrained drafters are usable on all three pairs, and a drafter step costs a small fraction of a target step, nearly four times more for the 160M drafter than for the 68M one. Replay agreed with live acceptance within the tolerance, which is the evidence that replay measures what a live run would, and every experiment that follows relies on it. That a live run writes exactly the target's own answer was not established, since 1 to 6 of the 40 answers differed per pair, and this remains a limit of the study (@sec:limitations). The step ratio rests on one measurement on 40 prompts with the untrained drafters on one GPU.

=== Untrained baseline <sec:exp-baseline>

Every gain and every relative cost in the later experiments is measured against the untrained drafter. This experiment fixes that starting point at full scale: how often an untrained drafter's proposal is accepted, per pair and per task.

The untrained drafter of each pair runs in configuration B1, with the simple text bridge where the tokenizers differ, and is replayed on the 320 validation prompts, 80 per task, with three guesses per round. The measure is acceptance (@eq:acceptance), over all prompts and over the prompts of each task, so no new measure is needed.

Without any adaptation, about one in four proposals is accepted on P1 and P3, and fewer than one in five on P2 (@tab:b1-task). P2, the pair with the small drafter and a different tokenizer, is the lowest overall and on every task, and code is the hardest task on all three pairs. P1 is not directly comparable token for token with the other two (@sec:pairs).

#figure(
  {
    set text(size: 10.5pt)
    table(inset: (x: 4pt, y: 4pt), columns: (auto, 1fr, 1fr, 1fr, 1.05fr, 1.2fr), align: (left, right, right, right, right, right),
      table.header[*Pair*][*All tasks*][*Maths*][*Code*][*Instruction*][*Summarization*],
      [P1], [24.90% \ (19,817 / 79,588)], [28.40% \ (5,155 / 18,152)], [19.37% \ (6,454 / 33,313)], [30.76% \ (4,667 / 15,174)], [27.35% \ (3,541 / 12,949)],
      [P2], [18.63% \ (18,316 / 98,317)], [21.91% \ (7,000 / 31,948)], [16.25% \ (6,006 / 36,951)], [18.33% \ (4,118 / 22,468)], [17.15% \ (1,192 / 6,950)],
      [P3], [23.93% \ (21,411 / 89,483)], [27.40% \ (8,001 / 29,205)], [21.15% \ (7,123 / 33,685)], [24.23% \ (4,896 / 20,205)], [21.78% \ (1,391 / 6,388)],
    )
    tnote[80 validation prompts per task. Cells give acceptance and accepted / proposed tokens.]
  },
  caption: [Untrained drafters (B1) per task on the three pairs],
) <tab:b1-task>

Each pair starts with between a fifth and a quarter of its proposals accepted, the cross-tokenizer pair with the small drafter lowest, and code is the hardest task whatever the pair. These B1 rows are the reference from which every later gain and relative cost (@eq:relative) is measured. They are validation results in replay, for one configuration.

=== Logit alignment <sec:exp-alignment>

The first trained module is logit alignment. This experiment measures how much each of its two adapters, the output adapter of T1 and LoRA in T2, raises acceptance over the baseline of @sec:exp-baseline, on which tasks, and whether the cheap score used to choose their settings is a fair guide to acceptance.

Each adapter was trained on every pair with the same small grid of settings, and the best setting was chosen by _top-1 agreement_: the drafter is fed the target's validation answers one token at a time, and the score is how often its first choice is the target's actual next token (@eq:top1). This is a quick, direct measure of the skill acceptance depends on. The chosen adapter was then folded into the drafter and replayed on the same validation prompts, and its gain over B1 is given in percentage points (@eq:relative).

#formula([$ "top-1 agreement" = M / T $ <eq:top1>],
  ($M$, [answer tokens the drafter ranks first, given the correct text before]),
  ($T$, [answer tokens, counted in the drafter's own tokenization]),
)

@tab:grid lists the grid: three learning rates for LoRA, scored after two and four epochs, and three learning rates at two ranks for the output adapter, six candidates each.

#figure(
  {
  table(columns: (auto, auto, auto, auto, auto), align: left,
    table.header[*Adapter*][*Rank*][*Learning rates tried*][*Training length*][*Scored after*],
    [T2, LoRA], [16], [$10^(-4)$, $3 times 10^(-4)$, $10^(-3)$], [4 epochs], [epochs 2 and 4],
    [T1, output], [8, 16], [$10^(-3)$, $3 times 10^(-3)$, $10^(-2)$], [2 epochs], [epoch 2],
  )
    tnote[Six scored candidates per adapter.]
  },
  caption: [Settings tried for each pair],
) <tab:grid>

Every candidate is trained with the same recipe (@tab:training). The only difference between pairs is a smaller batch for the 160M drafter.

#figure(
  table(columns: (1fr, 1fr), align: (left, left),
    table.header[*Setting*][*Value*],
    [Optimiser], [AdamW, no weight decay],
    [Learning-rate schedule], [linear warm-up over the first 5% of steps, then cosine decay],
    [Precision], [32-bit for training, 16-bit for replay],
    [Batches], [sorted by length, at most 16 sequences and 16,000 tokens (8 sequences and 8,000 tokens for the 160M drafter)],
    [Random seed], [42],
  ),
  caption: [Training settings shared by both adapters and all pairs],
) <tab:training>

@tab:adapters gives the size of the selected adapters. On the 68M drafter the two adapters have almost the same number of trainable parameters. The 160M drafter's LoRA adapter is about six times larger than its output adapter. Folding is checked by the largest absolute difference between the outputs of the folded and the unfolded drafter, and the largest change was far below the tolerance at which the job stops.

#figure(
  {
  table(columns: (1fr, 1fr, 1fr), align: (left, left, left),
    table.header[][*T1, output adapter*][*T2, LoRA*],
    [Where it acts], [final output layer only], [all seven linear projections in every block],
    [Rank], [8 or 16 (selected: 16)], [16],
    [Trainable parameters, 68M drafter (P1, P2)], [556,288], [565,248],
    [Trainable parameters, 160M drafter (P3)], [556,288], [3,391,488],
    [Largest output change when folded, P1], [$3.9 times 10^(-5)$], [$4.1 times 10^(-5)$],
    [Largest output change when folded, P2], [$3.8 times 10^(-5)$], [$4.2 times 10^(-5)$],
    [Largest output change when folded, P3], [$2.9 times 10^(-5)$], [$1.4 times 10^(-4)$],
  )
    tnote[Parameter counts are from the saved adapter weights. The folding check stops a run if the change reaches $10^(-3)$.]
  },
  caption: [The two alignment adapters and their selected settings],
) <tab:adapters>

The whole training and replay job, three replays of the validation set and the training behind all twelve candidates, took about 22 minutes on P1, 30 on P2 and 97 on P3, on one free T4 GPU, without the 7B target. These are development times, not decoding speeds. One consequence of the protocol should be stated plainly: the same validation prompts choose the setting and report the result, which may make the reported numbers somewhat optimistic. The test prompts were set aside for this reason and no training or selection step has seen them.

Both adapters raise acceptance on every pair, and LoRA raises it between two and a half and three times as much as the output adapter (@fig:acceptance-pairs, @tab:alignment-headline).

With LoRA, P1 and P3 end close to two in five accepted proposals and P2 close to one in three. @tab:alignment-headline gives the counts behind the bars. Since every replay produces the same answers, a drafter that is right more often also proposes fewer tokens in total, which is why the proposed counts fall from the untrained drafter to LoRA on every pair.

@fig:acceptance-pairs: The LoRA bars (blue) stand well above the untrained drafter (orange) and the output adapter (green) on every pair, and the callout above each gives LoRA's gain.

#figure(
  image("../../figures/acceptance_pairs.svg", width: 86%),
  caption: [Acceptance of the three drafters on the three pairs],
) <fig:acceptance-pairs>

The improvement holds on every task, but its size varies a great deal. On pair P2, both adapters improve maths and code far more than instruction following and summarization (@fig:acceptance-task).

The same holds on P3, the other pair with the Qwen target (@tab:gains). On P1, with the Vicuna target, the gains are spread more evenly: code gains most, and summarization also gains about ten points with LoRA. Instruction following gains least with LoRA on every pair. Why the tasks differ, and why the pattern changes with the target, was not tested.

#figure(
  {
  set text(size: 11pt)
  table(inset: (x: 5pt, y: 3pt), columns: (auto, auto, 1fr, auto, auto), align: (left, left, right, right, right),
    table.header[*Pair*][*Drafter*][*Accepted / proposed*][*Acceptance*][*Gain*],
    [P1], [B1], [19,817 / 79,588], [24.90%], [–],
    [], [T1], [21,614 / 72,883], [29.66%], [+4.76 pp],
    [], [T2], [24,732 / 63,853], [38.73%], [+13.83 pp],
    [P2], [B1], [18,316 / 98,317], [18.63%], [–],
    [], [T1], [20,836 / 89,120], [23.38%], [+4.75 pp],
    [], [T2], [24,772 / 78,735], [31.46%], [+12.83 pp],
    [P3], [B1], [21,411 / 89,483], [23.93%], [–],
    [], [T1], [24,186 / 80,124], [30.19%], [+6.26 pp],
    [], [T2], [28,167 / 69,590], [40.48%], [+16.55 pp],
  )
    tnote[Simple text bridge. Gains are in pp over each pair's untrained drafter. Selected settings: LoRA (rank 16, learning rate $10^(-3)$, 4 epochs) and output adapter (rank 16, learning rate $10^(-2)$, 2 epochs).]
  },
  caption: [Acceptance of the two adapters on the three pairs],
) <tab:alignment-headline>

@fig:acceptance-task: The colours are those of @fig:acceptance-pairs. The callout marks the two tasks with the largest LoRA gains, and the labels above the LoRA bars give its gain per task.

#figure(
  image("../../figures/acceptance_per_task.svg", width: 100%),
  caption: [Acceptance per task on pair P2],
) <fig:acceptance-task>

The selection sweep is regular on every pair (@fig:top1). For LoRA, every increase in learning rate helped, and so did training longer. For the output adapter, a higher learning rate also helped at both ranks, and rank 16 was ahead of rank 8 throughout. LoRA's weakest setting still imitated the target better than the output adapter's best. The chosen setting used the largest learning rate tried for both adapters on all three pairs, so the search never found the point where a larger value starts to hurt, and the LoRA results are the best of the settings tried rather than the best achievable.

#figure(
  {
  table(columns: (auto, 1fr, auto, auto, auto, auto), align: (left, left, right, right, right, right),
    table.header[*Pair*][*Adapter*][*Maths*][*Code*][*Instruction*][*Summarization*],
    [P1], [T1, output adapter], [+4.88], [+8.24], [+0.36], [+0.44],
    [], [T2, LoRA], [+14.93], [+20.24], [+2.91], [+9.99],
    [P2], [T1, output adapter], [+7.32], [+5.97], [+0.85], [+1.15],
    [], [T2, LoRA], [+17.94], [+16.66], [+4.07], [+5.15],
    [P3], [T1, output adapter], [+9.13], [+8.45], [+1.23], [+0.47],
    [], [T2, LoRA], [+23.64], [+22.68], [+4.27], [+4.92],
  )
    tnote[Percentage points over the untrained drafter of the same pair, 80 validation prompts per task.]
  },
  caption: [Gain in acceptance per task over the untrained drafter],
) <tab:gains>

@fig:top1: Panel (a) is LoRA (blue) and panel (b) the output adapter (green), both on P2. The arrow marks the chosen setting of each.

#figure(
  image("../../figures/top1_sweep.svg", width: 100%),
  caption: [Top-1 agreement of every candidate setting on pair P2],
) <fig:top1>

Taken together, both adapters raise acceptance on every pair and every task, LoRA far more than the output adapter. On every pair, the adapter that imitates the target better under teacher forcing also has the higher acceptance in replay (@tab:alignment-headline). This supports top-1 agreement as a cheap stand-in for acceptance when choosing settings, although with two adapters on three pairs it is a consistent pattern rather than a demonstrated correlation. P3 starts from a higher acceptance than P2 and gains more from training, but it also differs in adapter size and batch size (@tab:adapters, @tab:training), so the runs cannot attribute the difference to the drafter's size alone. These are validation results in replay, with one seed, on the prompts that also chose the setting. The LoRA drafter selected here is the trained drafter of the remaining experiments.

=== The bridge with a trained drafter <sec:exp-bridge>

The bridge was designed to help an untrained drafter whose tokenizer differs from the target's. With a trained drafter now available, this experiment asks whether the bridge helps it in the same way as the untrained one, or whether the two modules compete for the same gain.

Four combinations were replayed on 80 validation prompts of pair P2, the first 20 of each task: the untrained and the LoRA drafter, each with the simple text bridge and with the full bridge and its caches (M1), without a seed cache and with three guesses per round. All four produced exactly the same 14,976 tokens, so their counts can be compared directly. Modeled cost uses the step ratio of P2 from @sec:exp-live.

Besides tokens per target call, drafter steps and modeled cost, the experiment reports the share of rounds served by the cache (@eq:cache-share), the rounds whose proposal came from the continuation cache and in which the drafter is not called.

#formula([$ "share of rounds served by the cache" = R_"cache" / R $ <eq:cache-share>],
  ($R_"cache"$, [rounds whose proposal came from the continuation cache]),
  ($R$, [rounds, each one call of the target]),
)

@tab:m1-arms gives the counts of the four combinations, with the untrained drafter (B1) and the LoRA drafter (T2), each without and with the full bridge.

#figure(
  {
  set text(size: 10pt)
  table(inset: 4pt, columns: (1.9cm, 2.8cm, 1.75cm, 1.75cm, 1.75cm, 1.75cm, 2.3cm, 1.9cm), align: (left, right, right, right, right, right, right, right),
    table.header[*Drafter*][*Accepted / proposed*][*Accept.*][*Rounds*][*Tokens per call*][*Drafter steps*][*Cache rounds*][*Modeled cost*],
    [B1], [5,092 / 27,186], [18.73%], [9,905], [1.512], [29,686], [0], [0.785],
    [B1 + M1], [5,421 / 26,729], [20.28%], [9,578], [1.564], [23,397], [1,773 (18.5%)], [0.737],
    [T2], [6,793 / 21,929], [30.98%], [8,209], [1.824], [24,514], [0], [0.650],
    [T2 + M1], [6,776 / 22,411], [30.24%], [8,224], [1.821], [19,662], [1,636 (19.9%)], [0.631],
  )
    tnote[80 validation prompts, three guesses per round, no seed cache. Tokens per call are per target call, cache rounds are the rounds served by the continuation cache, and modeled cost is per token, with the P2 step ratio of @tab:stage1.]
  },
  caption: [The bridge with the untrained and LoRA drafters on P2],
) <tab:m1-arms>

The two drafters respond differently. With the untrained drafter, the bridge helps on both fronts: more proposals are accepted, each target call writes a few more tokens, and the drafter is called noticeably less often, because almost a fifth of the rounds are answered from the cache.

With the LoRA drafter, the cache answers a similar share of rounds and the drafter is again called about a fifth less often, but the tokens per target call do not move, as the bracket in @fig:m1-arms(a) marks, while the arrows in (b) show the cut in drafter steps for both drafters. Here the bridge saves drafter work without saving target work. In both cases the modeled cost goes down with the bridge, but training the drafter lowers it considerably more. The LoRA half of this result is checked on all 320 prompts in @sec:exp-full.

@fig:m1-arms: The panels are the two columns of @tab:m1-arms that tell the drafters apart, with the untrained drafter in orange, the LoRA drafter in blue and the full bridge hatched.

#figure(
  image("../../figures/m1_arms.svg", width: 100%),
  caption: [Tokens per target call and drafter steps with and without the bridge],
) <fig:m1-arms>

Once the drafter is trained, the bridge mainly saves drafter steps rather than adding accepted tokens: it still lowers the modeled cost on this pair, but by less than training does. One reading of these counts, offered as a hypothesis, is that a trained drafter and the cache compete for the same easy tokens. An untrained drafter does not know the numbers and names already seen in the prompt, so the cache adds accepted tokens. A drafter trained to imitate the target gets most of them right on its own, and the cache then mostly replaces a guess the drafter would also have got right, so the saving moves from the expensive target to the cheap drafter. This was not tested directly, for example by checking which tokens each source gets right. The experiment covers one pair and 80 prompts, without a confidence interval.

=== Adaptive draft length <sec:exp-adaptive>

The last module is adaptive draft length. This experiment asks whether a stopping rule on the drafter's confidence lowers the cost of the LoRA drafter, whether the fitted logistic rule does better than a plain entropy threshold, and how far either rule is from the best any rule could do. The full bridge is left out, so that any change in cost comes from the rule.

The stopping rules are evaluated by one job per pair, which runs five stages in order. It first replays the untrained and the LoRA drafter with three guesses on all 320 validation prompts and stops unless both reproduce the counts of @sec:exp-alignment. All three pairs passed, the untrained drafter exactly and the LoRA drafter with no gap at the precision reported. It then collects labels by replaying the LoRA drafter alone with eight guesses on 720 training prompts and on the validation prompts, and fits the logistic rule on the training labels only.

From the eight-guess validation replay, the job next computes a _ceiling_: the cost the drafter would have reached had every round stopped right after its first rejected guess (@eq:ceiling). No real rule can do this, since it needs to know the rejection in advance, so it serves as a bound. Each rule is then tried with five thresholds, at the 10th, 30th, 50th, 70th and 90th percentiles of its own signal on the training labels, on an 80-prompt validation subset, and the threshold with the lowest modeled cost is kept. The kept thresholds lie at the 30th or 50th percentile for the logistic rule and the 50th or 70th for the entropy rule. Finally, the job replays its configurations on all 320 validation prompts with the chosen thresholds. Those that add a rule to the LoRA drafter are read here, and the full set follows in @sec:exp-full.

Thresholds are chosen by modeled cost and never by acceptance, because acceptance rewards a rule that always stops after one token. Two further consequences should be stated. The 80 prompts that choose the threshold are among the 320 on which the results are reported. And the rule is fitted on prompts the drafter was trained on, where its guesses are accepted more often than on new prompts, a gap that @tab:k-auc measures.

Two measures are new. The _AUC_ of a stopping rule (@eq:auc) measures how well its signal ranks accepted guesses above rejected ones, from 0.5 for chance to 1 for a perfect ranking.

#formula([$ "AUC" = 1 / (N_+ N_-) sum_(i in cal(L)_+) sum_(j in cal(L)_-) (bb(1)[s_i > s_j] + 1 / 2 thin bb(1)[s_i = s_j]) $ <eq:auc>],
  ($s$, [the rule's score of a labelled guess: minus the entropy, or the logistic estimate]),
  ($cal(L)_+$, [labelled guesses that were accepted, $N_+$ of them]),
  ($cal(L)_-$, [labelled guesses that were rejected, $N_-$ of them]),
  ($bb(1)[dot]$, [1 if the condition holds, 0 otherwise]),
  ([AUC], [0.5 for a random ranking, 1 when every accepted guess outranks every rejected one]),
)

The ceiling keeps the rounds of the eight-guess replay and counts the drafter's steps only up to the first rejection of each round (@eq:ceiling). The share of the gap closed compares the saving of a rule with the saving at the ceiling, both against the LoRA drafter with three fixed guesses, as are all cuts in modeled cost.

#formula([$ C_"ceil" = (R_8 + c dot S_"stop") / G #h(3em) "gap closed" = (C_3 - C_"rule") / (C_3 - C_"ceil") $ <eq:ceiling>],
  ($R_8$, [rounds of the eight-guess replay of the LoRA drafter]),
  ($S_"stop"$, [its drafter steps, counted in each round only up to the first rejection]),
  ($G$, [tokens generated in the answers]),
  ($c$, [step ratio of the pair]),
  ($C_3$, [modeled cost of the LoRA drafter with three fixed guesses]),
  ($C_"rule"$, [modeled cost of the LoRA drafter with the stopping rule]),
)

Both stopping rules rank accepted guesses above rejected ones far better than chance on every pair, with validation AUCs between 0.82 and 0.85 (@tab:k-auc). The logistic rule, which uses all three signals, is ahead of entropy alone by at most 0.01. The drafter also looks better on the prompts it was trained on: the share of accepted guesses among the labels is higher on the training prompts by 3 to 4 percentage points on P1 and P2 and by 10 on P3.

#figure(
  {
    set text(size: 11pt)
    table(columns: (auto, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right),
      table.header[*Pair*][*Labelled guesses, training / validation*][*Share accepted, training / validation*][*Logistic AUC, training / validation*][*Entropy AUC, training / validation*],
      [P1], [106,321 / 45,320], [64.60% / 60.85%], [0.855 / 0.842], [0.843 / 0.832],
      [P2], [128,996 / 56,872], [59.05% / 55.85%], [0.844 / 0.831], [0.834 / 0.823],
      [P3], [129,830 / 57,342], [75.34% / 65.34%], [0.874 / 0.849], [0.865 / 0.847],
    )
    tnote[LoRA drafter, eight guesses per round, 720 training and 320 validation prompts per pair.]
  },
  caption: [Labels and AUC of the two stopping rules],
) <tab:k-auc>

A stopping rule lowers the LoRA drafter's cost on every pair. Compared with three fixed guesses, the logistic rule lowers the modeled cost by 5.4% on P1, 4.5% on P2 and 10.6% on P3, and the entropy rule by 4.7%, 3.8% and 10.7%. The two rules end almost level, within 0.005 of each other on every pair, so for the signals tried here the plain entropy carries most of the information.

The ceiling sets the rule's saving in proportion (@tab:k-ceiling). The rule closes about a third of the gap between three fixed guesses and the ceiling on P1 and P2, and about half of it on P3. The ceiling knows the first rejection in advance and cannot be reached, so the true room for improvement is smaller than this gap, by an unknown amount. The same replays show that always drafting eight tokens is worse than drafting three on every pair.

#figure(
  {
  table(columns: (auto, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right, right, right),
    table.header[*Pair*][*Eight fixed guesses*][*Three fixed guesses*][*Logistic rule*][*Ceiling*][*Cut by the rule*][*Cut at the ceiling*],
    [P1], [0.587], [0.547], [0.518], [0.463], [5.4%], [15.4%],
    [P2], [0.719], [0.644], [0.615], [0.549], [4.5%], [14.7%],
    [P3], [1.119], [0.813], [0.727], [0.644], [10.6%], [20.7%],
  )
    tnote[Modeled cost per token of the LoRA drafter without the bridge. The cuts are relative to three fixed guesses. The ceiling keeps the rounds of the eight-guess replay and assumes the first rejection is known in advance, so it is a bound.]
  },
  caption: [Modeled cost of the LoRA drafter against the ceiling],
) <tab:k-ceiling>

In summary, a stopping rule lowers the LoRA drafter's modeled cost on every pair, most where drafter steps are expensive, and the plain entropy threshold does almost as well as the fitted rule. The rule closes a third to a half of the gap to a ceiling that no rule can reach. These are validation results in replay, with thresholds chosen on 80 of the 320 reported prompts, one seed and no confidence intervals, and the modeled cost leaves out the time of the rule and rests on a step ratio measured once (@sec:exp-live).

=== Full method comparison and cache behavior <sec:exp-full>

With the stopping rules fitted, all three modules come together. This experiment asks which of the seven configurations is cheapest on each pair, whether the bridge still pays off next to a trained drafter and a stopping rule, and how the acceptance of cache proposals depends on the length of the match behind them.

The results come from the final replay of the job of @sec:exp-adaptive, which runs the seven configurations on all 320 validation prompts with the thresholds chosen there. T0 needs a threshold of its own, because its drafter is untrained. Its entropy thresholds come from that drafter's own labels on 80 training prompts, and the choice among them is made in the same way. On P3 the kept one is the 10th percentile, the lowest tried, so its search stopped at the edge of the grid.

Two measures are new. The acceptance of cache proposals by match length is the acceptance of those cache rounds whose matched ending has that length. The _mean draft length_ (@eq:mean-k) is the number of tokens the drafter proposes per round in which it is called. It counts tokens, not drafter steps, so it is not the step count $S$ of the modeled cost.

#formula([$ overline(K) = D / (R - R_"cache") $ <eq:mean-k>],
  ($D$, [tokens proposed by the drafter, an end-of-sequence guess not counted]),
  ($R$, [rounds, each one call of the target]),
  ($R_"cache"$, [rounds served by the cache, in which the drafter is not called]),
  ($overline(K)$, [mean draft length, in tokens per drafter round]),
)

The seven configurations are compared by modeled cost on each pair (@fig:k-arms), and @tab:k-arms-p1, @tab:k-arms-p2 and @tab:k-arms-p3 give the measures behind it. On P3 the untrained baseline is the only bar that crosses the dashed line of the target alone: it costs more than one target step per token, so that configuration is modeled as slower than the target alone.

@fig:k-arms: The bars are read from top to bottom along the ladder of @tab:tiers. Orange bars use the untrained drafter, blue bars the LoRA drafter, hatched bars the bridge, and the green outline marks the cheapest configuration of each pair. The dashed line is the target alone.

#figure(
  image("../../figures/k_arms_cost.svg", width: 100%),
  caption: [Modeled cost per token of the seven configurations on each pair],
) <fig:k-arms>

#let karms(caption, note, rows) = figure(
  {
    show table.cell: set text(size: 11pt)
    table(inset: (x: 5pt, y: 4pt), columns: (4.75cm, 1.55cm, 1.60cm, 1.55cm, 1.55cm, 1.50cm, 1.75cm, 1.75cm),
      align: (left, right, right, right, right, right, right, right),
      table.header[*Configuration*][*Accept*][*Tokens per call*][*Drafter steps*][*Mean draft length*][*Cache rounds*][*Modeled cost*][*Relative to B1*],
      ..rows,
    )
    tnote[#note Tokens per call are per target call, and cache rounds are the share from the continuation cache.]
  },
  caption: caption,
)

*The bridge helps only where the tokenizers differ.* On P1, the pair that shares a tokenizer, the LoRA drafter with the logistic rule alone is the cheapest configuration (@tab:k-arms-p1). There the bridge raises the cost both with three fixed guesses and with the logistic rule and lowers the tokens per target call, while about a quarter of the rounds are served by the cache. One hypothesis is that a pair sharing a tokenizer has no translation problem to solve, so the cache only displaces good proposals from the trained drafter. The bridge was not tuned for P1, and the result is reported as found.

#karms([The seven configurations on pair P1], [Same tokenizer, 68M drafter, $c = 0.0575$, 46,349 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [24.90%], [1.745], [79,689], [3.00], [0.0%], [0.672], [1.000],
  [T0: B1 + M1 + entropy rule], [22.50%], [1.742], [37,609], [1.86], [23.5%], [0.621], [0.924],
  [T2, fixed #box[$K = 3$]], [38.73%], [2.140], [64,487], [2.95], [0.0%], [0.547], [0.814],
  [T2 + M1, fixed #box[$K = 3$]], [31.80%], [1.939], [51,110], [2.95], [27.9%], [0.579], [0.862],
  [T2 + entropy rule], [41.32%], [2.256], [63,318], [3.06], [0.0%], [0.522], [0.776],
  [T2 + logistic rule], [42.16%], [2.270], [62,268], [3.02], [0.0%], [*0.518*], [*0.771*],
  [T2 + logistic rule + M1], [26.80%], [2.082], [48,356], [2.82], [23.2%], [0.540], [0.804],
)) <tab:k-arms-p1>

On P2 (@tab:k-arms-p2) the bridge lowers the cost in both cases, and the full method is the cheapest configuration, at three quarters of the untrained baseline's cost. With three fixed guesses, the bridge leaves the LoRA drafter's tokens per target call unchanged on all 320 prompts and removes a fifth of its drafter steps, which confirms the LoRA half of @sec:exp-bridge at full scale.

#karms([The seven configurations on pair P2], [Different tokenizers, 68M drafter, $c = 0.0623$, 54,075 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [18.63%], [1.510], [107,338], [3.00], [0.0%], [0.786], [1.000],
  [T0: B1 + M1 + entropy rule], [22.05%], [1.534], [37,669], [1.30], [17.8%], [0.695], [0.885],
  [T2, fixed #box[$K = 3$]], [31.46%], [1.841], [87,607], [2.97], [0.0%], [0.644], [0.820],
  [T2 + M1, fixed #box[$K = 3$]], [30.79%], [1.841], [69,865], [2.97], [20.2%], [0.624], [0.794],
  [T2 + entropy rule], [32.35%], [1.937], [89,650], [3.20], [0.0%], [0.620], [0.788],
  [T2 + logistic rule], [33.36%], [1.947], [87,887], [3.15], [0.0%], [0.615], [0.782],
  [T2 + logistic rule + M1], [26.98%], [1.950], [67,779], [2.93], [17.0%], [*0.591*], [*0.752*],
)) <tab:k-arms-p2>

*The rule adapts to the cost of a drafter step.* Where drafter steps are cheap (P1, P2), the chosen rule keeps proposals near three tokens on average and spends them better, raising tokens per target call. Where they are expensive (P3, @tab:k-arms-p3), it cuts proposals below two tokens and saves about a third of the drafter's steps, at slightly fewer tokens per call. Its saving on P3 is therefore about twice as large, and the bridge's effect is larger too because each removed drafter step weighs nearly four times as much. The full method is again cheapest, at two thirds of the baseline's cost.

#karms([The seven configurations on pair P3], [Different tokenizers, 160M drafter, $c = 0.2315$, 54,075 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [23.93%], [1.652], [98,032], [3.00], [0.0%], [1.025], [1.000],
  [T0: B1 + M1 + entropy rule], [23.48%], [1.546], [29,283], [1.03], [19.1%], [0.772], [0.754],
  [T2, fixed #box[$K = 3$]], [40.48%], [2.081], [77,582], [2.98], [0.0%], [0.813], [0.793],
  [T2 + M1, fixed #box[$K = 3$]], [37.84%], [2.034], [62,238], [2.97], [21.5%], [0.758], [0.740],
  [T2 + entropy rule], [56.02%], [1.973], [51,081], [1.86], [0.0%], [0.725], [0.708],
  [T2 + logistic rule], [56.09%], [1.967], [51,000], [1.85], [0.0%], [0.727], [0.709],
  [T2 + logistic rule + M1], [34.81%], [1.971], [38,779], [1.74], [18.8%], [*0.673*], [*0.657*],
)) <tab:k-arms-p3>

With a stopping rule, a cache hit may propose up to eight tokens instead of three. Acceptance is highest for the longest matches on every pair, and two-token matches are the least reliable (@fig:cache-match).

@fig:cache-match: Each line (P1 blue, P2 orange, P3 green) gives how often the cache's proposed tokens were accepted against the length of the matched ending, with three-token proposals in (a) and up to eight in (b). The callout marks two-token matches.

#figure(
  image("../../figures/cache_match.svg", width: 92%),
  caption: [Acceptance of cache proposals by the length of the matched ending],
) <fig:cache-match>

Two-token matches are also the most common, with about half of all cache rounds with three-token proposals and about six in ten with eight (@tab:k-cache). When such a match leads to an eight-token proposal, only about one in six proposed tokens is accepted. In that case the drafter's own proposals in the same configuration are accepted far more often, so the full method's low overall acceptance in the tables above comes from its cache rounds, a further reason to compare configurations by cost, not by acceptance.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 4pt, y: 3.5pt), columns: (auto, 1.2fr, 1fr, 1fr, 1fr), align: (left, left, right, right, right),
      table.header[*Pair*][*Cache proposes*][*Two-token match: rounds, accepted*][*Eight-token match: accepted*][*Drafter rounds: accepted*],
      [P1], [3 tokens], [3,331, 31.78%], [68.30%], [27.49%],
      [], [8 tokens], [3,344, 17.23%], [48.70%], [30.93%],
      [P2], [3 tokens], [2,875, 30.19%], [66.44%], [28.64%],
      [], [8 tokens], [2,951, 14.90%], [46.84%], [31.91%],
      [P3], [3 tokens], [2,575, 29.78%], [66.26%], [37.59%],
      [], [8 tokens], [3,095, 14.25%], [49.70%], [53.39%],
    )
    tnote[LoRA drafter with the full bridge, set against the drafter's own proposals in the same configuration. Matches of three to seven tokens are in @fig:cache-match.]
  },
  caption: [Acceptance of cache proposals, shortest and longest matches],
) <tab:k-cache>

In summary, the bridge lowers the cost where the tokenizers differ and raises it where they are shared, so the full method is the cheapest configuration on P2 and P3, while on P1 the cheapest one leaves the bridge out. Cache proposals resting on two-token matches are the most common and the least accepted. These are validation results in replay, with thresholds chosen on 80 of the 320 reported prompts, one seed and no confidence intervals, and the modeled cost leaves out the time of the bridge, the caches and the rule and rests on a step ratio measured once (@sec:exp-live).

== Discussion of results <sec:discussion>

The results are read here against the research question, which asked how much of the benefit of adaptive speculative decoding can be recovered by training-free or very lightweight changes on the drafter's side. Measured by acceptance, the answer is less than hoped. LoRA, a light adapter but a gradient-trained one, does most of the work on every pair. The output adapter, the lighter of the two, recovers about a third of LoRA's gain, the ratio of their two gains in @tab:alignment-headline, and the training-free bridge adds a small improvement only to an untrained drafter (@tab:m1-arms).

Measured by modeled cost, the training-free options do noticeably better. The share of the cheapest configuration's saving that the training-free tier T0 recovers (@eq:recovered) is about a third on P1, a little under half on P2 and about seven tenths on P3, where T0 is even cheaper than the LoRA drafter with three fixed guesses (@fig:k-arms).

#formula([$ "share recovered" = (1 - rho_"T0") / (1 - rho_"best") $ <eq:recovered>],
  ($rho_"T0"$, [relative cost of the training-free tier T0]),
  ($rho_"best"$, [relative cost of the cheapest configuration of the same pair]),
)

T0 uses no training at all and gets there mainly by drafting less: its drafter steps drop by half or more, while its tokens per target call stay close to the baseline's on P1 and P2 and fall somewhat on P3. The two readings measure different things. Acceptance asks how often the drafter is right, which only training improves much. Modeled cost also asks how much drafting effort is spent, and that can be cut without training, by stopping early and by answering some rounds from the cache. The cost reading has the weaker footing, because it leaves out the time spent in the bridge, the caches and the rule (@sec:limitations).

Set against the work of @ch:background, and always on the quantity both report, the results sit in the range of comparable methods. On the same-tokenizer pair, LoRA lifts the tokens per target call from 1.75 to 2.14, and the stopping rule to 2.27 (@tab:k-arms-p1), the level of the 2.28 tokens per step of the two-model baseline of Spec-Bench @specbench-leaderboard, whose drafter was trained for Vicuna. With a Qwen target and the same 68M drafter, LoRA's acceptance is in the same range as OmniDraft's after online adaptation (@tab:rw-omnidraft). The stopping rule's 3.8% to 10.7% against a fixed length of three is in line with the 2% to 10% that the token rates of AdaEDL @agrawal2024adaedl show against the same baseline. And the untrained baseline on P3, modeled as slower than the target alone, matches the warning of Timor et al. @timor2025heterogeneous that a string-level bridge with an unaligned drafter can lose to plain decoding. All of these comparisons set validation replay against other papers' own settings, so none of them is a matched run.
