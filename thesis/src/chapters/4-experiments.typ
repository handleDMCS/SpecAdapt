#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Experiments and results <ch:experiments>

#chapter-overview

This chapter evaluates the modules of SpecAdapt, separately and together, in four parts. @sec:setup describes the experimental configuration: the datasets with the recorded target responses that serve as labels, the toolchain, the model pairs and configurations, and the experiment scenarios. @sec:measures gives the evaluation methods shared by all experiments. @sec:experiments reports the 7 experiments in detail, from a live check of the 3 pairs to the final evaluation on the test set. @sec:discussion discusses the results, read against the research question and prior work.

== Experimental configuration <sec:setup>

This section introduces the prompts, the toolchain that records and replays target responses, the model pairs and their configurations, and an overview of the experiments.

=== Datasets <sec:data>

The prompts mix 5 public datasets that cover 4 kinds of task (@tab:formats). A drafter may predict its target well on one style of text and poorly on another, so a single dataset could tie the results to that style. They are also the tasks of OmniDraft @ramakrishnan2025omnidraft, the closest work, so the two can be compared (@sec:discussion). Each row becomes a prompt in a fixed way, and the models see only the prompt: the datasets' reference answers are never used.

#figure(
  {
  set text(size: 10pt)
  table(inset: (col, row) => if row in (1, 2) { (x: 4pt, y: 5pt) } else if row == 0 { (x: 4pt, y: 3.5pt) } else { (x: 4pt, top: 3.5pt, bottom: 3pt) }, columns: (auto, auto, 1fr), align: left,
    table.header[*Task*][*Source*][*How the prompt is formed*],
    [Maths], [GSM8K @cobbe2021training], [the grade-school word problem],
    [Code], [HumanEval @chen2021evaluating], [the given code stub with its docstring],
    [Code], [MBPP @austin2021program], [the task description, a blank line, "Example test:" and the first test case],
    [Instruction], [Alpaca @taori2023alpaca], [the instruction and, if the row has an input, a blank line, "Input:" and the input],
    [Summarization], [XSum @narayan2018dont], [the line "Summarize the following article in one sentence.", a blank line and the news article],
  )
    tnote[#items[The target reads the prompt in its own chat template (Vicuna: the standard v1.1 system prompt)][The drafter reads the plain prompt, a blank line and the response committed so far]]
  },
  caption: [How each dataset row becomes a prompt],
) <tab:formats>

The prompts of each task are split into 4 sets with distinct jobs (@tab:splits). The training set teaches the adapters and the stopping rule, the validation set selects the hyperparameters and gives the development results, the test set is reserved for the final evaluation (@sec:exp-heldout), and the smoke set serves only for the live check.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 4pt, y: 4pt), columns: (1.8fr, 1fr, 1fr, 1fr, 1fr), align: (left, center, center, center, center),
      table.header[*Task (source)*][*Training*][*Validation*][*Test*][*Smoke*],
      [Maths (GSM8K)], [360], [80], [100], [10],
      [Code (MBPP)], [360], [80], [50], [10],
      [Code (HumanEval)], [–], [–], [50], [–],
      [Instruction (Alpaca)], [360], [80], [100], [10],
      [Summarization (XSum)], [360], [80], [100], [10],
      [*Total*], [*1,440*], [*320*], [*400*], [*40*],
    )
  },
  caption: [Prompt sets per task and their sources],
) <tab:splits>

The sets are disjoint and built by a fixed, deterministic procedure. Exact duplicates are removed first, and the rows of each source are shuffled with a fixed seed. The test prompts are taken next, and any other prompt too similar to a test prompt of the same task (a word-overlap Jaccard similarity of 0.8 or more) is discarded, so that near-duplicates of test questions cannot leak into training. The remaining prompts are sliced into the other sets, and the training run checks on loading that no prompt is in both the training and the validation set. The final evaluation checks the test prompts against both.

The reference answers are left out because a drafter is only useful if it predicts what its own target would generate, so the right label for a prompt is the target's response. Under greedy decoding that response is fixed by the prompt and does not depend on the drafter (@sec:lit-spd). Running a 7B target again for every drafter, hyperparameter and stopping rule would compute the same tokens each time, at by far the experiment's largest cost. An experiment only needs the target's next token after any prefix of its response.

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

In the dataset, the oracle takes the place of the labels (@fig:oracle-data). Each response is merged with its prompt by prompt ID, and a prompt whose hash differs stops the build. The drafters are trained on the oracle responses of the training prompts and evaluated against those of the validation prompts and, at the end, of the test prompts. The 2 Qwen pairs share one target and therefore one oracle: on the validation prompts, 54,075 response tokens, against 46,349 for Vicuna's shorter ones on P1.

@fig:oracle-data: Each target answers every prompt once (blue), the records are merged with the prompts, and the drafter uses them as training labels or as references for replay (orange).

#figure(fig-oracle-data, caption: [How the oracle is merged into the dataset]) <fig:oracle-data>

=== Toolchain <sec:toolchain>

The oracle is recorded by running each target once over every prompt, with greedy decoding in FP16. Each response is stored with what is needed to check later that nothing has changed: the model and tokenizer versions, the prompt's tokens, the software versions and the hardware. Apart from the live check (@sec:exp-live), this is the only step that runs a 7B target and the only one on rented GPUs, A10s on Modal under a hard spending cap of 25 US dollars, at a recorded cost of 3.52 US dollars. Everything else (draft training, every replay and the tests) runs on a free NVIDIA T4 on Kaggle, with 16 GB of memory and a quota of 30 GPU-hours a week (@fig:pipeline).

A drafter is evaluated by replaying it against the oracle (@fig:oracle): in each round, lookups in the oracle replace the target's pass in line 11 of @alg:round, the accepted draft tokens and the next stored token are committed, and the next round starts. Replay is exact, because the committed text is the target's own response whatever the drafter proposes. It is also cheap. A 4-bit target would fit on the T4, but on a check of 12 prompts, replaying instead of running it cut the running time of the evaluation by about 90%.

The oracle is static. Every replay must reproduce the stored response and aborts if it does not, so only the counts of proposed and accepted tokens differ between drafters, and all drafters are evaluated on the same responses. Any change on the drafter's side (its weights, the bridge, the draft length or the stopping rule) is replayed without the target, while a new target, prompt or length limit needs a new recording, and a recording whose versions or prompt tokens do not match is refused. The price is that replay counts tokens and does not measure wall-clock latency, covers greedy decoding only, and cannot show that a live target would generate the same text, which the live check of @sec:exp-live tests.

#figure(fig-pipeline, caption: [The experimental pipeline]) <fig:pipeline>

@fig:pipeline: The recording step runs the target (blue), every later step runs the drafter alone (orange), and the test set is reserved for the final evaluation.

Every model, dataset and software package is pinned to an exact version, with PyTorch 2.10 and Transformers 4.57.1 @wolf2020transformers at the core, every result records the code version and the hardware it ran on, and the automated test suite, 137 tests by the end, passed in full before the final evaluation. The code, run register, environment, full sweeps, per-task tables and figure scripts are in the project repository @specadapt-repo.

@fig:oracle: The target (blue) runs once per prompt, the drafter and bridge (orange) are replayed as often as needed, and each replay produces only counts (green).

#figure(fig-oracle, caption: [Oracle record-then-replay]) <fig:oracle>

=== Drafter and target pairs <sec:pairs>

