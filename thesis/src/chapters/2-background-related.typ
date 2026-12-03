#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Background and related work <ch:background>

== Autoregressive language models and Transformers <sec:bg-lm>

A language model reads and writes text as a sequence of _tokens_, the numbers of subword pieces in a fixed vocabulary, which @sec:bg-bridge looks at more closely. Given the tokens so far, it assigns every entry of the vocabulary a probability of coming next. One entry is chosen and appended, and the model runs again on the longer sequence. This loop is _autoregressive decoding_, and it ends when the model writes a special end-of-sequence (EOS) token or reaches a length limit. A chat model works in the same way. Its prompt is only wrapped in a fixed _chat template_, which marks where the user's message ends and the answer begins.

All models in this thesis compute these probabilities with a Transformer @vaswani2017attention in its decoder-only form, which reads a sequence and predicts how it continues. A table of learned _embeddings_ first turns each token into a vector. The vectors then pass through a stack of blocks, and each block refines them by adding its own result. The vector that leaves the last block at a position is the _hidden state_ of that position, and it holds what the model needs to predict the next token.

Each block has two parts. In the first, _self-attention_, a position gathers information from itself and the positions before it. Three learned linear projections turn its vector into a query (q), a key (k) and a value (v). The query is compared with the keys of the positions it may look at, their values are averaged with the better matches weighing more, and an output projection (o) maps the average back. The second part, the _feed-forward_ network, processes each position alone. In the Llama design @touvron2023llama, which the small models of this thesis follow, it uses three projections: one widens the vector (up), one computes a gate that scales each entry of the widened vector (gate), and one narrows the result again (down). These seven projections hold nearly all the weights of a block, which makes them the natural place to adapt a model (@sec:bg-lora).

@fig:llm: Panel (a) is the stack of blocks, with one opened up. Panel (b) follows a vector through a block: the coloured bars mark its query, key and value, and the seven boxes named $W$ are the projections. Panel (c) is the decoding loop: the current token and the stored keys and values of earlier ones give the next. Positional encoding (the order of the tokens) and normalization (the range of the numbers) play no further role here.

#figure(
  {
    image("../../assets/llm_architecture.png", width: 89%)
    v(-2pt)
    text(size: 11pt)[Source: Y. Hu et al. @hu2025speculative.]
  },
  caption: [A decoder-only Transformer, one of its blocks and the decoding loop],
) <fig:llm>

On top of Block N, where panel (a) stops, the output layer, or language-model (LM) head, turns the hidden state into one score per vocabulary entry. These scores are the _logits_, and the softmax function turns them into probabilities (@eq:next-token). _Greedy_ decoding always takes the most probable entry, so the model alone determines the answer. _Sampled_ decoding draws the entry at random according to the probabilities, so the same prompt can receive different answers. This thesis studies greedy decoding.

#formula([$ z = W h #h(2.6em) p(v) = e^(z_v) / (sum_(u in V) e^(z_u)) #h(2.6em) y = limits("argmax")_(v in V) thin p(v) $ <eq:next-token>],
  ($h$, [the final hidden state at the current position]),
  ($W$, [the weights of the output layer]),
  ($z$, [the logits, one score $z_v$ for every vocabulary entry $v$]),
  ($V$, [the vocabulary of the model, with $u$ and $v$ as entries]),
  ($p(v)$, [the probability that entry $v$ comes next]),
  ($y$, [the next token under greedy decoding]),
)

Because attention looks only backwards, tokens added later never change the results of earlier positions. This has two consequences. One pass through the model, a _forward pass_, gives a prediction after every position of its input, not only after the last one. And the keys and values of earlier positions can be computed once and stored in a _key-value (KV) cache_ @pope2023efficiently. The prompt is read in one pass that fills the cache, and each later pass processes only the newest token. Tokens that turn out to be unwanted are removed by cutting the cache back.

The cache avoids repeated computation, yet every new token still needs a pass through all the blocks, and every pass moves the weights of the whole model from memory to the processor. Leviathan et al. @leviathan2023fast observe that for a large model this transfer, and not the arithmetic, often sets the time of a pass. The passes cannot overlap either, because each one needs the token chosen by the one before. An answer therefore takes as many slow steps as it has tokens, while capacity for arithmetic is often left unused.

@fig:passes: In this and the later diagrams, blue marks the target, the large model that writes the answer, orange the small drafter introduced in the next section, and green the result the figure is about. After the prompt has been read, the target writes one token per pass, and every pass loads all of its weights. In the last row, three tokens are already known and are read together. The weights are loaded once, and the pass returns the target's prediction after each of the three.

