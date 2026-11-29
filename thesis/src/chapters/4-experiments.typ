#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Experiments and results <ch:experiments>

This chapter first describes the experimental setup: the datasets (@sec:data), the oracle that stands in for the live target in every evaluation (@sec:oracle), the model pairs and the training of the adapters and stopping rules (@sec:training), and the measures (@sec:measures). @sec:results then reports the results and ends with the answer to the research question. @fig:pipeline gives the whole pipeline at a glance: the only step that runs the 7B target (blue) records its answers once, every later step runs the drafter alone (orange), and the test set is held back.

#figure(fig-pipeline, caption: [The experimental pipeline]) <fig:pipeline>

== Datasets <sec:data>

The prompts cover four kinds of task, so that the results are not tied to one style of text: grade-school maths word problems (GSM8K), programming (HumanEval and MBPP), general instructions (Alpaca) and one-sentence news summaries (XSum). Each dataset row is turned into a prompt in a fixed way (@tab:formats). The prompt is all the models see of a row: the reference answers that come with the datasets are never used, because the drafter is trained and scored on the target's own answers.

#figure(
  {
  table(columns: (auto, 1fr), align: left,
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

For every prompt, each target writes its greedy answer once, of at most 256 tokens, and that answer is what the drafters learn from and are scored against (@sec:oracle). The two Qwen pairs share one target and therefore the same answers: on the validation prompts, 54,075 answer tokens, against 46,349 for the shorter answers of Vicuna on P1. The prompts of each task are split into five sets with distinct jobs (@tab:splits). The training set teaches the adapters and the stopping rule, the validation set chooses between settings and is the set on which every result in this thesis is reported, the test set is held back untouched, and the smoke and development sets serve only for live checks and the early demonstration.

#figure(
  {
    set text(size: 11pt)
    // Explicit widths summing to the 16 cm text width: fractional columns wrapped "80 validation" mid-cell.
    table(inset: (x: 4pt, y: 6pt), columns: (4.4cm, 1.9cm, 2.55cm, 1.8cm, 2.55cm, 2.8cm), align: (left, center, center, center, center, center),
      table.header[*Task (source)*][*Training*][*Validation*][*Test*][*Smoke*][*Development*],
      [Maths (GSM8K)], [360 train], [80 train], [100 test], [10 train], [12 test],
      [Code (MBPP)], [360 train], [80 validation], [50 test], [10 prompt], [none],
      [Code (HumanEval)], [none], [none], [50 test], [none], [none],
      [Instruction (Alpaca)], [360], [80], [100], [10], [none],
      [Summarization (XSum)], [360 train], [80 train], [100 test], [10 validation], [none],
    )
    tnote[Prompts per task and set, with the dataset split they are drawn from. The code task takes its training, validation and smoke prompts from MBPP, and its test prompts from both sources. Within a source, the sets take disjoint slices of the deduplicated, shuffled rows. Alpaca has only a training split, so all its sets are disjoint slices of it.]
  },
  caption: [Prompt sets per task and their sources],
) <tab:splits>

The sets are built by a fixed, deterministic procedure. Exact duplicates are removed first. The test prompts are chosen next, and any other prompt too similar to a test prompt of the same task (a word-overlap Jaccard similarity of 0.8 or more) is discarded, so that near-copies of test questions cannot leak into training. The remaining prompts are shuffled with a fixed seed and sliced into the other sets, and the training job checks on loading that no prompt is in both the training and the validation set.

== The oracle: a static replay of the target <sec:oracle>

Every drafter in this thesis is evaluated against an _oracle_: the target's greedy answer to each prompt, recorded once and stored, which stands in for the live target when the drafter's guesses are checked. The oracle came out of the hardware available to the study. Draft training, every replay and the tests ran on a free NVIDIA T4 on Kaggle, with 16 GB of memory and a quota of 30 GPU-hours a week. The 7B targets in 16-bit precision ran only on rented A10 GPUs on Modal, under a hard spending cap of 25 US dollars. The early demonstration fitted a 4-bit target on the T4 (@tab:october), but running the target in every evaluation would have meant computing the same answers again for every drafter, setting and stopping rule. On the prompts of that demonstration, replaying the recorded answers instead of running the target cut the running time of the job on the T4 by about 90%.

Replay is possible because, in greedy speculative decoding, the target's answer never depends on the drafter (@sec:lit-spd): whatever the drafter proposes, the committed text is the target's own greedy answer. Each target therefore writes its answer to every prompt once, in 16-bit precision, and the answer is stored with everything needed to check later that nothing has changed: the model and tokenizer versions, the prompt's tokens, the software versions and the hardware. To evaluate a drafter, only the drafter is loaded. In each round its proposal is checked against the stored answer, the agreeing guesses and the next stored token are committed, and the next round starts. In @fig:oracle, the target (blue) runs once per prompt, the drafter and bridge (orange) are replayed as often as needed, and each replay produces only counts (green).

#figure(fig-oracle, caption: [Oracle record-then-replay]) <fig:oracle>

The oracle is static: the stored answers never change, whatever drafter is replayed against them. The output of every replay is therefore the stored answer itself, and the replay stops with an error if it ever is not. Only the counts of proposed and accepted tokens differ between drafters, which is what is being measured, and every drafter is judged on the very same answers. Anything on the drafter's side, such as its weights, the bridge, the number of guesses or the stopping rule, can be changed and replayed without running the target again. A new target, a changed prompt or a longer answer limit needs a new recording, and the replay refuses a recording whose stored versions or prompt tokens do not match the current setup.

Being static also sets the oracle's limits. It counts tokens and times nothing, so speed-ups need live runs, and these are kept apart from replay results. It covers greedy decoding only, since a sampled answer would change from run to run. And because a replay reproduces the stored answer by construction, it cannot show that a live target would write the same text. Whether replay measures what a live run would was checked on live runs with the real target, as reported in @sec:res-baseline.

== Model pairs and training <sec:training>

Three drafter and target pairs are studied (@tab:pairs), chosen so that each comparison changes one thing. P1 and P2 use the same drafter with two targets, one sharing its tokenizer and one not. P2 and P4 use the same target with two drafter sizes. The drafters are the 68M and 160M Llama-style models used in earlier speculative decoding work, and the targets are Vicuna-7B v1.5 and Qwen2.5-7B-Instruct. P2, the cross-tokenizer pair with the smaller drafter, is the primary pair: it was run first, and the bridge experiment of @sec:m1-combo was run on it alone.

#figure(
  {
  table(columns: (auto, 1.6fr, 1fr, 1fr), align: left,
    table.header[*Pair*][*Drafter → target*][*Purpose*][*State*],
    [P1], [Llama-68M → Vicuna-7B v1.5], [same tokenizer, control], [trained and evaluated],
    [P2], [Llama-68M → Qwen2.5-7B-Instruct], [different tokenizers, primary], [trained and evaluated],
    [P4], [Llama-160M → Qwen2.5-7B-Instruct], [larger drafter], [trained and evaluated],
  )
    tnote[Exact model revisions are pinned in the project repository @specadapt-repo.]
  },
  caption: [Drafter and target pairs],
) <tab:pairs>