The study covers 3 drafter and target pairs (@tab:pairs), chosen so that each comparison turns mainly on one factor, though not only on it (@sec:limitations). P1 and P2 use the same drafter with 2 targets, one sharing its tokenizer and one not. P2 and P3 use the same target with 2 drafter sizes. The drafters are the 68M and 160M Llama-style models used in earlier speculative decoding work @miao2024specinfer, and the targets are Vicuna-7B v1.5 @zheng2023judging and Qwen2.5-7B-Instruct @qwen2024qwen25. P2, the cross-tokenizer pair with the smaller drafter, is the primary pair: it was run first, and the single-pair experiment uses it.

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

How far the pairs can be compared follows from their targets. P2 and P3 share a target, so their drafters are evaluated on the very same recorded responses and their counts can be set side by side. P1 has a different target with shorter responses (@sec:data), so P1 is not directly comparable with the other two token for token.

The configurations are those of @tab:tiers in Chapter 3, under the same names throughout this chapter: B1 for the untrained drafter with a fixed draft length of 3, T1 and T2 for the drafter with the output adapter and with LoRA, M1 for the full bridge with its caches, and T0 for the training-free tier. Each experiment states which it runs.

=== Scenarios <sec:scenarios>

@tab:experiments lists the 7 experiments of @sec:experiments, with their questions and setups.

