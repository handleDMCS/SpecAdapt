#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Experiments and results <ch:experiments>

#chapter-overview

This chapter evaluates the modules of SpecAdapt, separately and together, in four parts. @sec:setup describes the experimental configuration: the datasets with the recorded target responses that serve as labels, the toolchain, the model pairs and configurations, and the experiment scenarios. @sec:measures gives the evaluation methods shared by all experiments. @sec:experiments reports the 6 experiments in detail, from a live check of the 3 pairs to the full method. @sec:discussion discusses the results, read against the research question and prior work.

== Experimental configuration <sec:setup>

This section introduces the prompts, the toolchain that records and replays target responses, the model pairs and their configurations, and an overview of the experiments that use them.

=== Datasets <sec:data>

The prompts cover 4 kinds of task, so that the results are not tied to one style of text: grade-school maths word problems (GSM8K @cobbe2021training), programming (HumanEval @chen2021evaluating and MBPP @austin2021program), general instructions (Alpaca @taori2023alpaca) and one-sentence news summaries (XSum @narayan2018dont). Each dataset row is turned into a prompt in a fixed way (@tab:formats). The prompt is all the models see of a row: the reference answers of the datasets are never used.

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
    tnote[The target reads the prompt in its own chat template (for Vicuna, the standard Vicuna v1.1 system prompt). The drafter reads the plain prompt, a blank line and the response committed so far.]
  },
  caption: [How each dataset row becomes a prompt],
) <tab:formats>

The reference answers are left out because a drafter is only useful if it predicts what its own target would generate, so the right label for a prompt is the target's response. Under greedy decoding that response is fixed by the prompt and does not depend on the drafter (@sec:lit-spd). Running a 7B target again for every drafter, hyperparameter and stopping rule would compute the same tokens each time, at by far the largest cost of the experiment. An experiment only needs the target's next token after any prefix of its response.

This thesis obtains that token from an oracle. The term comes from computability theory, where an oracle is a black box that answers one fixed kind of question in a single step, however costly the answer is to compute. Here the question is the target's next token. For a prompt $x$, the target's greedy response is the sequence in which every token is the most probable one after the prompt and the tokens before it, and the oracle is the function that returns the tokens of this sequence by position (@eq:oracle).

