#import "../uet-thesis.typ": *
#import "../diagrams.typ": *

= Background and related work <ch:background>

#chapter-overview

This chapter has three parts. @sec:background explains, from the bottom up, the techniques that the draft adapter is built from. @sec:related presents the three works closest to this thesis in more detail than @sec:intro-related. @sec:proposal introduces SpecAdapt, the proposed approach, and compares it with them.

== Background <sec:background>

The first two parts explain how a language model generates text and why this is slow, and how speculative decoding shortens the work. The other four are techniques for a drafter that is misaligned with its target or wastes draft tokens.

=== Autoregressive language models <sec:bg-lm>

A language model operates on tokens, subword units of a fixed vocabulary that are each identified by a token ID (@sec:bg-bridge). Given the tokens so far, it assigns every vocabulary entry a probability of coming next. One entry is appended, and the model runs again on the longer sequence. This loop, autoregressive decoding, ends at a special end-of-sequence (EOS) token or at a length limit. A chat model only wraps the prompt in a fixed template that marks where its response begins.

All models in this thesis are decoder-only Transformers @vaswani2017attention. Each token becomes a vector, a stack of blocks refines it, and the vector that leaves the last block is the hidden state, from which the next token is predicted. In a block, self-attention gathers information from the current and earlier positions through a query, a key, a value and an output projection (q, k, v, o), and a feed-forward network then processes each position alone. In the Llama design @touvron2023llama, which the small models of this thesis follow, that network has 3 projections (gate, up, down). The 7 projections hold nearly all the weights of a block, which makes them the natural place to adapt a model (@sec:bg-lora).

@fig:llm: Panel (a) is the stack of blocks. Panel (b) opens one block, with its 7 projections as the boxes named $W$. Panel (c) is the decoding loop: the current token and the stored keys and values of earlier ones give the next.

#figure(
  {
    image("../../assets/llm_architecture.png", width: 89%)
    v(-2pt)
    text(size: 11pt)[Source: Y. Hu et al. @hu2025speculative.]
  },
  caption: [A decoder-only Transformer, one of its blocks and the decoding loop],
) <fig:llm>

The output layer, or language-model (LM) head, maps the hidden state to one unnormalised score per vocabulary entry, the logits, and the softmax function turns these into the next-token probability distribution (@eq:next-token). Greedy decoding, studied in this thesis, always takes the top-1 token, the most probable one, so the model alone determines the response. Sampled decoding draws one at random.

#formula([$ z = W h #h(2.6em) p(v) = e^(z_v) / (sum_(u in V) e^(z_u)) #h(2.6em) y = limits("argmax")_(v in V) thin p(v) $ <eq:next-token>],
  ($h$, [the final hidden state at the current position]),
  ($W$, [the weights of the LM head]),
  ($z$, [the logits, one $z_v$ for every vocabulary entry $v$]),
  ($V$, [the vocabulary of the model, with $u$ and $v$ as entries]),
  ($p(v)$, [the probability that entry $v$ comes next]),
  ($y$, [the next token under greedy decoding]),
)

Attention looks only backwards, so tokens added later never change the results of earlier positions. One forward pass through the model therefore gives a prediction after every position of its input, and the keys and values of earlier positions can be kept in a key-value (KV) cache @pope2023efficiently, so that each later pass processes only the newest token.

Even with the cache, every new token needs a pass through all the blocks, which transfers all the weights from memory to the processor. Leviathan et al. @leviathan2023fast observe that decoding with a large model is often memory-bandwidth bound: this weight transfer, and not the compute (FLOPs), sets the time of a pass. The passes are sequential, because each needs the token chosen by the one before, so a response takes as many slow steps as it has tokens.

@fig:passes: Each row is 1 pass. Grey tokens come from the cache, blue ones are read by the model, and the predictions are on the right. The first 3 passes generate 1 token each. The last reads 3 known tokens and predicts after each (green).

#figure(fig-passes, caption: [Forward passes with a key-value cache]) <fig:passes>

Chen et al. @chen2023accelerating observe that computing the logits of a short continuation in parallel, as in the last row, takes about as long as generating a single token. Verifying several tokens is thus nearly as cheap as generating one, once another model has proposed them.

=== Speculative decoding <sec:lit-spd>