Each adapter was trained on every pair with the same small grid of settings, and the best setting was chosen by _top-1 agreement_: the drafter is fed the target's validation answers one token at a time, and the score is how often its first choice is the target's actual next token (@eq:top1). This is a quick, direct measure of the skill acceptance depends on. The chosen adapter was then folded into the drafter and replayed on the same validation prompts.

#formula([$ "top-1 agreement" = M / T $ <eq:top1>],
  ($M$, [answer tokens the drafter ranks first, given the correct text before]),
  ($T$, [tokens in the target's recorded answers]),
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

@tab:adapters gives the size of the selected adapters. On the 68M drafter the two adapters have almost the same number of trainable parameters. The 160M drafter's LoRA adapter is about six times larger than its output adapter. The largest change in the drafter's outputs caused by folding was far below the tolerance at which the job stops.

#figure(
  {
  table(columns: (1fr, 1fr, 1fr), align: (left, left, left),
    table.header[][*T1, output adapter*][*T2, LoRA*],
    [Where it acts], [final output layer only], [all seven linear projections in every block],
    [Rank], [8 or 16 (selected: 16)], [16],
    [Trainable parameters, 68M drafter (P1, P2)], [556,288], [565,248],
    [Trainable parameters, 160M drafter (P4)], [556,288], [3,391,488],
    [Largest output change when folded, P1], [$3.9 times 10^(-5)$], [$4.1 times 10^(-5)$],
    [Largest output change when folded, P2], [$3.8 times 10^(-5)$], [$4.2 times 10^(-5)$],
    [Largest output change when folded, P4], [$2.9 times 10^(-5)$], [$1.4 times 10^(-4)$],
  )
    tnote[Parameter counts are from the saved adapter weights. The folding check stops a run if the change reaches $10^(-3)$.]
  },
  caption: [The two alignment adapters and their selected settings],
) <tab:adapters>

The whole training and replay job, three replays of the validation set and the training behind all twelve candidates, took about 22 minutes on P1, 30 on P2 and 97 on P4, on one free T4 GPU, without the 7B target. These are development times, not decoding speeds. One consequence of the protocol should be stated plainly: the same validation prompts choose the setting and report the result, which may make the reported numbers somewhat optimistic. The test prompts were set aside for this reason and no training or selection step has seen them.

The stopping rules are evaluated by one job per pair, which runs five stages in order. It first replays the untrained and the LoRA drafter with three guesses on all 320 validation prompts and stops unless both reproduce the training run's counts. All three pairs passed, the untrained drafter exactly and the LoRA drafter with no gap at the precision reported. It then collects labels by replaying the LoRA drafter alone with eight guesses on 720 training prompts and on the validation prompts, and fits the logistic rule on the training labels only.

From the eight-guess validation replay, the job next computes a _ceiling_: the cost the drafter would have reached had every round stopped right after its first rejected guess. No real rule can do this, since it needs to know the rejection in advance, so it serves as a bound. Each rule is then tried with five thresholds, at the 10th, 30th, 50th, 70th and 90th percentiles of its own signal on the training labels, on an 80-prompt validation subset, and the threshold with the lowest modeled cost is kept. For the untrained drafter in T0, the entropy thresholds come from its own labels on 80 training prompts. Finally, seven configurations are replayed on all 320 validation prompts with the chosen thresholds.

Thresholds are chosen by modeled cost and never by acceptance, because acceptance rewards a rule that always stops after one token. Two further consequences should be stated. The 80 prompts that choose the threshold are among the 320 on which the results are reported. And the rule is fitted on prompts the drafter was trained on, where its guesses are accepted more often than on new prompts, a gap that @tab:k-auc measures.

== Measures <sec:measures>

The measures are those of @sec:lit-spd: acceptance (@eq:acceptance), tokens per target call and modeled cost per token (@eq:cost). Counts are added up over all prompts before dividing, so long answers weigh more than short ones. The step ratio $c$ was measured on live runs for each pair (@tab:stage1): 0.0575 for P1, 0.0623 for P2 and 0.2315 for P4. Acceptance alone can mislead when configurations propose different numbers of tokens, since a rule that proposes very short runs scores a high acceptance and a cache that proposes eight tokens at a time a low one. Configurations with different draft lengths are therefore compared by tokens per target call and modeled cost.

Three supporting measures describe adaptive draft length. The _mean draft length_ is the number of drafted tokens divided by the number of rounds in which the drafter was called. The _share of rounds served by the cache_ is the fraction of rounds whose proposal came from the continuation cache. The _AUC_ of a stopping rule measures how well its signal ranks accepted guesses above rejected ones, from 0.5 for chance to 1 for a perfect ranking.

The study was designed to run on modest, mostly free resources. Only the recording of the targets' answers used paid GPUs, in 16-bit precision with greedy answers of at most 256 tokens, at a recorded cost of 3.52 US dollars, and everything else ran on the free T4. Every model, dataset and software package is pinned to an exact version, every result records the code version and the hardware it ran on, and the automated test suite, 105 tests by the end, passed in full before the last experiments. The code, the run register, the environment, the full sweeps and per-task tables, and the scripts behind every figure are in the project repository @specadapt-repo.

== Results <sec:results>

Unless stated otherwise, every number in this section is an oracle replay on the 320 validation prompts of a pair, with greedy decoding, three guesses per round and answers of up to 256 tokens. None is a test-set result and none is a measured speed. Within a pair, every configuration produced exactly the same answers, so counts can be compared directly.

=== Replay validity and the untrained baseline <sec:res-baseline>

Before any training, all three pairs were run live, with the real target, on the 40 smoke prompts (@tab:stage1). This confirmed that the untrained drafters are usable, measured how expensive a drafter step is compared with a target step, and showed whether speculative decoding reproduces the target's own answers in practice. A drafter step is cheap on all three pairs, and markedly cheaper for the 68M drafter than for the 160M one. The targets themselves wrote about 28 tokens per second when answering one prompt at a time on this GPU.

#figure(
  {
  table(columns: (auto, 1.2fr, 1fr, 1.2fr), align: (left, right, right, right),
    table.header[*Pair*][*Live acceptance, untrained drafter*][*Drafter step ÷ target step*][*Prompts whose answer matched the target alone*],
    [P1], [25.19% (2,582 / 10,250)], [0.058], [39 / 40],
    [P2], [20.20% (2,454 / 12,146)], [0.062], [34 / 40],
    [P4], [26.35% (2,878 / 10,921)], [0.231], [36 / 40],
  )
    tnote[16-bit targets on an NVIDIA A10, three guesses per round. The step ratio includes the bridge's time.]
  },
  caption: [Live check on 40 smoke prompts],
) <tab:stage1>

A few prompts per pair ended with a different answer from the target alone (last column of @tab:stage1), short of the project's requirement of agreement on at least 99% of prompts for the later live evaluation. The same prompts were then replayed against the recorded answers, and the project log records that replay acceptance agreed with live acceptance to within half a percentage point on all three pairs, the tolerance set in advance. This is the evidence that replay measures what a live run would.

Without any adaptation, about one in four proposals is accepted on P1 and P4, and fewer than one in five on P2 (@tab:b1-task). P2, the pair with the small drafter and a different tokenizer, is the lowest overall and on every task, and code is the hardest task on all three pairs. P1 is not directly comparable token for token with the other two, because its target writes different and shorter answers (46,349 generated tokens against 54,075).

#figure(
  {
    set text(size: 11pt)
    table(columns: (auto, 1fr, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right, right),
      table.header[*Pair*][*All tasks*][*Maths*][*Code*][*Instruction*][*Summarization*],
      [P1], [24.90% \ (19,817 / 79,588)], [28.40% \ (5,155 / 18,152)], [19.37% \ (6,454 / 33,313)], [30.76% \ (4,667 / 15,174)], [27.35% \ (3,541 / 12,949)],
      [P2], [18.63% \ (18,316 / 98,317)], [21.91% \ (7,000 / 31,948)], [16.25% \ (6,006 / 36,951)], [18.33% \ (4,118 / 22,468)], [17.15% \ (1,192 / 6,950)],
      [P4], [23.93% \ (21,411 / 89,483)], [27.40% \ (8,001 / 29,205)], [21.15% \ (7,123 / 33,685)], [24.23% \ (4,896 / 20,205)], [21.78% \ (1,391 / 6,388)],
    )
    tnote[80 validation prompts per task. Cells give acceptance and accepted / proposed tokens.]
  },
  caption: [Untrained drafters (B1) per task on the three pairs],
) <tab:b1-task>