#formula([$ y^*_(t+1) = limits("argmax")_(v in V) thin p(v | x, y^*_1, dots, y^*_t) #h(2.4em) cal(O)(x, t) = y^*_(t+1) #h(2.4em) 0 <= t < N $ <eq:oracle>],
  ($x$, [prompt, in the target's chat template]),
  ($V$, [the target's vocabulary]),
  ($p(v | dots)$, [the target's probability for entry $v$, given the prompt and the tokens before]),
  ($y^*_1, dots, y^*_N$, [the target's greedy response to $x$]),
  ($N$, [length of the response, up to the EOS token and at most 256]),
  ($cal(O)(x, t)$, [the oracle's reply: the token the target generates after its first $t$ tokens]),
)

In practice the oracle is a table: each target responds to every prompt once, the responses are stored (@sec:toolchain), and a query is a lookup that runs no model. The oracle knows the target only along its own response, and that is enough: the committed text is always a prefix of this response, a proposal is verified against it from the left, and everything after the first mismatch is discarded.

In the dataset, the oracle takes the place of the labels. The drafters are trained on the oracle responses of the training prompts and evaluated against those of the validation prompts. The 2 Qwen pairs share one target and therefore one oracle: on the validation prompts, 54,075 response tokens, against 46,349 for Vicuna's shorter ones on P1.

The prompts of each task are split into 4 sets with distinct jobs (@tab:splits). The training set teaches the adapters and the stopping rule, the validation set selects the hyperparameters and is the set on which every result in this thesis is reported, the test set is held back untouched, and the smoke set serves only for the live check.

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

The sets are built by a fixed, deterministic procedure. Exact duplicates are removed first. The test prompts are chosen next, and any other prompt too similar to a test prompt of the same task (a word-overlap Jaccard similarity of 0.8 or more) is discarded, so that near-duplicates of test questions cannot leak into training. The remaining prompts are shuffled with a fixed seed and sliced into the other sets, and the training run checks on loading that no prompt is in both the training and the validation set.

=== Toolchain <sec:toolchain>

The oracle is recorded by running each target once over every prompt, with greedy decoding in FP16. Each response is stored with what is needed to check later that nothing has changed: the model and tokenizer versions, the prompt's tokens, the software versions and the hardware. Apart from the live check (@sec:exp-live), this is the only step that runs a 7B target and the only one on rented GPUs, A10s on Modal under a hard spending cap of 25 US dollars, at a recorded cost of 3.52 US dollars. Everything else (draft training, every replay and the tests) runs on a free NVIDIA T4 on Kaggle, with 16 GB of memory and a quota of 30 GPU-hours a week (@fig:pipeline).

#figure(fig-pipeline, caption: [The experimental pipeline]) <fig:pipeline>

@fig:pipeline: The recording step runs the target (blue), every later step runs the drafter alone (orange), and the test set is held back.

A drafter is evaluated by replaying it against the oracle: in each round, lookups in the oracle replace the target's pass in line 11 of @alg:round, the accepted draft tokens and the next stored token are committed, and the next round starts. Replay is exact, because the committed text is the target's own response whatever the drafter proposes. It is also cheap. A 4-bit target would fit on the T4, but on a check of 12 prompts, replaying instead of running it cut the running time of the evaluation by about 90%.

The oracle is static. Every replay must reproduce the stored response and aborts if it does not, so only the counts of proposed and accepted tokens differ between drafters, and all drafters are evaluated on the same responses. Any change on the drafter's side (its weights, the bridge, the draft length or the stopping rule) is replayed without the target, while a new target, prompt or length limit needs a new recording, and a recording whose versions or prompt tokens do not match is refused. The price is that replay counts tokens and does not measure wall-clock latency, covers greedy decoding only, and cannot show that a live target would generate the same text, which the live check of @sec:exp-live tests.

@fig:oracle: The target (blue) runs once per prompt, the drafter and bridge (orange) are replayed as often as needed, and each replay produces only counts (green).

#figure(fig-oracle, caption: [Oracle record-then-replay]) <fig:oracle>

Every model, dataset and software package is pinned to an exact version, with PyTorch 2.10 and Transformers 4.57.1 @wolf2020transformers at the core, every result records the code version and the hardware it ran on, and the automated test suite, 105 tests by the end, passed in full before the last experiments. The code, the run register, the environment, the full sweeps and per-task tables, and the scripts behind every figure are in the project repository @specadapt-repo.

=== Drafter and target pairs <sec:pairs>

The study covers 3 drafter and target pairs (@tab:pairs), chosen so that each comparison changes one thing. P1 and P2 use the same drafter with 2 targets, one sharing its tokenizer and one not. P2 and P3 use the same target with 2 drafter sizes. The drafters are the 68M and 160M Llama-style models used in earlier speculative decoding work @miao2024specinfer, and the targets are Vicuna-7B v1.5 @zheng2023judging and Qwen2.5-7B-Instruct @qwen2024qwen25. P2, the cross-tokenizer pair with the smaller drafter, is the primary pair: it was run first, and the experiment that uses a single pair uses this one.

#figure(
  {
  table(columns: (auto, 1.6fr, 1fr), align: left,
    table.header[*Pair*][*Drafter → target*][*Purpose*],
    [P1], [Llama-68M → Vicuna-7B v1.5], [same tokenizer, control],
    [P2], [Llama-68M → Qwen2.5-7B-Instruct], [different tokenizers, primary],
    [P3], [Llama-160M → Qwen2.5-7B-Instruct], [larger drafter],
  )
    tnote[Exact model revisions are pinned in the project repository.]
  },
  caption: [Drafter and target pairs],
) <tab:pairs>

How far the pairs can be compared follows from their targets. P2 and P3 share a target, so their drafters are evaluated on the very same recorded responses and their counts can be set side by side. P1 has a different target, whose responses are different and shorter texts (@sec:data), so P1 is not directly comparable with the other two token for token.

The configurations are those of @tab:tiers in Chapter 3, under the same names throughout this chapter: B1 for the untrained drafter with a fixed draft length of 3, T1 and T2 for the drafter with the output adapter and with LoRA, M1 for the full bridge with its caches, and T0 for the training-free tier. Each experiment states which it runs.

=== Scenarios <sec:scenarios>

@tab:experiments lists the 6 experiments of @sec:experiments with the question each one answers, its setup and the experiments it builds on.

#figure(
  {
    set text(size: 10.5pt)
    table(inset: (x: 4pt, y: 3.5pt), columns: (1.5cm, 2.9cm, 4.75cm, 4.25cm, 2.6cm), align: (center, left, left, left, left),
      table.header[*Section*][*Experiment*][*Question*][*Setup*][*Builds on*],
      [#ref(<sec:exp-live>, supplement: none)], [Live check of the three pairs], [Are the untrained pairs usable, what does a drafter step cost, and does replay agree with live?], [P1, P2, P3, 40 smoke prompts, live with FP16 targets on the A10, plus replay], [none],
      [#ref(<sec:exp-baseline>, supplement: none)], [Untrained baseline], [Where does each pair start?], [P1, P2, P3, 320 validation prompts, replay], [#ref(<sec:exp-live>, supplement: none): replay validity],
      [#ref(<sec:exp-alignment>, supplement: none)], [Logit alignment], [How much does each adapter raise acceptance?], [P1, P2, P3, 1,440 training and 320 validation prompts, replay], [#ref(<sec:exp-baseline>, supplement: none): the baseline],
      [#ref(<sec:exp-bridge>, supplement: none)], [The bridge with a trained drafter], [Does the bridge still help once the drafter is trained?], [P2, 80 validation prompts, replay], [#ref(<sec:exp-live>, supplement: none): step ratio, #ref(<sec:exp-alignment>, supplement: none): LoRA drafter],
      [#ref(<sec:exp-adaptive>, supplement: none)], [Adaptive draft length], [Does a stopping rule lower the cost, and how far is it from the oracle lower bound?], [P1, P2, P3, 720 training prompts for labels, 320 validation prompts, replay], [#ref(<sec:exp-live>, supplement: none): step ratio, #ref(<sec:exp-alignment>, supplement: none): LoRA drafter],
      [#ref(<sec:exp-full>, supplement: none)], [Full method comparison], [Which configuration is cheapest, and which cache proposals are accepted?], [P1, P2, P3, 320 validation prompts, replay], [#ref(<sec:exp-live>, supplement: none), #ref(<sec:exp-alignment>, supplement: none), #ref(<sec:exp-bridge>, supplement: none) and #ref(<sec:exp-adaptive>, supplement: none)],
    )
    tnote[Greedy decoding throughout. Live runs decode with the real target. Replays verify the drafter against the oracle of @sec:toolchain.]
  },
  caption: [The 6 experiments in the order they are reported],
) <tab:experiments>

The first experiment is the only live run: it uses the real target on all 3 pairs before any training. It checks whether the untrained drafters are usable, measures how expensive a drafter step is, and confirms that replay gives the same counts as a live run (@sec:exp-live). It comes first, so that every replay result follows the evidence for replay.

With replay established, the remaining experiments run on the recorded responses at full scale. The untrained drafters are measured first, to fix where each pair starts and what every later gain is measured against (@sec:exp-baseline). The drafter is then trained to imitate the target, to measure how much each of the 2 adapters helps (@sec:exp-alignment).

The last 3 experiments bring in the other 2 modules. The bridge is added on top of the trained drafter, to see whether the two help in the same way or compete for the same predictable tokens (@sec:exp-bridge). The stopping rule is then tried on the trained drafter alone, to see how much cost it saves and how far it is from the oracle lower bound (@sec:exp-adaptive). Finally all 3 modules are combined, 7 configurations are compared on the 3 pairs, and the cheapest is found for each (@sec:exp-full).

== Evaluation methods <sec:measures>

All experiments share 3 measures, which are defined in @sec:lit-spd: acceptance (@eq:acceptance), tokens per target call and modeled cost per token (@eq:cost). Counts are added up over all prompts before dividing, so long responses weigh more than short ones. The step ratio $c$ in the modeled cost is measured for each pair in @sec:exp-live. A measure that only one experiment uses, such as top-1 agreement or the AUC of a stopping rule, is defined in that experiment, where it is first needed.

In addition, 2 derived quantities compare a configuration with the untrained baseline B1 of the same pair on the same prompts (@eq:relative). The gain is the difference in acceptance, in percentage points, and the relative cost the ratio of modeled costs.

#formula([$ Delta = a - a_"B1" #h(3em) rho = C / C_"B1" $ <eq:relative>],
  ($a$, [acceptance of a configuration, in percent]),
  ($a_"B1"$, [acceptance of the untrained baseline B1, same pair and prompts]),
  ($Delta$, [gain in acceptance, in percentage points (pp)]),
  ($C$, [modeled cost per token of a configuration]),
  ($C_"B1"$, [modeled cost per token of B1, same pair and prompts]),
  ($rho$, [relative cost, below 1 when cheaper than B1]),
)

Acceptance alone can mislead when configurations propose different numbers of tokens, since a rule with a very short draft length reaches a high acceptance and a cache that proposes 8 tokens at a time a low one. Configurations with different draft lengths are therefore compared by tokens per target call and modeled cost.

Unless stated otherwise, every number in the experiments is an oracle replay on the 320 validation prompts of a pair, with greedy decoding, a fixed draft length of 3 and responses of up to 256 tokens. None is a test-set result and none is a wall-clock measurement. Within a pair, every configuration produced exactly the same responses, so counts can be compared directly. The one exception is the live check of @sec:exp-live, which runs the target live.

== Experiments <sec:experiments>

This section reports the 6 experiments of @sec:scenarios in the order of @tab:experiments.

=== Live check of the three pairs <sec:exp-live>

Before any training, three facts had to be established on all 3 pairs with the real FP16 target: that the untrained drafters are usable, how expensive a drafter step is compared with a target step, and whether replay gives the same acceptance as a live run. The last is what allows every later experiment to run in replay.

All 3 pairs were run live with the untrained drafter (B1) on the 40 smoke prompts, with FP16 targets on an NVIDIA A10 and a fixed draft length of 3. The target alone was run on the same prompts as the reference, and the same prompts were then replayed against the recorded responses.

The step ratio (@eq:step-ratio) compares the wall-clock latency of one drafter step, the bridge's time included, with that of one target step. It is the value of $c$ used by every modeled cost in this chapter. The output match counts the prompts whose speculative response equals the target-alone response token for token. Replay is compared with live by the absolute difference in acceptance, against a preset tolerance of 0.5 percentage points.

#formula([$ c = t_"draft" / t_"target" $ <eq:step-ratio>],
  ($t_"draft"$, [seconds per drafter step, bridge time included, B1 on the 40 prompts]),
  ($t_"target"$, [seconds per target step, target alone on the same prompts]),
  ($c$, [step ratio, the weight of a drafter step in the modeled cost]),
)

@tab:stage1 gives the live counts. A drafter step is cheap on all 3 pairs, and markedly cheaper for the 68M drafter than for the 160M one. The targets themselves generated about 28 tokens per second at batch size 1 on this GPU.

#figure(
  {
  table(columns: (auto, 1.2fr, 1fr, 1.2fr), align: (left, right, right, right),
    table.header[*Pair*][*Live acceptance, untrained drafter*][*Drafter step ÷ target step*][*Responses identical to the target alone*],
    [P1], [25.19% (2,582 / 10,250)], [0.058], [39 / 40],
    [P2], [20.20% (2,454 / 12,146)], [0.062], [34 / 40],
    [P3], [26.35% (2,878 / 10,921)], [0.231], [36 / 40],
  )
    tnote[FP16 targets on an NVIDIA A10, $K = 3$. The step ratio includes the bridge's time. In a repeat on T4 GPUs (38, 38 and 36 matches), every mismatch began where the logit margin between the target's top-1 and top-2 tokens was below 0.03, small enough for FP16 rounding to swap them.]
  },
  caption: [Live check on 40 smoke prompts],
) <tab:stage1>

A few prompts per pair ended with a different response from the target alone (last column of @tab:stage1), short of the project's requirement of agreement on at least 99% of prompts for the later live evaluation. The same prompts were then replayed against the recorded responses, and the project log records that replay acceptance agreed with live acceptance to within 0.5 percentage points on all 3 pairs, the tolerance set in advance.

The untrained drafters are usable on all 3 pairs, and a drafter step costs a small fraction of a target step, nearly 4 times more for the 160M drafter than for the 68M one. Replay agreed with live acceptance within the tolerance, which is the evidence that replay measures what a live run would, and every experiment that follows relies on it. The 1 to 6 of 40 responses per pair that differed from the target's own are a small trade-off of FP16 decoding, accepted here (@sec:limitations). The step ratio rests on 1 measurement on 40 prompts with the untrained drafters on 1 GPU.

=== Untrained baseline <sec:exp-baseline>

Every gain and every relative cost in the later experiments is measured against the untrained drafter. This experiment fixes that starting point at full scale: how often an untrained drafter's proposal is accepted, per pair and per task.

The untrained drafter of each pair runs in configuration B1, with the simple text bridge where the tokenizers differ, and is replayed on the 320 validation prompts, 80 per task, with a fixed draft length of 3. The measure is acceptance (@eq:acceptance), over all prompts and over the prompts of each task, so no new measure is needed.

Without any adaptation, about 1 in 4 proposals is accepted on P1 and P3, and fewer than 1 in 5 on P2 (@tab:b1-task). P2, the pair with the small drafter and a different tokenizer, is the lowest overall and on every task, and code is the hardest task on all 3 pairs. P1 is not directly comparable token for token with the other two (@sec:pairs).

#figure(
  {
    set text(size: 10pt)
    table(inset: (x: 3pt, y: 4pt), columns: (auto, 1.1fr, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right, right),
      table.header[*Pair*][*All tasks*][*Maths*][*Code*][*Instruction*][*Summarization*],
      [P1], [24.90% \ (19,817 / 79,588)], [28.40% \ (5,155 / 18,152)], [19.37% \ (6,454 / 33,313)], [30.76% \ (4,667 / 15,174)], [27.35% \ (3,541 / 12,949)],
      [P2], [18.63% \ (18,316 / 98,317)], [21.91% \ (7,000 / 31,948)], [16.25% \ (6,006 / 36,951)], [18.33% \ (4,118 / 22,468)], [17.15% \ (1,192 / 6,950)],
      [P3], [23.93% \ (21,411 / 89,483)], [27.40% \ (8,001 / 29,205)], [21.15% \ (7,123 / 33,685)], [24.23% \ (4,896 / 20,205)], [21.78% \ (1,391 / 6,388)],
    )
    tnote[80 validation prompts per task. Cells give acceptance and accepted / proposed tokens.]
  },
  caption: [Untrained drafters (B1) per task on the 3 pairs],
) <tab:b1-task>

Each pair starts with between a fifth and a quarter of its proposals accepted, the cross-tokenizer pair with the small drafter lowest, and code is the hardest task whatever the pair. These B1 rows are the reference from which every later gain and relative cost (@eq:relative) is measured. They are validation results in replay, for 1 configuration.

=== Logit alignment <sec:exp-alignment>

The first trained module is logit alignment. This experiment measures how much each of its 2 adapters, the output adapter of T1 and LoRA in T2, raises acceptance over the baseline of @sec:exp-baseline, on which tasks, and whether the proxy metric used to select their hyperparameters is a fair guide to acceptance.

Each adapter was trained on every pair with the same small hyperparameter grid, and the best configuration was selected by top-1 agreement under teacher forcing: the drafter is given the target's validation responses, and the metric is how often its top-1 token is the target's actual next token (@eq:top1). This is a quick, direct measure of the agreement that acceptance depends on. The selected adapter was then merged into the drafter and replayed on the same validation prompts, and its gain over B1 is given in percentage points (@eq:relative).

#formula([$ "top-1 agreement" = M / T $ <eq:top1>],
  ($M$, [response tokens that are the drafter's top-1, given the correct prefix]),
  ($T$, [response tokens, counted in the drafter's own tokenization]),
)

@tab:grid lists the grid: 3 learning rates for LoRA, evaluated after 2 and 4 epochs, and 3 learning rates at 2 ranks for the output adapter, 6 candidates each.

#figure(
  {
  table(columns: (auto, auto, auto, auto, auto), align: left,
    table.header[*Adapter*][*Rank*][*Learning rates tried*][*Training length*][*Evaluated after*],
    [T2, LoRA], [16], [$10^(-4)$, $3 times 10^(-4)$, $10^(-3)$], [4 epochs], [epochs 2 and 4],
    [T1, output], [8, 16], [$10^(-3)$, $3 times 10^(-3)$, $10^(-2)$], [2 epochs], [epoch 2],
  )
    tnote[Each adapter has 6 evaluated candidates.]
  },
  caption: [Hyperparameter grid of each pair],
) <tab:grid>

Every candidate is trained with the same training configuration (@tab:training). The only difference between pairs is a smaller batch for the 160M drafter.

#figure(
  table(columns: (1fr, 1fr), align: (left, left),
    table.header[*Hyperparameter*][*Value*],
    [Optimiser], [AdamW, no weight decay],
    [Learning-rate schedule], [linear warm-up over the first 5% of steps, then cosine decay],
    [Precision], [FP32 for training, FP16 for replay],
    [Batches], [sorted by length, at most 16 sequences and 16,000 tokens (8 sequences and 8,000 tokens for the 160M drafter)],
    [Random seed], [42],
  ),
  caption: [Training configuration shared by both adapters and all pairs],
) <tab:training>

@tab:adapters gives the size of the selected adapters. On the 68M drafter the 2 adapters have almost the same number of trainable parameters. The 160M drafter's LoRA adapter is about 6 times larger than its output adapter. The merge equivalence check takes the largest absolute difference between the logits of the merged and the unmerged drafter, and the largest change was far below the tolerance at which the run aborts.

#figure(
  {
  table(columns: (1fr, 1fr, 1fr), align: (left, left, left),
    table.header[][*T1, output adapter*][*T2, LoRA*],
    [Where it acts], [LM head only], [all 7 linear projections in every block],
    [Rank], [8 or 16 (selected: 16)], [16],
    [Trainable parameters, 68M drafter (P1, P2)], [556,288], [565,248],
    [Trainable parameters, 160M drafter (P3)], [556,288], [3,391,488],
    [Largest logit change after merging, P1], [$3.9 times 10^(-5)$], [$4.1 times 10^(-5)$],
    [Largest logit change after merging, P2], [$3.8 times 10^(-5)$], [$4.2 times 10^(-5)$],
    [Largest logit change after merging, P3], [$2.9 times 10^(-5)$], [$1.4 times 10^(-4)$],
  )
    tnote[Parameter counts are from the saved adapter weights. The merge equivalence check aborts a run if the change reaches $10^(-3)$.]
  },
  caption: [The 2 alignment adapters and their selected hyperparameters],
) <tab:adapters>

The whole training and evaluation pipeline, 3 replays of the validation set and the training behind all 12 candidates, took about 22 minutes on P1, 30 on P2 and 97 on P3, on 1 free T4 GPU, without the 7B target. These are training times, not decoding latency. One consequence of the protocol should be stated plainly: the same validation prompts select the hyperparameters and report the result, which may make the reported numbers somewhat optimistic. The test prompts were set aside for this reason and no training or selection step has seen them.

Both adapters raise acceptance on every pair, and LoRA raises it 2.5 to 3 times as much as the output adapter (@fig:acceptance-pairs, @tab:alignment-headline).

With LoRA, P1 and P3 end close to 2 in 5 accepted proposals and P2 close to 1 in 3. @tab:alignment-headline gives the counts behind the bars. Since every replay produces the same responses, a drafter with a higher acceptance also proposes fewer tokens in total, which is why the proposed counts fall from the untrained drafter to LoRA on every pair.

@fig:acceptance-pairs: The LoRA bars (blue) stand well above the untrained drafter (orange) and the output adapter (green) on every pair, and the callouts give LoRA's gain.

#figure(
  image("../../figures/acceptance_pairs.svg", width: 86%),
  caption: [Acceptance of the 3 drafters on the 3 pairs],
) <fig:acceptance-pairs>

The improvement holds on every task, but its size varies a great deal. On pair P2, both adapters improve maths and code far more than instruction following and summarization (@fig:acceptance-task).

The same holds on P3, the other pair with the Qwen target (@tab:gains). On P1, with the Vicuna target, the gains are spread more evenly: code gains most, and summarization also gains about 10 points with LoRA. Instruction following gains least with LoRA on every pair. Why the tasks differ and the pattern changes with the target was not tested.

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
    tnote[Simple text bridge. Gains are in pp over each pair's untrained drafter. Selected hyperparameters: LoRA (rank 16, learning rate $10^(-3)$, 4 epochs) and output adapter (rank 16, learning rate $10^(-2)$, 2 epochs).]
  },
  caption: [Acceptance of the 2 adapters on the 3 pairs],
) <tab:alignment-headline>

@fig:acceptance-task: B1 is orange, T1 green and LoRA blue. The callout marks the 2 tasks with the largest LoRA gains, and the labels above the LoRA bars give its gain per task.

#figure(
  image("../../figures/acceptance_per_task.svg", width: 100%),
  caption: [Acceptance per task on pair P2],
) <fig:acceptance-task>

The hyperparameter sweep is regular on every pair (@fig:top1). For LoRA, every increase in learning rate helped, and so did training longer. For the output adapter, a higher learning rate also helped at both ranks, and rank 16 was ahead of rank 8 throughout. LoRA's weakest configuration still imitated the target better than the output adapter's best. The selected configuration used the largest learning rate tried for both adapters on all 3 pairs, so the sweep never found the point where a larger value starts to hurt, and the LoRA results are the best of those tried, not the best achievable.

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

@fig:top1: Panel (a) is LoRA (blue) and panel (b) the output adapter (green), both on P2. The arrow marks the selected configuration of each.

#figure(
  image("../../figures/top1_sweep.svg", width: 100%),
  caption: [Top-1 agreement of every candidate configuration on pair P2],
) <fig:top1>

Taken together, both adapters raise acceptance on every pair and every task, LoRA far more than the output adapter. On every pair, the adapter that imitates the target better under teacher forcing also has the higher acceptance in replay (@tab:alignment-headline). This supports top-1 agreement as a proxy metric for acceptance in hyperparameter selection, although with 2 adapters on 3 pairs it is a consistent pattern rather than a demonstrated correlation. P3 starts from a higher acceptance than P2 and gains more from training, but it also differs in adapter size and batch size (@tab:adapters, @tab:training), so the runs cannot attribute the difference to the drafter's size alone. These are validation results in replay, with 1 seed, on the prompts that also selected the hyperparameters. The remaining experiments use the LoRA drafter selected here.

=== The bridge with a trained drafter <sec:exp-bridge>

The bridge was designed to help an untrained drafter whose tokenizer differs from the target's. With a trained drafter now available, this experiment asks whether the bridge helps it in the same way, or whether the 2 modules compete for the same gain.

The experiment replays 4 combinations on 80 validation prompts of pair P2, the first 20 of each task: the untrained and the LoRA drafter, each with the simple text bridge and with the full bridge and its caches (M1), without a seed cache and with a fixed draft length of 3. All 4 produced the same 14,976 tokens, so their counts compare directly.

Besides tokens per target call, drafter steps and modeled cost, the experiment reports the cache hit rate (@eq:cache-share), the fraction of rounds whose proposal came from the continuation cache and in which the drafter is not called.

#formula([$ "cache hit rate" = R_"cache" / R $ <eq:cache-share>],
  ($R_"cache"$, [rounds whose proposal came from the continuation cache]),
  ($R$, [rounds, each one call of the target]),
)

@tab:m1-arms gives the counts of the 4 combinations, with the untrained drafter (B1) and the LoRA drafter (T2), each without and with the full bridge.

#figure(
  {
  set text(size: 10pt)
  table(inset: (x: 3pt, y: 4pt), columns: (1.75cm, 2.85cm, 1.6cm, 1.6cm, 1.65cm, 1.65cm, 2.95cm, 1.8cm), align: (left, right, right, right, right, right, right, right),
    table.header[*Drafter*][*Accepted / proposed*][*Accept.*][*Rounds*][*Tokens per call*][*Drafter steps*][*Cache hits*][*Modeled cost*],
    [B1], [5,092 / 27,186], [18.73%], [9,905], [1.512], [29,686], [0], [0.785],
    [B1 + M1], [5,421 / 26,729], [20.28%], [9,578], [1.564], [23,397], [1,773 (18.5%)], [0.737],
    [T2], [6,793 / 21,929], [30.98%], [8,209], [1.824], [24,514], [0], [0.650],
    [T2 + M1], [6,776 / 22,411], [30.24%], [8,224], [1.821], [19,662], [1,636 (19.9%)], [0.631],
  )
    tnote[80 validation prompts, $K = 3$, no seed cache. Calls are target calls, cache hits come with the cache hit rate, and modeled cost is per token, with the P2 step ratio of @tab:stage1.]
  },
  caption: [The bridge with the untrained and LoRA drafters on P2],
) <tab:m1-arms>

The 2 drafters respond differently. With the untrained drafter, the bridge helps on both fronts: more proposals are accepted, each target call yields a few more tokens, and the drafter is called noticeably less often, because the cache hit rate is almost a fifth.

With the LoRA drafter, the cache hit rate is similar and the drafter is again called about a fifth less often, but the tokens per target call do not move, as the bracket in @fig:m1-arms(a) marks, while the arrows in (b) show the cut in drafter steps for both drafters. Here the bridge saves drafter work without saving target work. In both cases the modeled cost goes down with the bridge, but training the drafter lowers it considerably more. The LoRA half of this result is checked on all 320 prompts in @sec:exp-full.

@fig:m1-arms: The panels are the 2 columns of @tab:m1-arms that tell the drafters apart, with the untrained drafter in orange, the LoRA drafter in blue and the full bridge hatched.

#figure(
  image("../../figures/m1_arms.svg", width: 100%),
  caption: [Tokens per target call and drafter steps with and without the bridge],
) <fig:m1-arms>

Once the drafter is trained, the bridge mainly saves drafter steps rather than adding accepted tokens: it still lowers the modeled cost on this pair, but by less than training does. One reading of these counts, offered as a hypothesis, is that a trained drafter and the cache compete for the same predictable tokens. An untrained drafter often fails to copy the numbers and names already seen in the prompt, so the cache adds accepted tokens. A drafter trained to imitate the target predicts most of them correctly on its own, and the cache then mostly replaces draft tokens that would have been accepted anyway, so the saving moves from the expensive target to the cheap drafter. This was not tested directly, for example by comparing which tokens each source predicts correctly. The experiment covers 1 pair and 80 prompts, without a confidence interval.

=== Adaptive draft length <sec:exp-adaptive>

The last module is adaptive draft length. This experiment asks whether a stopping rule on the drafter's confidence lowers the cost of the LoRA drafter, whether the fitted logistic rule does better than a plain entropy threshold, and how far either rule is from the oracle lower bound. The full bridge is left out, so any change in cost comes from the rule.

The stopping rules are evaluated by 1 evaluation pipeline per pair, which runs 5 stages in order. It first replays the untrained and the LoRA drafter with #box[$K = 3$] on all 320 validation prompts and stops unless both reproduce the counts of @sec:exp-alignment. All 3 pairs passed, the untrained drafter exactly and the LoRA drafter with no gap at the precision reported. It then collects labels by replaying the LoRA drafter alone with #box[$K = 8$] on 720 training prompts and on the validation prompts, and fits the logistic rule on the training ones only.

From the validation replay with #box[$K = 8$], the pipeline next computes an oracle lower bound on the modeled cost: the cost the drafter would have reached had every round stopped right after its first rejected draft token (@eq:ceiling). Only a rule that could query the oracle while drafting would know the rejection in advance, so no real rule reaches this bound. Each rule is then tried with 5 thresholds, at the 10th, 30th, 50th, 70th and 90th percentiles of its own signal on the training labels, on an 80-prompt validation subset, and the threshold with the lowest modeled cost is kept. The kept thresholds lie at the 30th or 50th percentile for the logistic rule and the 50th or 70th for the entropy rule. Finally, the pipeline replays its configurations on all 320 validation prompts with the chosen thresholds. Those that add a rule to the LoRA drafter are read here, and the full set follows in @sec:exp-full.

Thresholds are chosen by modeled cost and never by acceptance, because acceptance rewards a rule that always stops after 1 token. Two further consequences should be stated. The 80 prompts that choose the threshold are among the 320 on which the results are reported. And the rule is fitted on prompts the drafter was trained on, where its draft tokens are accepted more often than on new prompts, a gap that @tab:k-auc measures.

This experiment adds 2 measures. The AUC of a stopping rule (@eq:auc) measures how well its signal ranks accepted draft tokens above rejected ones, from 0.5 for a random ranking to 1 for a perfect one.

#formula([$ "AUC" = 1 / (N_+ N_-) sum_(i in cal(L)_+) sum_(j in cal(L)_-) (bb(1)[s_i > s_j] + 1 / 2 thin bb(1)[s_i = s_j]) $ <eq:auc>],
  ($s$, [signal of a labelled draft token: negative entropy or predicted probability]),
  ($cal(L)_+$, [labelled draft tokens that were accepted, $N_+$ of them]),
  ($cal(L)_-$, [labelled draft tokens that were rejected, $N_-$ of them]),
  ($bb(1)[dot]$, [1 if the condition holds, 0 otherwise]),
  ([AUC], [0.5 for a random ranking, 1 for a perfect one]),
)

The oracle lower bound keeps the rounds of the replay with #box[$K = 8$] and counts the drafter's steps only up to the first rejection of each round (@eq:ceiling). The fraction of the gap closed compares the saving of a rule with the saving at this bound, both against the LoRA drafter with a fixed draft length of 3, as are all cuts in modeled cost.

#formula([$ C_"oracle" = (R_8 + c dot S_"stop") / G #h(3em) "gap closed" = (C_3 - C_"rule") / (C_3 - C_"oracle") $ <eq:ceiling>],
  ($C_"oracle"$, [oracle lower bound on the modeled cost per token]),
  ($R_8$, [rounds of the replay of the LoRA drafter with $K = 8$]),
  ($S_"stop"$, [its drafter steps, counted in each round only up to the first rejection]),
  ($G$, [tokens generated in the responses]),
  ($c$, [step ratio of the pair]),
  ($C_3$, [modeled cost of the LoRA drafter with a fixed draft length of 3]),
  ($C_"rule"$, [modeled cost of the LoRA drafter with the stopping rule]),
)