Speculative decoding @leviathan2023fast is a decoding method in which a small language model, the drafter, proposes the next several tokens, the draft tokens, and the large model, the target, verifies all of them in a single forward pass. Accepted draft tokens are kept and the rest are discarded, so only the cost of the response is meant to change.

The method works in rounds. The drafter generates up to $K$ draft tokens one after the other, where $K$ is the draft length, and the target reads them in 1 pass, which gives its own prediction at every draft position and one beyond. Greedy verification, the case this thesis studies, accepts the longest prefix of the draft that matches the target's top-1 predictions and appends the target's own token at the first mismatch, so every round commits between 1 and $K + 1$ tokens of the target's own response, up to occasional FP16 rounding differences (@sec:exp-live). For sampled decoding, a modified rejection sampling @chen2023accelerating accepts or rejects each token and preserves the target's output distribution.

The speed-up comes from replacing target passes. Alone, the target needs 1 slow pass per token. With a drafter, a pass of about the same latency yields all accepted draft tokens and 1 more, and the drafter's own steps are short, as it is many times smaller. A pipeline changes only its decoding loop, not the target. With an 11-billion-parameter T5 target, Leviathan et al. measured a speed-up of 2 to 3 times with identical outputs.

@fig:spec-round: On the left, autoregressive decoding generates 1 token per pass. On the right, the drafter (lower box) proposes 4 draft tokens and the target (upper box) verifies them in 1 pass. The first 3 are accepted. The fourth (red) is replaced by the target's own token, so the pass yields 4 tokens.

#figure(
  {
    image("../../assets/speculative_round.png", width: 62%)
    v(-2pt)
    text(size: 11pt)[Source: Xia et al. @xia2024unlocking.]
  },
  caption: [Autoregressive decoding and one round of speculative decoding],
) <fig:spec-round>

The gain depends on how often a draft token is accepted, on the draft length and on the cost $c$ of a drafter step relative to a target step. Leviathan et al. model it with a per-token acceptance rate $alpha$ (@sec:bg-adaptive), and this thesis counts the same quantities directly. The acceptance rate, or acceptance, is the fraction of proposed tokens the target accepted (@eq:acceptance), where every token after the first rejection in a round counts as rejected. It is a per-block rate, lower than $alpha$: at $alpha = 0.6$ and $K = 3$, the model gives a block acceptance of about 39%. Tokens per target call and modeled cost per token (@eq:cost) turn the counts into what the speed-up formula assumes, with $c$ measured for each pair. Modeled cost is in target steps per generated token: the target alone costs 1 and lower is better. It is a proxy metric for latency, not a measurement.

#formula([$ "acceptance" = A / P $ <eq:acceptance>],
  ($A$, [tokens the target accepted, summed over all prompts]),
  ($P$, [tokens proposed to the target, from the drafter or the cache]),
)

#formula([$ "tokens per target call" = G / R #h(3em) "modeled cost per token" = (R + c dot S) / G $ <eq:cost>],
  ($G$, [tokens generated in the responses, summed over all prompts]),
  ($R$, [rounds, each 1 call of the target]),
  ($S$, [drafter steps (forward passes of the drafter)]),
  ($c$, [cost of 1 drafter step as a fraction of a target step]),
)

=== Cross-tokenizer <sec:bg-bridge>

A language model does not read characters. A tokenizer segments text into subword tokens from a fixed vocabulary, a frequent word as one token and a rare one as several, and the model reads and predicts their token IDs. Byte-pair encoding (BPE) @sennrich2016neural builds such a vocabulary by repeatedly merging the most frequent pair of neighbouring symbols, and SentencePiece @kudo2018sentencepiece learns one directly from raw text, with the space treated as an ordinary symbol. Tokenizer and vocabulary are fixed before the model is trained, so each model family has its own. The Llama drafter of this thesis uses a SentencePiece tokenizer with a vocabulary of 32,000 tokens, whereas the Qwen target @qwen2024qwen25 uses byte-level BPE with 151,643 regular tokens, and they mark a leading space differently.

Speculative decoding compares token IDs, not text. The target accepts a draft token when its own prediction has the same ID, and the drafter continues from the tokens the target committed, so both models must share one vocabulary. Otherwise, as @fig:tokenizers illustrates, the two tokenizers segment the same text into different subword tokens with different IDs. A draft token is then invalid for the target until it is mapped into the target vocabulary, and the committed response must be mapped back for the drafter. The mapping is not a lookup of single tokens: several draft tokens can form one target token, and the segmentation of a draft can depend on the characters before it, so a careless re-encoding could alter tokens already committed. The usual workaround, a same-family drafter, excludes the small models of every other family.