Before the current pipeline existed, the bridge was demonstrated in a smaller and different setup, which is reported apart because nearly everything differs: 12 maths test prompts, a 4-bit target, a T4 GPU, answers of at most 128 tokens and a seed cache built from 16 training questions (@tab:october). Both modes ran with the live target, so this is the only experiment with a measured speed. The full bridge raised acceptance, with a paired 95% bootstrap confidence interval for the gain of 0.73 to 3.15 percentage points, generation became about 5% faster, and every answer matched the target's own. The bridge itself took a large fraction of a draft step's time. Two replays on the same prompts, with answers of up to 512 tokens, reproduced every one of the 3,423 recorded target tokens, with replay acceptance (27.89%) almost identical to live acceptance (27.87%).

#figure(
  {
  table(columns: (1.4fr, 1fr, 1fr), align: (left, right, right),
    table.header[*Measure*][*Simple bridge*][*Full bridge with seed cache*],
    [Accepted / proposed], [580 / 2,651], [623 / 2,615],
    [Acceptance], [21.88%], [23.82%],
    [Generation speed], [8.94 tokens per second], [9.36 tokens per second],
    [Rounds served by cache], [0], [317],
    [Bridge time as a share of one draft step], [41%], [28%],
    [Answers identical to the target alone], [12 / 12], [12 / 12],
  )
    tnote[Pair P2: 12 maths test prompts, 4-bit target, live decoding on a T4, three guesses per round, at most 128 tokens.]
  },
  caption: [Early demonstration of the bridge (October setup)],
) <tab:october>