Both stopping rules rank accepted draft tokens above rejected ones far better than random on every pair, with validation AUCs between 0.82 and 0.85 (@tab:k-auc). The logistic rule, which uses all 3 signals, is ahead of entropy alone by at most 0.01. The drafter also looks better on the prompts it was trained on: the fraction of accepted draft tokens among the labels is higher on the training prompts by 3 to 4 percentage points on P1 and P2 and by 10 on P3.

#figure(
  {
    set text(size: 11pt)
    table(columns: (auto, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right),
      table.header[*Pair*][*Labelled draft tokens, training / validation*][*Accepted, training / validation*][*Logistic AUC, training / validation*][*Entropy AUC, training / validation*],
      [P1], [106,321 / 45,320], [64.60% / 60.85%], [0.855 / 0.842], [0.843 / 0.832],
      [P2], [128,996 / 56,872], [59.05% / 55.85%], [0.844 / 0.831], [0.834 / 0.823],
      [P3], [129,830 / 57,342], [75.34% / 65.34%], [0.874 / 0.849], [0.865 / 0.847],
    )
    tnote[LoRA drafter, $K = 8$, 720 training and 320 validation prompts per pair.]
  },
  caption: [Labels and AUC of the 2 stopping rules],
) <tab:k-auc>

A stopping rule lowers the LoRA drafter's cost on every pair. Compared with a fixed draft length of 3, the logistic rule lowers the modeled cost by 5.4% on P1, 4.5% on P2 and 10.6% on P3, and the entropy rule by 4.7%, 3.8% and 10.7%. The 2 rules end almost level, within 0.005 of each other on every pair, so for the signals tried here the plain entropy carries most of the information.