#figure(
  {
    set text(size: 10.5pt)
    table(inset: (x: 4pt, y: 3.5pt), columns: (1.55cm, 3.2cm, 6.25cm, 5cm), align: (center, left, left, left),
      table.header[*Section*][*Experiment*][*Question*][*Setup*],
      [#ref(<sec:exp-live>, supplement: none)], [Live check of the 3 pairs], [#items[Are the untrained pairs usable?][What does a drafter step cost?][Does replay agree with live?]], [#items[40 smoke prompts][live, FP16 targets on the A10][plus replay]],
      [#ref(<sec:exp-baseline>, supplement: none)], [Untrained baseline], [Where does each pair start?], [#items[320 validation prompts][replay]],
      [#ref(<sec:exp-alignment>, supplement: none)], [Logit alignment], [How much does each adapter raise acceptance?], [#items[1,440 training and 320 validation prompts][replay]],
      [#ref(<sec:exp-bridge>, supplement: none)], [The bridge with a trained drafter], [Does the bridge still help once the drafter is trained?], [#items[P2 only][80 validation prompts][replay]],
      [#ref(<sec:exp-adaptive>, supplement: none)], [Adaptive draft length], [#items[Does a stopping rule lower the cost?][How far is it from the oracle lower bound?]], [#items[720 training prompts for labels][320 validation prompts][replay]],
      [#ref(<sec:exp-full>, supplement: none)], [Full method comparison], [#items[Which configuration is cheapest?][Which cache proposals are accepted?]], [#items[320 validation prompts][replay]],
      [#ref(<sec:exp-heldout>, supplement: none)], [Final evaluation], [Do the gains persist on prompts that selected nothing?], [#items[400 test prompts][replay]],
    )
    tnote[#items[All 3 pairs unless stated otherwise][Greedy decoding throughout][Live runs decode with the real target][Replays verify the drafter against the oracle of @sec:toolchain]]
  },
  caption: [The 7 experiments in the order they are reported],
) <tab:experiments>

The first experiment is the only live run: it uses the real target on all 3 pairs before any training. It checks whether the untrained drafters are usable, measures how expensive a drafter step is, and confirms that replay gives the same counts as a live run (@sec:exp-live). It comes first, so that every replay result follows the evidence for replay.

With replay established, the remaining experiments run on the recorded responses at full scale. The untrained drafters are measured first, to fix where each pair starts and what every later gain is measured against (@sec:exp-baseline). The drafter is then trained to imitate the target, to measure how much each of the 2 adapters helps (@sec:exp-alignment).

The next 3 experiments bring in the other 2 modules. The bridge is added on top of the trained drafter, to see whether the two help in the same way or compete for the same predictable tokens (@sec:exp-bridge). The stopping rule is then tried on the trained drafter alone, to see how much cost it saves and how far it is from the oracle lower bound (@sec:exp-adaptive). Then all 3 modules are combined, 7 configurations are compared on the 3 pairs, and the cheapest is found for each (@sec:exp-full). The last experiment takes everything chosen on the validation prompts, unchanged, to the test prompts, to see whether the gains persist (@sec:exp-heldout).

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

Unless stated otherwise, every result is an oracle replay on the 320 validation prompts, with greedy decoding, draft length 3, responses up to 256 tokens, and no wall-clock latency. Each is 1 run (seed 42) with no confidence intervals. The exception is @sec:exp-heldout, which replays the 400 test prompts and gives 95% confidence intervals. Modeled cost uses the step ratio of @sec:exp-live, a single measurement that includes B1’s simple text bridge but not M1’s caches or M3’s stopping rules. Within a pair, all responses are identical by construction, because replay commits the recorded ones (@sec:toolchain). Only the live run of @sec:exp-live shows FP16 mismatches.

== Experiments <sec:experiments>

This section reports the 7 experiments of @sec:scenarios in the order of @tab:experiments.

=== Live check of the 3 pairs <sec:exp-live>

Before any training, three facts had to be established on all 3 pairs with the real FP16 target: that the untrained drafters are usable, how expensive a drafter step is compared with a target step, and whether replay gives the same acceptance as a live run. The last is what allows every later experiment to run in replay.

The step ratio (@eq:step-ratio) compares the wall-clock latency of one drafter step, including B1’s simple text bridge but not M1’s caches or M3’s stopping rules, with that of one target step. It is the $c$ of every modeled cost in this chapter. The output match counts the prompts whose speculative response equals the target-alone response token for token. Replay is compared with live by the absolute difference in acceptance, against a preset tolerance of 0.5 percentage points.

#formula([$ c = t_"draft" / t_"target" $ <eq:step-ratio>],
  ($t_"draft"$, [seconds per drafter step of B1, simple text bridge included, 40 prompts]),
  ($t_"target"$, [seconds per target step, target alone on the same prompts]),
  ($c$, [step ratio, the weight of a drafter step in the modeled cost]),
)

All 3 pairs were run live with the untrained drafter (B1) on the 40 smoke prompts, with FP16 targets on an NVIDIA A10 and a fixed draft length of 3. The target alone was run on the same prompts as the reference, and the same prompts were then replayed against the recorded responses.

@tab:stage1 gives the live counts. A drafter step is cheap on all 3 pairs, and markedly cheaper for the 68M drafter than for the 160M one. The targets themselves generated about 28 tokens per second at batch size 1 on this GPU.

A few prompts per pair ended with a different response from the target alone (last column of @tab:stage1), short of the project's requirement of agreement on at least 99% of prompts for the later live evaluation. The same prompts were then replayed against the recorded responses, and the project log records that replay acceptance agreed with live acceptance to within 0.5 percentage points on all 3 pairs, the tolerance set in advance.

#figure(
  {
  table(columns: (auto, 1.2fr, 1fr, 1.2fr), align: (left, right, right, right),
    table.header[*Pair*][*Live acceptance (untrained drafter)*][*Drafter step ÷ target step*][*Responses identical to the target alone*],
    [P1], [25.19% (2,582 / 10,250)], [0.058], [39 / 40],
    [P2], [20.20% (2,454 / 12,146)], [0.062], [34 / 40],
    [P3], [26.35% (2,878 / 10,921)], [0.231], [36 / 40],
  )
    tnote[#items[FP16 targets on an NVIDIA A10, $K = 3$][The step ratio includes the time of B1’s simple text bridge][In a repeat on T4 GPUs (38, 38 and 36 matches), every mismatch began where the logit margin between the target's top-1 and top-2 tokens was below 0.03, small enough for FP16 rounding to swap them]]
  },
  caption: [Live check on 40 smoke prompts],
) <tab:stage1>

The untrained drafters are usable on all 3 pairs, and a drafter step costs a small fraction of a target step, nearly 4 times more for the 160M drafter than for the 68M one. Replay agreed with live acceptance within the tolerance, which is the evidence that replay measures what a live run would, and every experiment that follows relies on it. The 1 to 6 of 40 responses per pair that differed from the target's own are a small trade-off of FP16 decoding, accepted here (@sec:limitations). The step ratio rests on 1 measurement on 40 prompts with the untrained drafters on 1 GPU.

=== Untrained baseline <sec:exp-baseline>

Every gain and every relative cost in the later experiments is measured against the untrained drafter. This experiment fixes that starting point at full scale: how often an untrained drafter's proposal is accepted, per pair and per task.

The untrained drafter of each pair runs in configuration B1, with the simple text bridge where the tokenizers differ, and is replayed on the 320 validation prompts, 80 per task, with a fixed draft length of 3. The measure is acceptance (@eq:acceptance), over all prompts and over the prompts of each task, so no new measure is needed.

Without any adaptation, about one in four proposals is accepted on P1 and P3, and fewer than one in five on P2 (@tab:b1-task). P2, the pair with the small drafter and a different tokenizer, is the lowest overall and on every task, and on these validation prompts code is the hardest task on all 3 pairs. P1 is not directly comparable token for token with the other two (@sec:pairs).

Each pair starts with between a fifth and a quarter of its proposals accepted, the cross-tokenizer pair with the small drafter lowest, and code is the hardest task of the validation set whatever the pair. These B1 rows are the reference from which every later gain and relative cost (@eq:relative) is measured.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 5pt, y: 4pt), columns: (auto, 1fr, 1fr, 1fr, 1fr, 1.25fr), align: (left, right, right, right, right, right),
      table.header[*Pair*][*All tasks*][*Maths*][*Code*][*Instruction*][*Summarization*],
      [P1], [24.90%], [28.40%], [19.37%], [30.76%], [27.35%],
      [P2], [18.63%], [21.91%], [16.25%], [18.33%], [17.15%],
      [P3], [23.93%], [27.40%], [21.15%], [24.23%], [21.78%],
    )
    tnote[Acceptance, 80 validation prompts per task. The accepted and proposed tokens over all tasks are in @tab:alignment-headline.]
  },
  caption: [Untrained drafters (B1) per task on the 3 pairs],
) <tab:b1-task>

=== Logit alignment <sec:exp-alignment>

The first trained module is logit alignment. This experiment measures how much each of its 2 adapters, the output adapter of T1 and LoRA in T2, raises acceptance over the baseline of @sec:exp-baseline, on which tasks, and whether the proxy metric used to select their hyperparameters is a fair guide to acceptance.

Each adapter was trained on every pair with the same small hyperparameter grid, and the best configuration was selected by top-1 agreement under teacher forcing: the drafter is given the target's validation responses, and the metric is how often its top-1 token is the target's actual next token (@eq:top1). This is a quick, direct measure of the agreement that acceptance depends on. The selected adapter was then merged into the drafter and replayed on the same validation prompts, and its gain over B1 is given in percentage points (@eq:relative).

#formula([$ "top-1 agreement" = M / T $ <eq:top1>],
  ($M$, [response tokens that are the drafter's top-1, given the correct prefix]),
  ($T$, [response tokens, counted in the drafter's own tokenization]),
)

@tab:grid lists the grid: 3 learning rates for LoRA, evaluated after 2 and 4 epochs, and 3 learning rates at 2 ranks for the output adapter, 6 candidates each.

The whole training and evaluation pipeline, 3 replays of the validation set and the training behind all 12 candidates, took about 22 minutes on P1, 30 on P2 and 97 on P3, on 1 free T4 GPU, without the 7B target. These are training times, not decoding latency. One consequence of the protocol should be stated plainly: the same validation prompts select the hyperparameters and report the result, which may make the reported numbers somewhat optimistic. The test prompts were set aside for this reason and no training or selection step has seen them. @sec:exp-heldout repeats the comparison on them.

#figure(
  {
  table(columns: (auto, auto, auto, auto, auto), align: left,
    table.header[*Adapter*][*Rank*][*Learning rates tried*][*Training length*][*Evaluated after*],
    [T2 (LoRA)], [16], [$10^(-4)$; $3 times 10^(-4)$; $10^(-3)$], [4 epochs], [epochs 2 and 4],
    [T1 (output adapter)], [8; 16], [$10^(-3)$; $3 times 10^(-3)$; $10^(-2)$], [2 epochs], [epoch 2],
  )
    tnote[Each adapter has 6 evaluated candidates.]
  },
  caption: [Hyperparameter grid of each pair],
) <tab:grid>

Every candidate is trained with the same training configuration (@tab:training). The only difference between pairs is a smaller batch for the 160M drafter.

#figure(
  table(columns: (5.2cm, 10.8cm), align: (left, left),
    table.header[*Hyperparameter*][*Value*],
    [Optimiser], [AdamW, no weight decay],
    [Learning-rate schedule], [linear warm-up over the first 5% of steps, then cosine decay],
    [Precision], [FP32 for training, FP16 for replay],
    [Batches], [#items[sorted by length][at most 16 sequences and 16,000 tokens][8 sequences and 8,000 tokens for the 160M drafter]],
    [Random seed], [42],
  ),
  caption: [Training configuration shared by both adapters and all pairs],
) <tab:training>

@tab:adapters gives the selected adapters, their settings and their size. On the 68M drafter the 2 adapters have almost the same number of trainable parameters. The 160M drafter's LoRA adapter is about 6 times larger than its output adapter. The merge equivalence check takes the largest absolute difference between the logits of the merged and the unmerged drafter, and the largest change was far below the tolerance at which the run aborts.

#figure(
  {
  table(inset: (x: 5pt, y: 4pt), columns: (7.6cm, 4.2cm, 4.2cm), align: (left, left, left),
    table.header[][*T1 (output adapter)*][*T2 (LoRA)*],
    [Where it acts], [LM head only], [all 7 linear projections in every block],
    [Rank], [8 or 16 (selected: 16)], [16],
    [Learning rate (selected)], [$10^(-2)$], [$10^(-3)$],
    [Epochs (selected)], [2], [4],
    [Trainable parameters (68M): P1, P2], [556,288], [565,248],
    [Trainable parameters (160M): P3], [556,288], [3,391,488],
    [Largest logit change after merging \ ($times 10^(-5)$): P1; P2; P3], [3.9; 3.8; 2.9], [4.1; 4.2; 14],
  )
    tnote[#items[The same settings were selected on all 3 pairs][Parameter counts are from the saved adapter weights][The merge equivalence check aborts a run if the change reaches $10^(-3)$]]
  },
  caption: [The 2 alignment adapters and their selected hyperparameters],
) <tab:adapters>

Both adapters raise acceptance on every pair, and LoRA raises it 2.5 to 3 times as much as the output adapter (@fig:acceptance-pairs, @tab:alignment-headline).

@fig:acceptance-pairs: The LoRA bars (blue) stand well above the untrained drafter (orange) and the output adapter (green) on every pair, and the callouts give LoRA's gain.

#figure(
  image("../../figures/acceptance_pairs.svg", width: 81%),
  caption: [Acceptance of the 3 drafters on the 3 pairs],
) <fig:acceptance-pairs>

With LoRA, P1 and P3 end close to two in five accepted proposals and P2 close to one in three. @tab:alignment-headline gives the counts behind the bars. Since every replay produces the same responses, a drafter with a higher acceptance also proposes fewer tokens in total, which is why the proposed counts fall from the untrained drafter to LoRA on every pair.

#figure(
  {
  set text(size: 11pt)
  table(inset: (x: 5pt, y: 4pt), columns: (auto, auto, 1fr, auto, auto), align: (left, left, right, right, right),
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
    tnote[Simple text bridge. Gains are in pp over each pair's untrained drafter. Selected hyperparameters in @tab:adapters.]
  },
  caption: [Acceptance of the 2 adapters on the 3 pairs],
) <tab:alignment-headline>

On the validation prompts, the improvement holds on every task, but its size varies a great deal. On pair P2, both adapters improve maths and code far more than instruction following and summarization (@fig:acceptance-task).

@fig:acceptance-task: B1 is orange, T1 green and LoRA blue. The callout marks the 2 tasks with the largest LoRA gains, and the labels above the LoRA bars give its gain per task.

#figure(
  image("../../figures/acceptance_per_task.svg", width: 88%),
  caption: [Acceptance per task on pair P2],
) <fig:acceptance-task>

The same holds on P3, the other pair with the Qwen target (@tab:gains). On P1, with the Vicuna target, the gains are spread more evenly: code gains most, and summarization also gains about 10 points with LoRA. Instruction following gains least with LoRA on every pair. Why the tasks differ and the pattern changes with the target was not tested.

#figure(
  {
  table(inset: (x: 5pt, y: 4pt), columns: (auto, 1fr, auto, auto, auto, auto), align: (left, left, right, right, right, right),
    table.header[*Pair*][*Adapter*][*Maths*][*Code*][*Instruction*][*Summarization*],
    [P1], [T1 (output adapter)], [+4.88], [+8.24], [+0.36], [+0.44],
    [], [T2 (LoRA)], [+14.93], [+20.24], [+2.91], [+9.99],
    [P2], [T1 (output adapter)], [+7.32], [+5.97], [+0.85], [+1.15],
    [], [T2 (LoRA)], [+17.94], [+16.66], [+4.07], [+5.15],
    [P3], [T1 (output adapter)], [+9.13], [+8.45], [+1.23], [+0.47],
    [], [T2 (LoRA)], [+23.64], [+22.68], [+4.27], [+4.92],
  )
    tnote[Percentage points over the untrained drafter of the same pair, 80 validation prompts per task.]
  },
  caption: [Gain in acceptance per task over the untrained drafter],
) <tab:gains>

The hyperparameter sweep is regular on every pair (@fig:top1). For LoRA, every increase in learning rate helped, and so did training longer. For the output adapter, a higher learning rate also helped at both ranks, and rank 16 was ahead of rank 8 throughout. LoRA's weakest configuration still imitated the target better than the output adapter's best. The selected configuration used the largest learning rate tried for both adapters on all 3 pairs, so the sweep never found the point where a larger value starts to hurt, and the LoRA results are the best of those tried, not the best achievable.

@fig:top1: Panel (a) is LoRA (blue) and panel (b) the output adapter (green), both on P2. The arrow marks the selected configuration of each.

#figure(
  image("../../figures/top1_sweep.svg", width: 80%),
  caption: [Top-1 agreement of every candidate configuration on pair P2],
) <fig:top1>

Taken together, both adapters raise acceptance on every pair and, on the validation prompts, on every task, LoRA far more than the output adapter. On every pair, the adapter that imitates the target better under teacher forcing also has the higher acceptance in replay (@tab:alignment-headline). This supports top-1 agreement as a proxy metric for acceptance in hyperparameter selection, although with 2 adapters on 3 pairs it is a consistent pattern rather than a demonstrated correlation. P3 starts from a higher acceptance than P2 and gains more from training, but it also differs in adapter size and batch size (@tab:adapters, @tab:training), so the runs cannot attribute the difference to the drafter's size alone. The remaining experiments use the LoRA drafter selected here.

=== The bridge with a trained drafter <sec:exp-bridge>

The bridge was designed to help an untrained drafter whose tokenizer differs from the target's. With a trained drafter now available, this experiment asks whether the bridge helps it in the same way, or whether the two modules compete for the same gain.

The experiment replays 4 combinations on 80 validation prompts of pair P2, the first 20 of each task: the untrained and the LoRA drafter, each with the simple text bridge and with the full bridge and its caches (M1), without a seed cache and with a fixed draft length of 3. All 4 produced the same 14,976 tokens, so their counts compare directly.

@tab:m1-arms gives the counts of the 4 combinations, with the untrained drafter (B1) and the LoRA drafter (T2), each without and with the full bridge.

#figure(
  {
  set text(size: 10pt)
  table(inset: (x: 3pt, y: 4pt), columns: (1.75cm, 2.85cm, 1.6cm, 1.6cm, 1.65cm, 1.65cm, 2.95cm, 1.8cm), align: (left, right, right, right, right, right, right, right),
    table.header[*Drafter*][*Accepted / proposed*][*Accept*][*Rounds*][*Tokens per call*][*Drafter steps*][*Cache hits*][*Modeled cost*],
    [B1], [5,092 / 27,186], [18.73%], [9,905], [1.512], [29,686], [0], [0.785],
    [B1 + M1], [5,421 / 26,729], [20.28%], [9,578], [1.564], [23,397], [1,773 (18.5%)], [0.737],
    [T2], [6,793 / 21,929], [30.98%], [8,209], [1.824], [24,514], [0], [0.650],
    [T2 + M1], [6,776 / 22,411], [30.24%], [8,224], [1.821], [19,662], [1,636 (19.9%)], [0.631],
  )
    tnote[#items[80 validation prompts, $K = 3$, no seed cache][Calls are target calls][Cache hits come with the cache hit rate][Modeled cost is per token, with the P2 step ratio of @tab:stage1]]
  },
  caption: [The bridge with the untrained and LoRA drafters on P2],
) <tab:m1-arms>

Besides tokens per target call, drafter steps and modeled cost, the experiment reports the cache hit rate (@eq:cache-share), the fraction of rounds whose proposal came from the continuation cache and in which the drafter is not called.

#formula([$ "cache hit rate" = R_"cache" / R $ <eq:cache-share>],
  ($R_"cache"$, [rounds whose proposal came from the continuation cache]),
  ($R$, [rounds, each 1 call of the target]),
)