=== Logit alignment <sec:alignment>

Both adapters raise acceptance on every pair, and LoRA raises it between two and a half and three times as much as the output adapter (@tab:alignment-headline). In @fig:acceptance-pairs the LoRA bars (blue) stand well above the untrained drafter (orange) and the output adapter (green) on every pair, and the callout above each gives LoRA's gain.

#figure(
  image("../../figures/acceptance_pairs.svg", width: 100%),
  caption: [Acceptance of the three drafters on the three pairs],
) <fig:acceptance-pairs>

With LoRA, P1 and P4 end close to two in five accepted proposals and P2 close to one in three. @tab:alignment-headline gives the counts behind the bars. Since every replay produces the same answers, a drafter that is right more often also proposes fewer tokens in total, which is why the proposed counts fall from the untrained drafter to LoRA on every pair.

#figure(
  {
  table(columns: (auto, auto, 1fr, auto, auto), align: (left, left, right, right, right),
    table.header[*Pair*][*Drafter*][*Accepted / proposed*][*Acceptance*][*Gain*],
    [P1], [B1], [19,817 / 79,588], [24.90%], [–],
    [], [T1], [21,614 / 72,883], [29.66%], [+4.76 pp],
    [], [T2], [24,732 / 63,853], [38.73%], [+13.83 pp],
    [P2], [B1], [18,316 / 98,317], [18.63%], [–],
    [], [T1], [20,836 / 89,120], [23.38%], [+4.75 pp],
    [], [T2], [24,772 / 78,735], [31.46%], [+12.83 pp],
    [P4], [B1], [21,411 / 89,483], [23.93%], [–],
    [], [T1], [24,186 / 80,124], [30.19%], [+6.26 pp],
    [], [T2], [28,167 / 69,590], [40.48%], [+16.55 pp],
  )
    tnote[Simple text bridge. Gains are in percentage points (pp) over the untrained drafter of the same pair. Selected settings on every pair: LoRA at rank 16, learning rate $10^(-3)$, 4 epochs, and the output adapter at rank 16, learning rate $10^(-2)$, 2 epochs.]
  },
  caption: [Acceptance of the two adapters on the three pairs],
) <tab:alignment-headline>

