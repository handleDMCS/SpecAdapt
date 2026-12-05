#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Methodology <ch:method>

#chapter-overview

This chapter has five parts. @sec:overview-method introduces the 3 modules and @sec:tiers the configurations compared. The others take 1 module each: the vocabulary bridge, its caches and the algorithm of a round (@sec:m1), the 2 adapters of logit alignment (@sec:m2), and the 2 stopping rules of adaptive draft length (@sec:m3).

== Introduction <sec:overview-method>

SpecAdapt, the draft adapter proposed in @sec:proposal, operates entirely on the drafter's side of speculative decoding, leaving the target untouched, and addresses three sources of rejection through 3 modules.

@fig:module-tree: The orange boxes are the method and its 3 modules, and the white boxes are the parts or modes of each module. The green labels name the training-free tier and the full method, with what each combines.

#figure(fig-module-tree, caption: [Hierarchy of SpecAdapt]) <fig:module-tree>

The vocabulary bridge (M1, @sec:m1) handles pairs whose tokenizers differ. It maps draft tokens into the target vocabulary, caches prior translations so recurring sequences need not be re-encoded, and proposes repeated continuations directly from a cache without calling the drafter.

Logit alignment (M2, @sec:m2) addresses a drafter whose next-token distribution diverges from the target's by distilling the target's own greedy responses into a small adapter. M2 has 2 modes that trade off parameter placement against reach: the output adapter (T1), which updates only the LM head, and LoRA (T2), which inserts low-rank updates into every linear projection of every drafter block. After training, both modes are merged into the drafter's weights, so they add no run-time latency.

Adaptive draft length (M3, @sec:m3) replaces a fixed draft length with a per-token stopping rule. After each draft token, the rule inspects the drafter's next-token distribution to decide whether to continue drafting, stopping early on low-confidence tokens via either a training-free entropy threshold or a learned logistic model.

Each round starts by looking up the trailing n-gram of the committed response in the continuation cache. A cache hit supplies the proposal directly. On a miss, the drafter reads the plain prompt, a blank line and the committed response, which is decoded from the target's tokens and re-encoded with the drafter's tokenizer. The drafter generates up to $K$ draft tokens and can stop earlier under the adaptive rule. The bridge reuses a cached translation when the same draft tokens appear in the same prefix context and otherwise translates them into target tokens. The target reads the prompt in its own chat template and verifies every proposal in 1 pass, preserving its greedy output up to occasional FP16 rounding differences in live runs (@sec:lit-spd).

@fig:system: Blue marks the target, orange the drafter, and green what is reused from a cache, the continuation on a hit (top right) and the cached translation (below it).

#figure(fig-round-flow, caption: [One SpecAdapt round]) <fig:system>

== Inference configuration <sec:tiers>

The experiments compare a ladder of inference configurations (@tab:tiers) that adds each module separately to isolate its effect. The reference B0 runs the target alone, producing 1 token per forward pass, while the baseline B1 runs plain speculative decoding with the untrained drafter at a fixed draft length of $K = 3$, using the simple text bridge when the two tokenizers differ. Adding M1 to that baseline (B1 + M1) isolates the full vocabulary bridge and its caches without any training.

The adapted configurations separate into a training-free path and the 2 gradient-trained modes of M2. The training-free tier T0 pairs the untrained drafter with the full vocabulary bridge and the entropy stopping rule, answering the training-free part of the research question without modifying any drafter weights. T1 and T2 apply M2 in its 2 modes: T1 adapts only the drafter's LM head, and T2 applies LoRA in every block.

