#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Methodology <ch:method>

== Overview <sec:overview-method>

SpecAdapt operates entirely on the drafter's side of speculative decoding, leaving the target untouched, and addresses three sources of rejection through 3 modules.

@fig:module-tree: The orange boxes are the method and its three modules, and the white boxes are the parts or modes of each module. The green labels name the training-free tier and the full configuration, with what each combines.

#figure(fig-module-tree, caption: [Hierarchy of SpecAdapt]) <fig:module-tree>

_Vocabulary bridge_ (M1, @sec:m1), handles pairs whose tokenizers differ. It translates the drafter's guesses into target tokens, remembers prior translations so recurring sequences need not be re-encoded, and proposes repeated continuations directly from a cache without calling the drafter.

_Logit alignment_ (M2, @sec:m2), addresses a drafter whose next-token preferences diverge from the target's by distilling the target's own greedy answers into a small adapter. M2 has two adaptation modes that trade off parameter placement against reach: the output adapter (T1), which updates only the final layer that scores the vocabulary, and LoRA (T2), which inserts low-rank updates into every linear projection of every drafter block. After training, both modes fold into the drafter's weights so they add no run-time latency.

_Adaptive draft length_ (M3, @sec:m3), replaces a fixed guess count per round with a per-token stopping rule. After each guessed token, the rule inspects the drafter's own probability distribution to judge whether to continue drafting, stopping early on uncertain tokens via either a training-free entropy threshold or a learned logistic model.

Each round starts by looking for a continuation that matches the end of the committed answer. A cache hit supplies the proposal directly. On a miss, the drafter reads the plain prompt, a blank line and the committed answer, which is decoded from the target's tokens and re-encoded with the drafter's tokenizer. The drafter generates up to the token limit and can stop earlier under the adaptive rule. The bridge reuses a stored translation when the same guess appears in the same context and otherwise translates the guess into target tokens. The target reads the prompt in its own chat template and verifies every proposal in one pass, preserving its greedy output (@sec:lit-spd).

@fig:system: Blue marks the target, orange the drafter, and green what is reused from a cache, the continuation on a hit (top right) and the stored translation (below it).

#figure(fig-round-flow, caption: [One SpecAdapt round]) <fig:system>

== Inference configuration <sec:tiers>

The experiments compare a ladder of inference configurations (@tab:tiers) that adds each module separately to isolate its effect. The reference B0 runs the target alone, producing one token per forward pass, while the baseline B1 runs plain speculative decoding with the untrained drafter at three guesses per round, using the simple text bridge when the two tokenizers differ. Adding M1 to that baseline (B1 + M1) isolates the full vocabulary bridge and its caches without any training.

The adapted configurations separate into a training-free path and the two gradient-trained modes of M2. The training-free tier T0 pairs the untrained drafter with the full vocabulary bridge and the entropy stopping rule, answering the training-free part of the research question without modifying any drafter weights. By contrast, T1 and T2 apply M2 in its two distinct modes: T1 adapts only the drafter's output layer, whereas T2 applies LoRA throughout all transformer blocks.