The improvement holds on every task, but its size varies a great deal. On pair P2, both adapters improve maths and code far more than instruction following and summarization, as the callout in @fig:acceptance-task marks, and the labels above the LoRA bars give its gain per task.

#figure(
  image("../../figures/acceptance_per_task.svg", width: 100%),
  caption: [Acceptance per task on pair P2],
) <fig:acceptance-task>

The same holds on P4, the other pair with the Qwen target (@tab:gains). On P1, with the Vicuna target, the gains are spread more evenly: code gains most, and summarization also gains about ten points with LoRA. Instruction following gains least with LoRA on every pair. Why the tasks differ, and why the pattern changes with the target, was not tested.

#figure(
  {
  table(columns: (auto, 1fr, auto, auto, auto, auto), align: (left, left, right, right, right, right),
    table.header[*Pair*][*Adapter*][*Maths*][*Code*][*Instruction*][*Summarization*],
    [P1], [T1, output adapter], [+4.88], [+8.24], [+0.36], [+0.44],
    [], [T2, LoRA], [+14.93], [+20.24], [+2.91], [+9.99],
    [P2], [T1, output adapter], [+7.32], [+5.97], [+0.85], [+1.15],
    [], [T2, LoRA], [+17.94], [+16.66], [+4.07], [+5.15],
    [P4], [T1, output adapter], [+9.13], [+8.45], [+1.23], [+0.47],
    [], [T2, LoRA], [+23.64], [+22.68], [+4.27], [+4.92],
  )
    tnote[Percentage points over the untrained drafter of the same pair, 80 validation prompts per task.]
  },
  caption: [Gain in acceptance per task over the untrained drafter],
) <tab:gains>

The selection sweep is regular on every pair (@fig:top1 shows P2, with LoRA in blue and the output adapter in green). For LoRA, every increase in learning rate helped, and so did training longer. For the output adapter, a higher learning rate also helped at both ranks, and rank 16 was ahead of rank 8 throughout. LoRA's weakest setting still imitated the target better than the output adapter's best. The chosen setting, marked by the arrow, used the largest learning rate tried for both adapters on all three pairs, so the search never found the point where a larger value starts to hurt, and the LoRA results are the best of the settings tried rather than the best achievable.

#figure(
  image("../../figures/top1_sweep.svg", width: 100%),
  caption: [Top-1 agreement of every candidate setting on pair P2],
) <fig:top1>

On every pair, the adapter that imitates the target better under teacher forcing also has the higher acceptance in replay (@tab:alignment-headline). This supports top-1 agreement as a cheap stand-in for acceptance when choosing settings, although with two adapters on three pairs it is a consistent pattern rather than a demonstrated correlation. P4 starts from a higher acceptance than P2 and gains more from training, but it also differs in adapter size and batch size (@tab:adapters, @tab:training), so the runs cannot attribute the difference to the drafter's size alone.

=== Vocabulary bridge with the trained drafter <sec:m1-combo>

To see whether the bridge and the trained drafter help in the same way, four combinations were replayed on 80 validation prompts of pair P2, the first 20 of each task: the untrained and the LoRA drafter, each with the simple text bridge and with the full bridge and its caches, without a seed cache (@tab:m1-arms). All four produced exactly the same 14,976 tokens, so their counts can be compared directly.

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

The two drafters respond differently. With the untrained drafter, the bridge helps on both fronts: more proposals are accepted, each target call writes a few more tokens, and the drafter is called noticeably less often, because almost a fifth of the rounds are answered from the cache. @fig:m1-arms shows the two columns that tell the drafters apart, with the untrained drafter in orange, the LoRA drafter in blue and the full bridge hatched.

#figure(
  image("../../figures/m1_arms.svg", width: 100%),
  caption: [Tokens per target call and drafter steps with and without the bridge],
) <fig:m1-arms>