#figure(fig-passes, caption: [Forward passes with a key-value cache]) <fig:passes>

The last row of @fig:passes is where the unused capacity can go. Chen et al. @chen2023accelerating observe that scoring a short continuation in parallel in this way takes about as long as producing a single token. Checking several tokens is thus nearly as cheap as writing one, provided that something else has guessed them first.

== Speculative decoding <sec:lit-spd>

The time of an answer is set by the number of sequential passes of the large model, and speculative decoding @leviathan2023fast reduces that number. A small _drafter_, itself a language model, guesses up to $K$ tokens and the large _target_ checks all of them in one pass, which gives its own choice at every guessed position and one beyond. Guesses are kept from the left while they agree with the target, and the target's own token is written at the first disagreement, so every round writes between one and $K + 1$ tokens. This is the greedy special case, the one this thesis studies. In its general form, for sampled decoding, the method accepts or rejects each guess by a modified rejection sampling @chen2023accelerating that keeps the target's output distribution unchanged.

@fig:round-example: The first two guesses agree and are kept (green), the third is replaced by the target's token (blue), so one target pass writes three tokens.

#figure(fig-round-example, caption: [One greedy speculative round]) <fig:round-example>

Because only tokens equal to the target's choices are kept, the output is the target's own greedy answer whatever the drafter proposes. The drafter changes the cost of the answer, never its text.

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

A language model does not read characters. A tokenizer cuts the text into subword pieces from a fixed vocabulary, a frequent word as one piece and a rare one as several, and the model reads and predicts the numbers of these pieces. Byte-pair encoding (BPE) @sennrich2016neural builds such a vocabulary by merging the most frequent pair of neighbouring symbols again and again, and SentencePiece @kudo2018sentencepiece learns one directly from raw text, with the space treated as an ordinary symbol. The vocabulary is fixed before the model is trained, so each model family has its own. The Llama drafter of this thesis uses a SentencePiece vocabulary of 32,000 pieces, whereas the Qwen target @qwen2024qwen25 uses BPE on bytes with 151,643 regular tokens, and the two mark the space before a word with different symbols.

Speculative decoding compares tokens, not text. The target accepts a guess when its own choice is the same token number, and the drafter continues from the tokens the target committed, so both models must share one vocabulary. Otherwise, as @fig:tokenizers illustrates, the same text becomes different pieces with different numbers. A guess means nothing to the target until it is translated, and the committed answer must be translated back for the drafter. Translation is not a lookup of single pieces: several drafter pieces can form one target piece, and the split of a guess can depend on the characters before it, so a careless re-encoding could alter tokens already committed. The usual workaround, a drafter from the target's own family, excludes the small models of every other family.

@fig:tokenizers: The text "the stamps" is three pieces for the Llama drafter (orange) and two for the Qwen target (blue). The symbol at the start of a piece stands for the space before the word.

#figure(fig-tokenizers, caption: [The same text in the drafter's and the target's vocabularies]) <fig:tokenizers>

Cross-tokenizer speculative decoding lifts this requirement by translating between the vocabularies inside the decoding loop, so any small model can draft for any target. Timor et al. @timor2025heterogeneous introduce lossless, training-free algorithms for this setting. The simplest works on strings: it decodes the drafter's tokens to text and re-encodes the text with the target's tokenizer, keeping the output distribution identical to the target's own. OmniDraft @ramakrishnan2025omnidraft adds a cache of vocabulary conversions (@sec:bg-cache) and a drafter that adapts to the target while it decodes.

Although Timor et al. report speed-ups of up to 2.8x, 6 of the 24 configurations in their main evaluation fall below 1.0x, down to 0.63x, and they observe that "for cases with insufficiently fast or accurate drafters, our methods might fail". Training-free string translation resolves the vocabulary mismatch, yet leaves two bottlenecks that motivate further draft-side adaptation: repeated re-tokenization of recurring sequences and low agreement from an unaligned drafter.

== N-gram caches <sec:bg-cache>

Generated answers frequently echo expressions, identifiers or values that already appeared in the prompt or earlier in the response. Prompt lookup decoding @saxena2023pld exploits this repetition without any draft model. It matches the trailing n-gram of committed tokens against earlier context and proposes the tokens that followed it there, leaving verification to the target so that any wrong guess is simply rejected.

Because it relies purely on matching seen tokens, prompt lookup needs neither training nor a second model, yet its speed-up varies strongly with how repetitive the task is. On Spec-Bench @specbench-leaderboard, it reaches 2.46x on summarization while dropping to 1.15x on translation. Rather than replacing a neural drafter, which can predict novel text, such a cache offers a complementary, zero-cost shortcut whenever predictable continuations recur.

