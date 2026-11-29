// SpecAdapt thesis. Content source: thesis/skeleton.md. Layout: uet-thesis.typ.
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
  keywords: ("speculative decoding", "cross-tokenizer drafting", "low-rank adaptation", "adaptive draft length", "oracle replay"),
  abbreviations: (
    ("SpD", "Speculative decoding"),
    ("LoRA", "Low-rank adaptation"),
    ("LLM", "Large language model"),
    ("LM", "Language model"),
    ("KV", "Key-value (attention cache)"),
    ("EOS", "End-of-sequence token"),
    ("FP16", "16-bit floating point"),
    ("FP32", "32-bit floating point"),
    ("GPU", "Graphics processing unit"),
    ("pp", "Percentage points"),
    ("AUC", "Area under the ROC curve: how well a score ranks accepted guesses above rejected ones"),
    ("B1", "Untrained drafter with the baseline text bridge, fixed K = 3"),
    ("T0", "Training-free tier: untrained drafter with the vocabulary bridge and the entropy stopping rule"),
    ("T1", "Tier 1 adapter: output logit adapter on the drafter's LM head"),
    ("T2", "Tier 2 adapter: LoRA on all drafter projections"),
    ("M1", "Module 1: vocabulary bridge with continuation caches"),
    ("M2", "Module 2: draft-side logit alignment"),
    ("M3", "Module 3: adaptive draft length"),
  ),
  list-of-algorithms: false,
)

// References are numbered by relevance to this thesis, not by first citation (author, 2026-11-28):
// these invisible citations fix the order, then the chapters cite as usual.
#{
  for key in (<specadapt-repo>, <ramakrishnan2025omnidraft>, <timor2025heterogeneous>, <leviathan2023fast>,
              <hu2021lora>, <agrawal2024adaedl>, <saxena2023pld>, <xia2024unlocking>,
              <specbench-leaderboard>, <li2024eagle>) { cite(key, form: none) }
}

#include "chapters/1-introduction.typ"
#include "chapters/2-background-related.typ"
#include "chapters/3-methodology.typ"
#include "chapters/4-experiments.typ"
#include "chapters/5-conclusion.typ"

// IEEE style without the redundant "[Online]" tag before URLs (author, 2026-11-28).
#bibliography("refs.bib", title: [References], style: "ieee.csl")