The two drafters respond differently. With the untrained drafter, the bridge helps on both fronts: more proposals are accepted, each target call yields a few more tokens, and the drafter is called noticeably less often, because the cache hit rate is almost a fifth. Replay captures only these savings of the continuation cache, not the latency the translation cache may save by reusing a translation.

With the LoRA drafter, the cache hit rate is similar and the drafter is again called about a fifth less often, but the tokens per target call do not move, as the bracket in @fig:m1-arms(a) marks, while the arrows in (b) show the cut in drafter steps for both drafters. Here the bridge saves drafter work without saving target work. In both cases the modeled cost goes down with the bridge, but training the drafter lowers it considerably more. The LoRA half of this result is checked on all 320 prompts in @sec:exp-full.

@fig:m1-arms: The panels are the 2 columns of @tab:m1-arms that tell the drafters apart, with the untrained drafter in orange, the LoRA drafter in blue and the full bridge hatched.

#figure(
  image("../../figures/m1_arms.svg", width: 100%),
  caption: [Tokens per target call and drafter steps with and without the bridge],
) <fig:m1-arms>

Once the drafter is trained, the bridge mainly saves drafter steps rather than adding accepted tokens: it still lowers the modeled cost on this pair, but by less than training does. One reading of these counts, offered as a hypothesis, is that a trained drafter and the cache compete for the same predictable tokens. An untrained drafter often fails to copy the numbers and names already seen in the prompt, so the cache adds accepted tokens. A drafter trained to imitate the target predicts most of them correctly on its own, and the cache then mostly replaces draft tokens that would have been accepted anyway, so the saving moves from the expensive target to the cheap drafter. This was not tested directly, for example by comparing which tokens each source predicts correctly. The experiment covers 1 pair and 80 prompts.