OmniDraft applies n-gram caching to a second problem, cross-vocabulary translation. Whenever one target token corresponds to multiple draft tokens, an online cache records that mapping the first time it appears during decoding and reuses it on later occurrences to merge the draft sequence without running full translation again. Together, these two cache designs show how memories built solely from already-processed text can both bypass redundant drafter calls and amortise repeated vocabulary conversions.

@fig:omnidraft-cache: In OmniDraft's own overview, the drafter's guesses enter the cross-vocabulary translator from the left. The drafter has split one word into the three pieces 'f', 'la' and 'ke', and because the cache holds an entry that maps these pieces to the single target token 'flake', the translator merges them into that token before the target verifies the proposal. The target accepts 'Snow' and 'flake' and replaces the next token with its own choice. Its output goes back to the drafter through the translator, and a mapping not seen before, from 'st' and 'amps' to 'stamps', is added to the cache for later rounds.

#figure(
  {
    image("../../figures/omnidraft_ngram_cache.svg", width: 90%)
    v(-2pt)
    text(size: 11pt)[Source: Ramakrishnan et al. @ramakrishnan2025omnidraft, cropped to the translation step.]
  },
  caption: [The cross-vocabulary n-gram cache of OmniDraft],
) <fig:omnidraft-cache>

== Distillation and low-rank adaptation <sec:bg-lora>

Even when a drafter shares the target's tokenizer, its guesses are rejected whenever its token preferences diverge from the target's. The standard remedy is knowledge distillation @hinton2015distilling, which trains a small student to imitate a large teacher. The student either matches the teacher's next-token probabilities or, in _sequence-level_ distillation @kim2016sequence, is trained on text the teacher wrote. Sequence-level distillation onto the teacher's own greedy outputs is particularly suited to greedy verification, since the drafter is trained directly on the choices it will be checked against.

Training on a written answer uses _teacher forcing_. At every position the student is given the correct tokens before it, not its own earlier predictions, and its weights are adjusted to make the correct next token more probable. Since all tokens of the answer are known in advance, one forward pass trains every position at once. DistillSpec @zhou2024distillspec distils the target into the drafter before decoding, using text that the drafter itself generates, whereas OmniDraft performs the distillation online during decoding from the target's accepted and corrected tokens.

Updating every weight of a drafter for each target can still be costly in memory and compute. The low-rank adaptation (LoRA) of Hu et al. @hu2021lora keeps each original weight matrix frozen and learns an additive correction factored into two thin matrices of small inner rank (@eq:lora). Because the rank is much smaller than the matrix dimensions, only a small fraction of parameters is trained, and initialising one factor to zero ensures that training starts from the unmodified model. In their formulation, the product is scaled by a constant divided by the rank, a scalar factor that can be absorbed into the learned factors so that the adapted weight takes the form in @eq:lora.