The oracle lower bound sets the rule's saving in proportion (@tab:k-ceiling). The rule closes about a third of the gap between a fixed draft length of 3 and the bound on P1 and P2, and about half of it on P3. The bound knows the first rejection in advance and cannot be reached, so the true room for improvement is smaller than this gap, by an unknown amount. The same replays show that a fixed $K = 8$ is worse than $K = 3$ on every pair.

#figure(
  {
  table(columns: (auto, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right, right, right),
    table.header[*Pair*][*Fixed #box[$K = 8$]*][*Fixed #box[$K = 3$]*][*Logistic rule*][*Oracle lower bound*][*Cut by the rule*][*Cut at the bound*],
    [P1], [0.587], [0.547], [0.518], [0.463], [5.4%], [15.4%],
    [P2], [0.719], [0.644], [0.615], [0.549], [4.5%], [14.7%],
    [P3], [1.119], [0.813], [0.727], [0.644], [10.6%], [20.7%],
  )
    tnote[Modeled cost per token of the LoRA drafter without the bridge. The cuts are relative to fixed $K = 3$. The oracle lower bound keeps the rounds of the replay with #box[$K = 8$] and assumes the first rejection is known in advance.]
  },
  caption: [Modeled cost of the LoRA drafter against the oracle lower bound],
) <tab:k-ceiling>

In summary, a stopping rule lowers the LoRA drafter's modeled cost on every pair, most where drafter steps are expensive, and the plain entropy threshold does almost as well as the fitted rule. The rule closes a third to a half of the gap to an oracle lower bound that no rule can reach. These are validation results in replay, with thresholds chosen on 80 of the 320 reported prompts, 1 seed and no confidence intervals, and the modeled cost leaves out the time of the rule and rests on a step ratio measured once (@sec:exp-live).

=== Full method comparison <sec:exp-full>

With the stopping rules fitted, all 3 modules come together. This experiment asks which of the 7 configurations is cheapest on each pair, whether the bridge still pays off next to a trained drafter and a stopping rule, and how the acceptance of cache proposals depends on the matched n-gram length.

The results come from the final replay of the pipeline of @sec:exp-adaptive, which runs the 7 configurations on all 320 validation prompts with the thresholds chosen there. T0 needs a threshold of its own, because its drafter is untrained. Its entropy thresholds come from that drafter's own labels on 80 training prompts, and the choice among them is made in the same way. On P3 the kept one is the 10th percentile, the lowest tried, at the edge of the grid.

This experiment adds 2 measures. The acceptance of cache proposals by matched n-gram length is the acceptance over the cache hits with that length. The mean draft length (@eq:mean-k) is the number of tokens the drafter proposes per round in which it is called. It counts tokens, not the drafter steps $S$ of the modeled cost.

#formula([$ overline(K) = D / (R - R_"cache") $ <eq:mean-k>],
  ($D$, [tokens proposed by the drafter, a drafted EOS token not counted]),
  ($R$, [rounds, each one call of the target]),
  ($R_"cache"$, [rounds served by the cache, in which the drafter is not called]),
  ($overline(K)$, [mean draft length, in tokens per drafter round]),
)