#figure(
  {
  set text(size: 11.5pt)
  table(inset: (x: 5pt, y: 4pt), columns: (auto, 1fr), align: (left, left),
    table.header[*Run*][*What it is*],
    [B0], [The target alone, one token per forward pass. The reference for speed and for the correct output.],
    [B1], [Plain speculative decoding with the untrained drafter and three guesses per round, with the simple text bridge for pairs with different tokenizers.],
    [B1 + M1], [As B1, with the full vocabulary bridge and its caches.],
    [T0], [The training-free tier: B1 with the full bridge and the entropy rule choosing the number of guesses.],
    [T1], [As B1, with M2 in output-adapter mode (the drafter's output layer adapted).],
    [T2], [As B1, with M2 in LoRA mode (LoRA adapters throughout the drafter).],
    [T2 + M1], [The LoRA drafter with the full vocabulary bridge.],
    [T2 + rule], [The LoRA drafter with the number of guesses chosen by the entropy rule or by the logistic rule.],
    [T2 + logistic rule + M1], [The full method: LoRA drafter, logistic rule and full bridge.],
  )
    tnote[The stopping rules were run with M2 in LoRA mode (T2) and, in T0, with the untrained drafter. Output-adapter mode (T1) was not combined with them.]
  },
  caption: [The configurations compared in this thesis],
) <tab:tiers>

The remaining runs layer M1 and M3 onto M2's LoRA mode (T2). Adding the full bridge gives T2 + M1, adding either the entropy or the logistic stopping rule gives T2 + rule, and combining LoRA, the logistic rule and the full bridge gives the full method (T2 + logistic rule + M1). Adaptive draft length was evaluated only with LoRA and, in T0, with the untrained drafter, and was not combined with M2's output-adapter mode T1.

== Vocabulary bridge and continuation caches <sec:m1>

The baseline B1 moves a guess from one vocabulary to the other through text, the string-level method of Timor et al. @timor2025heterogeneous. The drafter's tokens are decoded together with the text before them, keeping only the new characters, so that a leading space is not lost. The new characters are then re-encoded together with the last few committed target tokens, so that a piece straddling the boundary is split the way the target would split it. If the committed tokens come back unchanged, the tokens after them form the proposal. Otherwise the new characters are encoded on their own. The check in the middle of @fig:text-bridge is what guarantees that committed tokens are never rewritten. At most $K$ target tokens are kept, and for the pair that shares a tokenizer the guesses pass unchanged.

@fig:text-bridge: The drafter's guess (orange) goes through the steps from left to right and leaves as a proposal in target tokens (blue). Green marks the guarantee.

#figure(fig-text-bridge, caption: [The simple text bridge of the baseline B1]) <fig:text-bridge>

The full bridge adds memory to this baseline. Each translation is stored, keyed by the guessed draft tokens together with the last few draft and target tokens around them, and reused when exactly the same guess appears in the same surroundings. The surroundings belong in the key because the same draft tokens can translate differently after a space than inside a word. A map between plain ASCII pieces that exist in both vocabularies is also built, and it serves as a consistency check next to the text translation.

The continuation cache exploits the fact that text repeats itself. A number from a maths question reappears in the working, a variable name recurs throughout a program, and a phrase from an article returns in its summary. In the spirit of prompt lookup decoding @saxena2023pld, the cache records, for every short run of target tokens seen in the prompt and the committed answer, which tokens came next. At the start of each round it looks for the longest recorded run that matches the end of the committed text and, if it finds one, proposes what followed without calling the drafter. Rejected guesses are never recorded.

@fig:cache: The answer ends with the same three tokens (green) as a run in the prompt, so the token that followed them there becomes the proposal (blue).

#figure(fig-cache, caption: [The continuation cache]) <fig:cache>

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

The optional seed cache of lines 2 and 3 is read-only and holds continuations taken from the target's answers to separate training questions. It is not used in the experiments of this thesis, because it is built from maths training answers drawn from the same dataset as the maths validation prompts. @tab:m1-settings collects the settings of the bridge and its caches.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 5pt, y: 3pt), columns: (1.25fr, 1fr), align: (left, left),
      table.header[*Setting*][*Value*],
      [Context in the translation key], [last 16 target tokens and last 4 draft tokens],
      [Capacity of the translation memory], [4,096 entries, cleared when full],
      [Length of the endings recorded by the continuation cache], [2 to 8 target tokens],
      [Tokens proposed from a cache hit], [up to $K$],
      [Seed cache endings and continuation], [3 to 8 tokens, the most frequent full continuation],
      [Seed cache used over the request cache], [only for a strictly longer match],
    )
  },
  caption: [Settings of the vocabulary bridge],
) <tab:m1-settings>

== Logit alignment <sec:m2>

An untrained drafter fails mostly because it would have written something different from the target. Logit alignment distils the target into the drafter, with the target's own greedy answer as the teacher signal rather than the reference answer of the dataset. This is exactly the skill speculative decoding rewards. The target answers each training prompt once. The training text is the drafter's view of the prompt followed by that answer, and the loss counts only the answer tokens. When the target ended its answer on its own, the drafter also learns to end there.

@fig:training-data: Blue marks the target, orange the drafter's view of the prompt, and green the target's answer, before and after it is written in the drafter's tokens.

#figure(fig-training-data, caption: [How a training example is built]) <fig:training-data>

