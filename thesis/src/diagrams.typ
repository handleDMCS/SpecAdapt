// Diagrams for the thesis, drawn with CeTZ. Thesis palette (mentor, 2026-11-28), at most three
// colours per figure, used as light tints behind black text: blue = the target model, orange = the
// drafter, green = the highlighted result. Light grey is neutral (committed text). Dashed outlines
// mark optional or held-back parts. Example tokens and values in diagrams are made up, not data.
#import "@preview/cetz:0.4.2": canvas, draw

#let blue = rgb("#0072B2")
#let orange = rgb("#E69F00")
#let green = rgb("#009E73")
#let tgt = blue.lighten(72%)
#let drf = orange.lighten(62%)
#let hi = green.lighten(68%)
#let grey = luma(228)
#let note(body) = text(fill: green.darken(25%), weight: "bold", body)

#let nd(c, w, h, body, fill: white, dash: none, size: 9.5pt, weight: "regular") = {
  let (x, y) = c
  draw.rect((x - w / 2, y - h / 2), (x + w / 2, y + h / 2), fill: fill, radius: 0.08,
       stroke: (paint: black, thickness: 0.6pt, dash: dash))
  draw.content((x, y), box(width: (w - 0.35) * 1cm, {
    set par(justify: false, first-line-indent: 0pt, leading: 0.4em)
    set text(size: size, weight: weight, hyphenate: false)
    align(center, body)
  }))
}

#let dm(c, w, h, body, size: 9pt) = {
  let (x, y) = c
  draw.line((x, y + h / 2), (x + w / 2, y), (x, y - h / 2), (x - w / 2, y), close: true,
       fill: white, stroke: 0.6pt)
  draw.content((x, y), box(width: (w * 0.62) * 1cm, {
    set par(justify: false, first-line-indent: 0pt, leading: 0.4em)
    set text(size: size, hyphenate: false)
    align(center, body)
  }))
}

// A decision as a flat hexagon: as tall as a box, so a row of a compact flowchart keeps its height.
#let hx(c, w, h, body, size: 8.5pt, inset: 0.42) = {
  let (x, y) = c
  draw.line((x - w / 2, y), (x - w / 2 + inset, y + h / 2), (x + w / 2 - inset, y + h / 2), (x + w / 2, y),
       (x + w / 2 - inset, y - h / 2), (x - w / 2 + inset, y - h / 2), close: true, fill: white, stroke: 0.6pt)
  draw.content((x, y), box(width: (w - 2 * inset - 0.1) * 1cm, {
    set par(justify: false, first-line-indent: 0pt, leading: 0.4em)
    set text(size: size, hyphenate: false)
    align(center, body)
  }))
}

#let ar(..pts, dash: none) = draw.line(..pts, stroke: (paint: black, thickness: 0.6pt, dash: dash),
  mark: (end: ">", fill: black, scale: 0.7))
#let ln(..pts, dash: none) = draw.line(..pts, stroke: (paint: black, thickness: 0.6pt, dash: dash))
#let lb(c, body, anchor: "center", size: 8.5pt, style: "italic", angle: 0deg) = draw.content(
  c, {
    set par(justify: false, first-line-indent: 0pt, leading: 0.4em)
    text(size: size, style: style, hyphenate: false, body)
  }, anchor: anchor, angle: angle)
#let tag(c, body, anchor: "west") = draw.content(c, text(size: 9.5pt, weight: "bold", body), anchor: anchor)

// Figure: target-only decoding versus speculative decoding (schematic).
#let fig-timeline = canvas({
  import draw: *
  tag((0, 2.2), [Target alone])
  for i in range(6) { nd((3.3 + i * 1.2, 2.2), 1.0, 0.6, [T], fill: tgt) }
  lb((10.4, 2.2), [6 target passes → 6 tokens], anchor: "west", style: "normal", size: 9pt)
  tag((0, 0.7), [Speculative])
  let gains = ([+3 tokens], [+1 token], [+2 tokens])
  for r in range(3) {
    let x0 = 2.85 + r * 2.5
    for j in range(3) { nd((x0 + j * 0.42, 0.7), 0.36, 0.6, [d], size: 8pt, fill: drf) }
    nd((x0 + 1.75, 0.7), 1.0, 0.6, [T], fill: tgt)
    lb((x0 + 1.0, -0.05), gains.at(r))
  }
  lb((10.4, 0.7), note[3 target passes → 6 tokens], anchor: "west", style: "normal", size: 9pt)
  nd((3.0, -1.0), 0.6, 0.45, [T], fill: tgt, size: 8pt)
  lb((3.45, -1.0), [1 target forward pass (expensive)], anchor: "west", style: "normal")
  nd((8.6, -1.0), 0.36, 0.45, [d], size: 8pt, fill: drf)
  lb((8.95, -1.0), [1 drafter step (cheap)], anchor: "west", style: "normal")
})

