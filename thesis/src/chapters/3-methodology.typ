#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Methodology <ch:method>

== Overview and configurations <sec:tiers>

SpecAdapt works entirely on the drafter's side of speculative decoding and leaves the target untouched. It has three modules, each aimed at one reason why a mismatched drafter is rejected. The vocabulary bridge (M1) deals with pairs whose tokenizers differ: it translates the drafter's guesses into target tokens, remembers translations it has already made, and proposes tokens from a cache when the text so far makes the continuation predictable. Logit alignment (M2) deals with a drafter that would simply write something else: it trains a small adapter so that the drafter's first choices agree with the target's more often, then folds the adapter into the drafter. Adaptive draft length (M3) deals with the fixed number of guesses per round: after each guessed token it decides whether the drafter is confident enough to guess another.

@fig:system shows how the modules fit into one round. A cache hit (green, top right) skips the drafter. Otherwise the drafter (orange) guesses, either a fixed number of tokens or until the stopping rule ends the round, and its guesses are translated, through a stored translation (green) when the same guess was seen in the same context. Whatever its source, every proposal is checked by the target (blue) in one pass, so the output is always the target's own (@sec:lit-spd). The drafter reads the plain prompt, a blank line and the committed answer, which is decoded from the target's tokens and re-encoded with the drafter's tokenizer in every round, while the target reads the prompt in its own chat template.

#figure(fig-round-flow, caption: [One SpecAdapt round]) <fig:system>

The experiments compare a ladder of configurations (@tab:tiers). Each rung adds one ingredient to the untrained baseline, so the effect of each can be read off separately. T0 is the training-free tier. It uses only the bridge and the entropy rule, neither of which is trained, and it is the configuration that answers the "training-free" half of the research question.

#figure(
  {
  table(columns: (auto, 1fr), align: (left, left),
    table.header[*Run*][*What it is*],
    [B0], [The target alone, one token per forward pass. The reference for speed and for the correct output.],
    [B1], [Plain speculative decoding with the untrained drafter and three guesses per round, with the simple text bridge for pairs with different tokenizers.],
    [B1 + M1], [As B1, with the full vocabulary bridge and its caches.],
    [T0], [The training-free tier: B1 with the full bridge and the entropy rule choosing the number of guesses.],
    [T1], [As B1, with the drafter's output layer adapted.],
    [T2], [As B1, with LoRA adapters throughout the drafter.],
    [T2 + M1], [The LoRA drafter with the full vocabulary bridge.],
    [T2 + rule], [The LoRA drafter with the number of guesses chosen by the entropy rule or by the logistic rule.],
    [T2 + logistic rule + M1], [The full method: LoRA drafter, logistic rule and full bridge.],
  )
    tnote[The stopping rules were run with the LoRA drafter and, in T0, with the untrained drafter. The output adapter was not combined with them.]
  },
  caption: [The configurations compared in this thesis],
) <tab:tiers>

== Vocabulary bridge and continuation caches <sec:m1>

The baseline B1 moves a guess from one vocabulary to the other through text, the string-level method of Timor et al. @timor2025heterogeneous. The drafter's tokens are decoded together with the text before them, keeping only the new characters, so that a leading space is not lost. The new characters are then re-encoded together with the last few committed target tokens, so that a piece straddling the boundary is split the way the target would split it. If the committed tokens come back unchanged, the tokens after them form the proposal. Otherwise the new characters are encoded on their own. The check in the middle of @fig:text-bridge is what guarantees, as its callout says, that committed tokens are never rewritten. At most $K$ target tokens are kept, and for the pair that shares a tokenizer the guesses are passed on unchanged.

#figure(fig-text-bridge, caption: [The simple text bridge of the baseline B1]) <fig:text-bridge>

The full bridge adds memory to this baseline. Each translation is stored, keyed by the guessed draft tokens together with the last few draft and target tokens around them, and reused when exactly the same guess appears in the same surroundings. The surroundings belong in the key because the same draft tokens can translate differently after a space than inside a word. A map between plain ASCII pieces that exist in both vocabularies is also built, and it serves as a consistency check next to the text translation.