The 7 configurations are compared by modeled cost on each pair (@fig:k-arms), and @tab:k-arms-p1, @tab:k-arms-p2 and @tab:k-arms-p3 give the measures behind it. On P3 the untrained baseline is the only bar that crosses the dashed line of the target alone: it costs more than 1 target step per token, so that configuration is modeled as slower than the target alone.

@fig:k-arms: The bars follow, from top to bottom, the ladder of @tab:tiers. Orange bars use the untrained drafter, blue bars the LoRA drafter, hatched bars the bridge, and a green outline the cheapest of each pair. The dashed line is the target alone.

#figure(
  image("../../figures/k_arms_cost.svg", width: 100%),
  caption: [Modeled cost per token of the 7 configurations on each pair],
) <fig:k-arms>

#let karms(caption, note, rows) = figure(
  {
    show table.cell: set text(size: 11pt)
    table(inset: (x: 5pt, y: 4pt), columns: (4.75cm, 1.55cm, 1.60cm, 1.55cm, 1.55cm, 1.50cm, 1.75cm, 1.75cm),
      align: (left, right, right, right, right, right, right, right),
      table.header[*Configuration*][*Accept*][*Tokens per call*][*Drafter steps*][*Draft length*][*Hit rate*][*Modeled cost*][*Relative to B1*],
      ..rows,
    )
    tnote[#note Calls are target calls, draft lengths are means, and the hit rate is that of the cache.]
  },
  caption: caption,
)