// Figure: accepted against rejected draft tokens in one round, adapted from Figure 2 of Y. Hu et al. (2025).
// Numbers are positions in the response, not data.
#let fig-guesses = canvas({
  import draw: *
  let g(i) = 3.45 + i * 0.72
  let o(i) = 9.55 + i * 0.72
  let tick(x, y) = draw.line((x - 0.13, y), (x - 0.03, y - 0.12), (x + 0.16, y + 0.14), stroke: 1.1pt)
  let cross(x, y) = {
    draw.line((x - 0.12, y - 0.12), (x + 0.12, y + 0.12), stroke: 1.1pt)
    draw.line((x - 0.12, y + 0.12), (x + 0.12, y - 0.12), stroke: 1.1pt)
  }
  let round(y, title, fills, written) = {
    tag((0, y + 0.85), title)
    nd((0.95, y), 1.9, 0.75, [Drafter], fill: drf)
    ar((1.9, y), (g(0) - 0.33, y))
    for i in range(3) { nd((g(i), y), 0.66, 0.6, [#(i + 1)], fill: fills.at(i)) }
    ar((g(2) + 0.33, y), (6.1, y))
    nd((7.05, y), 1.9, 0.75, [Target], fill: tgt)
    ar((8.0, y), (o(0) - 0.33, y))
    for (i, f) in written.enumerate() { nd((o(i), y), 0.66, 0.6, [#(i + 1)], fill: f) }
  }
  lb((g(1), 4.0), [3 draft tokens])
  lb((7.05, 4.0), [1 pass])
  lb((o(0) - 0.33, 4.0), [committed tokens], anchor: "west")
  round(3.15, [(a) All accepted], (drf, drf, drf), (hi, hi, hi, tgt))
  for i in range(3) { tick(g(i), 2.6) }
  lb((o(0) + 0.36, 2.6), [accepted])
  lb((o(3), 2.6), [target's own])
  lb((12.75, 3.15), note[1 pass, 4 tokens], anchor: "west", style: "normal", size: 9pt)
  round(0.95, [(b) First rejected], (drf, grey, grey), (tgt,))
  cross(g(0), 0.4)
  lb((g(0) + 0.33, 0.4), [rest discarded], anchor: "west")
  lb((o(0) - 0.33, 0.4), [target's own], anchor: "west")
  lb((12.75, 0.95), text(weight: "bold")[1 pass, 1 token], anchor: "west", style: "normal", size: 9pt)
  lb((12.75, 0.4), [drafting time wasted], anchor: "west")
})

// Figure: the passes of a decoder with a key-value cache (made-up tokens).
#let fig-passes = canvas({
  import draw: *
  let cell(i) = 3.35 + i * 1.12
  let out(i) = 12.35 + i * 1.12
  let row(y, name, cached, read, predicted) = {
    tag((0, y), name)
    for (i, t) in cached.enumerate() { nd((cell(i), y), 1.04, 0.6, t, fill: grey, size: 9pt) }
    for (i, t) in read.enumerate() { nd((cell(cached.len() + i), y), 1.04, 0.6, t, fill: tgt, size: 9pt) }
    for (i, t) in predicted.enumerate() {
      nd((out(i), y), 1.04, 0.6, t, fill: if predicted.len() > 1 { hi } else { white }, size: 9pt)
    }
    ar((cell(cached.len() + read.len() - 1) + 0.52, y), (out(0) - 0.52, y))
  }
  lb((cell(0) - 0.52, 3.35), [tokens in the sequence], anchor: "west")
  lb((out(0) - 0.52, 3.35), [predicted next], anchor: "west")
  row(2.8, [Read the prompt], (), ([Tom], [has], [12]), ([apples],))
  row(1.97, [Decode 1 token], ([Tom], [has], [12]), ([apples],), ([and],))
  row(1.14, [Decode 1 token], ([Tom], [has], [12], [apples]), ([and],), ([5],))
  row(0.0, [Verify a block], ([Tom], [has], [12]), ([apples], [and], [5]), ([and], [5], [ate]))
  lb((out(2) + 0.52, -0.52), note[3 predictions, weights loaded once], anchor: "east", style: "normal")
  nd((0.3, -1.1), 0.6, 0.4, [], fill: grey)
  lb((0.75, -1.1), [stored in the KV cache], anchor: "west", style: "normal")
  nd((4.9, -1.1), 0.6, 0.4, [], fill: tgt)
  lb((5.35, -1.1), [read in this pass], anchor: "west", style: "normal")
  lb((10.6, -1.1), [each row is 1 pass], anchor: "west", style: "normal")
})

// Figure: the same text under two tokenizers (made-up split).
#let fig-tokenizers = canvas({
  import draw: *
  tag((0, 2.0), [Text])
  lb((5.4, 2.0), ["the stamps"], anchor: "west", style: "normal", size: 10pt)
  tag((0, 0.9), [Llama drafter (SentencePiece)])
  nd((6.0, 0.9), 1.3, 0.6, [▁the], fill: drf)
  nd((7.45, 0.9), 1.3, 0.6, [▁st], fill: drf)
  nd((8.9, 0.9), 1.3, 0.6, [amps], fill: drf)
  tag((0, -0.3), [Qwen target (byte-level BPE)])
  nd((6.0, -0.3), 1.3, 0.6, [Ġthe], fill: tgt)
  nd((8.2, -0.3), 2.7, 0.6, [Ġstamps], fill: tgt)
  lb((10.0, 0.3), [different subword tokens, \ different token IDs], anchor: "west")
})

// Figure: the simple text bridge.
#let fig-text-bridge = canvas({
  import draw: *
  let h = 1.8
  nd((1.15, 0), 2.2, h, [Draft tokens], fill: drf, size: 9pt)
  nd((4.0, 0), 2.8, h, [Decode with the text before it, keep the new characters], size: 9pt)
  nd((7.15, 0), 2.7, h, [Re-encode with the last 16 committed tokens], size: 9pt)
  dm((10.4, 0), 3.0, 2.2, [Committed tokens unchanged?], size: 8.5pt)
  nd((13.8, 0), 2.4, h, [Proposal: new target tokens (at most $K$)], fill: tgt, size: 9pt)
  nd((10.4, -2.55), 2.8, 1.0, [Encode the new characters alone], size: 9pt)
  ar((2.25, 0), (2.6, 0))
  ar((5.4, 0), (5.8, 0))
  ar((8.5, 0), (8.9, 0))
  ar((11.9, 0), (12.6, 0))
  lb((12.25, 0.3), [yes])
  ar((10.4, -1.1), (10.4, -2.05))
  lb((10.65, -1.55), [no], anchor: "west")
  lb((10.15, -1.55), note[committed tokens are never rewritten], anchor: "east", style: "normal")
  ar((11.8, -2.55), (13.8, -2.55), (13.8, -0.9))
})

// Figure: the continuation cache (made-up tokens).
#let fig-cache = canvas({
  import draw: *
  let x(i) = 3.0 + i * 1.5
  let w = 1.35
  tag((0, 1.8), [Prompt])
  for (i, t) in ([Tom], [has], [12], [apples], [and], [buys], [5], [more]).enumerate() {
    nd((x(i), 1.8), w, 0.6, t, fill: if i in (0, 1, 2) { hi } else if i in (3, 4, 5) { tgt } else { white })
  }
  tag((0, 0), [Response so far])
  for (i, t) in ([So], [Tom], [has], [12]).enumerate() {
    nd((x(i), 0), w, 0.6, t, fill: if i in (1, 2, 3) { hi } else { white })
  }
  for (i, t) in ([apples], [and], [buys]).enumerate() {
    nd((x(4 + i), 0), w, 0.6, t, dash: "dashed", fill: tgt)
  }
  ar((x(2), 0.35), (x(1), 1.45))
  lb((x(1) - 0.05, 0.9), [(1) match the longest \ trailing n-gram], anchor: "east")
  ar((x(3), 1.45), (x(4), 0.35))
  lb((x(4) + 0.05, 0.9), [(2) propose what came next, \ without calling the drafter], anchor: "west")
})

