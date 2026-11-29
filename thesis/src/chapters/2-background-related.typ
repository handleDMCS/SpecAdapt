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

== Techniques the method builds on <sec:bg-techniques>

Each module of SpecAdapt rests on an existing technique, one for each reason a small drafter fails a large target: a bridge between tokenizers for models that split text differently, a cache of earlier text for continuations that can simply be copied, distillation with low-rank adaptation for a drafter that would write something else, and an adaptive draft length for a drafter that guesses too much or too little. This section explains each technique in its general form. @ch:method describes how the thesis uses it.

=== Tokenizers and the string-level bridge <sec:bg-bridge>

Every model has its own subword tokenizer. The 68M Llama drafter uses a SentencePiece vocabulary of 32,000 pieces, while the Qwen targets use byte-level byte-pair encoding with 151,643 regular tokens. The two split the same text differently, number the pieces differently and even mark a space differently (@fig:tokenizers), so a drafter's guess means nothing to the target until it is translated. The translation needs care: the right split of a guess can depend on the characters already written, and a careless one could rewrite tokens the target has already committed.

#figure(fig-tokenizers, caption: [The same text in the drafter's and the target's vocabularies]) <fig:tokenizers>

Timor et al. give lossless algorithms for drafters with another vocabulary that need no training @timor2025heterogeneous. The simplest works at the level of strings: it decodes the drafter's tokens to text and re-encodes the text with the target's tokenizer, and it is the baseline bridge of this thesis. They report speed-ups of up to 2.8x, but 6 of the 24 configurations in their main table are slower than plain decoding, down to 0.63x, and they note that "for cases with insufficiently fast or accurate drafters, our methods might fail". A bridge is needed, but with an unaligned drafter it is not enough.

=== N-gram caches <sec:bg-cache>

Text repeats itself. A number from a maths question reappears in the working, a variable name recurs throughout a program, and a phrase from an article returns in its summary. Prompt lookup decoding uses this without any drafter @saxena2023pld. It takes the last few tokens written, an n-gram, looks for the same n-gram in the prompt and proposes the tokens that followed it there. The target checks the proposal like any other draft, so a wrong guess is simply rejected.

Such a cache needs no training and no second model, but its gain depends on how much the answer repeats its input: on the Spec-Bench benchmark, prompt lookup reaches 2.46x on summarization and 1.15x on translation @specbench-leaderboard. It complements a drafter rather than replacing it, since a drafter can guess text that appears nowhere before.

OmniDraft uses an n-gram cache for a different job, the translation between vocabularies @ramakrishnan2025omnidraft. When one target token corresponds to several draft tokens, the cache records that correspondence the first time it is seen during decoding, and later merges the same draft tokens into the single target token. Both kinds of cache are filled from text the system has already processed and cost no model call. SpecAdapt uses both ideas: a cache of continuations in the manner of prompt lookup and a memory of past translations (@sec:m1).

=== Distillation and low-rank adaptation <sec:bg-lora>

A drafter that shares the target's tokenizer is still rejected whenever it would have written something else. The usual remedy is knowledge distillation, which trains a small model to imitate a large teacher, either by matching the teacher's probabilities for the next token or by training on text the teacher wrote. The second form suits greedy verification: a drafter trained on the target's own greedy answers learns the very choices it will be checked against. OmniDraft distils online, while it decodes, from the target's accepted and corrected outputs @ramakrishnan2025omnidraft.

Training every weight of the drafter for each target is the costly part. Low-rank adaptation (LoRA) keeps each weight matrix frozen and learns a correction that is the product of two thin matrices (@eq:lora) @hu2021lora. The inner dimension of the product, the rank, is much smaller than either side of the matrix, so only a small fraction of the parameters is trained. One of the two matrices starts at zero, so training starts from the unchanged model. Hu et al. also scale the correction by a constant divided by the rank, a factor that @eq:lora and this thesis leave out.

