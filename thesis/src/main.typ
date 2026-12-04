// SpecAdapt thesis. Content source: thesis/content_tree.md. Layout: uet-thesis.typ.
#import "uet-thesis.typ": *

#show: thesis.with(
  // Name, title, supervisor: thesis/personal_info/info.md. Major: given by the author (2026-11-28), class K66CB,
  // Information Technology. (The temporary 2021 K66 class list showed K66C-CLC; the author corrected it.)
  // No supervisor's approval page: UET's regulation for standard and CLC programmes does not require one.
  // Year: defense expected 12/2026.
  title: [Improving Speculative Decoding via Draft Adapters],
  author: [Trương Tuấn Dũng],
  supervisor: [Dr. Nguyễn Văn Vinh],
  major: [K66CB - Information Technology],
  place-year: [Ha Noi - 2026],
  acknowledgement: include "chapters/0-acknowledgement.typ",
  logo: image("../assets/logo.png", width: 2.6cm),
  abstract: include "chapters/0-abstract.typ",
  abbreviations: (
    ("AdaEDL", "Adaptive entropy-based draft length"),
    ("AUC", "Area under the ROC curve: how well a score ranks accepted draft tokens above rejected ones"),
    ("B0", "Reference run: the target alone, one token per pass"),
    ("B1", "Baseline run: untrained drafter, fixed draft length K = 3, simple text bridge if the tokenizers differ"),
    ("BPE", "Byte-pair encoding"),
    ("EAGLE", "Extrapolation algorithm for greater language-model efficiency"),
    ("EOS", "End of sequence"),
    ("FFN", "Feed-forward network"),
    ("FLOPs", "Floating-point operations"),
    ("FP16", "16-bit floating point (half precision)"),
    ("FP32", "32-bit floating point (single precision)"),
    ("GSM8K", "Grade School Math 8K (maths word problems)"),
    ("KV", "Key-value (cache of attention keys and values)"),
    ("LM", "Language model"),
    ("LoRA", "Low-rank adaptation"),
    ("M1", "Module 1: vocabulary bridge with its caches"),
    ("M2", "Module 2: logit alignment"),
    ("M3", "Module 3: adaptive draft length"),
    ("MBPP", "Mostly Basic Python Problems (programming tasks)"),
    ("P1", "Pair 1: Llama-68M drafter, Vicuna-7B target (same tokenizer, control)"),
    ("P2", "Pair 2: Llama-68M drafter, Qwen2.5-7B target (different tokenizers, primary)"),
    ("P3", "Pair 3: Llama-160M drafter, Qwen2.5-7B target (different tokenizers, larger drafter)"),
    ("pp", "Percentage points"),
    ("ROC", "Receiver operating characteristic"),
    ("SA", "Self-attention"),
    ("T0", "Training-free tier: untrained drafter with the full bridge and the entropy rule"),
    ("T1", "Output adapter: low-rank adapter on the drafter’s LM head"),
    ("T2", "LoRA adapter: LoRA in every block of the drafter"),
    ("XSum", "Extreme Summarization (one-sentence news summaries)"),
  ),
  list-of-algorithms: false,
)

#include "chapters/1-introduction.typ"
#include "chapters/2-background-related.typ"
#include "chapters/3-methodology.typ"
#include "chapters/4-experiments.typ"
#include "chapters/5-conclusion.typ"

// IEEE style without "Available: URL" (author, 2026-12-04). In the reference lists the title of every entry links to
// its url field instead, in blue so that the link shows. The repositories also print their address.
#let linked-titles(source, body) = {
  for entry in source.split("@").slice(1) {
    let field(name) = {
      let line = entry.split("\n").find(l => l.trim().starts-with(regex(name + " *=")))
      line.slice(line.position("{") + 1, line.len() - line.rev().position("}") - 1).replace(regex("[{}]"), "")
    }
    let (title, url) = (field("title"), field("url"))
    body = { show title: it => link(url, text(fill: rgb("#0072B2"), it)); body }
  }
  body
}

// Papers and GitHub repositories are listed apart (advisor, 2026-12-04), numbered consecutively: the papers first.
#heading(level: 1, numbering: none)[References]
#heading(level: 2, numbering: none)[Papers]
#linked-titles(read("refs.bib"), bibliography("refs.bib", title: none, style: "ieee.csl"))
#heading(level: 2, numbering: none)[GitHub repositories]
#linked-titles(read("repos.bib"), {
  // An address is never broken over two lines, which would add a hyphen that is not part of it.
  set par(justify: false)
  show regex("https://[^ ]+"): it => box(it.text.trim("https://", at: start))
  bibliography("repos.bib", title: none, style: "ieee.csl")
})