// Figure: three modules with their components or alternative methods.
#let fig-module-tree = canvas({
  let modules = (
    ([*M1*  Vocabulary bridge], [Text translation \ and its cache], [Continuation \ cache]),
    ([*M2*  Logit alignment], [*T1* \ Output adapter], [*T2* \ LoRA adapter]),
    ([*M3*  Adaptive draft length], [*Entropy rule* \ Training-free], [*Logistic rule* \ Learned]),
  )
  let center = 7.5
  let pitch = 5.0
  let leaf-offset = 1.23
  ln((center, 2.69), (center, 2.45))
  ln((center - pitch, 2.45), (center + pitch, 2.45))
  nd((center, 3.0), 3.0, 0.62, [SpecAdapt], fill: drf, size: 10pt, weight: "bold")
  for (index, (module, left, right)) in modules.enumerate() {
    let x = center + (index - 1) * pitch
    ln((x, 2.45), (x, 2.21))
    ln((x, 1.59), (x, 1.33))
    ln((x - leaf-offset, 1.33), (x + leaf-offset, 1.33))
    for (offset, label) in ((-leaf-offset, left), (leaf-offset, right)) {
      ln((x + offset, 1.33), (x + offset, 1.07))
      nd((x + offset, 0.65), 2.35, 0.84, label, size: 9pt)
    }
    nd((x, 1.9), 4.75, 0.62, module, fill: drf, size: 10pt)
  }
  lb((3.75, -0.1), [#note[T0]  Untrained drafter + M1 + entropy rule], style: "normal", size: 9.5pt)
  lb((11.25, -0.1), [#note[Full method]  M1 + T2 + logistic rule], style: "normal", size: 9.5pt)
})

// Figure: one SpecAdapt round as a flowchart. Three columns and four rows of equal pitch, kept
// under 4.8 cm high so that it fits below the text of its page (page fill, 2026-11-29).
#let fig-round-flow = canvas({
  import draw: *
  let c1 = 2.9
  let c2 = 8.0
  let c3 = 13.1
  let h = 0.78
  let p = 1.33
  let (r1, r2, r3, r4) = (3 * p, 2 * p, p, 0)
  let (w1, w2, w3, wd) = (3.8, 4.0, 3.9, 4.4)
  let left = 0.5
  let right = 15.55
  let s = 8.5pt
  // Row 1
  nd((c1, r1), w1, h, [Text committed so far], fill: grey, size: s)
  hx((c2, r1), wd, h, [Trailing n-gram in cache?])
  nd((c3, r1), w3, h, [Propose the cached continuation], fill: hi, size: s)
  // Row 2
  nd((c1, r2), w1, h, [Drafter proposes up to $K$ tokens or until the rule stops], fill: drf, size: s)
  hx((c2, r2), wd, h, [Translation in cache?])
  nd((c3, r2), w3, h, [Reuse the cached translation], fill: hi, size: s)
  // Row 3
  nd((c1, r3), w1, h, [Stop at the EOS token or length limit], dash: "dashed", size: s)
  nd((c2, r3), w2, h, [Translate through text and cache it], size: s)
  nd((c3, r3), w3, h, [Proposal of target tokens], fill: grey, size: s)
  // Row 4
  nd((c3, r4), w3, h, [Target verifies it in 1 pass], fill: tgt, size: s)
  nd((c2, r4), w2, h, [Commit the accepted prefix plus 1 target token], size: s)
  nd((c1, r4), w1, h, [Add the new tokens to the response and cache], size: s)
  // Arrows. The "no" branch of the first decision turns left in the middle of the gap between rows.
  let mid = (r1 + r2) / 2
  ar((c1 + w1 / 2, r1), (c2 - wd / 2, r1))
  ar((c2 + wd / 2, r1), (c3 - w3 / 2, r1)); lb(((c2 + wd / 2 + c3 - w3 / 2) / 2, r1 + 0.2), [yes], size: 8pt)
  ar((c2, r1 - h / 2), (c2, mid), (c1, mid), (c1, r2 + h / 2)); lb((c2 + 0.12, (r1 - h / 2 + mid) / 2), [no], anchor: "west", size: 8pt)
  ar((c1 + w1 / 2, r2), (c2 - wd / 2, r2))
  ar((c2 + wd / 2, r2), (c3 - w3 / 2, r2)); lb(((c2 + wd / 2 + c3 - w3 / 2) / 2, r2 + 0.2), [yes], size: 8pt)
  ar((c2, r2 - h / 2), (c2, r3 + h / 2)); lb((c2 + 0.12, (r2 + r3) / 2), [no], anchor: "west", size: 8pt)
  ar((c2 + w2 / 2, r3), (c3 - w3 / 2, r3))
  ar((c3, r2 - h / 2), (c3, r3 + h / 2))
  ar((c3 + w3 / 2, r1), (right, r1), (right, r3), (c3 + w3 / 2, r3))
  ar((c3, r3 - h / 2), (c3, r4 + h / 2))
  ar((c3 - w3 / 2, r4), (c2 + w2 / 2, r4))
  ar((c2 - w2 / 2, r4), (c1 + w1 / 2, r4))
  ar((c1, r4 + h / 2), (c1, r3 - h / 2)); lb((c1 + 0.12, (r3 + r4) / 2), [done], anchor: "west", size: 8pt)
  ar((c1 - w1 / 2, r4), (left, r4), (left, r1), (c1 - w1 / 2, r1))
  lb((left - 0.24, (r1 + r4) / 2), [next round], angle: 90deg, size: 8pt)
})

