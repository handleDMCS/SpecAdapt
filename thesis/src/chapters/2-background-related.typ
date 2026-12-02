#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Background and related work <ch:background>

== Speculative decoding <sec:lit-spd>

A large language model writes its answer one token at a time, and each token needs a forward pass that reads all of the model's weights, so the time of an answer is set by the number of sequential passes of the large model. Speculative decoding reduces that number @leviathan2023fast. A small _drafter_ guesses up to $K$ tokens and the large _target_ checks all of them in one pass, which gives its own choice at every guessed position and one beyond. Guesses are kept from the left while they agree with the target, and the target's own token is written at the first disagreement, so every round writes between one and $K + 1$ tokens.

@fig:round-example shows one round. In this and the later diagrams, blue marks the target, orange the drafter and green the result the figure is about. The first two guesses agree and are kept, the third is replaced by the target's token, so one target pass writes three tokens. Because only tokens equal to the target's choices are kept, the output is the target's own greedy answer whatever the drafter proposes. The drafter changes the cost of the answer, never its text.

#figure(fig-round-example, caption: [One greedy speculative round]) <fig:round-example>

The gain depends on how often a guess is accepted, how many guesses are made and the cost $c$ of a drafter step relative to a target step. Leviathan et al. model it with a per-token acceptance rate $alpha$ (@sec:bg-adaptive), and this thesis counts the same quantities directly. _Acceptance_ is the share of proposed tokens the target accepted (@eq:acceptance), where every token after the first rejection in a round counts as rejected. It is a per-block rate, lower than $alpha$: at $alpha = 0.6$ and three guesses, the model gives a block acceptance of about 39%. _Tokens per target call_ and _modeled cost per token_ (@eq:cost) turn the counts into what the speed-up formula assumes, with $c$ measured for each pair. Modeled cost is in target steps per generated token: the target alone costs one and lower is better. It is computed from counts and a measured ratio, not from a timing.

#formula([$ "acceptance" = A / P $ <eq:acceptance>],
  ($A$, [tokens the target accepted, summed over all prompts]),
  ($P$, [tokens proposed to the target, from the drafter or the cache]),
)

#formula([$ "tokens per target call" = G / R #h(3em) "modeled cost per token" = (R + c dot S) / G $ <eq:cost>],
  ($G$, [tokens generated in the answers, summed over all prompts]),
  ($R$, [rounds, each one call of the target]),
  ($S$, [drafter steps (forward passes of the drafter)]),
  ($c$, [cost of one drafter step as a fraction of a target step]),
)

== Cross-tokenizer <sec:bg-bridge>

A language model does not read characters. A tokenizer cuts the text into subword pieces from a fixed vocabulary, a frequent word as one piece and a rare one as several, and the model reads and predicts the numbers of these pieces. The vocabulary is fixed before the model is trained, so each model family has its own. The Llama drafter of this thesis uses a SentencePiece vocabulary of 32,000 pieces, whereas the Qwen target uses byte-level byte-pair encoding with 151,643 regular tokens, and the two mark the space before a word with different symbols.

Speculative decoding compares tokens, not text. The target accepts a guess when its own choice is the same token number, and the drafter continues from the tokens the target committed, so both models must share one vocabulary. Otherwise, as @fig:tokenizers illustrates, the same text becomes different pieces with different numbers. A guess means nothing to the target until it is translated, and the committed answer must be translated back for the drafter. Translation is not a lookup of single pieces: several drafter pieces can form one target piece, and the split of a guess can depend on the characters before it, so a careless re-encoding could alter tokens already committed. The usual workaround, a drafter from the target's own family, excludes the small models of every other family.

#figure(fig-tokenizers, caption: [The same text in the drafter's and the target's vocabularies]) <fig:tokenizers>