The bridge helps only where the tokenizers differ. On P1, the pair that shares a tokenizer, the LoRA drafter with the logistic rule alone is the cheapest configuration (@tab:k-arms-p1). There the bridge raises the cost both with a fixed draft length of 3 and with the logistic rule and lowers the tokens per target call, while the cache hit rate is about a quarter. One hypothesis is that a pair sharing a tokenizer has no translation problem to solve, so the cache only displaces good proposals from the trained drafter. The bridge was not tuned for P1, and the result is reported as found.

#karms([The 7 configurations on pair P1], [Same tokenizer, 68M drafter, $c = 0.0575$, 46,349 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [24.90%], [1.745], [79,689], [3.00], [0.0%], [0.672], [1.000],
  [T0: B1 + M1 + entropy rule], [22.50%], [1.742], [37,609], [1.86], [23.5%], [0.621], [0.924],
  [T2, fixed #box[$K = 3$]], [38.73%], [2.140], [64,487], [2.95], [0.0%], [0.547], [0.814],
  [T2 + M1, fixed #box[$K = 3$]], [31.80%], [1.939], [51,110], [2.95], [27.9%], [0.579], [0.862],
  [T2 + entropy rule], [41.32%], [2.256], [63,318], [3.06], [0.0%], [0.522], [0.776],
  [T2 + logistic rule], [42.16%], [2.270], [62,268], [3.02], [0.0%], [*0.518*], [*0.771*],
  [T2 + logistic rule + M1], [26.80%], [2.082], [48,356], [2.82], [23.2%], [0.540], [0.804],
)) <tab:k-arms-p1>