// Figure: where the two adapters sit in the drafter.
#let drafter-stack(ox, title, head-fill, proj-fill, head-text) = {
  import draw: *
  let cx = ox + 3.2
  nd((cx, 0), 5.0, 0.7, [Token embeddings], fill: drf)
  for (b, y) in ((1, 1.55), (2, 3.35)) {
    rect((cx - 3.3, y - 0.7), (cx + 3.3, y + 0.7), radius: 0.08, stroke: 0.6pt)
    content((cx, y + 0.42), text(size: 8.5pt)[Block #b: attention and feed-forward])
    for (i, p) in ([q], [k], [v], [o], [gate], [up], [down]).enumerate() {
      nd((cx - 2.76 + i * 0.92, y - 0.2), 0.86, 0.55, p, fill: proj-fill, size: 7.5pt)
    }
  }
  nd((cx, 4.85), 5.0, 0.8, head-text, fill: head-fill)
  lb((cx, 5.82), [logits over the 32,000-token vocabulary], style: "normal")
  ar((cx, 0.35), (cx, 0.85))
  ar((cx, 2.25), (cx, 2.65))
  ar((cx, 4.05), (cx, 4.45))
  ar((cx, 5.25), (cx, 5.62))
  if title != none { content((cx, -0.75), text(size: 9.5pt, weight: "bold", title)) }
}
#let stack-t1(ox, title) = drafter-stack(ox, title, tgt, drf, [LM head $+ U D h + b$])
#let stack-t2(ox, title) = drafter-stack(ox, title, drf, tgt, [LM head])
#let adapter-legend(x, y, gap) = {
  nd((x, y), 0.6, 0.4, [], fill: drf)
  lb((x + 0.45, y), [frozen], anchor: "west", style: "normal")
  nd((x + gap, y), 0.6, 0.4, [], fill: tgt)
  lb((x + gap + 0.45, y), [adapted, merged into the drafter after training], anchor: "west", style: "normal")
}
#let fig-adapters = canvas({
  stack-t1(0, [(a) T1: output adapter])
  stack-t2(8.0, [(b) T2: LoRA])
  adapter-legend(1.6, -1.5, 3.0)
})