#formula([$ W' = W + U D $ <eq:lora>],
  ($W'$, [the adapted weight matrix used in the layer]),
  ($W$, [the layer's original weight matrix, kept frozen]),
  ($D$, [learned matrix compressing the layer's input to the rank]),
  ($U$, [learned matrix expanding back to the layer's output, starts at zero]),
)

After training, the product can be added to the frozen weights once, so the adapted model has its original shape and, in the words of Hu et al., "no additional inference latency" @hu2021lora. Hu et al. adapt the query and value projections of attention in most of their experiments, but a correction of this kind fits any linear layer. SpecAdapt compares one in every layer of the drafter with one in the output layer alone, the layer that scores the vocabulary (@sec:m2).

=== Adaptive draft length <sec:bg-adaptive>

Leviathan et al. assume that each guess is accepted with probability $alpha$, independently of the others. One round then writes $(1 - alpha^(K + 1)) slash (1 - alpha)$ tokens on average, and the run time improves by that number divided by $K c + 1$ @leviathan2023fast. The $k$-th guess is useful only if all guesses before it were accepted, which happens with probability $alpha^k$, while its cost $c$ is paid in full. The best $K$ therefore depends on both $alpha$ and $c$, and Leviathan et al. choose it to maximise the improvement.

A fixed $K$ is chosen for an average, but the chance of acceptance changes from token to token, as some stretches of text are easy to guess and others are not. Adaptive draft length lets the drafter stop as soon as its next guess looks unlikely to be accepted. The usual signal is the entropy of the drafter's distribution for the next token (@eq:entropy), which is low when one token takes most of the probability and high when many compete.

#formula([$ H = - sum_(v in V) p(v) log p(v) $ <eq:entropy>],
  ($H$, [entropy of the drafter's next-token distribution, 0 when it is certain]),
  ($p(v)$, [the drafter's probability for vocabulary entry $v$]),
  ($V$, [the drafter's vocabulary]),
)

AdaEDL turns the entropy into an approximate lower bound on the chance that a guess is accepted, $1 - sqrt(gamma H)$ with a constant $gamma$, and stops drafting once the bound falls below a threshold @agrawal2024adaedl. It is "training-free", in contrast to methods that train a predictor of when to stop, and it reports gains of 10% to 57% over fixed lengths of 3, 7 or 16. Against a fixed length of 3, the baseline used here, its own token rates show 2% to 10%. OmniDraft's stopping head is of the trained kind: a small network predicts from each proposed token whether it will be accepted, and the round ends once a rejection becomes likely @ramakrishnan2025omnidraft. SpecAdapt compares a plain entropy threshold with a small logistic regression on three confidence signals (@sec:m3).

== Related work and the position of this thesis <sec:rw-families>

The survey of Xia et al. sorts speculative decoding methods by where the draft comes from: from the target itself, out of text it has already seen or part of its own network, or from a separate, smaller drafter @xia2024unlocking. Target-only methods copy from the prompt (@sec:bg-cache), retrieve continuations from a datastore or skip some of the target's layers. They need no training, but their gain depends on how predictable the text is.

The fastest methods train new modules on the target itself. EAGLE trains a small autoregressive head on the target's internal features and reports 2.7x to 3.5x on LLaMA2-Chat 70B @li2024eagle. The price is what this thesis rules out: the head reads the target's hidden states at every step, it is trained for one target (for the 70B model, a decoder layer "with fewer than 1B parameters", trained "in 1-2 days on 4x A100 (40G) GPUs" @li2024eagle), and the serving system must run it.

The family of this thesis keeps a separate drafter. On Spec-Bench, a 68-million-parameter drafter for Vicuna-7B gives 1.79x on an RTX 3090, with 2.28 tokens per decoding step @specbench-leaderboard. The survey names the weakness of the family: it "necessitates extra effort to either train or identify a draft model that closely aligns with the target LLM" @xia2024unlocking. That effort usually means distilling the target into the whole drafter, with a shared tokenizer. @tab:rw-position compares the families by what they require.

#figure(
  {
    set text(size: 11pt)
    table(columns: (1.4fr, auto, 1fr, 1.5fr, 1fr), align: (left, center, left, left, left),
      table.header[*Family*][*Second model*][*Reads target internals*][*Training*][*Different vocabularies*],
      [Target-only], [no], [some (layer skipping)], [none], [not applicable],
      [Modified model], [no], [yes], [a module per target, GPU-days], [not applicable],
      [Separate drafter, fully aligned], [yes], [no], [the whole drafter], [rarely],
      [This thesis], [yes], [no], [0.57M to 3.4M parameters, one T4 session per pair], [yes],
    )
    tnote[Training for this thesis: the LoRA adapter on the 68M and 160M drafters (@sec:training).]
  },
  caption: [Requirements of the method families],
) <tab:rw-position>

The closest work is OmniDraft, which pairs the same Llama-68M drafter with targets of other vocabularies and uses the same four task families as this thesis @ramakrishnan2025omnidraft. It brings together three of the techniques above, a cross-vocabulary n-gram cache, online distillation and a learned stopping head, and reports speed-ups of 1.22x to 1.70x after adaptation against 0.91x to 1.04x before. Its acceptance with a Qwen2 target is in @tab:rw-omnidraft, next to this thesis's results with Qwen2.5. Target versions, prompts and draft lengths differ, so the table shows only that an offline adapter reaches the same range as an online adaptive drafter with the same small model.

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

The setting of this thesis is the gap these works leave: a target that is fixed and seen only through its tokens, a drafter with another tokenizer, and an adaptation budget of one free GPU session per pair. Within it, the thesis combines the string-level bridge with copying caches, a folded LoRA alignment of the drafter trained offline on the target's answers, and an adaptive draft length. Its improvement is claimed over the untrained two-model baseline in that setting: the string-level bridge of Timor et al. where tokenizers differ, and plain speculative decoding where they do not.