Cross-tokenizer speculative decoding lifts this requirement by translating between the vocabularies inside the decoding loop, so any small model can draft for any target. Timor et al. introduce lossless, training-free algorithms for this setting @timor2025heterogeneous. The simplest works on strings: it decodes the drafter's tokens to text and re-encodes the text with the target's tokenizer, keeping the output distribution identical to the target's own. OmniDraft adds a cache of vocabulary conversions (@sec:bg-cache) and a drafter that adapts to the target while it decodes @ramakrishnan2025omnidraft.

Although Timor et al. report speed-ups of up to 2.8x, 6 of the 24 configurations in their main evaluation fall below 1.0x, down to 0.63x, and they observe that "for cases with insufficiently fast or accurate drafters, our methods might fail" @timor2025heterogeneous. Training-free string translation resolves the vocabulary mismatch, yet leaves two bottlenecks that motivate further draft-side adaptation: repeated re-tokenization of recurring sequences and low agreement from an unaligned drafter.

== N-gram caches <sec:bg-cache>

Generated answers frequently echo expressions, identifiers or values that already appeared in the prompt or earlier in the response. Prompt lookup decoding exploits this repetition without any draft model @saxena2023pld. It matches the trailing n-gram of committed tokens against earlier context and proposes the tokens that followed it there, leaving verification to the target so that any wrong guess is simply rejected.

Because it relies purely on matching seen tokens, prompt lookup needs neither training nor a second model, yet its speed-up varies strongly with how repetitive the task is. On Spec-Bench, it reaches 2.46x on summarization while dropping to 1.15x on translation @specbench-leaderboard. Rather than replacing a neural drafter, which can predict novel text, such a cache offers a complementary, zero-cost shortcut whenever predictable continuations recur.

OmniDraft applies n-gram caching to a second problem, cross-vocabulary translation @ramakrishnan2025omnidraft. Whenever one target token corresponds to multiple draft tokens, an online cache records that mapping the first time it appears during decoding and reuses it on later occurrences to merge the draft sequence without running full translation again. Together, these two cache designs show how memories built solely from already-processed text can both bypass redundant drafter calls and amortise repeated vocabulary conversions. @fig:omnidraft-cache shows the second design in OmniDraft's own overview.

#figure(
  {
    image("../../figures/omnidraft_ngram_cache.svg", width: 90%)
    v(-2pt)
    text(size: 11pt)[Source: Ramakrishnan et al. @ramakrishnan2025omnidraft, cropped to the translation step.]
  },
  caption: [The cross-vocabulary n-gram cache of OmniDraft],
) <fig:omnidraft-cache>

In @fig:omnidraft-cache, the drafter's guesses enter the cross-vocabulary translator from the left. The drafter has split one word into the three pieces 'f', 'la' and 'ke', and because the cache holds an entry that maps these pieces to the single target token 'flake', the translator merges them into that token before the target verifies the proposal. The target accepts 'Snow' and 'flake' and replaces the next token with its own choice. Its output goes back to the drafter through the translator, and a mapping not seen before, from 'st' and 'amps' to 'stamps', is added to the cache for later rounds.

== Distillation and low-rank adaptation <sec:bg-lora>

Even when a drafter shares the target's tokenizer, its guesses are rejected whenever its token preferences diverge from the target's. The standard remedy is knowledge distillation, which trains a small student to imitate a large teacher, either by matching the teacher's next-token probabilities or by training on text the teacher wrote. Sequence-level distillation onto the teacher's own greedy outputs is particularly suited to greedy verification, since the drafter is trained directly on the choices it will be checked against. OmniDraft performs this distillation online during decoding from the target's accepted and corrected tokens @ramakrishnan2025omnidraft.

Updating every weight of a drafter for each target can still be costly in memory and compute. Low-rank adaptation (LoRA) keeps each original weight matrix frozen and learns an additive correction factored into two thin matrices of small inner rank (@eq:lora) @hu2021lora. Because the rank is much smaller than the matrix dimensions, only a small fraction of parameters is trained, and initialising one factor to zero ensures that training starts from the unmodified model. In the formulation of Hu et al., the product is scaled by a constant divided by the rank, a scalar factor that can be absorbed into the learned factors so that the adapted weight takes the form in @eq:lora.