// Figures: each half of fig-adapters on its own, enlarged, for the subsections on T1 and T2.
#let adapter-alone(stack) = scale(108%, reflow: true, canvas({
  stack(0, none)
  adapter-legend(-0.55, -0.9, 2.0)
}))
#let fig-adapter-t1 = adapter-alone(stack-t1)
#let fig-adapter-t2 = adapter-alone(stack-t2)

// Figure: how a training example is built.
#let fig-training-data = canvas({
  import draw: *
  let h = 1.05
  nd((1.5, 2.3), 2.6, h, [Training prompt])
  nd((5.3, 2.3), 3.2, h, [Target, greedy, recorded once], fill: tgt)
  nd((9.6, 2.3), 3.0, h, [The target's own response], fill: hi)
  ar((2.8, 2.3), (3.7, 2.3))
  ar((6.9, 2.3), (8.1, 2.3))
  nd((2.6, 0), 4.6, h, [Prompt and a blank line], fill: drf)
  nd((8.3, 0), 6.4, h, [Target's response in drafter tokens], fill: hi)
  nd((12.35, 0), 1.3, h, [EOS], dash: "dashed")
  ar((9.6, 2.3 - h / 2), (9.6, h / 2))
  ar((1.5, 2.3 - h / 2), (1.5, h / 2))
  lb((2.6, -0.85), [no loss])
  lb((8.3, -0.85), [loss on each next token])
  lb((12.35, -1.05), [only if the target \ generated it])
})

// Figure: oracle record-then-replay.
#let fig-oracle = canvas({
  import draw: *
  let h = 1.25
  tag((0, 3.6), [Record once per prompt (rented GPU)])
  nd((1.4, 2.4), 2.6, h, [Prompt])
  nd((5.2, 2.4), 3.2, h, [Target (7B), greedy decoding], fill: tgt)
  nd((9.7, 2.4), 3.6, h, [Stored response with its model and software versions], fill: tgt)
  ar((2.7, 2.4), (3.6, 2.4))
  ar((6.8, 2.4), (7.9, 2.4))
  tag((0, 0.95), [Replay once per drafter (target not loaded)])
  nd((1.6, -0.4), 3.0, h, [Drafter and bridge propose], fill: drf)
  nd((6.0, -0.4), 3.8, h, [Verify each draft token against the stored token])
  nd((10.6, -0.4), 3.6, h, [Counts: proposed and accepted tokens, rounds], fill: hi)
  ar((3.1, -0.4), (4.1, -0.4))
  ar((7.9, -0.4), (8.8, -0.4))
  ar((9.7, 2.4 - h / 2), (9.7, 1.4), (6.9, 1.4), (6.9, -0.4 + h / 2))
  ar((6.0, -0.4 - h / 2), (6.0, -1.5), (1.6, -1.5), (1.6, -0.4 - h / 2))
  lb((3.75, -1.8), [the stored token is committed, then the next round starts])
})