=== Adaptive draft length <sec:exp-adaptive>

The last module is adaptive draft length. This experiment asks whether a stopping rule on the drafter's confidence lowers the cost of the LoRA drafter, whether the fitted logistic rule does better than a plain entropy threshold, and how far either rule is from the oracle lower bound. The full bridge is left out, so any change in cost comes from the rule.

The stopping rules are evaluated by one evaluation pipeline per pair, which runs 5 stages in order. It first replays the untrained and the LoRA drafter with #box[$K = 3$] on all 320 validation prompts and stops unless both reproduce the counts of @sec:exp-alignment. All 3 pairs passed, the untrained drafter exactly and the LoRA drafter with no gap at the precision reported. It then collects labels by replaying the LoRA drafter alone with #box[$K = 8$] on 720 training prompts and on the validation prompts, and fits the logistic rule on the training ones only.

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

A stopping rule lowers the LoRA drafter's cost on every pair. Compared with a fixed draft length of 3, the logistic rule lowers the modeled cost by 5.4% on P1, 4.5% on P2 and 10.6% on P3, and the entropy rule by 4.7%, 3.8% and 10.7%. The two rules end almost level, within 0.005 of each other on every pair, so for the signals tried here the plain entropy carries most of the information.

#figure(
  {
    set text(size: 10.5pt)
    table(inset: (x: 5pt, y: 4pt), columns: (auto, auto, 1fr, 1fr, 1fr, 1fr), align: (left, left, right, right, right, right),
      table.header[*Pair*][*Prompts*][*Labels*][*Share accepted*][*Logistic AUC*][*Entropy AUC*],
      [P1], [training], [106,321], [64.60%], [0.855], [0.843],
      [], [validation], [45,320], [60.85%], [0.842], [0.832],
      [P2], [training], [128,996], [59.05%], [0.844], [0.834],
      [], [validation], [56,872], [55.85%], [0.831], [0.823],
      [P3], [training], [129,830], [75.34%], [0.874], [0.865],
      [], [validation], [57,342], [65.34%], [0.849], [0.847],
    )
    tnote[Labels are the labelled draft tokens of the LoRA drafter with $K = 8$, on 720 training and 320 validation prompts per pair.]
  },
  caption: [Labels and AUC of the 2 stopping rules],
) <tab:k-auc>

The oracle lower bound sets the rule's saving in proportion (@tab:k-ceiling). The rule closes about a third of the gap between a fixed draft length of 3 and the bound on P1 and P2, and about half of it on P3. The bound knows the first rejection in advance and cannot be reached, so the true room for improvement is smaller than this gap, by an unknown amount. The same replays show that a fixed $K = 8$ is worse than $K = 3$ on every pair.

#figure(
  {
  table(columns: (auto, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right, right, right),
    table.header[*Pair*][*Fixed #box[$K = 8$]*][*Fixed #box[$K = 3$]*][*Logistic rule*][*Oracle lower bound*][*Cut by the rule*][*Cut at the bound*],
    [P1], [0.587], [0.547], [0.518], [0.463], [5.4%], [15.4%],
    [P2], [0.719], [0.644], [0.615], [0.549], [4.5%], [14.7%],
    [P3], [1.119], [0.813], [0.727], [0.644], [10.6%], [20.7%],
  )
    tnote[#items[Modeled cost per token of the LoRA drafter without the bridge][The cuts are relative to fixed $K = 3$][The oracle lower bound keeps the rounds of the replay with #box[$K = 8$] and assumes the first rejection is known in advance]]
  },
  caption: [Modeled cost of the LoRA drafter against the oracle lower bound],
) <tab:k-ceiling>

In summary, a stopping rule lowers the LoRA drafter's modeled cost on every pair, most where drafter steps are expensive, and the plain entropy threshold does almost as well as the fitted rule. The rule closes a third to a half of the gap to an oracle lower bound that no rule can reach.

=== Full method comparison <sec:exp-full>

With the stopping rules fitted, all 3 modules come together. This experiment asks which of the 7 configurations is cheapest on each pair, whether the bridge still pays off next to a trained drafter and a stopping rule, and how the acceptance of cache proposals depends on the matched n-gram length.

The results come from the final replay of the pipeline of @sec:exp-adaptive, which runs the 7 configurations on all 320 validation prompts with the thresholds chosen there. T0 needs a threshold of its own, because its drafter is untrained. Its entropy thresholds come from that drafter's own labels on 80 training prompts, and the choice among them is made in the same way. On P3 the kept one is the 10th percentile, the lowest tried, at the edge of the grid.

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

This experiment adds 2 measures. The acceptance of cache proposals by matched n-gram length is the acceptance over the cache hits with that length. The mean draft length (@eq:mean-k) is the number of tokens the drafter proposes per round in which it is called. It counts tokens, not the drafter steps $S$ of the modeled cost. As in @sec:exp-bridge, replay captures the steps saved by the continuation cache, not the latency saved by the translation cache.

#formula([$ overline(K) = D / (R - R_"cache") $ <eq:mean-k>],
  ($D$, [tokens proposed by the drafter, a drafted EOS token not counted]),
  ($R$, [rounds, each 1 call of the target]),
  ($R_"cache"$, [rounds served by the cache, in which the drafter is not called]),
  ($overline(K)$, [mean draft length, in tokens per drafter round]),
)

The bridge lowers the LoRA drafter's cost on every pair. On P1, the pair that shares a tokenizer, there is nothing to translate and only the continuation cache acts, yet the full method is the cheapest configuration (@tab:k-arms-p1). The bridge lowers the cost there by 2.3% with a fixed draft length of 3 and by 4.3% with the logistic rule, close to its effect on P2 and less than on P3. The cache hit rate is about a quarter, the drafter takes about a quarter fewer steps, and the tokens per target call barely change. The cache therefore saves drafter work, not target work.