On P2 (@tab:k-arms-p2) the bridge lowers the cost in both cases, and the full method is the cheapest configuration, at three quarters of the untrained baseline's cost. With a fixed draft length of 3, the bridge leaves the LoRA drafter's tokens per target call unchanged on all 320 prompts and removes a fifth of its drafter steps, as in @sec:exp-bridge.

#karms([The 7 configurations on pair P2], [Different tokenizers, 68M drafter, $c = 0.0623$, 54,075 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [18.63%], [1.510], [107,338], [3.00], [0.0%], [0.786], [1.000],
  [T0: B1 + M1 + entropy rule], [22.05%], [1.534], [37,669], [1.30], [17.8%], [0.695], [0.885],
  [T2, fixed #box[$K = 3$]], [31.46%], [1.841], [87,607], [2.97], [0.0%], [0.644], [0.820],
  [T2 + M1, fixed #box[$K = 3$]], [30.79%], [1.841], [69,865], [2.97], [20.2%], [0.624], [0.794],
  [T2 + entropy rule], [32.35%], [1.937], [89,650], [3.20], [0.0%], [0.620], [0.788],
  [T2 + logistic rule], [33.36%], [1.947], [87,887], [3.15], [0.0%], [0.615], [0.782],
  [T2 + logistic rule + M1], [26.98%], [1.950], [67,779], [2.93], [17.0%], [*0.591*], [*0.752*],
)) <tab:k-arms-p2>

The rule adapts to the cost of a drafter step. Where drafter steps are cheap (P1, P2), the chosen rule keeps proposals near 3 tokens on average and spends them better, raising tokens per target call. Where they are expensive (P3, @tab:k-arms-p3), it cuts proposals below 2 tokens and saves about a third of the drafter's steps, at slightly fewer tokens per call. Its saving on P3 is therefore about twice as large, and the bridge's effect is larger too because each removed drafter step weighs nearly 4 times as much. The full method is again cheapest, at two thirds of the baseline's cost.

#karms([The 7 configurations on pair P3], [Different tokenizers, 160M drafter, $c = 0.2315$, 54,075 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [23.93%], [1.652], [98,032], [3.00], [0.0%], [1.025], [1.000],
  [T0: B1 + M1 + entropy rule], [23.48%], [1.546], [29,283], [1.03], [19.1%], [0.772], [0.754],
  [T2, fixed #box[$K = 3$]], [40.48%], [2.081], [77,582], [2.98], [0.0%], [0.813], [0.793],
  [T2 + M1, fixed #box[$K = 3$]], [37.84%], [2.034], [62,238], [2.97], [21.5%], [0.758], [0.740],
  [T2 + entropy rule], [56.02%], [1.973], [51,081], [1.86], [0.0%], [0.725], [0.708],
  [T2 + logistic rule], [56.09%], [1.967], [51,000], [1.85], [0.0%], [0.727], [0.709],
  [T2 + logistic rule + M1], [34.81%], [1.971], [38,779], [1.74], [18.8%], [*0.673*], [*0.657*],
)) <tab:k-arms-p3>

With a stopping rule, a cache hit may propose up to 8 tokens instead of 3. On every pair, the longest matches are accepted most and 2-token ones least (@fig:cache-match).

@fig:cache-match: Each line (P1 blue, P2 orange, P3 green) gives how often the cache's proposed tokens were accepted against the matched n-gram length, with 3-token proposals in (a) and up to 8 in (b). The callout marks 2-token matches.

#figure(
  image("../../figures/cache_match.svg", width: 92%),
  caption: [Acceptance of cache proposals by matched n-gram length],
) <fig:cache-match>