// Figure: how the oracle is merged into the dataset.
#let fig-oracle-data = canvas({
  import draw: *
  // Boxes of this figure share one size, leading and padding so their text does not touch the frame.
  let bx(c, w, h, body, fill: white) = {
    let (x, y) = c
    draw.rect((x - w / 2, y - h / 2), (x + w / 2, y + h / 2), fill: fill, radius: 0.08,
         stroke: (paint: black, thickness: 0.6pt))
    draw.content((x, y), box(width: (w - 0.5) * 1cm, {
      set par(justify: false, first-line-indent: 0pt, leading: 0.55em)
      set text(size: 9pt, hyphenate: false)
      align(center, body)
    }))
  }
  let top = 2.85
  bx((2.0, top), 3.2, 2.5, [*Prompt sets* \ Training, 1,440 \ Validation, 320 \ Test, 400])
  bx((6.75, top), 3.9, 2.5, [*Each target* \ Vicuna-7B v1.5 and Qwen2.5-7B, \ greedy, FP16, at most 256 tokens, once per prompt], fill: tgt)
  bx((12.1, top), 4.4, 2.5, [*Oracle record* \ prompt ID and hash \ response tokens $y^*_1, dots, y^*_N$ \ stop: EOS or length], fill: tgt)
  bx((12.1, 0.45), 4.4, 1.3, [*Merge* \ join by prompt ID, \ check the prompt hash])
  ar((3.6, top), (4.8, top))
  ar((8.7, top), (9.9, top))
  ar((12.1, top - 1.25), (12.1, 0.45 + 0.65))
  ar((2.0, top - 1.25), (2.0, 0.45), (9.9, 0.45))
  let xs = (2.6, 7.35, 12.1)
  let bodies = ([*Training:* labels, the response in the drafter's own tokens], [*Validation:* replay, verify drafts and select settings], [*Test:* replay once, final evaluation])
  ln((12.1, 0.45 - 0.65), (12.1, -0.45))
  ln((2.6, -0.45), (12.1, -0.45))
  for (x, body) in xs.zip(bodies) {
    ar((x, -0.45), (x, -0.85))
    bx((x, -1.45), 4.4, 1.2, body, fill: drf)
  }
})