#figure(
  {
  set text(size: 11.5pt)
  table(inset: (x: 5pt, y: 4pt), columns: (auto, 1fr), align: (left, left),
    table.header[*Run*][*What it is*],
    [B0], [Standard autoregressive decoding: #items[target alone, 1 token per forward pass][the reference for target step time and exact output]],
    [B1], [Plain speculative decoding: #items[untrained drafter][fixed draft length $K = 3$][the simple text bridge if the tokenizers differ]],
    [B1 + M1], [As B1, with the full vocabulary bridge and its caches.],
    [T0], [The training-free tier: #items[B1 with the full bridge][the entropy rule setting the draft length]],
    [T1], [As B1, with M2 in output-adapter mode (LM head adapted).],
    [T2], [As B1, with M2 in LoRA mode (LoRA throughout the drafter).],
    [T2 + M1], [The LoRA drafter with the full vocabulary bridge.],
    [T2 + entropy rule], [The LoRA drafter with the draft length set by the entropy rule.],
    [T2 + logistic rule], [The LoRA drafter with the draft length set by the logistic rule.],
    [T2 + logistic rule \ + M1], [The full method: #items[LoRA drafter][logistic rule][full bridge]],
  )
    tnote[The stopping rules were run with M2 in LoRA mode (T2) and, in T0, with the untrained drafter. Output-adapter mode (T1) was not combined with them.]
  },
  caption: [The configurations compared in this thesis],
) <tab:tiers>

The remaining runs layer M1 and M3 onto LoRA (T2), giving T2 + M1, T2 + entropy rule, T2 + logistic rule and the full method (T2 + logistic rule + M1). Output-adapter mode T1 was not combined with the stopping rules.

== Vocabulary bridge and continuation caches <sec:m1>

M1 has 2 components. The vocabulary bridge maps draft tokens into the target vocabulary through text and caches each translation, and the continuation caches propose recurring spans of target tokens without calling the drafter. When drafter and target share a tokenizer, the draft tokens are passed on unchanged in every configuration, and M1 adds only the continuation caches.

=== Vocabulary bridge <sec:m1-bridge>

The bridge starts from the baseline B1, which translates draft tokens through plain text following the exact-match method of Timor et al. @timor2025heterogeneous. The draft tokens are decoded alongside the preceding draft context, and only the characters they append are kept, so that a leading space is preserved. If decoding them changes the text of that context, the appended characters cannot be isolated. The proposal is then empty, and the round yields only the target's own token.

The appended characters are re-encoded together with the last 16 tokens of the target's context, so that the target's tokenizer decides the segmentation at the boundary. If the result begins with exactly these 16 tokens, the tokens after them form the proposal. Otherwise the appended characters are encoded in isolation. This prefix check, in the middle of @fig:text-bridge, ensures that committed tokens are never rewritten. With a fixed draft length, at most $K$ target tokens are kept. Under a stopping rule (@sec:m3) the translation is not cut.

@fig:text-bridge: The draft tokens (orange) go through the steps from left to right and leave as a proposal in target tokens (blue). Green marks the guarantee.

#figure(fig-text-bridge, caption: [The simple text bridge of the baseline B1]) <fig:text-bridge>

The full bridge adds a translation cache, which is created for each request. A translation is stored before the target verifies it, even if it is empty, because it does not depend on what the target accepts. Its key joins the last 16 tokens of the target's context, the last 4 tokens of the draft context and the draft tokens themselves, and it is reused only when the whole key matches. The key includes this context window because the same draft tokens can translate differently after a space than inside a word.

=== Continuation caches <sec:m1-caches>

Responses often repeat earlier text: operands recur in the intermediate steps of a solution, identifiers throughout a program, and phrases of an article in its summary. Following prompt lookup decoding (@sec:bg-cache), the request cache $cal(C)$ maps each n-gram of 2 to 8 target tokens to the subsequent target tokens, at most $K$ of them. It serves a single request. It is filled from the user's prompt, encoded as target tokens, and extended after each round with the newly committed tokens, never with rejected draft tokens. When an n-gram recurs, its new continuation replaces the stored one unless it is shorter.

Each round starts by finding the longest trailing n-gram of the committed response that is stored in $cal(C)$. On a match, the round proposes the stored continuation without calling the drafter. The lookup reads the response only, not the prompt before it. No match is therefore possible until the response has 2 tokens, and the first round always calls the drafter.

@fig:cache: The response ends with the same trailing n-gram of 3 tokens (green) as one in the prompt, so the token that followed it there becomes the proposal (blue).

#figure(fig-cache, caption: [The continuation cache]) <fig:cache>

An optional seed cache $cal(S)$ can extend $cal(C)$ across requests. It is read-only and built from the target's responses to separate training questions. For each n-gram of 3 to 8 tokens it stores the most frequent continuation of exactly $K$ tokens, and it replaces the proposal of $cal(C)$ only when its own match is strictly longer. It is disabled in all experiments of this thesis, because its maths training responses come from the same dataset as the maths validation prompts, and the round below omits it.

=== Full decoding round <sec:m1-round>

@alg:round combines these components into a single decoding round. Line 1 looks for a cached continuation, and the drafter runs only when none is found (lines 2 to 4). It generates up to $K$ tokens and stops earlier in two cases: before an EOS token, which is not proposed, or after the token on which an active stopping rule ends the draft (@sec:m3). The draft tokens are then looked up in the translation cache (lines 5 and 6) and translated through text only on a miss (lines 7 to 9).

Lines 10 to 15 are the greedy verification of @sec:lit-spd and treat a proposal from any source in the same way. Line 16 adds the committed tokens to the request cache, so the next round can match them. Without the full bridge, both caches are omitted and the drafter is called in every round. On a pair with a shared tokenizer, the draft tokens are the proposal, and lines 5 to 9 are skipped in every configuration.

#algorithm(caption: [One SpecAdapt round with the vocabulary bridge],
  legend: symbols(size: 11pt,
    ($x$, [input: the user's prompt as plain text]),
    ($y$, [input: target tokens of the response committed so far]),
    ($h$, [input: the target's context, its chat-format prompt followed by $y$]),
    ($r$, [input: remaining token budget of the response]),
    ($cal(C), cal(M)$, [input: request cache and translation cache, both updated in place]),
    ($K$, [hyperparameter: maximum draft length]),
    ($s$, [the proposal in target tokens]),
    ($c, d$, [the drafter's encoding of prompt and response, and the draft tokens]),
    ($kappa$, [key under which the translation cache stores a translation]),
    ($hat(y)$, [the target's top-1 prediction at each position of $s$, plus 1 more]),
    ($a$, [length of the longest accepted prefix]),
    ($u$, [output: tokens committed this round, 1 to $min(|s| + 1, r)$]),
  ),
  (0, [$s <- #fn[Match];(cal(C), y)$], [continuation of the longest trailing n-gram]),
  (0, [#kw[if] $s$ is empty #kw[then]], [no cached continuation]),
  (1, [$c <- #fn[Encode]_"draft" (x, #fn[Decode]_"target" (y))$], [joined by a blank line]),
  (1, [$d <- #fn[Draft];(c, K)$], [up to $K$ greedy tokens, fewer on EOS or a stop]),
  (1, [$kappa <- (h_"last 16", c_"last 4", d)$], [context window and draft tokens]),
  (1, [#kw[if] $kappa in cal(M)$ #kw[then] $s <- cal(M)[kappa]$], [reuse the cached translation]),
  (1, [#kw[else]], none),
  (2, [$s <- #fn[Translate];(d, c, h)$], [text bridge of the baseline]),
  (2, [$cal(M)[kappa] <- s$], [stored before verification]),
  (0, [$s <- s_(1:r)$], [keep at most $r$ tokens]),
  (0, [$hat(y) <- #fn[Greedy]_"target" (h, s)$], [1 pass of the target]),
  (0, [$a <- max {i >= 0 : s_(1:i) = hat(y)_(1:i)}$], [longest accepted prefix]),
  (0, [$u <- s_(1:a)$], none),
  (0, [#kw[if] $a < r$ #kw[then] append $hat(y)_(a+1)$ to $u$], [the target's own token]),
  (0, [cut $u$ after its first EOS token], none),
  (0, [$#fn[Extend];(cal(C), u)$], [committed tokens only]),
  (0, [#kw[return] $u$], none),
) <alg:round>

@tab:m1-settings collects the hyperparameters of the bridge and the request cache. The translation key keeps enough preceding target and draft tokens to preserve word boundaries and whitespace without making keys too specific to recur. Both caches are bounded per request so memory stays capped on long outputs: the translation cache clears all entries once full, whereas the request cache evicts the least recently written entries one by one so recent phrases stay available. Matching from longer n-grams down to shorter ones favours specific continuations while still catching short repeats, and each hit proposes up to $K$ tokens because the drafter is skipped.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 5pt, y: 4pt), columns: (1fr, 1.15fr), align: (left, left),
      table.header[*Hyperparameter*][*Value*],
      [Context window in the translation key], [last 16 target tokens and last 4 draft tokens],
      [Capacity of the translation cache], [4,096 entries (cleared when full)],
      [N-gram length in the request cache], [2 to 8 target tokens],
      [Capacity of the request cache], [32,768 entries (least recently written evicted)],
      [Tokens proposed from a cache hit], [up to $K$],
    )
  },
  caption: [Hyperparameters of the vocabulary bridge],
) <tab:m1-settings>

== Logit alignment <sec:m2>

An untrained drafter is rejected mostly because its predictions differ from the target's. Logit alignment distils the target into the drafter, with the target's own greedy response as the teacher signal rather than the reference answer of the dataset. This is exactly the agreement that greedy verification rewards. The target responds to each training prompt once. The training sequence is the drafter's view of the prompt followed by that response, and the loss counts only the response tokens. When the target ended its response with an EOS token, the drafter also learns to generate it.

@fig:training-data: Blue marks the target, orange the drafter's view of the prompt, and green the target's response, before and after it is re-encoded with the drafter's tokenizer.

#figure(fig-training-data, caption: [How a training example is built]) <fig:training-data>

M2 provides 2 adaptation modes, which differ in where they correct the drafter. The output adapter (T1) corrects only its LM head, and the LoRA adapter (T2) corrects the layers inside its blocks.

@fig:adapters: The 68M drafter has 2 blocks, with frozen parts in orange and adapted parts in blue. The output adapter (a) changes only the LM head, while LoRA (b) corrects each of the 7 linear projections in both blocks.

#figure(fig-adapters, caption: [Where the 2 adapters act in the 68M drafter]) <fig:adapters>

=== Output adapter (T1) <sec:m2-output>

The output adapter changes only the LM head, which maps the hidden state to the logits. It adds a learned bias and a low-rank correction to the frozen weights (@eq:t1). The blocks are untouched, so the hidden state stays the same and only the logits change.

#formula([$ z = W h + U (D h) + b $ <eq:t1>],
  ($z$, [logits of the next token, one per vocabulary entry]),
  ($h$, [the drafter's final hidden state at this position]),
  ($W$, [the drafter's LM head weights, kept frozen]),
  ($D$, [low-rank down-projection of $h$ to the rank]),
  ($U$, [low-rank up-projection from the rank to the vocabulary]),
  ($b$, [learned bias, one per vocabulary entry]),
)

@fig:adapter-t1: The drafter is read from the bottom up. The token embeddings and both blocks are frozen (orange). The LM head (blue) is the only adapted part, with the low-rank correction $U D h$ and the bias $b$ added to its output.

#figure(fig-adapter-t1, caption: [The output adapter (T1) in the 68M drafter]) <fig:adapter-t1>

=== LoRA adapter (T2) <sec:m2-lora>

The LoRA adapter places a low-rank correction inside every linear layer of every block, in the attention and the feed-forward projections alike, following Hu et al. @hu2021lora. Each projection takes the form of @eq:lora, with its own pair of matrices. The LM head is unchanged, so LoRA changes the hidden states, not how they map to logits.

@fig:adapter-t2: The adapted parts (blue) are the 4 attention projections (q, k, v, o) and the 3 feed-forward projections (gate, up, down) of each block. The token embeddings and the LM head are frozen (orange).

#figure(fig-adapter-t2, caption: [The LoRA adapter (T2) in the 68M drafter]) <fig:adapter-t2>

On the 68M drafter the 2 adapters have almost the same number of trainable parameters, so the comparison is about where the adaptation sits, not how large it is.

In both modes, the up-projection $U$ starts at zero, so training begins from the untrained drafter. After training, the corrections are merged into the frozen weights once and for all (@sec:bg-lora), so the adapted drafter has the same shape as the original and runs at the same speed. A merge equivalence check in the training run compares the drafter's logits before and after weight merging and aborts if they differ by more than a small tolerance. The adapter sizes and the result of this check are in @sec:exp-alignment.

== Adaptive draft length <sec:m3>

With a fixed draft length, predictable spans waste the opportunity for a long accepted prefix and hard spans waste drafter steps on draft tokens that follow a rejection. After each draft token, a stopping rule therefore reads the drafter's confidence from its own next-token distribution, at no extra model cost, and decides whether to draft another. Three signals are available (@eq:signals): the entropy of the distribution, the top-1 probability, and the margin between the top-1 and top-2 probabilities.

#formula([$ H_i = - sum_(v in V) p_i (v) log p_i (v) #h(2.4em) q_i = max_(v in V) p_i (v) #h(2.4em) m_i = q_i - q'_i $ <eq:signals>],
  ($p_i (v)$, [the drafter's probability for entry $v$ at the $i$-th draft token of the round]),
  ($V$, [the drafter's vocabulary]),
  ($H_i$, [entropy, 0 when the drafter is certain]),
  ($q_i, q'_i$, [top-1 and top-2 probabilities of the drafter]),
  ($m_i$, [margin between the top-1 and top-2 probabilities]),
)

Two rules are compared: one needs no training, the other is fitted per pair. Under both, the token on which the rule stops is still proposed, because the drafter has already paid for it, and every round proposes at least 1 and at most 8 tokens. A rule only changes how many tokens are proposed, never the output under exact greedy verification.

=== Entropy rule <sec:m3-entropy>

The entropy rule uses the first signal alone. It keeps drafting while the entropy of the last draft token is at most a threshold and stops at the first one above it (@eq:entropy-rule).

#formula([$ k = min {i in {1, dots, K} : H_i > tau_H "or" i = K} $ <eq:entropy-rule>],
  ($k$, [draft length of this round]),
  ($K$, [maximum draft length, 8]),
  ($H_i$, [entropy at the $i$-th draft token]),
  ($tau_H$, [entropy threshold, chosen per pair and drafter (@sec:exp-adaptive)]),
)

This is the training-free idea of AdaEDL @agrawal2024adaedl. AdaEDL stops once the bound #box[$1 - sqrt(gamma H)$] falls below a threshold $theta$, which it adjusts while running. For a fixed $theta$ that test is the same as #box[$gamma H > (1 - theta)^2$], so the rule here keeps one fixed threshold on the entropy itself and needs no $gamma$. Rule and bridge together form the training-free tier T0.

@fig:stop-rule: In this example round, the first 2 draft tokens are high-confidence (low-entropy) and drafting continues. It stops on the third, which is low-confidence (high-entropy, green) and still joins the proposal the target verifies.

#figure(fig-stop-rule, caption: [The stopping rule inside one round]) <fig:stop-rule>

=== Logistic rule <sec:m3-logistic>

The logistic rule combines all 3 signals in a small logistic regression that predicts the acceptance probability of the last draft token, a learned version of the same idea. It keeps drafting while that probability is at least a threshold (@eq:logistic-rule).

#formula([$ hat(a)_i = sigma(w_0 + sum_(j=1)^3 w_j (f_(i j) - mu_j) / s_j) \ k = min {i in {1, dots, K} : hat(a)_i < tau_a "or" i = K} $ <eq:logistic-rule>],
  ($hat(a)_i$, [predicted acceptance probability of the $i$-th draft token]),
  ($sigma$, [logistic function, $sigma(t) = (1 + e^(-t))^(-1)$]),
  ($f_(i j)$, [the 3 signals $H_i$, $q_i$ and $m_i$ for $j = 1, 2, 3$]),
  ($mu_j, s_j$, [mean and standard deviation of signal $j$ over the labelled draft tokens]),
  ($w_0, w_j$, [fitted intercept and weights]),
  ($tau_a$, [threshold on this probability, chosen per pair (@sec:exp-adaptive)]),
  ($k, K$, [draft length of this round, and its maximum, 8]),
)

The regression is fitted on labelled draft tokens. They are collected by replaying the drafter alone, with the simple text bridge and a fixed draft length of 8, and each draft token up to and including the first rejection of its round is labelled. The label is defined on text, so that it means the same when the two tokenizers segment text differently: a draft token counts as accepted when the text of the draft up to and including it is no longer than the text the target accepted. The weights minimise the cross-entropy over all labelled draft tokens with $L_2$ regularization (@eq:logistic-fit).

#formula([$ a_i = bb(1)[ell_i <= L] \ min_(w_0, dots, w_3) thin { - sum_i [a_i log hat(a)_i + (1 - a_i) log(1 - hat(a)_i)] + lambda / 2 sum_(j=1)^3 w_j^2 } $ <eq:logistic-fit>],
  ($a_i$, [label of a draft token, 1 if accepted and 0 if rejected]),
  ($ell_i$, [length of the text of draft tokens 1 to $i$ of the round]),
  ($L$, [length of the text the target accepted in that round]),
  ($hat(a)_i$, [predicted acceptance probability (@eq:logistic-rule)]),
  ($w_0, w_j$, [intercept, not regularized, and the 3 weights]),
  ($lambda$, [regularization strength, 1.0]),
)

The drafter stays frozen, the rule is fitted once per pair and never reused on another, and the bridge is switched on after fitting. @tab:m3-settings collects the remaining configuration.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 4pt, y: 4pt), columns: (0.78fr, 2.02fr), align: (left, left),
      table.header[*Hyperparameter*][*Value*],
      [Signals], [computed in FP32 (32-bit floating point)],
      [Labels], [#items[drafter alone][fixed draft length of 8][up to the first rejection]],
      [Cache hit], [proposes up to 8 tokens with a rule, 3 with a fixed draft length],
      [Drafters], [#items[LoRA drafter (both rules)][untrained drafter (entropy rule, in T0)]],
    )
  },
  caption: [Configuration of adaptive draft length],
) <tab:m3-settings>