@fig:tokenizers: The text "the stamps" is 3 subword tokens for the Llama drafter (orange) and 2 for the Qwen target (blue). A leading symbol stands for a space.

#figure(fig-tokenizers, caption: [The same text under the drafter's and the target's tokenizers]) <fig:tokenizers>

Cross-tokenizer speculative decoding lifts this requirement by mapping between the vocabularies inside the decoding loop, so any small model can draft for any target. The simplest mapping is a translation through plain text @timor2025heterogeneous: the draft tokens are decoded to text, and the text is re-encoded with the target's tokenizer. It needs no training and keeps the target's output. It leaves two costs, which later techniques address: recurring sequences are translated again every time, and the two output distributions still differ.

=== N-gram caches <sec:bg-cache>

Generated responses frequently repeat expressions, identifiers or values that already appeared in the prompt or earlier in the response. Prompt lookup decoding#footnote[A. Saxena, Prompt Lookup Decoding, 2023: #web("https://github.com/apoorvumang/prompt-lookup-decoding").] exploits this repetition without any draft model. It matches the trailing n-gram, the last $n$ committed tokens, against earlier context and proposes the tokens that followed it there, leaving verification to the target so that any wrong proposal is simply rejected.

Because it relies purely on matching seen tokens, prompt lookup needs neither training nor a second model, yet its speed-up varies strongly with how repetitive the task is. On Spec-Bench @xia2024unlocking, it reaches 2.46x on summarization while dropping to 1.15x on translation.#footnote[Accessed 2026-11-28: #web("https://github.com/hemingkx/Spec-Bench/blob/main/Leaderboard.md").] Rather than replacing a neural drafter, which can predict novel text, such a cache offers a complementary, zero-cost shortcut whenever text recurs.

The same idea serves the translation between vocabularies. When one target token corresponds to several draft tokens, the mapping can be cached the first time it appears and reused later instead of translating again, as in the cache of OmniDraft (@fig:omnidraft-cache). Both caches are built only from text that has already been processed. A continuation cache saves drafter calls, a translation cache saves repeated translations.

#figure(
  {
    image("../../figures/omnidraft_ngram_cache.svg", width: 69%)
    v(-2pt)
    text(size: 11pt)[Source: Ramakrishnan et al. @ramakrishnan2025omnidraft, cropped to the translation step.]
  },
  caption: [The cross-vocabulary n-gram cache of OmniDraft],
) <fig:omnidraft-cache>

@fig:omnidraft-cache: The draft tokens enter the cross-vocabulary translator from the left. The drafter has split one word into 'f', 'la' and 'ke', and because the cache maps these 3 subword tokens to the single target token 'flake', the translator merges them before the target verifies the proposal. The target accepts 'Snow' and 'flake' and replaces the next token with its own prediction. Its output goes back to the drafter through the translator, and a new mapping, from 'st' and 'amps' to 'stamps', is added to the cache.

=== Distillation and low-rank adaptation <sec:bg-lora>

Even when a drafter shares the target's tokenizer, its draft tokens are rejected whenever its next-token distribution diverges from the target's. The standard remedy is knowledge distillation @hinton2015distilling, which trains a small student to imitate a large teacher. The student either matches the teacher's next-token probabilities or, in sequence-level distillation @kim2016sequence, is trained on text the teacher generated. Sequence-level distillation onto the teacher's own greedy outputs is particularly suited to greedy verification, since the drafter is trained directly on the predictions it will be verified against.

Training on a fixed response uses teacher forcing. At every position the student is conditioned on the correct tokens before it, not its own earlier predictions, and its weights are updated to make the correct next token more probable. Since all tokens of the response are known in advance, 1 forward pass trains every position at once. A drafter can be distilled offline, before decoding, or online, while it is in use, and @sec:related shows one work of each kind.

Updating every weight of a drafter for each target can still be costly in memory and compute. The low-rank adaptation (LoRA) of Hu et al. @hu2021lora keeps each original weight matrix frozen and learns an additive correction factored into two thin matrices of small inner rank (@eq:lora). Because the rank is much smaller than the matrix dimensions, only a small fraction of parameters is trained, and initialising one factor to zero ensures that training starts from the unmodified model. In their formulation, the product is scaled by a constant divided by the rank, a scalar factor that can be absorbed into the learned factors so that the adapted weight takes the form in @eq:lora.