// Figure: the experimental pipeline.
#let fig-pipeline = canvas({
  import draw: *
  nd((1.4, 1.8), 2.4, 1.1, [5 datasets])
  nd((4.85, 1.8), 3.1, 1.1, [Deduplicate, fix the test set, split])
  nd((8.45, 1.8), 2.9, 1.1, [Record target responses once], fill: tgt)
  nd((12.1, 1.8), 3.0, 1.1, [Train adapters on the training set], fill: drf)
  nd((12.1, 0), 3.0, 1.1, [Select by top-1 agreement], fill: drf)
  nd((8.45, 0), 2.9, 1.1, [Merge the adapter, fit the rule], fill: drf)
  nd((4.85, 0), 3.1, 1.1, [Replay on the validation prompts])
  nd((1.4, 0), 2.4, 1.1, [Results], fill: hi)
  nd((4.85, 3.7), 3.1, 1.1, [Test set, for the final evaluation], dash: "dashed")
  ar((2.6, 1.8), (3.3, 1.8))
  ar((6.4, 1.8), (7.0, 1.8))
  ar((9.9, 1.8), (10.6, 1.8))
  ar((12.1, 1.25), (12.1, 0.55))
  ar((10.6, 0), (9.9, 0))
  ar((7.0, 0), (6.4, 0))
  ar((3.3, 0), (2.6, 0))
  ar((4.85, 2.35), (4.85, 3.15), dash: "dashed")
})

// Figure: the stopping rule inside one round (made-up tokens and entropy values).
#let fig-stop-rule = canvas({
  import draw: *
  let h = 0.85
  let xs = (3.55, 6.45, 9.35)
  let toks = ([" There"], [" are"], [" 12"])
  let notes = ([high confidence \ (entropy 0.3)], [high confidence \ (entropy 0.6)], [low confidence \ (entropy 2.9)])
  let verdicts = ([draft another], [draft another], [stop])
  nd((1.0, 2.0), 1.9, h, [Committed text], fill: grey)
  for (i, x) in xs.enumerate() {
    lb((x, 2.8), [draft token #(i + 1)], style: "normal")
    nd((x, 2.0), 1.9, h, toks.at(i), fill: drf)
    lb((x, 1.1), notes.at(i), style: "normal")
    lb((x, 0.5), if i == 2 { note(verdicts.at(i)) } else { verdicts.at(i) })
  }
  ar((1.95, 2.0), (2.6, 2.0))
  ar((4.5, 2.0), (5.5, 2.0))
  ar((7.4, 2.0), (8.4, 2.0))
  lb((12.15, 2.8), [token 4: not drafted], style: "normal")
  nd((12.15, 2.0), 1.9, h, [], dash: "dashed")
  ar((10.3, 2.0), (11.2, 2.0), dash: "dashed")
  nd((6.0, -0.75), 7.0, 1.05, [Proposal: all 3 draft tokens, the low-confidence one included], fill: hi)
  nd((12.15, -0.75), 2.9, 1.05, [Target verifies it in 1 pass], fill: tgt)
  ar((9.35, 0.27), (9.35, -0.225))
  ar((9.5, -0.75), (10.7, -0.75))
  lb((6.45, -1.65), [stop once the entropy passes the threshold, at most 8 draft tokens per round], style: "normal")
})

// Figure: a cross-family drafter, off the shelf and with a draft adapter attached (Chapter 1).
#let fig-intro-adapter = canvas({
  import draw: *
  let (ya, yb) = (1.2, -0.9)
  tag((0, ya), [Off the shelf])
  nd((5.0, ya), 2.6, 1.0, [Llama drafter \ (68M)], fill: drf)
  ar((6.3, ya), (12.9, ya))
  lb((9.6, ya + 0.3), [draft tokens from the Llama vocabulary])
  lb((9.6, ya - 0.3), [invalid token IDs for the target])
  nd((14.2, ya), 2.6, 1.0, [Qwen target \ (7B)], fill: tgt)
  tag((0, yb), [With SpecAdapt])
  nd((5.0, yb), 2.6, 1.0, [Llama drafter \ (68M)], fill: drf)
  nd((7.4, yb), 2.2, 1.0, [SpecAdapt], fill: hi, weight: "bold")
  lb((7.4, yb - 0.8), [attached: bridge, LoRA, stopping rule], size: 8pt)
  ar((8.5, yb), (12.9, yb))
  lb((10.7, yb + 0.3), [tokens from the Qwen vocabulary])
  lb((10.7, yb - 0.3), note[closer to the target's predictions], style: "normal", size: 8pt)
  nd((14.2, yb), 2.6, 1.0, [Qwen target \ (7B), unchanged], fill: tgt)
})