#formula([$ W' = W + U D $ <eq:lora>],
  ($W'$, [the adapted weight matrix used in the layer]),
  ($W$, [the layer's original weight matrix, kept frozen]),
  ($D$, [learned matrix compressing the layer's input to the rank]),
  ($U$, [learned matrix expanding back to the layer's output, starts at zero]),
)

@fig:lora: An input vector $x$ passes in parallel through the frozen pretrained weights $W$ (blue) and a two-step low-rank branch (orange) that compresses $x$ to rank $r$ through $A$ and expands it back through $B$, corresponding to $D$ and $U$ in @eq:lora, before adding the two outputs into $h$. Initialising $A$ randomly and $B$ to zero starts training from the unmodified weights while keeping only the low-rank factors trainable.

#figure(
  {
    image("../../figures/lora_reparam.svg", width: 40%)
    v(-2pt)
    text(size: 11pt)[Source: Hu et al. @hu2021lora.]
  },
  caption: [Low-rank reparametrization of a weight matrix],
) <fig:lora>

Once training finishes, the low-rank product can be added directly into the frozen weights, preserving the original architecture and introducing, in the words of Hu et al., "no additional inference latency". Although Hu et al. adapt the query and value projections of attention in most experiments, the same parameterization applies to any linear layer, from individual attention and feed-forward projections to the output layer that scores the vocabulary. Combined with teacher-output distillation, mergeable low-rank adapters offer an offline, zero-overhead way to align a drafter with a fixed target.

== Adaptive draft length <sec:bg-adaptive>

Leviathan et al. @leviathan2023fast model speculative decoding by assuming that each guess is accepted independently with probability $alpha$. In expectation, one round writes #box[$\(1 - alpha^(K + 1)\) slash \(1 - alpha\)$] tokens, and run time improves by that factor divided by $K c + 1$. The #box[$k$-th] guess is useful only if all preceding guesses are accepted, which occurs with probability $alpha^k$, whereas its draft cost $c$ is always paid. The optimal fixed $K$ therefore depends on both $alpha$ and $c$.

A fixed $K$ optimizes only for an average over the sequence, yet the chance of acceptance varies from token to token as text alternates between predictable stretches and uncertain branch points. Adaptive draft length lets the drafter stop as soon as its next guess appears unlikely to be accepted. A common signal is the entropy of the drafter's next-token distribution (@eq:entropy), which is low when one token dominates and high when many candidates compete.

#formula([$ H = - sum_(v in V) p(v) log p(v) $ <eq:entropy>],
  ($H$, [entropy of the drafter's next-token distribution, 0 when it is certain]),
  ($p(v)$, [the drafter's probability for vocabulary entry $v$]),
  ($V$, [the drafter's vocabulary]),
)

AdaEDL @agrawal2024adaedl converts this entropy into an approximate lower bound on token acceptance probability, $1 - sqrt(gamma H)$ for a constant $gamma$, and stops drafting once the bound falls below a threshold. It is "training-free", in contrast to methods that train a predictor of when to stop, and reports speed-ups of 10% to 57% over fixed draft lengths of 3, 7 or 16, while its own token rates show 2% to 10% over a fixed length of 3. OmniDraft takes the trained approach, using a small stopping head that predicts from each proposed token whether it will be accepted and ends the round once rejection becomes likely. Together, these methods outline two lightweight stopping paradigms on the draft side: a zero-training entropy threshold and a learned classifier over draft confidence signals.

== Related work and the position of this thesis <sec:rw-families>

The survey of Xia et al. @xia2024unlocking sorts speculative decoding methods by where the draft comes from: from the target itself, out of text it has already seen or part of its own network, or from a separate, smaller drafter. Target-only methods copy from the prompt (@sec:bg-cache), retrieve continuations from a datastore or skip some of the target's layers. They need no training, but their gain depends on how predictable the text is.

The fastest methods train new modules on the target itself. Medusa @cai2024medusa adds heads that each predict a later token. EAGLE @li2024eagle trains a small autoregressive head on the target's internal features and reports 2.7x to 3.5x on LLaMA2-Chat 70B. The price is what this thesis rules out: the head reads the target's hidden states at every step, it is trained for one target (for the 70B model, a decoder layer "with fewer than 1B parameters", trained "in 1-2 days on 4x A100 (40G) GPUs"), and the serving system must be changed to run it.

The family of this thesis keeps a separate drafter. On Spec-Bench @specbench-leaderboard, a 68-million-parameter drafter for Vicuna-7B gives 1.79x on an RTX 3090, with 2.28 tokens per decoding step. Xia et al. name the weakness of the family: it "necessitates extra effort to either train or identify a draft model that closely aligns with the target LLM". That effort usually means distilling the target into the whole drafter, with a shared tokenizer. @tab:rw-position compares the families by what they require.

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

The closest work is OmniDraft @ramakrishnan2025omnidraft, which pairs the same Llama-68M drafter with targets of other vocabularies on the four task families of this thesis. It combines three of the techniques above, a cross-vocabulary n-gram cache, online distillation and a learned stopping head, reporting speed-ups of 1.22x to 1.70x after adaptation against 0.91x to 1.04x before. @tab:rw-omnidraft sets its acceptance with Qwen2 next to this thesis's with Qwen2.5. Target versions, prompts and draft lengths differ, so the table shows only that an offline adapter reaches the range of an online adaptive drafter.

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
    tnote[OmniDraft @ramakrishnan2025omnidraft: its own test prompts, draft length not stated for this table. This thesis: pair P2, 80 validation prompts per task, three guesses per round, text bridge, oracle replay. Not a matched comparison.]
  },
  caption: [Acceptance of the same drafter with a Qwen target],
) <tab:rw-omnidraft>

The thesis targets the gap these works leave: a fixed target seen only through its tokens, a drafter with another tokenizer, and one free GPU session per pair for adaptation. It combines the string-level bridge with copying caches, a folded LoRA alignment of the drafter trained offline on the target's answers, and an adaptive draft length. Its improvement is claimed over the untrained two-model baseline: the string-level bridge of Timor et al. where tokenizers differ, and plain speculative decoding where they do not.