#formula([$ W' = W + U D $ <eq:lora>],
  ($W'$, [the adapted weight matrix used in the layer]),
  ($W$, [the layer's original weight matrix, kept frozen]),
  ($D$, [low-rank down-projection of the layer's input to the rank]),
  ($U$, [low-rank up-projection to the layer's output, starts at zero]),
)

Once training finishes, the low-rank product can be merged directly into the frozen weights, preserving the original architecture and introducing, in the words of Hu et al., "no additional inference latency". Although Hu et al. adapt the query and value projections of attention in most experiments, the same parameterization applies to any linear layer, from individual attention and feed-forward projections to the LM head. Combined with teacher-output distillation, mergeable low-rank adapters offer an offline, zero-overhead way to align a drafter with a fixed target.

@fig:lora: An input vector $x$ passes in parallel through the frozen pretrained weights $W$ (blue) and a two-step low-rank branch (orange) that down-projects $x$ to rank $r$ through $A$ and up-projects it through $B$, corresponding to $D$ and $U$ in @eq:lora, before adding the two outputs into $h$. Initialising $A$ randomly and $B$ to zero starts training from the unmodified weights while keeping only the low-rank factors trainable.

#figure(
  {
    image("../../figures/lora_reparam.svg", width: 43.6%)
    v(-2pt)
    text(size: 11pt)[Source: Hu et al. @hu2021lora.]
  },
  caption: [Low-rank reparametrization of a weight matrix],
) <fig:lora>

=== Adaptive draft length <sec:bg-adaptive>

Leviathan et al. @leviathan2023fast model speculative decoding by assuming that each draft token is accepted independently with probability $alpha$. In expectation, one round yields #box[$\(1 - alpha^(K + 1)\) slash \(1 - alpha\)$] tokens, and run time improves by that factor divided by $K c + 1$. The #box[$k$-th] draft token is useful only if all preceding ones are accepted, which occurs with probability $alpha^k$, whereas its draft cost $c$ is always paid. The optimal fixed $K$ therefore depends on both $alpha$ and $c$.

A fixed $K$ optimizes only for an average over the sequence, yet the acceptance probability varies from token to token as text alternates between predictable spans and uncertain branch points. Adaptive draft length lets the drafter stop as soon as its next draft token appears unlikely to be accepted. A common signal is the entropy of the drafter's next-token distribution (@eq:entropy), which is low when one token dominates and high when many candidates compete.

#formula([$ H = - sum_(v in V) p(v) log p(v) $ <eq:entropy>],
  ($H$, [entropy of the drafter's next-token distribution, 0 when it is certain]),
  ($p(v)$, [the drafter's probability for vocabulary entry $v$]),
  ($V$, [the drafter's vocabulary]),
)

AdaEDL @agrawal2024adaedl converts this entropy into an approximate lower bound on token acceptance probability, $1 - sqrt(gamma H)$ for a constant $gamma$, and stops drafting once the bound falls below a threshold. It is "training-free", in contrast to methods that train a predictor of when to stop, and reports speed-ups of 10% to 57% over fixed draft lengths of 3, 7 or 16, while its own token rates show 2% to 10% over a fixed length of 3. The trained alternative is a small classifier that predicts from the drafter's state whether a draft token will be accepted and ends the round once a rejection becomes likely. Both work on the drafter's side alone and leave the target's output unchanged.

== Related work <sec:related>

The survey of Xia et al. @xia2024unlocking sorts speculative decoding methods by where the draft comes from: from the target itself, or from a separate, smaller drafter. Methods without a second model either copy from the prompt, retrieve continuations from a datastore or skip some of the target's layers, which needs no training but gains only as much as the text is predictable, or they train new modules on the target. Medusa @cai2024medusa adds heads that predict later tokens, and EAGLE @li2024eagle trains a small head on the target's internal features and reports 2.7x to 3.5x on LLaMA2-Chat 70B. Such a head reads the target's hidden states at every step and fits one target only.

This thesis belongs to the second group, which keeps a separate drafter and an unchanged target. Xia et al. name its weakness: it "necessitates extra effort to either train or identify a draft model that closely aligns with the target LLM". The three closest works reduce this effort in different ways.

=== DistillSpec <sec:rw-distillspec>

DistillSpec @zhou2024distillspec aligns the drafter with its target before the two are used together. The drafter generates responses to training prompts, and its weights are updated until its next-token distribution on these responses comes close to the target's. Decoding itself is unchanged, so an existing serving system can use the new drafter at once. With a T5 drafter of 77 million parameters and a target of 3 billion, decoding becomes 10% to 45% faster than standard speculative decoding.

The work shows that alignment can be trained and pays off in speed, but in a narrower setting than that of this thesis. Drafter and target share one tokenizer, the training needs the target's probabilities and not only its tokens, and all weights of the drafter are trained for one target, so another target means training the whole drafter again.

=== Heterogeneous vocabularies <sec:rw-timor>

Timor et al. @timor2025heterogeneous remove the need for a shared vocabulary. They give three algorithms that keep the target's output distribution. The first re-encodes the draft text with the target's tokenizer and accepts the tokens that match the target's exactly. The second stays with tokens and restricts the drafter to those that both vocabularies contain. The third applies rejection sampling to whole strings, at a cost that grows quickly with the length of the tokens. None of them trains anything, and the first two are the default for such pairs in a widely used library.

The first algorithm, the one this thesis starts from, reaches up to 2.8x over the target alone. But 6 of the 24 configurations in the main evaluation are slower than the target alone, down to 0.63x, and the authors note that "for cases with insufficiently fast or accurate drafters, our methods might fail". The translation maps draft tokens into the target vocabulary. It does not align the drafter's output distribution with the target's.

=== OmniDraft <sec:rw-omnidraft>

OmniDraft @ramakrishnan2025omnidraft is the closest work. It pairs one Llama drafter of 68 million parameters, the smaller drafter of this thesis, with targets of several families and combines three techniques: an n-gram cache that translates between the vocabularies (@fig:omnidraft-cache), online distillation that continues during decoding, and a small trained head that ends a round early.

With cross-tokenizer targets, the adapted drafter is 1.22x to 1.70x as fast as the target alone, against 0.91x to 1.04x before. The price is that training runs alongside decoding: the drafter's weights change while it serves, and every update needs the target's probabilities. The stopping head is tested only with Vicuna, which shares the drafter's tokenizer, and its use across tokenizers is left to future work.

== Proposed approach <sec:proposal>

Each of the three works solves part of the problem. DistillSpec aligns the drafter but needs a shared tokenizer, Timor et al. cross the tokenizers but leave the drafter as it is, and OmniDraft does both but trains while it decodes. What is missing is a cross-family drafter that is aligned with a fixed target once, before decoding, with little training or none. This thesis proposes SpecAdapt, a draft adapter for this case. It has a vocabulary bridge with caches, an alignment adapter merged into the drafter, and an adaptive draft length (@ch:method).

Compared with DistillSpec, SpecAdapt learns from the tokens the target generates, not from its probabilities, and it trains a low-rank correction of at most a few million parameters instead of the whole drafter. Compared with Timor et al., it keeps their translation through text as the baseline, adds a translation cache and a continuation cache, and aligns the drafter behind it. Compared with OmniDraft, all training ends before decoding starts, so no weight changes during decoding, and the stopping rule is also measured across tokenizers. @tab:rw-position sets them side by side.

#figure(
  {
    set text(size: 11pt)
    table(inset: (x: 5pt, y: 4pt), columns: (2.8cm, 3.4cm, 1fr, 3.4cm), align: left,
      table.header[*Method*][*Target output*][*Training*][*Tokenizers*],
      [DistillSpec], [probabilities], [whole drafter, before decoding], [must be shared],
      [Timor et al.], [tokens], [none], [may differ],
      [OmniDraft], [probabilities], [whole drafter, during decoding], [may differ],
      [SpecAdapt (this thesis)], [tokens], [small adapter, before decoding], [may differ],
    )
    tnote[#items[Target output: what the method reads from the target][Timor et al.: the translation through text][SpecAdapt: a LoRA adapter of 0.57M to 3.4M parameters, trained in 1 T4 session per pair (@sec:exp-alignment)]]
  },
  caption: [The three closest works and this thesis],
) <tab:rw-position>

The improvement is claimed over the untrained two-model baseline: the translation through text of Timor et al. where the tokenizers differ, and plain speculative decoding where they do not. The results are set against those of the other works in @sec:discussion.