With the LoRA drafter, the cache answers a similar share of rounds and the drafter is again called about a fifth less often, but the tokens per target call do not move, as the bracket in @fig:m1-arms(a) marks, while the arrows in (b) show the cut in drafter steps for both drafters. Here the bridge saves drafter work without saving target work. In both cases the modeled cost goes down with the bridge, but training the drafter lowers it considerably more. The LoRA half of this result was confirmed later on all 320 prompts (@tab:k-arms-p2).

One reading of these counts, offered as a hypothesis, is that a trained drafter and the cache compete for the same easy tokens. An untrained drafter does not know the numbers and names already seen in the prompt, so the cache adds accepted tokens. A drafter trained to imitate the target gets most of them right on its own, and the cache then mostly replaces a guess the drafter would also have got right, so the saving moves from the expensive target to the cheap drafter. This was not tested directly, for example by checking which tokens each source gets right. The experiment covers 80 prompts, without a confidence interval.

=== Adaptive draft length and the full method <sec:adaptive>

Both stopping rules rank accepted guesses above rejected ones far better than chance on every pair, with validation AUCs between 0.82 and 0.85 (@tab:k-auc). The logistic rule, which uses all three signals, is ahead of entropy alone by at most 0.01. The drafter also looks better on the prompts it was trained on: the share of accepted guesses among the labels is higher on the training prompts by 3 to 4 percentage points on P1 and P2 and by 10 on P4.

#figure(
  {
    set text(size: 11pt)
    table(columns: (auto, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right),
      table.header[*Pair*][*Labelled guesses, training / validation*][*Share accepted, training / validation*][*Logistic AUC, training / validation*][*Entropy AUC, training / validation*],
      [P1], [106,321 / 45,320], [64.60% / 60.85%], [0.855 / 0.842], [0.843 / 0.832],
      [P2], [128,996 / 56,872], [59.05% / 55.85%], [0.844 / 0.831], [0.834 / 0.823],
      [P4], [129,830 / 57,342], [75.34% / 65.34%], [0.874 / 0.849], [0.865 / 0.847],
    )
    tnote[LoRA drafter, eight guesses per round, 720 training and 320 validation prompts per pair.]
  },
  caption: [Labels and AUC of the two stopping rules],
) <tab:k-auc>

@fig:k-arms shows the modeled cost of the seven configurations on each pair, and @tab:k-arms-p1, @tab:k-arms-p2 and @tab:k-arms-p4 give the measures behind it. The figure is read from top to bottom along the ladder of @tab:tiers. Orange bars use the untrained drafter, blue bars the LoRA drafter, hatched bars the bridge, and the green outline marks the cheapest configuration of each pair. On P4 the orange bar of the untrained baseline crosses the dashed line, so that configuration is modeled as slower than the target alone.

#figure(
  image("../../figures/k_arms_cost.svg", width: 100%),
  caption: [Modeled cost per token of the seven configurations on each pair],
) <fig:k-arms>

#let karms(caption, note, rows) = figure(
  {
    set text(size: 10pt)
    table(inset: (x: 4pt, y: 4pt), columns: (4.3cm,) + (1.67cm,) * 7,
      align: (left, right, right, right, right, right, right, right),
      table.header[*Configuration*][*Accept.*][*Tokens per call*][*Drafter steps*][*Mean draft length*][*Cache rounds*][*Modeled cost*][*Relative to B1*],
      ..rows,
    )
    tnote[#note Tokens per call are per target call, and cache rounds are the share of rounds served by the continuation cache.]
  },
  caption: caption,
)

*A stopping rule lowers the LoRA drafter's cost on every pair.* Compared with three fixed guesses, the logistic rule lowers the modeled cost by 5.4% on P1, 4.5% on P2 and 10.6% on P4, and the entropy rule by 4.7%, 3.8% and 10.7%. The two rules end almost level, within 0.005 of each other on every pair, so for the signals tried here the plain entropy carries most of the information. On P1, the pair that shares a tokenizer, the LoRA drafter with the logistic rule alone is the cheapest configuration (@tab:k-arms-p1).

#karms([The seven configurations on pair P1], [Same tokenizer, 68M drafter, $c = 0.0575$, 46,349 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [24.90%], [1.745], [79,689], [3.00], [0.0%], [0.672], [1.000],
  [T0: B1 + M1 + entropy rule], [22.50%], [1.742], [37,609], [1.86], [23.5%], [0.621], [0.924],
  [T2, fixed #box[$K = 3$]], [38.73%], [2.140], [64,487], [2.95], [0.0%], [0.547], [0.814],
  [T2 + M1, fixed #box[$K = 3$]], [31.80%], [1.939], [51,110], [2.95], [27.9%], [0.579], [0.862],
  [T2 + entropy rule], [41.32%], [2.256], [63,318], [3.06], [0.0%], [0.522], [0.776],
  [T2 + logistic rule], [42.16%], [2.270], [62,268], [3.02], [0.0%], [*0.518*], [*0.771*],
  [T2 + logistic rule + M1], [26.80%], [2.082], [48,356], [2.82], [23.2%], [0.540], [0.804],
)) <tab:k-arms-p1>