#formula([$ W' = W + U D $ <eq:lora>],
  ($W'$, [the adapted weight matrix used in the layer]),
  ($W$, [the layer's original weight matrix, kept frozen]),
  ($D$, [learned matrix compressing the layer's input to the rank]),
  ($U$, [learned matrix expanding back to the layer's output, starts at zero]),
)

@fig:lora illustrates this reparametrization. An input vector $x$ passes in parallel through the frozen pretrained weights $W$ (blue) and a two-step low-rank branch (orange) that compresses $x$ to rank $r$ through $A$ and expands it back through $B$, corresponding to $D$ and $U$ in @eq:lora, before adding the two outputs into $h$. Initialising $A$ randomly and $B$ to zero starts training from the unmodified weights while keeping only the low-rank factors trainable.

Once training finishes, the low-rank product can be added directly into the frozen weights, preserving the original architecture and introducing, in the words of Hu et al., "no additional inference latency" @hu2021lora. Although Hu et al. adapt the query and value projections of attention in most experiments, the same parameterization applies to any linear layer, from individual attention and feed-forward projections to the output layer that scores the vocabulary. Combined with teacher-output distillation, mergeable low-rank adapters offer an offline, zero-overhead way to align a drafter with a fixed target.

#figure(
  {
    image("../../figures/lora_reparam.svg", width: 40%)
    v(-2pt)
    text(size: 11pt)[Source: Hu et al. @hu2021lora.]
  },
  caption: [Low-rank reparametrization of a weight matrix],
) <fig:lora>

== Adaptive draft length <sec:bg-adaptive>

Leviathan et al. model speculative decoding by assuming that each guess is accepted independently with probability $alpha$ @leviathan2023fast. In expectation, one round writes #box[$(1 - alpha^(K + 1)) slash (1 - alpha)$] tokens, and run time improves by that factor divided by $K c + 1$. The #box[$k$-th] guess is useful only if all preceding guesses are accepted, which occurs with probability $alpha^k$, whereas its draft cost $c$ is always paid. The optimal fixed $K$ therefore depends on both $alpha$ and $c$.

A fixed $K$ optimizes only for an average over the sequence, yet the chance of acceptance varies from token to token as text alternates between predictable stretches and uncertain branch points. Adaptive draft length lets the drafter stop as soon as its next guess appears unlikely to be accepted. A common signal is the entropy of the drafter's next-token distribution (@eq:entropy), which is low when one token dominates and high when many candidates compete.

#formula([$ H = - sum_(v in V) p(v) log p(v) $ <eq:entropy>],
  ($H$, [entropy of the drafter's next-token distribution, 0 when it is certain]),
  ($p(v)$, [the drafter's probability for vocabulary entry $v$]),
  ($V$, [the drafter's vocabulary]),
)

AdaEDL converts this entropy into an approximate lower bound on token acceptance probability, $1 - sqrt(gamma H)$ for a constant $gamma$, and stops drafting once the bound falls below a threshold @agrawal2024adaedl. It is "training-free", in contrast to methods that train a predictor of when to stop, and reports speed-ups of 10% to 57% over fixed draft lengths of 3, 7 or 16, while its own token rates show 2% to 10% over a fixed length of 3. OmniDraft takes the trained approach, using a small stopping head that predicts from each proposed token whether it will be accepted and ends the round once rejection becomes likely @ramakrishnan2025omnidraft. Together, these methods outline two lightweight stopping paradigms on the draft side: a zero-training entropy threshold and a learned classifier over draft confidence signals.

== Related work and the position of this thesis <sec:rw-families>

The survey of Xia et al. sorts speculative decoding methods by where the draft comes from: from the target itself, out of text it has already seen or part of its own network, or from a separate, smaller drafter @xia2024unlocking. Target-only methods copy from the prompt (@sec:bg-cache), retrieve continuations from a datastore or skip some of the target's layers. They need no training, but their gain depends on how predictable the text is.

The fastest methods train new modules on the target itself. EAGLE trains a small autoregressive head on the target's internal features and reports 2.7x to 3.5x on LLaMA2-Chat 70B @li2024eagle. The price is what this thesis rules out: the head reads the target's hidden states at every step, it is trained for one target (for the 70B model, a decoder layer "with fewer than 1B parameters", trained "in 1-2 days on 4x A100 (40G) GPUs" @li2024eagle), and the serving system must run it.

The family of this thesis keeps a separate drafter. On Spec-Bench, a 68-million-parameter drafter for Vicuna-7B gives 1.79x on an RTX 3090, with 2.28 tokens per decoding step @specbench-leaderboard. The survey names the weakness of the family: it "necessitates extra effort to either train or identify a draft model that closely aligns with the target LLM" @xia2024unlocking. That effort usually means distilling the target into the whole drafter, with a shared tokenizer. @tab:rw-position compares the families by what they require.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 3.5pt, y: 3pt), columns: (1.55fr, 0.75fr, 1.15fr, 2.10fr, 1.25fr), align: (left, center, left, left, left),
      table.header[*Family*][*Second model*][*Reads target internals*][*Training*][*Different vocabularies*],
      [Target-only], [no], [some (layer skipping)], [none], [not applicable],
      [Modified model], [no], [yes], [a module per target, GPU-days], [not applicable],
      [Separate drafter, fully aligned], [yes], [no], [the whole drafter], [rarely],
      [This thesis], [yes], [no], [0.57M to 3.4M parameters, one T4 session per pair], [yes],
    )
    tnote[Training for this thesis: the LoRA adapter on the 68M and 160M drafters (@sec:exp-alignment).]
  },
  caption: [Requirements of the method families],
) <tab:rw-position>

The closest work is OmniDraft, which pairs the same Llama-68M drafter with targets of other vocabularies on the four task families of this thesis @ramakrishnan2025omnidraft. It combines three of the techniques above, a cross-vocabulary n-gram cache, online distillation and a learned stopping head, reporting speed-ups of 1.22x to 1.70x after adaptation against 0.91x to 1.04x before. @tab:rw-omnidraft sets its acceptance with Qwen2 next to this thesis's with Qwen2.5. Target versions, prompts and draft lengths differ, so the table shows only that an offline adapter reaches the range of an online adaptive drafter.

#figure(
  {
    set text(size: 11pt)
    table(columns: (1fr, auto, auto, auto, auto), align: (left, right, right, right, right),
      table.header[*Llama-68M drafter, Qwen 7B target*][*Maths*][*Code*][*Instruction*][*Summarization*],
      [OmniDraft, before adaptation (Qwen2)], [0.14], [0.09], [0.13], [0.12],
      [OmniDraft, after adaptation (Qwen2)], [0.37], [0.26], [0.20], [0.22],
      [This thesis, untrained (Qwen2.5)], [0.22], [0.16], [0.18], [0.17],
      [This thesis, LoRA (Qwen2.5)], [*0.40*], [*0.33*], [*0.22*], [*0.22*],
    )
    tnote[OmniDraft: its own test prompts, draft length not stated for this table @ramakrishnan2025omnidraft. This thesis: pair P2, 80 validation prompts per task, three guesses per round, text bridge, oracle replay. Not a matched comparison.]
  },
  caption: [Acceptance of the same drafter with a Qwen target],
) <tab:rw-omnidraft>

The thesis targets the gap these works leave: a fixed target seen only through its tokens, a drafter with another tokenizer, and one free GPU session per pair for adaptation. It combines the string-level bridge with copying caches, a folded LoRA alignment of the drafter trained offline on the target's answers, and an adaptive draft length. Its improvement is claimed over the untrained two-model baseline: the string-level bridge of Timor et al. where tokenizers differ, and plain speculative decoding where they do not.