Matches of 2 tokens are also the most common, with about half of all cache hits with 3-token proposals and about 6 in 10 with 8 (@tab:k-cache). When such a match leads to an 8-token proposal, only about 1 in 6 proposed tokens is accepted. In that case the drafter's own proposals in the same configuration are accepted far more often, so the full method's low overall acceptance in the tables above comes from its cache hits, a further reason to compare configurations by cost, not by acceptance.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 4pt, y: 3.5pt), columns: (auto, 1.2fr, 1fr, 1fr, 1fr), align: (left, left, right, right, right),
      table.header[*Pair*][*Cache proposes*][*2-token match: rounds, accepted*][*8-token match: accepted*][*Drafter rounds: accepted*],
      [P1], [3 tokens], [3,331, 31.78%], [68.30%], [27.49%],
      [], [8 tokens], [3,344, 17.23%], [48.70%], [30.93%],
      [P2], [3 tokens], [2,875, 30.19%], [66.44%], [28.64%],
      [], [8 tokens], [2,951, 14.90%], [46.84%], [31.91%],
      [P3], [3 tokens], [2,575, 29.78%], [66.26%], [37.59%],
      [], [8 tokens], [3,095, 14.25%], [49.70%], [53.39%],
    )
    tnote[LoRA drafter with the full bridge, set against the drafter's own proposals in the same configuration. Matches of 3 to 7 tokens are in @fig:cache-match.]
  },
  caption: [Acceptance of cache proposals, shortest and longest matches],
) <tab:k-cache>

In summary, the bridge lowers the cost where the tokenizers differ and raises it where they are shared, so the full method is the cheapest configuration on P2 and P3, while on P1 the cheapest one leaves the bridge out. Cache proposals resting on 2-token matches are the most common and the least accepted. These are validation results in replay, with thresholds chosen on 80 of the 320 reported prompts, 1 seed and no confidence intervals, and the modeled cost leaves out the time of the bridge, the caches and the rule and rests on a step ratio measured once (@sec:exp-live).

== Discussion of results <sec:discussion>

The results of SpecAdapt are read here against the research question, which asked how much of the benefit of adaptive speculative decoding can be recovered by training-free or lightweight changes on the drafter's side. Measured by acceptance, the training-free changes do not recover the gain, and a lightweight adapter does. The training-free tier T0 stays within 4 points of the untrained baseline on every pair, while LoRA, with at most 3.4 million trained parameters, adds 13 to 17 points. How much more a fully trained drafter would gain was not tested. The output adapter, the lighter of the two, recovers about a third of LoRA's gain (@tab:alignment-headline), and the bridge helps only an untrained drafter (@tab:m1-arms).

Measured by modeled cost, the training-free options do noticeably better. The share of the cheapest configuration's saving that the training-free tier T0 recovers (@eq:recovered) is about a third on P1, a little under half on P2 and about seven tenths on P3, where T0 is even cheaper than the LoRA drafter with a fixed draft length of 3 (@fig:k-arms).

#formula([$ "share recovered" = (1 - rho_"T0") / (1 - rho_"best") $ <eq:recovered>],
  ($rho_"T0"$, [relative cost of the training-free tier T0]),
  ($rho_"best"$, [relative cost of the cheapest configuration of the same pair]),
)

T0 uses no training at all and gets there mainly by drafting less: its drafter steps drop by half or more, while its tokens per target call stay close to the baseline's on P1 and P2 and fall somewhat on P3. The two readings measure different things. Acceptance asks how often a draft token matches the target's prediction, which only training improves much. Modeled cost also asks how much drafting effort is spent, and that can be cut without training, by stopping early and by serving some rounds from the cache. The cost reading has the weaker footing, because it leaves out the time of the bridge, the caches and the rule (@sec:limitations).

Set against the work of @ch:background, and always on the quantity both report, the results sit in the range of comparable methods. On the same-tokenizer pair, LoRA lifts the tokens per target call from 1.75 to 2.14, and the stopping rule to 2.27 (@tab:k-arms-p1), the level of the 2.28 tokens per step of the two-model baseline of Spec-Bench @specbench-leaderboard, whose drafter was trained for Vicuna. The stopping rule's 3.8% to 10.7% against a fixed length of 3 is in line with the 2% to 10% that the token rates of AdaEDL @agrawal2024adaedl show against the same baseline. The untrained baseline on P3, modeled as slower than the target alone, fits the warning of Timor et al. @timor2025heterogeneous about inaccurate drafters. Each of these works has its own models, prompts and hardware, so the comparisons show the order of magnitude only.

The closest work is OmniDraft @ramakrishnan2025omnidraft, which pairs the same 68M drafter with a Qwen target on the same 4 kinds of task. @tab:rw-omnidraft sets the acceptance rates of both works side by side. It is an indication and not a benchmark result, for two reasons.

The first is that OmniDraft could not be run here. Its code was not released with the paper, whose checklist states that the release awaits a legal review. Its rows are therefore the numbers printed in the paper, not measurements on this thesis's prompts and targets.

The second is that the two evaluations differ, and the one of this thesis is smaller. OmniDraft averages 3 runs on 100 to 228 test prompts per task. This thesis has 1 run on 80 validation prompts per task, which also helped to select the adapter's hyperparameters, and its code prompts come from MBPP alone, not from MBPP and HumanEval. The target version differs too, and the draft length may. The length matters: in a separate experiment of the paper, acceptance falls from 0.46 with a draft length of 3 to 0.41 with 4.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 5pt, y: 4.5pt), columns: (1fr, auto, auto, auto, auto), align: (left, right, right, right, right),
      table.header[*Llama-68M drafter, Qwen 7B target*][*Maths*][*Code*][*Instruction*][*Summarization*],
      [OmniDraft, before adaptation (Qwen2)], [0.14], [0.09], [0.13], [0.12],
      [OmniDraft, after adaptation (Qwen2)], [0.37], [0.26], [0.20], [0.22],
      [OmniDraft, test prompts], [200], [228], [100], [100],
      [This thesis, untrained (Qwen2.5)], [0.22], [0.16], [0.18], [0.17],
      [This thesis, LoRA (Qwen2.5)], [0.40], [0.33], [0.22], [0.22],
      [This thesis, validation prompts], [80], [80], [80], [80],
    )
    tnote[OmniDraft @ramakrishnan2025omnidraft: as published, full fine-tuning while decoding, temperature 0.01, acceptance averaged over rounds, draft length of these rows not stated. This thesis: pair P2, greedy replay, $K = 3$, text bridge, acceptance pooled over all proposed tokens.]
  },
  caption: [Indicative comparison of acceptance with OmniDraft],
) <tab:rw-omnidraft>

Within these limits, the result is promising. With training that ends before decoding starts, LoRA reaches acceptance rates at or above the published ones of a drafter that is distilled online during decoding. Part of the difference comes from the setup and not from the adapter, because the untrained drafter already starts higher here, at 0.16 to 0.22 against 0.09 to 0.14. Whether the advantage holds can only be settled by running both methods on the same prompts, targets and draft lengths.