#karms([The 7 configurations on pair P1], [Same tokenizer, 68M drafter, $c = 0.0575$, 46,349 generated tokens. The cheapest configuration is in bold.], (
  [B1 (fixed #box[$K = 3$])], [24.90%], [1.745], [79,689], [3.00], [0.0%], [0.672], [1.000],
  [T0: B1 + M1 + entropy rule], [25.89%], [1.832], [36,114], [1.85], [22.9%], [0.591], [0.879],
  [T2 (fixed #box[$K = 3$])], [38.73%], [2.140], [64,487], [2.95], [0.0%], [0.547], [0.814],
  [T2 + M1 (fixed #box[$K = 3$])], [37.30%], [2.102], [47,708], [2.95], [27.3%], [0.535], [0.796],
  [T2 + entropy rule], [41.32%], [2.256], [63,318], [3.06], [0.0%], [0.522], [0.776],
  [T2 + logistic rule], [42.16%], [2.270], [62,268], [3.02], [0.0%], [0.518], [0.771],
  [T2 + logistic rule + M1], [32.51%], [2.275], [45,065], [2.82], [22.1%], [*0.496*], [*0.737*],
)) <tab:k-arms-p1>

On P2 (@tab:k-arms-p2) the bridge lowers the cost in both cases, and the full method is the cheapest configuration, at three quarters of the untrained baseline's cost. With a fixed draft length of 3, the bridge leaves the LoRA drafter's tokens per target call unchanged on all 320 prompts and removes a fifth of its drafter steps, as in @sec:exp-bridge.

#karms([The 7 configurations on pair P2], [Different tokenizers, 68M drafter, $c = 0.0623$, 54,075 generated tokens. The cheapest configuration is in bold.], (
  [B1 (fixed #box[$K = 3$])], [18.63%], [1.510], [107,338], [3.00], [0.0%], [0.786], [1.000],
  [T0: B1 + M1 + entropy rule], [22.05%], [1.534], [37,669], [1.30], [17.8%], [0.695], [0.885],
  [T2 (fixed #box[$K = 3$])], [31.46%], [1.841], [87,607], [2.97], [0.0%], [0.644], [0.820],
  [T2 + M1 (fixed #box[$K = 3$])], [30.79%], [1.841], [69,865], [2.97], [20.2%], [0.624], [0.794],
  [T2 + entropy rule], [32.35%], [1.937], [89,650], [3.20], [0.0%], [0.620], [0.788],
  [T2 + logistic rule], [33.36%], [1.947], [87,887], [3.15], [0.0%], [0.615], [0.782],
  [T2 + logistic rule + M1], [26.98%], [1.950], [67,779], [2.93], [17.0%], [*0.591*], [*0.752*],
)) <tab:k-arms-p2>

The rule adapts to the cost of a drafter step. Where drafter steps are cheap (P1, P2), the chosen rule keeps proposals near 3 tokens on average and spends them better, raising tokens per target call. Where they are expensive (P3, @tab:k-arms-p3), it cuts proposals below 2 tokens and saves about a third of the drafter's steps, at slightly fewer tokens per call. Its saving on P3 is therefore about twice as large, and the bridge's effect is larger too because each removed drafter step weighs nearly 4 times as much. The full method is again cheapest, at two thirds of the baseline's cost.

#karms([The 7 configurations on pair P3], [Different tokenizers, 160M drafter, $c = 0.2315$, 54,075 generated tokens. The cheapest configuration is in bold.], (
  [B1 (fixed #box[$K = 3$])], [23.93%], [1.652], [98,032], [3.00], [0.0%], [1.025], [1.000],
  [T0: B1 + M1 + entropy rule], [23.48%], [1.546], [29,283], [1.03], [19.1%], [0.772], [0.754],
  [T2 (fixed #box[$K = 3$])], [40.48%], [2.081], [77,582], [2.98], [0.0%], [0.813], [0.793],
  [T2 + M1 (fixed #box[$K = 3$])], [37.84%], [2.034], [62,238], [2.97], [21.5%], [0.758], [0.740],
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

Matches of 2 tokens are also the most common, with a little under half of all cache hits with 3-token proposals and about six in ten with 8 (@tab:k-cache). When such a match leads to an 8-token proposal, only about one in six proposed tokens is accepted. In that case the drafter's own proposals in the same configuration are accepted far more often, so the full method's low overall acceptance in the tables above comes from its cache hits, a further reason to compare configurations by cost, not by acceptance.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 4pt, y: 4pt), columns: (auto, auto, 1fr, 1fr, 1fr), align: (left, left, right, right, right),
      table.header[*Pair*][*Cache proposes*][*Acceptance \ (2-token match)*][*Acceptance \ (8-token match)*][*Acceptance \ (drafter's own)*],
      [P1], [3 tokens], [32.94%], [68.86%], [34.51%],
      [], [8 tokens], [18.18%], [49.59%], [39.75%],
      [P2], [3 tokens], [30.19%], [66.44%], [28.64%],
      [], [8 tokens], [14.90%], [46.84%], [31.91%],
      [P3], [3 tokens], [29.78%], [66.26%], [37.59%],
      [], [8 tokens], [14.25%], [49.70%], [53.39%],
    )
    tnote[#items[LoRA drafter with the full bridge, set against the drafter's own proposals in the same configuration][Matches of 2 tokens are 43% to 48% of the cache hits with 3-token proposals and 59% to 63% with 8][Matches of 3 to 7 tokens are in @fig:cache-match]]
  },
  caption: [Acceptance of cache proposals, shortest and longest matches],
) <tab:k-cache>

In summary, the bridge lowers the LoRA drafter's cost on all 3 pairs, whether or not the tokenizers differ, and the full method is the cheapest configuration on each. Cache proposals resting on 2-token matches are the most common and the least accepted.

=== Final evaluation <sec:exp-heldout>

Every result since the live check comes from the validation prompts, which also selected the hyperparameters of the adapters and, for 80 of them, the thresholds of the stopping rules. This last experiment asks whether the gains persist on the test prompts, which selected nothing. Half of their code prompts come from HumanEval, a source that no adapter saw in training.

The adapters, the stopping rules with their thresholds and the step ratios are those of the earlier experiments, and they were fixed and recorded before the first test prompt was replayed. On each pair, the run first reproduced the validation counts of B1, T1 and T2. It then replayed 9 configurations once on the 400 test prompts, 100 per task: the 7 of @sec:exp-full, the output adapter, and the untrained drafter with the full bridge, the last two with a fixed draft length of 3.

This experiment adds 1 measure, a 95% confidence interval (@eq:interval) from a paired bootstrap. In each repetition, the prompts of every task are drawn again with replacement, the same draw is used for all configurations, and the quantity is recomputed from the pooled counts. The interval covers the choice of prompts. It does not cover a second training run, because each adapter was trained once.

#formula([$ I_95 (theta) = [thin q_(2.5), thin q_(97.5) thin] #h(3em) q_p = "percentile"_p (hat(theta)_1, dots, hat(theta)_J) $ <eq:interval>],
  ($theta$, [a quantity on the test prompts: an acceptance, a gain or a relative cost]),
  ($hat(theta)_j$, [the same quantity on the prompts drawn in repetition $j$]),
  ($J$, [number of repetitions, 10,000]),
  ($q_p$, [$p$-th percentile of the $J$ repeated values]),
  ($I_95 (theta)$, [95% confidence interval of $theta$]),
)

Both adapters raise acceptance on every pair again, and LoRA gains about 3 times as much as the output adapter (@tab:heldout-acceptance). The LoRA drafter's acceptance is within 0.6 points of its validation value on every pair. The untrained drafter does better on the test prompts than on the validation prompts, by 1.2 to 2.0 points, so LoRA's gain over it is smaller, by 1.7 to 2.3 points.

// A 95% confidence interval, smaller and grey, on the line under its estimate.
#let ci(body) = text(size: 0.82em, fill: luma(90), body)

#figure(
  {
  set text(size: 11pt)
  table(inset: (x: 5pt, y: 3.5pt), columns: (auto, auto, 1fr, 1fr, 1.35fr, 1fr), align: (left, left, right, right, right, right),
    table.header[*Pair*][*Drafter*][*Validation*][*Test*][*Gain (validation)*][*Gain (test)*],
    [P1], [B1], [24.90%], [26.12%], [–], [–],
    [], [T1], [29.66%], [29.85%], [+4.76], [+3.74 \ #ci[[3.31, 4.19]]],
    [], [T2], [38.73%], [38.14%], [+13.83], [+12.02 \ #ci[[11.24, 12.83]]],
    [P2], [B1], [18.63%], [20.40%], [–], [–],
    [], [T1], [23.38%], [24.34%], [+4.75], [+3.94 \ #ci[[3.60, 4.30]]],
    [], [T2], [31.46%], [31.52%], [+12.83], [+11.13 \ #ci[[10.55, 11.72]]],
    [P3], [B1], [23.93%], [25.88%], [–], [–],
    [], [T1], [30.19%], [30.94%], [+6.26], [+5.05 \ #ci[[4.64, 5.46]]],
    [], [T2], [40.48%], [40.13%], [+16.55], [+14.24 \ #ci[[13.51, 14.99]]],
  )
    tnote[#items[Simple text bridge, $K = 3$, 320 validation and 400 test prompts per pair][Gains are in pp over each pair's untrained drafter][In grey below each test gain: its 95% confidence interval, the range the gain would most likely fall in on a fresh set of prompts of the same kind][Example: +3.74 over #ci[[3.31, 4.19]] is a gain of about 3.7 points, most likely between 3.3 and 4.2, so clearly above 0]]
  },
  caption: [Acceptance on the validation and test prompts],
) <tab:heldout-acceptance>

The gains per task show where the two sets differ (@tab:heldout-tasks). On maths, instruction following, summarization and the MBPP code prompts, the sources that both sets share, LoRA's gain is within 1.5 points of its validation value on every pair, above it in some cases and below it in others. On HumanEval, which the validation set does not contain, LoRA also gains on every pair, but clearly less than on MBPP. The output adapter gains on every pair as well, but not on every task: on P1, its gains on instruction following (−0.19 points) and summarization (+0.17 points) are indistinguishable from zero.

The full method is again the cheapest configuration on every pair (@tab:heldout-cost). It costs 24.0% less than the untrained baseline on P1, 23.1% on P2 and 33.0% on P3, against 26.3%, 24.8% and 34.3% on the validation prompts. Both stopping rules lower the LoRA drafter's cost on every pair, by 3.7% to 10.5%, and stay within 0.005 of each other. The bridge lowers it too, with a fixed draft length and with the logistic rule. The training-free tier T0 keeps its full saving and recovers about half of the cheapest configuration's saving on P1 and P2 and three quarters on P3.

#figure(
  {
  table(inset: (x: 4pt, y: 3.5pt), columns: (auto, auto, 1fr, 1fr, 1.1fr, 1.1fr, 1.3fr), align: (left, left, right, right, right, right, right),
    table.header[*Pair*][*Prompts*][*Maths*][*Code \ (MBPP)*][*Code \ (HumanEval)*][*Instruction*][*Summarization*],
    [P1], [validation], [+14.93], [+20.24], [–], [+2.91], [+9.99],
    [], [test], [+15.43 \ #ci[[13.95, 16.96]]], [+20.76 \ #ci[[18.78, 22.93]]], [+10.95 \ #ci[[9.73, 12.19]]], [+2.83 \ #ci[[1.74, 4.08]]], [+11.48 \ #ci[[9.87, 13.09]]],
    [P2], [validation], [+17.94], [+16.66], [–], [+4.07], [+5.15],
    [], [test], [+17.69 \ #ci[[16.50, 18.90]]], [+16.45 \ #ci[[14.92, 18.02]]], [+9.27 \ #ci[[8.30, 10.22]]], [+3.98 \ #ci[[3.35, 4.66]]], [+5.32 \ #ci[[4.35, 6.30]]],
    [P3], [validation], [+23.64], [+22.68], [–], [+4.27], [+4.92],
    [], [test], [+22.31 \ #ci[[20.96, 23.70]]], [+22.22 \ #ci[[20.42, 24.16]]], [+13.83 \ #ci[[12.33, 15.29]]], [+4.16 \ #ci[[3.26, 5.13]]], [+5.27 \ #ci[[4.03, 6.47]]],
  )
    tnote[#items[Percentage points over the untrained drafter of the same pair][In grey below each test value: its 95% confidence interval, the range it would most likely fall in on a fresh set of prompts of the same kind][Example: +2.83 over #ci[[1.74, 4.08]] (P1, instruction) is a small gain, but most likely above 1.7 points, so not chance][80 validation prompts per task, 100 test prompts per task, 50 from each code source]]
  },
  caption: [LoRA's gain in acceptance per task on the validation and test prompts],
) <tab:heldout-tasks>

With the untrained drafter, which @sec:exp-bridge tested on P2 only, the bridge lowers the cost on all 3 pairs, by 6.8% on P1 and P2 and 9.5% on P3. It raises acceptance on P1 and P2 by 1.7 to 1.8 points, but not measurably on P3. One reading of @sec:exp-full does not carry over: the untrained baseline on P3, modeled there as slightly slower than the target alone (1.025 target steps per token), is level with it on the test prompts (0.994).

#figure(
  {
  show table.cell: set text(size: 10.5pt)
  table(inset: (x: 4pt, y: 3.5pt), columns: (5.1cm, 2.35cm, 1.3cm, 2.35cm, 1.3cm, 2.35cm, 1.25cm), align: (left, right, right, right, right, right, right),
    table.header[*Configuration*][*P1 \ (validation)*][*P1 \ (test)*][*P2 \ (validation)*][*P2 \ (test)*][*P3 \ (validation)*][*P3 \ (test)*],
    [B1 (fixed #box[$K = 3$])], [1.000], [1.000], [1.000], [1.000], [1.000], [1.000],
    [T1 (fixed #box[$K = 3$])], [0.931], [0.948], [0.929], [0.945], [0.914], [0.932],
    [B1 + M1 (fixed #box[$K = 3$])], [–], [0.932], [–], [0.932], [–], [0.905],
    [T0: B1 + M1 + entropy rule], [0.879], [0.875], [0.885], [0.881], [0.754], [0.753],
    [T2 (fixed #box[$K = 3$])], [0.814], [0.838], [0.820], [0.846], [0.793], [0.822],
    [T2 + M1 (fixed #box[$K = 3$])], [0.796], [0.816], [0.794], [0.814], [0.740], [0.757],
    [T2 + entropy rule], [0.776], [0.807], [0.788], [0.815], [0.708], [0.736],
    [T2 + logistic rule], [0.771], [0.801], [0.782], [0.809], [0.709], [0.737],
    [T2 + logistic rule + M1], [0.737], [*0.760*], [0.752], [*0.769*], [0.657], [*0.670*],
  )
    tnote[#items[Modeled cost relative to B1 on the same pair and prompts][The cheapest test value of each pair is in bold][The 95% confidence intervals of the test values reach at most 0.014 to either side][B1 + M1 was not replayed on all 320 validation prompts]]
  },
  caption: [Relative cost on the validation and test prompts],
) <tab:heldout-cost>

The counts behind the training-free tier's relative cost are in @tab:heldout-t0, set against the untrained baseline on the same test prompts. The acceptance of T0 moves by less than 3 points from that of B1 on every pair, while its drafter steps fall by more than half.

#figure(
  {
  set text(size: 11pt)
  table(inset: (x: 4pt, y: 3.5pt), columns: (auto, auto, 1.2fr, 1.15fr, 1.3fr, 1.1fr), align: (left, left, right, right, right, right),
    table.header[*Pair*][*Configuration*][*Acceptance*][*Tokens per call*][*Drafter steps*][*Relative cost*],
    [P1], [B1], [26.12%], [1.781], [101,552], [1.000],
    [], [T0], [26.27% (+0.15) \ #ci[[25.42, 27.15]]], [1.882 (+5.7%)], [47,049 (−53.7%)], [0.875 \ #ci[[0.862, 0.887]]],
    [P2], [B1], [20.40%], [1.556], [134,917], [1.000],
    [], [T0], [23.18% (+2.78) \ #ci[[22.54, 23.86]]], [1.589 (+2.1%)], [47,707 (−64.6%)], [0.881 \ #ci[[0.874, 0.888]]],
    [P3], [B1], [25.88%], [1.704], [123,184], [1.000],
    [], [T0], [24.17% (−1.71) \ #ci[[23.54, 24.84]]], [1.591 (−6.6%)], [36,180 (−70.6%)], [0.753 \ #ci[[0.746, 0.759]]],
  )
    tnote[#items[400 test prompts per pair, calls are target calls][T0 is B1 with the full bridge and the entropy rule][In round brackets after a T0 value: its change from B1, in pp for acceptance][In grey square brackets: the 95% confidence interval]]
  },
  caption: [The training-free tier against the untrained baseline on the test prompts],
) <tab:heldout-t0>

In summary, the gains found on the validation prompts persist on prompts that selected nothing: LoRA raises acceptance, the stopping rule and the bridge each lower the modeled cost, and the full method is the cheapest on every pair. LoRA's gain and the full method's saving are somewhat smaller than on the validation prompts, and the gain differs most on code, where the two sets draw on different sources. The test values are the final results of this thesis. They rest on 1 replay of 400 prompts per pair and on the same modeled cost as before.

== Discussion of results <sec:discussion>

The results of SpecAdapt are read here against the research question, which asked how much of the benefit of adaptive speculative decoding can be recovered by training-free or lightweight changes on the drafter's side. The values are those of the test prompts (@sec:exp-heldout) unless stated otherwise. Measured by acceptance, the training-free changes do not recover the gain, and a lightweight adapter does. The training-free tier T0 stays within 3 points of the untrained baseline on every pair (@tab:heldout-t0), while LoRA, with at most 3.4 million trained parameters, adds 11 to 14 points. How much more a fully trained drafter would gain was not tested. The output adapter, the lighter of the two, recovers about a third of LoRA's gain (@tab:heldout-acceptance), and the bridge raises only the untrained drafter's acceptance (@tab:m1-arms).

Measured by modeled cost, the training-free options do noticeably better. The share of the cheapest configuration's saving that the training-free tier T0 recovers (@eq:recovered) is about half on P1 and P2 and three quarters on P3, where T0 is even cheaper than the LoRA drafter with a fixed draft length of 3 (@tab:heldout-cost).

#formula([$ "share recovered" = (1 - rho_"T0") / (1 - rho_"best") $ <eq:recovered>],
  ($rho_"T0"$, [relative cost of the training-free tier T0]),
  ($rho_"best"$, [relative cost of the cheapest configuration of the same pair]),
)

T0 uses no training at all and gets there mainly by drafting less: its drafter steps drop by half or more, while its tokens per target call rise somewhat on P1, stay close to the baseline's on P2 and fall somewhat on P3 (@tab:heldout-t0). The two readings measure different things. Acceptance asks how often a draft token matches the target's prediction, which only training improves much. Modeled cost also asks how much drafting effort is spent, and that can be cut without training, by stopping early and by serving some rounds from the cache. The cost reading has the weaker footing, because it includes the time of B1’s simple text bridge but not that of M1’s caches and M3’s stopping rule (@sec:limitations).

Set against the work of @ch:background, and always on the quantity both report, the results sit in the range of comparable methods. On the validation prompts of the same-tokenizer pair, LoRA lifts the tokens per target call from 1.75 to 2.14, and the stopping rule to 2.27 (@tab:k-arms-p1), the level of the 2.28 tokens per step of the two-model baseline of Spec-Bench @specbench-leaderboard, whose drafter was trained for Vicuna. The stopping rule's 3.7% to 10.5% against a fixed length of 3 is in line with the 2% to 10% that the token rates of AdaEDL @agrawal2024adaedl show against the same baseline. The untrained baseline on P3, modeled as slightly slower than the target alone on the validation prompts and level with it on the test prompts, fits the warning of Timor et al. @timor2025heterogeneous about inaccurate drafters. Each work has its own models, prompts and hardware, so only the order of magnitude is comparable.

The closest work is OmniDraft @ramakrishnan2025omnidraft, which pairs the same 68M drafter with a Qwen target on the same 4 kinds of task. @tab:rw-omnidraft sets the acceptance rates of both works side by side. It is an indication and not a benchmark result, for two reasons.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 5pt, y: 4.5pt), columns: (1fr, auto, auto, auto, auto), align: (left, right, right, right, right),
      table.header[*Llama-68M → Qwen 7B*][*Maths*][*Code*][*Instruction*][*Summarization*],
      [OmniDraft before adaptation], [14%], [9%], [13%], [12%],
      [OmniDraft after adaptation], [37%], [26%], [20%], [22%],
      [SpecAdapt untrained (validation)], [22%], [16%], [18%], [17%],
      [SpecAdapt LoRA (validation)], [40%], [33%], [22%], [22%],
      [SpecAdapt untrained (test)], [24%], [18%], [20%], [17%],
      [SpecAdapt LoRA (test)], [42%], [31%], [24%], [22%],
    )
    tnote[#items[Acceptance in whole percent, the precision OmniDraft publishes][The target is Qwen2-7B for OmniDraft and Qwen2.5-7B for SpecAdapt (P2)][The setups are compared in @tab:rw-setup]]
  },
  caption: [Indicative comparison of acceptance with OmniDraft],
) <tab:rw-omnidraft>

The first is that OmniDraft could not be run here. Its code was not released with the paper, whose checklist states that the release awaits a legal review. Its rows are therefore the numbers printed in the paper, not measurements on this thesis's prompts and targets.

The second is that the two evaluations differ, and the one of this thesis is smaller (@tab:rw-setup). It has 1 run instead of 3 and fewer test prompts per task, and its validation rows rest on prompts that also helped to select the adapter's hyperparameters. The target version differs too, and the draft length may. It matters: in another experiment of the paper, acceptance falls from 46% at a draft length of 3 to 41% at 4.

#figure(
  {
    set text(size: 10.5pt)
    table(inset: (x: 5pt, y: 3.8pt), columns: (auto, 1fr, 1fr), align: left,
      table.header[*Setting*][*OmniDraft*][*SpecAdapt (P2)*],
      [Drafter], [Llama 68M], [Llama 68M],
      [Target], [Qwen2 7B], [Qwen2.5-7B],
      [Adaptation], [full fine-tuning while decoding], [LoRA, trained before decoding],
      [Decoding], [temperature 0.01], [greedy, replayed],
      [Draft length], [not stated], [3],
      [Acceptance], [averaged over rounds], [pooled over all proposed tokens],
      [Runs], [3], [1],
      [Test prompts per dataset], [#items[GSM8K: 200][MBPP and HumanEval: 228][Alpaca: 100][XSum: 100]], [#items[GSM8K: 100][MBPP: 50][HumanEval: 50][Alpaca: 100][XSum: 100]],
    )
    tnote[SpecAdapt also has 80 validation prompts per task, with code from MBPP alone. OmniDraft @ramakrishnan2025omnidraft as published.]
  },
  caption: [Evaluation setups of OmniDraft and SpecAdapt],
) <tab:rw-setup>

Within these limits, the result is promising. With training finished before decoding, LoRA reaches, on both sets of prompts, acceptance rates at or above the published ones of a drafter that is distilled online during decoding. Part of the difference comes from the setup, not the adapter, because the untrained drafter already starts higher here, at 17% to 24% on the test prompts against 9% to 14%. Whether the advantage holds can only be settled by running both methods on the same prompts, targets and draft lengths.