The continuation cache exploits the fact that text repeats itself. A number from a maths question reappears in the working, a variable name recurs throughout a program, and a phrase from an article returns in its summary. In the spirit of prompt lookup decoding @saxena2023pld, the cache records, for every short run of target tokens seen in the prompt and in the committed answer, which tokens came next. At the start of each round it looks for the longest recorded run that matches the end of the committed text and, if it finds one, proposes what followed without calling the drafter. In the example of @fig:cache, the answer ends with the same three tokens (green) as a run in the prompt, so the token that followed them there becomes the proposal (blue). Only committed tokens are recorded, never rejected guesses.

#figure(fig-cache, caption: [The continuation cache]) <fig:cache>

An optional read-only seed cache holds continuations taken from the target's answers to separate training questions. It was used only in an early demonstration (@sec:res-baseline), because it is built from maths training answers drawn from the same dataset as the maths validation prompts. @tab:m1-settings collects the settings of the bridge and its caches.

#figure(
  table(columns: (1fr, auto), align: (left, left),
    table.header[*Setting*][*Value*],
    [Context in the translation key], [last 16 target tokens and last 4 draft tokens],
    [Capacity of the translation memory], [4,096 entries, cleared when full],
    [Length of the endings recorded by the continuation cache], [2 to 8 target tokens],
    [Tokens proposed from a cache hit], [up to $K$],
    [Seed cache endings and continuation], [3 to 8 tokens, the most frequent full continuation],
    [Seed cache used over the request cache], [only for a strictly longer match],
  ),
  caption: [Settings of the vocabulary bridge],
) <tab:m1-settings>

@fig:alg-round puts the parts together in the order they are tried in one round. Lines 1 to 3 look for a cached continuation, and the drafter runs only when none is found (lines 4 to 6). Its guesses are then looked up in the translation memory and translated through text only on a miss (lines 7 to 12). Lines 13 to 17 are the ordinary greedy check of @sec:lit-spd, so a proposal from any source is accepted or rejected in exactly the same way. Without the full bridge, lines 1 to 3 and the translation memory are skipped and the drafter is called in every round.