*The bridge helps only where the tokenizers differ.* On P1 the bridge raises the cost both with three fixed guesses and with the logistic rule and lowers the tokens per target call, while more than a quarter of the rounds are served by the cache. One hypothesis is that a pair sharing a tokenizer has no translation problem to solve, so the cache only displaces good proposals from the trained drafter. The bridge was not tuned for P1, and the result is reported as found. On P2 (@tab:k-arms-p2) the bridge lowers the cost in both cases, and the full method is the cheapest configuration, at three quarters of the untrained baseline's cost.

#karms([The seven configurations on pair P2], [Different tokenizers, 68M drafter, $c = 0.0623$, 54,075 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [18.63%], [1.510], [107,338], [3.00], [0.0%], [0.786], [1.000],
  [T0: B1 + M1 + entropy rule], [22.05%], [1.534], [37,669], [1.30], [17.8%], [0.695], [0.885],
  [T2, fixed #box[$K = 3$]], [31.46%], [1.841], [87,607], [2.97], [0.0%], [0.644], [0.820],
  [T2 + M1, fixed #box[$K = 3$]], [30.79%], [1.841], [69,865], [2.97], [20.2%], [0.624], [0.794],
  [T2 + entropy rule], [32.35%], [1.937], [89,650], [3.20], [0.0%], [0.620], [0.788],
  [T2 + logistic rule], [33.36%], [1.947], [87,887], [3.15], [0.0%], [0.615], [0.782],
  [T2 + logistic rule + M1], [26.98%], [1.950], [67,779], [2.93], [17.0%], [*0.591*], [*0.752*],
)) <tab:k-arms-p2>

*The rule adapts to the cost of a drafter step.* Where drafter steps are cheap (P1, P2), the chosen rule keeps proposals at about three tokens on average and spends them better, so each target call yields more tokens. Where they are expensive (P4, @tab:k-arms-p4), it cuts proposals to fewer than two tokens and saves about a third of the drafter's steps, at the price of slightly fewer tokens per target call. Its saving on P4 is therefore about twice that on the other pairs, and the bridge's effect is larger too, since every drafter step it removes weighs almost four times as much. The full method is again the cheapest, at two thirds of the baseline's cost.

#karms([The seven configurations on pair P4], [Different tokenizers, 160M drafter, $c = 0.2315$, 54,075 generated tokens. The cheapest configuration is in bold.], (
  [B1, fixed #box[$K = 3$]], [23.93%], [1.652], [98,032], [3.00], [0.0%], [1.025], [1.000],
  [T0: B1 + M1 + entropy rule], [23.48%], [1.546], [29,283], [1.03], [19.1%], [0.772], [0.754],
  [T2, fixed #box[$K = 3$]], [40.48%], [2.081], [77,582], [2.98], [0.0%], [0.813], [0.793],
  [T2 + M1, fixed #box[$K = 3$]], [37.84%], [2.034], [62,238], [2.97], [21.5%], [0.758], [0.740],
  [T2 + entropy rule], [56.02%], [1.973], [51,081], [1.86], [0.0%], [0.725], [0.708],
  [T2 + logistic rule], [56.09%], [1.967], [51,000], [1.85], [0.0%], [0.727], [0.709],
  [T2 + logistic rule + M1], [34.81%], [1.971], [38,779], [1.74], [18.8%], [*0.673*], [*0.657*],
)) <tab:k-arms-p4>


The ceiling of @sec:training sets the rule's saving in proportion (@tab:k-ceiling). The rule closes about a third of the gap between three fixed guesses and the ceiling on P1 and P2, and about half of it on P4. The ceiling knows the first rejection in advance and cannot be reached, so the true room for improvement is smaller than this gap, by an unknown amount. The same replays show that always drafting eight tokens is worse than drafting three on every pair.

#figure(
  {
  table(columns: (auto, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr), align: (left, right, right, right, right, right, right),
    table.header[*Pair*][*Eight fixed guesses*][*Three fixed guesses*][*Logistic rule*][*Ceiling*][*Cut by the rule*][*Cut at the ceiling*],
    [P1], [0.587], [0.547], [0.518], [0.463], [5.4%], [15.4%],
    [P2], [0.719], [0.644], [0.615], [0.549], [4.5%], [14.7%],
    [P4], [1.119], [0.813], [0.727], [0.644], [10.6%], [20.7%],
  )
    tnote[Modeled cost per token of the LoRA drafter without the bridge. The cuts are relative to three fixed guesses. The ceiling keeps the rounds of the eight-guess replay and assumes the first rejection is known in advance, so it is a bound.]
  },
  caption: [Modeled cost of the LoRA drafter against the ceiling],
) <tab:k-ceiling>