M2 provides two adaptation modes. The output adapter (T1) leaves the whole drafter frozen and changes only its final step, where the hidden state is turned into a score for every vocabulary entry, by adding a learned bias and a low-rank correction to the output weights (@eq:t1). The LoRA adapter (T2) places a low-rank correction inside every linear layer of every block, in the attention and the feed-forward projections alike (@eq:lora), following Hu et al. @hu2021lora. On the 68M drafter the two have almost the same number of trainable parameters, so the comparison is about where the adaptation sits rather than how large it is.

#formula([$ z = W h + U (D h) + b $ <eq:t1>],
  ($z$, [score of every vocabulary entry for the next token]),
  ($h$, [the drafter's final hidden state at this position]),
  ($W$, [the drafter's output weights, kept frozen]),
  ($D$, [learned matrix compressing $h$ to a few numbers (the rank)]),
  ($U$, [learned matrix expanding those numbers back to the vocabulary]),
  ($b$, [learned bias, one per vocabulary entry]),
)

Because $U$ starts at zero, training begins from the untrained drafter. After training, both corrections are added to the frozen weights once and for all (@sec:bg-lora), so the adapted drafter has the same shape as the original and runs at the same speed. The training job compares the drafter's outputs before and after folding and stops if they differ by more than a small tolerance. The adapter sizes and the folding check are reported with the training settings in @sec:exp-alignment.

@fig:adapters: The 68M drafter has two blocks, with frozen parts in orange and adapted parts in blue. The output adapter (a) touches only the layer that scores the vocabulary, while LoRA (b) corrects each of the seven linear projections in both blocks.

#figure(fig-adapters, caption: [Where the two adapters act in the 68M drafter]) <fig:adapters>

== Adaptive draft length <sec:m3>

With a fixed number of guesses, easy stretches of text waste the chance of a long accepted run and hard stretches waste drafter steps on guesses that follow a rejection. After each guessed token, a stopping rule therefore reads the drafter's confidence from its own prediction, at no extra model cost, and decides whether to guess another. Three signals are available: the entropy of the drafter's probabilities over the vocabulary, the probability of its first choice, and the margin between its first two choices. The token on which the rule stops is still proposed, because the drafter has already paid for it, and every round proposes at least one and at most eight tokens.

@fig:stop-rule: In this example round, the drafter is sure of its first two guesses and keeps going, then stops on the third (green), which joins the proposal the target checks.

#figure(fig-stop-rule, caption: [The stopping rule inside one round]) <fig:stop-rule>

Two rules are compared. The entropy rule keeps drafting while the entropy of the last guessed token stays below a threshold, the training-free rule of AdaEDL @agrawal2024adaedl. Needing no training, it forms, with the bridge, the training-free tier T0. The logistic rule combines all three signals in a small logistic regression estimating whether the last token will be accepted, a learned version of the same idea, and keeps drafting while that chance stays above a threshold. Since the rule only changes how many tokens are proposed, the output is unchanged whatever it decides.

The logistic rule learns from labelled guesses. They are collected by replaying the drafter alone, with the simple text bridge, while guessing eight tokens, and each guessed token up to and including the first rejection of its round is labelled. The label is defined on text, so that it means the same when the two models split text differently: a guessed token counts as accepted when the text of the guesses up to and including it is no longer than the text the target accepted. The drafter stays frozen, the rule is fitted once per pair and never reused on another, and the bridge is switched on after fitting (@tab:m3-settings).

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 4pt, y: 2.5pt), columns: (0.78fr, 2.02fr), align: (left, left),
      table.header[*Setting*][*Value*],
      [Signals], [entropy, probability of the first choice, margin between the first two choices, in 32-bit precision],
      [Entropy rule], [continue while entropy is at most the threshold],
      [Logistic rule], [logistic regression on the three standardised signals, L2 penalty 1.0, intercept not penalised, continue while the estimated chance of acceptance is at least the threshold],
      [Tokens per round], [at least 1, at most 8, the stopping token is proposed],
      [Labels], [drafter alone, eight guesses per round, text-based accept or reject, up to the first rejection],
      [Tokens proposed from a cache hit], [up to 8 with a rule, 3 with a fixed draft length],
      [Drafters], [LoRA drafter (both rules), untrained drafter (entropy rule, in T0)],
    )
  },
  caption: [Settings of adaptive draft length],
) <tab:m3-settings>