#algorithm(caption: [One SpecAdapt round with the vocabulary bridge])[
  #set par(justify: false, first-line-indent: 0pt)
  #set text(size: 11pt)
  #show raw.where(block: true): set block(below: 10pt)
  ```text
   1  s := longest match for the end of y in the request cache
   2  if the seed cache has a strictly longer match:
   3      s := the seed cache's continuation
   4  if s is empty:                              # no cached continuation
   5      c := draft encoding of (prompt + blank line + text of y)
   6      d := up to K greedy draft tokens after c
   7      key := (last 16 target tokens, last 4 tokens of c, d)
   8      if key is in the translation memory:
   9          s := the stored translation
  10      else:
  11          s := text translation of d (the baseline bridge)
  12          store s under key
  13  s := first r tokens of s
  14  p := the target's greedy choice at each position of s, plus one
  15  a := number of leading tokens of s that equal p
  16  u := first a tokens of s, followed by p[a] if room remains
  17  return u, cut after the first end-of-answer token
  ```
  #symbols(size: 11pt,
    (`prompt`, [input: the user's prompt as plain text]),
    (`y`, [input: target tokens of the answer committed so far]),
    (`r`, [input: number of tokens the answer may still grow by]),
    ([caches], [input: request cache, translation memory, optional seed cache]),
    (`K`, [setting: largest number of tokens proposed in one round]),
    (`s`, [this round's proposal, in target tokens]),
    (`c`, [the drafter's own encoding of the prompt and the answer so far]),
    (`d`, [the drafter's greedy guesses, in draft tokens]),
    (`key`, [what the translation memory is looked up by]),
    (`p`, [the target's greedy choice at each position of `s`, plus one more]),
    (`a`, [number of leading proposed tokens the target accepts]),
    (`u`, [output: tokens committed this round, 1 to $min(K + 1, r)$]),
  )
] <fig:alg-round>

== Logit alignment <sec:m2>

An untrained drafter fails mostly because it would have written something different from the target. Logit alignment distils the target into the drafter, with the target's own greedy answer as the teacher signal rather than the reference answer of the dataset. This is exactly the skill speculative decoding rewards. The target (blue in @fig:training-data) answers each training prompt once. The training text is the drafter's view of the prompt (orange) followed by that answer (green), and the loss counts only the answer tokens. When the target ended its answer on its own, the drafter also learns to end there.

#figure(fig-training-data, caption: [How a training example is built]) <fig:training-data>

Two adapters are compared. The output adapter (T1) leaves the whole drafter frozen and changes only its final step, where the hidden state is turned into a score for every vocabulary entry, by adding a learned bias and a low-rank correction to the output weights (@eq:t1). The LoRA adapter (T2) places a low-rank correction inside every linear layer of every block, in the attention and the feed-forward projections alike (@eq:lora), following Hu et al. @hu2021lora. On the 68M drafter the two have almost the same number of trainable parameters, so the comparison is about where the adaptation sits rather than how large it is.

#formula([$ z = W h + U (D h) + b $ <eq:t1>],
  ($z$, [score of every vocabulary entry for the next token]),
  ($h$, [the drafter's final hidden state at this position]),
  ($W$, [the drafter's output weights, kept frozen]),
  ($D$, [learned matrix compressing $h$ to a few numbers (the rank)]),
  ($U$, [learned matrix expanding those numbers back to the vocabulary]),
  ($b$, [learned bias, one per vocabulary entry]),
)

@fig:adapters shows the two placements in the 68M drafter, which has two blocks, with frozen parts in orange and adapted parts in blue. The output adapter (a) touches only the layer that scores the vocabulary, while LoRA (b) corrects each of the seven linear projections in both blocks.

#figure(fig-adapters, caption: [Where the two adapters act in the 68M drafter]) <fig:adapters>

Because $U$ starts at zero, training begins from the untrained drafter. After training, both corrections are added to the frozen weights once and for all (@sec:bg-lora), so the adapted drafter has the same shape as the original and runs at the same speed. The training job compares the drafter's outputs before and after folding and stops if they differ by more than a small tolerance. The adapter sizes and the folding check are reported with the training settings in @sec:training.

== Adaptive draft length <sec:m3>

With a fixed number of guesses, easy stretches of text waste the chance of a long accepted run and hard stretches waste drafter steps on guesses that follow a rejection. After each guessed token, a stopping rule therefore reads the drafter's confidence from its own prediction, at no extra model cost, and decides whether to guess another. Three signals are available: the entropy of the drafter's probabilities over the vocabulary, the probability of its first choice, and the margin between its first two choices. The token on which the rule stops is still proposed, because the drafter has already paid for it, and every round proposes at least one and at most eight tokens. In the example round of @fig:stop-rule, the drafter is sure of its first two guesses and keeps going, then stops on the third (green), which joins the proposal the target checks.

#figure(fig-stop-rule, caption: [The stopping rule inside one round]) <fig:stop-rule>

Two rules are compared. The entropy rule keeps drafting while the entropy of the last guessed token stays below a threshold, the training-free kind of rule used by AdaEDL @agrawal2024adaedl. It needs no training, which makes it, with the bridge, the training-free tier T0. The logistic rule combines all three signals in a small logistic regression that estimates the chance that the last token will be accepted, a small learned version of the same idea, and keeps drafting while that chance stays above a threshold. Since the rule only changes how many tokens are proposed, the output is unchanged whatever it decides.

The logistic rule learns from labelled guesses. They are collected by replaying the drafter alone, with the simple text bridge, while it always guesses eight tokens, and each guessed token up to and including the first rejection of its round is labelled. The label is defined on text, so that it means the same when the two models split text differently: a guessed token counts as accepted when the text of the guesses up to and including it is no longer than the text the target accepted. The drafter stays frozen, the rule is fitted once per pair and never reused on another, and the bridge is switched on only after fitting. @tab:m3-settings gives the settings.

#figure(
  table(columns: (1fr, 1.3fr), align: (left, left),
    table.header[*Setting*][*Value*],
    [Signals], [entropy, probability of the first choice, margin between the first two choices, in 32-bit precision],
    [Entropy rule], [continue while entropy is at most the threshold],
    [Logistic rule], [logistic regression on the three standardised signals, L2 penalty 1.0, intercept not penalised, continue while the estimated chance of acceptance is at least the threshold],
    [Tokens per round], [at least 1, at most 8, the stopping token is proposed],
    [Labels], [drafter alone, eight guesses per round, text-based accept or reject, up to the first rejection],
    [Tokens proposed from a cache hit], [up to 8 with a rule, 3 with a fixed draft length],
    [Drafters], [LoRA drafter (both rules), untrained drafter (entropy rule, in T0)],
  ),
  caption: [Settings of adaptive draft length],
) <tab:m3-settings>