With a stopping rule, a cache hit may propose up to eight tokens instead of three. @fig:cache-match plots, for each pair (P1 blue, P2 orange, P4 green), how often the cache's proposed tokens were accepted against the length of the matched ending, with three-token proposals in (a) and up to eight in (b). Acceptance is highest for the longest matches on every pair, and two-token matches are the least reliable, as the callout in @fig:cache-match(b) marks.

#figure(
  image("../../figures/cache_match.svg", width: 100%),
  caption: [Acceptance of cache proposals by the length of the matched ending],
) <fig:cache-match>

Two-token matches are also the most common: they make up about half of all cache rounds with three-token proposals and about six in ten with eight (@tab:k-cache). When such a match leads to an eight-token proposal, only about one in six of the proposed tokens is accepted. The drafter's own proposals are accepted far more often, so the full method's low overall acceptance in the tables above comes from its cache rounds, a further reason to compare configurations by cost rather than by acceptance.

#figure(
  {
    set text(size: 11pt)
    table(columns: (auto, 1.2fr, 1fr, 1fr, 1fr), align: (left, left, right, right, right),
      table.header[*Pair*][*Cache proposes*][*Two-token match: rounds, accepted*][*Eight-token match: accepted*][*Drafter rounds: accepted*],
      [P1], [3 tokens], [3,331, 31.78%], [68.30%], [27.49%],
      [], [8 tokens], [3,344, 17.23%], [48.70%], [30.93%],
      [P2], [3 tokens], [2,875, 30.19%], [66.44%], [28.64%],
      [], [8 tokens], [2,951, 14.90%], [46.84%], [31.91%],
      [P4], [3 tokens], [2,575, 29.78%], [66.26%], [37.59%],
      [], [8 tokens], [3,095, 14.25%], [49.70%], [53.39%],
    )
    tnote[LoRA drafter with the full bridge, set against the drafter's own proposals in the same configuration. Matches of three to seven tokens are in @fig:cache-match.]
  },
  caption: [Acceptance of cache proposals, shortest and longest matches],
) <tab:k-cache>

=== Answer to the research question <sec:answer>

The research question asked how much of the benefit of adaptive speculative decoding can be recovered by training-free or very lightweight changes on the drafter's side. Measured by acceptance, the answer is less than hoped. LoRA, a light adapter but a gradient-trained one, does most of the work on every pair. The output adapter, the lighter of the two, recovers about a third of LoRA's gain (@tab:alignment-headline), and the training-free bridge adds a small improvement only to an untrained drafter (@tab:m1-arms).

Measured by modeled cost, the training-free options do noticeably better. T0, which uses no training at all, recovers about a third of the best configuration's saving on P1, a little under half on P2 and about seven tenths on P4, where it is even cheaper than the LoRA drafter with three fixed guesses (@fig:k-arms). It gets there mainly by drafting less: its tokens per target call stay close to the baseline's, while its drafter steps drop by half or more. The two readings measure different things. Acceptance asks how often the drafter is right, which only training improves much. Modeled cost also asks how much drafting effort is spent, and that can be cut without training, by stopping early and by answering some rounds from the cache. The cost reading has the weaker footing, because it leaves out the time spent in the bridge, the caches and the rule (@sec:limitations).

Set against the work of @ch:background, and always on the quantity both report, the results sit in the range of comparable methods. On the same-tokenizer pair, LoRA lifts the tokens per target call from 1.75 to 2.14, and the stopping rule to 2.27 (@tab:k-arms-p1), the level of the 2.28 tokens per step of Spec-Bench's two-model baseline, whose drafter was trained for Vicuna @specbench-leaderboard. With a Qwen target and the same 68M drafter, LoRA's acceptance is in the same range as OmniDraft's after online adaptation (@tab:rw-omnidraft). The stopping rule's 3.8% to 10.7% against a fixed length of three is in line with the 2% to 10% that AdaEDL's token rates show against the same baseline @agrawal2024adaedl. And the untrained baseline on P4, modeled as slower than the target alone, matches the warning of Timor et al. that a string-level bridge with an unaligned drafter can lose to plain decoding @timor2025heterogeneous. All of these comparisons set validation replay against other papers' own settings, so none of them is a matched run.
