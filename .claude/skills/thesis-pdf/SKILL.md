---
name: thesis-pdf
description: Write and build the SpecAdapt graduation thesis PDF (English, UET/VNU Hanoi format) from thesis/content_tree.md. Use when asked to draft, extend, format, rebuild or check the thesis PDF, a chapter of it, its figures or its references.
---

# Thesis PDF

Produces `thesis/build/thesis.pdf` from Typst sources in `thesis/src/`. Content comes from `thesis/content_tree.md`, the single source of truth (author, 2026-12-03); layout comes from this skill.

The experiments are finished (author, 2026-11-28). The rest of the work is writing: nothing is left "to run later", so a result that does not exist is a limitation or future work, never a gap to fill.

## Read first

1. `thesis/content_tree.md`: the chapter tree, the plan of each chapter, the evidence file behind every number, what may not be claimed, the reference list, the run register and the open items. It is long: read "Writing rules", "Facts and evidence", "The tree" and "Chapter plan", then the evidence of the sections you work on (the table under "Facts and evidence" says where it is). It records the author's review of 2026-11-28 and the supervisor consultation of 2026-12-03. The later one wins, and both supersede `thesis/mentor_note.md`.
2. [format-rules.md](format-rules.md): the format rules, their sources and the open points.

## Grounding rules

These outrank everything else in this skill.

- Write a fact only if `thesis/content_tree.md` lists it with an evidence file. Open that file and re-read the number before typing it. If the file and the content tree disagree, stop and report; do not pick one.
- What has no evidence is left out of the PDF. What is missing is stated in the Limitations or Future work section if it matters to the reader, and otherwise simply not written. No estimates, no numbers carried over from another pair or setup, no "expected" results.
- Never put `#pending[...]`, `[PENDING]` or any other gap marker in the PDF.
- An open check on the writing (a number from another paper to re-read, a decision for the author) goes in the "Open items" list of `thesis/content_tree.md`. There is no separate pending file.
- Never fill a front-matter field (title, author, supervisor, major, degree, year, acknowledgement) by inference. Leave the template placeholder (`[TO FILL]`, `[TO CONFIRM]`) until the author gives the value.
- Cite only works in the reference list of `thesis/content_tree.md` that have a complete, checked BibTeX entry in `thesis/src/refs.bib`. A number quoted from another paper is re-read in that paper before it is typed, and follows the "Rules for every number" in `thesis/content_tree.md` (each number with its own setting, no measured speed-up next to our modeled cost). Never write a BibTeX entry from memory: every field is verified against an authoritative source first (see "References"). GitHub repositories are not references (author, 2026-12-05): each is a footnote at its first mention, with its author, name and year where it has them and its address, written with the template's `#web(...)`. The project's repository (https://github.com/handleDMCS/SpecAdapt) is the exception (author, 2026-12-06): the abstract ends with its own paragraph, one sentence that the reported numbers are verifiable with the public code and results at the address, as a blue link, for visibility. That sentence is not counted in the 360 words. It has no footnote, and 1.4 points to the abstract.
- Keep validation results labelled as validation and replay results as replay. The October 4-bit pilot stays out of the thesis (rule 23 of the content tree).
- State the limits the content tree lists for a result ("What each experiment shows", "Limits behind 5.2") where the tree places them, and write nothing on its "Do not claim" list.
- The thesis is in English. Neutral technical tone; no "I", "we" or "you" in the main text.

## Writing style

Set by the author on 2026-11-24 and 2026-11-28. These outrank the template.

- **Concise.** Say each thing once, in the chapter the tree assigns it to. No over-explanation: no restating a table in prose, no repeating a caveat in every section, no paragraph that only announces what the next one says. Cut before adding.
- **No file paths anywhere in the PDF:** not in the body, captions or tables. No repository paths, script names, result-file names or job files. Point to the project repository instead, whose address ends the abstract (see the grounding rules). Code identifiers (class or function names) are also kept out of the prose; describe what the component does.
- **No appendix** (author, 2026-11-28). Run IDs, Git commits, pinned revisions, the environment, full sweeps and per-task tables are not in the PDF: the text says once that they are in the project repository.
- **Prose first, numbers in structured blocks.** The text explains the idea and the pattern intuitively, in natural language, and points to a table, chart or figure for the values. Do not string numbers through a paragraph. A sentence may carry one key number when it is the point of the sentence (the abstract may give the main results); everything else goes in a table or figure.
- **Numerals** (author, 2026-12-04, replacing the Chapter 4 rule of 2026-12-03). In the whole thesis, quantities are Arabic numerals, 1 to 9 included, and narration is in words. This holds for prose, captions, tables, notes, legends, reading guides and the labels inside figures.
  - Digits: token counts, draft lengths, costs, speed-ups, passes, the pairs, datasets, seeds, runs and configurations, layer and block counts, hyperparameters, and the parts of the method and the setup ("3 modules", "2 adapters", "2 stopping rules", "4 kinds of task", "1 forward pass").
  - Words: the structure of the text and of an argument ("three contributions", "five parts", "the three closest works", "for two reasons"), general statements ("in two ways", "share one tokenizer", "changes one thing"), "the two" pointing back to something ("the other two", "the lighter of the two"), "one" meaning "a" or "a single" ("one token dominates", "inside one round"), and "zero" in prose ("starts at zero").
  - Words also stay for "one" as a pronoun or in an idiom ("each one", "one by one", "one token at a time"), for ordinals, for word fractions and ratios ("a third", "seven tenths", "one in five"), for the hyphenated adjectives "one-sentence", "two-model", "two-step", "zero-cost" and "zero-overhead", and inside a quotation or a quoted prompt. Token lengths keep the digit ("2-token match").
  - A number that opens a sentence or a caption stays a word and is reported to the author, who decides whether to reword it.
- **No italics or bold for emphasis in the prose** (author, 2026-12-03). A term is introduced by the sentence that defines it, not by italics, and a paragraph does not open with a bold or italic label or sentence. Mathematics, the titles in the reference list, the small labels inside diagrams, table headers and the best value of a table keep their style.
- Explain mechanisms before details: what problem a component solves, how it works, then its exact hyperparameters in a table.
- **Informal terms are motivated and defined before use** (author, 2026-12-03). For a term that is project jargon or informal in academic writing, such as "oracle", first say why the thing is needed, then where the term comes from, then define it formally (an equation with its legend if it is a function or a quantity), then describe its practical form. Earlier chapters use a plain description instead of the term.
- **Section titles are short** (author, 2026-12-03): the main concept only, four words or fewer where possible, not a list of what the section holds.
- **Every caption is one line** (author, 2026-11-28), for figures and tables alike: a short title of about 60 to 80 characters saying what is shown ("Acceptance per task on pair P2"), with no trailing full stop. Captions never name the file a number came from.
  - A table's setting (pair, prompt counts, decoding, hardware), how to read it (bold = chosen, units) and its footnotes go in a `#tnote[...]` under the table, inside the same figure.
  - What a figure depicts and how to read it goes in its reading guide, the short paragraph next to it (see "Reading guide of a figure"), never in the caption.

  ```typst
  #figure(
    {
      table(...)
      tnote[80 validation prompts per task. Cells give accepted / proposed tokens.]
    },
    caption: [Acceptance per task on pair P2],
  ) <tab:alignment-task>

  #figure(image("../../figures/m1_arms.svg", width: 100%),
    caption: [The bridge with the untrained and LoRA drafters on P2]) <fig:m1-arms>
  ```
- **Caption labels end with a full stop** (author, 2026-11-28): "Figure 2.1. Caption" and "Table 2.1. Caption", never a dash between the label and the caption. The template sets the separator once.
- **No figure or table directly after another** (author, 2026-11-28, tightened 2026-12-05). Figures, tables and pseudo-code blocks alternate with text: any two of them, figure and figure, figure and table, table and table, have at least one narrative paragraph between them. A reading guide alone does not separate two blocks, because it belongs to its figure:

  ```text
  {figure or table}

  {narrative paragraph, with the reading guide of the next figure directly above or below that figure}

  {next figure or table}
  ```

  Two small items may sit side by side in one figure (a `grid`, parts (a) and (b)). The build lists every stacked pair, including pairs separated only by a reading guide. When reordering to fill a page, keep this rule: never trade a gap for a stacked pair.

### Terminology

Set by the author on 2026-12-04, after earlier edits had turned technical terms into colloquial phrases. Concise does not mean informal: where a standard one to three word term exists, use it, and use the same term in prose, equations, legends, pseudo-code, tables, captions, diagrams and charts. An intuitive definition stands once, at the first appearance in the abstract or Chapters 1 and 2. After that the term is used alone. No extra length, no academic filler.

| Use | Not |
| --- | --- |
| draft tokens, proposed tokens, draft length $K$, "a fixed draft length of 3" or $K = 3$ | guesses, guessed tokens, number of guesses, 3 guesses per round |
| verify, verification, greedy verification, longest accepted prefix, mismatch | check, greedy check, longest run of guesses |
| generate, response (the target's output), EOS token | write an answer, end-of-answer token. "Answer" is kept for the datasets' reference answers and for the answer to a question |
| same-family drafter, cross-family drafter, cross-tokenizer pairs (P2 and P3 only: P1 shares a tokenizer) | close relative, foreign drafter, incompatible pairs, mismatched models |
| tokenizer = the segmentation scheme, vocabulary = the token set $V$, subword tokens, token IDs, maps draft tokens into the target vocabulary | vocabulary for the segmentation, pieces, token numbers, makes the guesses readable |
| translation cache, continuation cache, context window, trailing n-gram, matched n-gram length, cache hit, cache hit rate | translation memory, surroundings, ending, matched ending, share of rounds served by the cache |
| next-token (output) distribution, target predictions, top-1 and top-2 tokens or probabilities | preferences, sense of what comes next, choices, first and second choice |
| logits, LM head, logit margin, evaluate a drafter | scores, the layer that scores the vocabulary, apart in score, score a drafter |
| merge, weight merging, merge equivalence check, low-rank down-projection and up-projection | fold, folding check, compress, expand |
| memory-bandwidth bound, FP32, FP16 (training FP32, every recording, live run and replay FP16, never BF16) | 32-bit, 16-bit |
| predicted acceptance probability, high and low confidence, $L_2$ regularization, regularization strength | chance, sure, unsure, penalty |
| hyperparameters, hyperparameter grid or sweep, training configuration, training run, evaluation pipeline | settings, recipe, job |
| proxy metric, surrogate objective, wall-clock latency or throughput, near-duplicates | cheap stand-in, timings, live speed, near-copies |
| oracle lower bound (4.3.5: the modeled cost if every round stopped right after its first rejection) | ceiling. The result files and code keep the key `ceiling` |

"Live check" is the name of the experiment of 4.3.1 and stays. The left column also applies to the labels in `diagrams.typ` and in the chart scripts: change them in the same edit as the prose.

### Reading guide of a figure

Set by the author on 2026-12-03. Every chart, diagram and borrowed image has one short paragraph that says what it depicts and how to read it: colours, hatching, panels, callouts.

- **Immediately adjacent.** The guide stands directly above or directly below its figure, whichever suits the flow of the text, with nothing in between.
- **Colon lead-in.** It opens with the reference and a colon, not with a linking verb ("shows", "illustrates", "depicts"):

  ```typst
  @fig:kv-cache: Each row is one pass. Grey tokens come from the cache, blue ones are read by the model...
  ```

- **Only this figure** (author, 2026-12-03). The guide describes the figure it stands next to and nothing else: no statement about "all diagrams", no colour convention for later figures, no pointer to another figure for the colours.
- **Only the guide.** It does not collect the discussion of the figure. Other paragraphs of the section still refer to `@fig:<label>` and interpret it where the argument needs it. Never move narrative analysis out of them into the guide.
- **First mention.** A guide above the figure can be its first mention. If the guide is below, an earlier paragraph mentions `@fig:<label>` before the figure appears.
- Tables keep their `#tnote[...]`, and pseudo-code keeps its symbol legend. Neither needs a guide.

### Mentor's style rules

Set by the mentor at the review of 2026-11-28 (`thesis/mentor_note.md`). They apply to the abstract, every chapter, and every caption, table note and legend. Where an older line in this skill disagrees, these win, except where the author's review of the same day (above, and the chapter rules below) or the supervisor consultation of 2026-12-03 (Chapter 2 and the references, below) says otherwise.

- **Abstract: short, and for a reader who does not know the field** (mentor, 2026-11-28, author, 2026-12-04). It explains speculative decoding in plain words, says that the usual setup pairs two models of one family and why, turns to the incompatible pairs the thesis targets, describes the method in a sentence or two, and gives the main results and what they mean. At most about 360 words, not counting the closing sentence with the repository address or the keywords line.
- **Introduction: not long.** It has the five sections of the tree, each a few short paragraphs. Section 1.2 is "Related work" (advisor, 2026-12-03): the three works closest to the thesis, one per paragraph and the only ones cited there, then the gap, without numbers. The families of methods are in 2.7. Detail belongs to the later chapters.
- **Methodology: short, the method only.** The idea of each component, one figure or algorithm, and the design choices. Background, experimental design and settings live in the chapters `thesis/content_tree.md` assigns them to.
- **At least three paragraphs per numbered section** (1.1, 3.2, and so on). Paragraphs of its subsections count. No section is one long paragraph: split it where the idea changes. If a section cannot fill three paragraphs, merge it into its neighbour. The exceptions are Future work (a lead sentence and a few short paragraphs) and the three list sections 1.4, 1.5 and 5.1 (next rule).
- **Paragraphs, not lists.** No bullet or numbered lists in the abstract and chapters, apart from the three sections below. Limitations and future work remain paragraphs. A procedure with ordered steps becomes a figure or an algorithm listing, with prose that walks through it. Tables and the `#symbols` legend of an equation are not lists under this rule. **Three exceptions** (author, 2026-12-03), each a short lead-in followed by list items with a hyphen: 1.4 "Contributions of the thesis" (one item per contribution), 1.5 "Thesis structure" (one item per chapter, `- @ch:background starts from ...`) and 5.1 "Summary of findings" (one item per finding). The template sets the hyphen. The build skips the list and paragraph-count checks for these three sections only, by chapter and title, so a renamed heading also has to be changed in `LIST_SECTIONS` of `build.py`.
- **Every figure is annotated and explained.** Inside the figure: direct labels on the series or boxes, and a short callout on the feature the text is about (the chosen setting, the cheapest configuration, the step that fails). In the text: the reading guide next to the figure says what it depicts and how to read it (see "Reading guide of a figure"), and the narrative says what follows from it. A figure the text only mentions is not finished.
- **Figures are in colour, with at most three colours each.** No figure is only black, white and grey. See "Colour in figures".
- **No em dash and no semicolon.** Rewrite the sentence with a full stop, a comma, a colon or brackets. The one exception (author, 2026-12-05): inside a table cell, a semicolon separates listed values whose commas could be misread, such as `3.9; 3.8; 2.9`, `8; 16` or `4,096 entries; cleared when full`. The build allows a semicolon only in a text line enclosed by table rules, so captions, notes and prose are still checked. In Typst source `---` produces an em dash, so do not type it. The en dash stays where the format needs it: number ranges and page ranges. Caption labels end with a full stop (`Figure 2.1.`).

### Bottom-up Chapter 2

Set at the supervisor consultation of 2026-12-03, replacing the rule that Chapter 2 is shorter than Methodology.

- **Do not assume the reader knows the field.** Chapter 2 explains Transformers, key-value caching, why autoregressive decoding is slow and speculative decoding before anything relies on them. Each section uses only terms that an earlier one has explained.
- **Build from the bottom up, in the open.** Start from how a model writes one token, show the cost that creates, then introduce each technique as the answer to a problem the reader has just seen.
- **Three groups** (author, 2026-12-04): 2.1 Background (the techniques the draft adapter is built from, in general form), 2.2 Related work (the three closest works, one subsection each: what it does, its result, its limit) and 2.3 Proposed approach (the thesis compared with those three, with the requirements table). What a related paper does with a technique belongs to 2.2, not to the background. A table that sets this thesis's results next to another paper's belongs to the discussion in Chapter 4 (advisor, 2026-12-04).
- **Definition first** (author, 2026-12-03). A section on a method opens by saying what the method is, then how it works, then what it gains in a real pipeline.
- **Only the building blocks used later.** Every concept in Chapter 2 is needed by a named section of Chapters 2 to 4. A component of the Transformer that no later section touches is left out. No textbook tour, no history of the field, no derivation the thesis does not use.
- There is no length limit relative to another chapter. Conciseness still applies: one idea per paragraph, each thing said once. Methodology stays short on its own account.

### References

Set at the supervisor consultation of 2026-12-03, replacing the cap of 6 to 10 of 2026-11-28.

- **20 to 30 references in total**, papers only.
- **One list of papers** (author, 2026-12-05, replacing the two lists of 2026-12-04): GitHub repositories, the project's included, are footnotes at their first mention, not references. A number taken from a leaderboard is cited to the paper that defines the benchmark, with the leaderboard's address and access date in a footnote, unless the paper itself prints the number.
- **Every entry has a working link** (author, 2026-12-04): a `url` that was opened and shows the same title (arXiv, ACL Anthology, DOI, OpenReview). The title is the link, in blue, and no "Available: URL" is printed.
- **Cite at the first substantive mention in the prose**: named architectures, algorithms, pretrained models, datasets and core frameworks, next to the closest related methods. A substantive mention is one that says something about the work or relies on it, not a passing keyword.
- **Put the citation right next to what it names** (author, 2026-12-03): directly after the method, model, dataset or author, not at the end of the sentence. "Speculative decoding [1] shortens this chain", not "Speculative decoding shortens this chain [1]". "Chen et al. [2] observe that ...". A citation stands at the end of a clause only when it supports the whole claim and nothing in the clause names the work, or directly after a quotation when the work is not named in that sentence.
- **One source per concept** (author, 2026-12-03). A concept, method or claim is cited from one work, the same one throughout the thesis. Never put two markers side by side: "Speculative decoding [1], [2]" is not acceptable, "Speculative decoding [1]" is. If two works introduced the idea, choose the one the thesis relies on most (speculative decoding is Leviathan et al.). The other is cited only for a different point that is its own. The build lists adjacent markers.
- **Cite the work that introduces or defines the concept** (author, 2026-12-03), not one that only uses it: the KV cache is Pope et al., not SpecInfer.
- **Cite again only for a reason**: in Chapter 2, where the work is formally defined, and wherever the text uses a specific equation, figure, quotation or baseline number of that work. Never repeat a citation on every occurrence of a keyword.
- **At most one marker per work in a numbered section**, at its lowest level (1.1, 2.1.3) (author, 2026-12-03). After it, the work is named without a marker: "Timor et al. report". Where a building block from an earlier section is only mentioned again, its name is enough. The source line under a borrowed figure and the note under a table with another paper's numbers always carry their own marker. The build lists repeats.
- **No citation in the abstract.** None in a heading or a caption either: the table of contents and the lists of figures and tables would repeat it in the front matter and number it first. The source of a borrowed figure goes in the line under it, inside the figure (`Source: Y. Hu et al. [..].`). A diagram drawn for the thesis has no "Adapted from" line (author, 2026-12-03).
- **Do not cite textbook primitives**: softmax, entropy, cross-entropy, logistic regression, ROC-AUC.
- Every reference has a job in the thesis: a building block, a model, a dataset, a framework, a baseline, or a method the thesis is placed against. A family of related methods gets one or two representative works, and the survey covers the rest. Do not add works to reach the count.
- **Never write a BibTeX entry from memory.** Each entry is verified against an authoritative source: the publisher's or proceedings page, the ACL Anthology, the arXiv abstract page, or the citation the model card or repository itself asks for. Give the venue only if such a source states it. The reference table of `thesis/content_tree.md` records the source checked.
- Every entry in `refs.bib` is cited. The build counts the cited entries and lists any that are not.
- **Numbered by first citation** within each of the two lists, the standard IEEE order, as UET's English guidelines and the sample thesis do. The bibliography does this by itself: `main.typ` has no invisible citations (`cite(key, form: none)`) and the build warns if it finds one. A new reference goes into `refs.bib` and the reference table, and its number follows from where it is first cited.

### Colour in figures

One palette for charts and diagrams, so the thesis reads as one document. Define it once in the shared style of the figure scripts and once at the top of the diagrams file, and use it by name.

| Name | Hex | Typical use |
| --- | --- | --- |
| blue | `#0072B2` | the main series, the target model, the method of the thesis |
| orange | `#E69F00` | the comparison or baseline, the drafter |
| green | `#009E73` | a third series or the highlighted element |

- A figure uses at most these three. Two is better when two series are enough. Sub-figures of one figure share the same three.
- Black text, grey axes and gridlines and the white background are neutral and do not count. A lighter tint of a palette colour (for a box fill behind text) counts as that colour.
- Keep a colour's meaning the same across figures: if blue is the LoRA drafter in one chart, it is the LoRA drafter in the next. The text never states this convention in general: each guide names the colours of its own figure, captions never do.
- Colour never carries the meaning alone. Keep direct labels, and distinct markers, line styles or hatches, so a figure still reads on a monochrome laser print.
- This palette replaces the default palette of the `dataviz` skill for the thesis. The rest of that skill still applies.

### Equations and pseudo-code: cheat-sheet format

Set by the author on 2026-11-28. Every displayed equation and every pseudo-code listing is followed by a symbol legend, like a physics cheat sheet:

- One line per symbol or variable: the symbol on the left, a short meaning in standard terms on the right. Every symbol that appears is listed, including ones defined earlier in the text; each equation's legend stands on its own.
- One line means one line: keep each meaning short enough not to wrap (about 70 characters). Units or ranges go in the same line, briefly ("a fraction of a target step", "0 to 1").
- Use the template's `#symbols(...)` helper, placed right after the equation (or as the `legend` of `#algorithm`), never a "where $A$ is ..., $B$ is ..." sentence. Pseudo-code legends use the same mathematical symbols as the listing.
- The prose before the equation still says what the equation is for; the legend only names the symbols. Displayed equations carry no trailing punctuation.
- Display only the equations the thesis uses later. A formula that is mentioned once can stay in the prose.
- Pseudo-code has no separate "Input:" and "Output:" lines (author, 2026-11-28). Inputs, settings and outputs are rows of its legend, marked "input:", "hyperparameter:" or "output:" at the start of the meaning.
- Pseudo-code is an algorithm, not a figure (author, 2026-12-03, replacing the rule of 2026-11-28). The template's `#algorithm(...)` sets it in the usual form of a paper: "Algorithm 3.1. Title" between two rules, numbered lines in mathematical notation, bold keywords (`#kw[if]`), function names in small capitals (`#fn[Match];(...)`), vertical guides for the nesting and a short comment on the right. It has its own counter and is in no list. The text refers to it by its label (`@alg:...`) and walks through its lines, so check the line numbers in the prose after every change.
- A rule or a fit the method depends on is displayed as an equation, not only told in words (author, 2026-12-03): the signals, both stopping rules and the logistic fit of 3.5 are Equations 3.2 to 3.5. Read the equation off the code before typing it. Two short formulas that belong together can share one number, on two lines if they would run into it.

- Write every displayed equation with the template's `#formula(...)` helper: it puts the equation and its legend in one unbreakable block (a page break never separates them) with figure padding above and below. The label goes inside the equation's content block. For an algorithm, pass `legend: symbols(size: 11pt, ...)`.

```typst
#formula([$ "acceptance" = A / P $ <eq:acceptance>],
  ($A$, [tokens the target accepted, summed over all prompts]),
  ($P$, [tokens proposed to the target, summed over all prompts]),
)
```

### Padding around figures

Set by the author on 2026-11-28. Every move from running text to a figure, table, algorithm, displayed equation or code block, and back, needs clearly more white space than a paragraph break, so the figure reads as its own unit.

- The template sets this once: `figure-gap` (26 pt) is the `above`/`below` of every `figure` and of `#formula`. Do not override it per figure, and do not add `#v(...)` around figures to fix spacing.
- Anything displayed that is not a `figure` or a `#formula` (a bare `table`, `raw` block, `align(center, ...)` or `block`) gets `above: figure-gap, below: figure-gap`, or better, is wrapped in a figure.
- The build measures the visible white space between running text and the next non-text ink on the rendered page, and warns for any transition under 18 pt (paragraph breaks are about 11 pt). Fix every such warning, like a margin warning.

### Page fill

Set by the mentor on 2026-11-29. On every page of the chapters, at least 90% of the height of the content area is taken up by visible content, text or figures. The content area is the page between its top and bottom margins, about 686 pt high, so a page may end with at most about 68 pt of empty space, three and a half lines of text. Empty space is the blank under the last line or figure, plus any blank band taller than 48 pt inside the page. The front matter and the reference list are not checked: their layout is fixed by the format.

A page falls short for one of two reasons. A figure, table, formula or algorithm did not fit under the text and moved whole to the next page, leaving a hole. Or the page is the last of its chapter and the chapter ends partway down. The build lists every such page with its fill and its empty height, and marks the last page of a chapter.

Content comes before appearance (author, 2026-11-29: "make minimal change to the actual content / logic so the page's tight, do not compromise content for aesthetic"). Make the smallest change that tightens the page, try the changes in this order, and stop at the first one that works:

1. **Reorder around the block.** Move the paragraph that follows the figure or table to before it, so text fills the hole. The block must still come after its first mention and still have a paragraph between it and the next block. A figure's reading guide stays adjacent to it: move the guide from below to above the figure, or move the two together, never another paragraph in between.
2. **Resize the block.** Change a figure's width, or a chart's height in its script, so it fits on the page it was pushed from, while every label stays readable at print size.
3. **Reword by a line or two.** When a page misses by a few lines, tighten or complete sentences in the paragraphs before it. The paragraph says the same facts afterwards, with the same numbers and caveats.
4. **Move a block within its section.** Place the figure or table one paragraph earlier or later, a figure together with its reading guide, if the text reads as well in the new order.

Never do any of the following to fill or empty a page:

- Add filler: a sentence that repeats another, restates a table, or announces the next paragraph.
- Remove a result, a limit, a caveat or an explanation the reader needs.
- Change a claim, a number or the order of an argument.
- Add `#v(...)`, `#pagebreak()` or empty lines, or change the margins, font size, line spacing, `figure-gap` or paragraph spacing.
- Stretch a figure beyond the text width, or shrink one until its labels are hard to read.
- Break another rule of this skill to gain space (one-line captions, adjacent reading guides, three paragraphs per section, no stacked figures, 20 to 30 references).

If no change in the list tightens a page without one of these costs, leave the page as it is and report it: the page, its fill, what was tried and why it was left. A loose page is a smaller fault than a weakened text. This is most often the case on the last page of a chapter, where the only fixes are the rewording of step 3 across the chapter's final pages or pulling a short tail back onto the previous page.

Work from the first loose page of a chapter to the last and rebuild after each change, because a fix moves every page after it. Do not touch a chapter that was not part of the task only to tighten it: list its loose pages in the report.

## Chapter structure

Five chapters, set by the author's review of 2026-11-28 on top of the mentor's tree of the same day, with the bottom-up Chapter 2 of the supervisor consultation of 2026-12-03. `thesis/content_tree.md` holds the sections inside each chapter. Do not rename, merge, split or reorder chapters.

Chapters 2, 3 and 4 open with one short overview paragraph before the first section, that maps their sections with `@sec:...` references, under the heading "Chapter overview" (author, 2026-12-03). Write the heading with the template's `#chapter-overview`: it has no number, so the sections keep theirs, and it is not in the table of contents.

| Part | What goes in it |
| --- | --- |
| Front matter | cover, title page, authorship, acknowledgement, abstract, table of contents, lists of figures and tables, abbreviations |
| 1. Introduction | problem statement, related work (the three closest works), objectives and scope, contributions of the thesis (hyphenated list), thesis structure (hyphenated list) |
| 2. Background and related work | background (bottom-up: language models, speculative decoding and its cost model, then the techniques the thesis builds on), related work (the three closest works), proposed approach (the comparison with them). Only building blocks used later (see "Bottom-up Chapter 2") |
| 3. Methodology | short, the method only: introduction (3.1, the modules and one round), inference configuration, vocabulary bridge and caches, logit alignment (3.4.1 output adapter, 3.4.2 LoRA adapter), adaptive draft length (3.5.1 entropy rule, 3.5.2 logistic rule). What the two modes or rules share stands before the first subsection |
| 4. Experiments and results | datasets (sources, how a row becomes a prompt, the sets per task), model pairs and training, how the experiments are run, results |
| 5. Conclusion | summary of findings (hyphenated list), limitations, future work as a few high-level research directions (see "Future work" below) |
| References | IEEE style, numbered by first citation, 20 to 30 entries |

**Future work** (author, 2026-12-03). Section 5.3 proposes real extensions of the research: a new question, objective or setting that the findings open, one short paragraph each, starting from the finding behind it. It is not a to-do list. One more target model, a wider grid, an ablation or the unfinished evaluation is not a direction. What is missing from the evidence belongs in Limitations. No outcome is promised.

There is no appendix and no separate Discussion chapter. Inside the results section, report first and interpret after: each subsection states what was measured and reads its tables, and the section ends with the answer to the research question and the relation to Chapter 2. Every interpreting sentence points back to a table or figure. A cause that no experiment tested is left out or labelled as a hypothesis. Threats to validity go to the Limitations section.

The signed authorship page is not in the generic structure, but UET's regulation for standard and high-quality programmes requires it, so it stays. There is no supervisor's approval page (author, 2026-11-28): that regulation does not ask for one (see format-rules.md).

## Files

```text
thesis/
├── content_tree.md      the single source of truth: tree, per-chapter plan, evidence, references, run register, open items
├── mentor_note.md       the mentor's review notes of 2026-11-28 (superseded by content_tree.md where they disagree)
├── src/
│   ├── main.typ         front-matter fields, chapter includes, bibliography
│   ├── uet-thesis.typ   layout (the template)
│   ├── chapters/        one .typ file per chapter, named N-title.typ after the tree in content_tree.md
│   └── refs.bib         checked BibTeX entries only, every one cited
├── src/diagrams.typ     CeTZ diagrams (flowcharts, schematics), one #let fig-... per figure
├── figures/             make_*.py scripts and the SVG files they write
├── assets/logo.png      university logo, supplied by the author
└── build/thesis.pdf     output (git-ignored)
```

The template lives only in `thesis/src/uet-thesis.typ` and `thesis/src/main.typ`; this skill keeps no copy. Change layout only in `thesis/src/uet-thesis.typ`, and only to follow a rule in `format-rules.md`.

## Workflow

1. Read the content tree, and list which sections you will write, their place in the tree and their evidence. Work on the sections asked for; do not rewrite others.
2. For each section, open its evidence files and draft the text in `thesis/src/chapters/`, as paragraphs, under the style rules. Write it short, then cut.
3. Tables: build them from the result files, with counts as well as percentages where the evidence pack gives both. Caption above, one line.
4. Figures: one script per figure in `thesis/figures/`, reading the result files named in the content tree (the run register and the evidence packs) and writing SVG. Load the `dataviz` skill before writing chart code. Every chart is in colour, with at most three colours from the thesis palette, direct labels and a callout on the feature the text discusses (see "Colour in figures"). Markers, line styles or hatches stay distinct, so no meaning is carried by colour alone. Caption below, one line.
5. Diagrams of mechanisms (inference flow, bridge steps, caches, adapter placement, pipelines) go in `thesis/src/diagrams.typ`, drawn with CeTZ (`@preview/cetz:0.4.2`): dark strokes, fills in at most three palette colours (tints allowed), labels on every box and arrow, dashed outlines for optional or held-back parts. Inside CeTZ helpers call `draw.rect`/`draw.content` explicitly (`import draw: *` shadows a `fill` parameter), and set `par(first-line-indent: 0pt, justify: false)` for box text. Example tokens in a diagram are made up, but neither the caption nor the figure tags them "illustrative" (author, 2026-11-28: redundant). Never show a made-up number that could be read as a result, such as a threshold value: label the idea instead ("stop once the entropy passes the threshold"). A process the method depends on gets one diagram; do not draw what a sentence can say.
6. Mention every figure, table and pseudo-code block in the text before it appears, by reference (`@fig:name`, `@tab:name`, `@alg:name`, `@eq:name`), never by a typed number. Write the reading guide of each figure directly above or below it, opening with `@fig:name:`. Put a narrative paragraph, not only a reading guide, between any two blocks that follow each other.
7. Build and check (next section). Fix every `FAIL`, every margin warning, every tight-padding warning, every caption over one line, every stacked figure or table, every em dash, semicolon, list item and thin section, the reference count, any citation in the abstract, any adjacent or repeated citation, any forced reference order and any appendix the build lists. Then tighten the pages the build lists as under 90% full in the chapters you worked on, following "Page fill": smallest change first, and a page that cannot be tightened without a cost to the content is left and reported.
8. Look at the PDF once: render the pages you changed to PNG and read them for overflow, orphaned headings, captions on the wrong side, and figures that sit too close to the text. For each figure on those pages, check that it is in colour, uses at most three colours, carries its labels and callout, and has its reading guide directly above or below it. Inside each figure, check the spacing at a zoom where the text is readable: no label touching or crossing a box edge, an arrow or another label, no text running out of its box, no callout far from what it points at, and no large empty band.
9. Add any open check on the writing to the "Open items" of `thesis/content_tree.md`, then report: what was written, what was cut, the pages still under 90% full and why each was left, the `[TO FILL]` markers from the build, and the open format points that affect this draft.

## Build and check

```powershell
uv run --no-project --with typst --with pymupdf python .claude/skills/thesis-pdf/scripts/build.py
```

It compiles `thesis/src/main.typ` to `thesis/build/thesis.pdf` (Typst root `thesis/`) and prints: page counts, body pages before the references against the 35 to 50 page rule of UET's regulation for high-quality programmes, the length of each chapter in pages (for information, no chapter is limited by another), body font and size, line pitch, text outside the margins, how many chapter pages are at least 90% full and each page that is not (its fill, its empty height, and whether it is the last page of its chapter), text-to-figure transitions with less than 18 pt of visible white space (page, gap, nearby text), figure and table captions that run over one line, figures or tables that follow another with no paragraph between (file and line), lines with an em dash or a semicolon (page and text; reference entries, code and mathematics are exempt), the number of cited references against 20 to 30, any `refs.bib` entry never cited, any citation in the abstract, two citation markers side by side, a work cited twice in one numbered section, invisible citations in `main.typ` that force the reference order, list items in the abstract and chapter sources (file and line), numbered sections with fewer than three paragraphs, any appendix, abstract word count against the 360-word ceiling, and every `[TO FILL]`, `[TO CONFIRM]`, `[TO ADD]` and `[PENDING]` marker with its page. Exit code 1 means it did not compile or a hard rule failed.

To view pages:

```powershell
uv run --no-project --with pymupdf python -c "import pymupdf; d = pymupdf.open('thesis/build/thesis.pdf'); [d[i].get_pixmap(dpi=80).save(f'thesis/build/p{i + 1}.png') for i in (0, 11)]"
```

The line-pitch check needs a page of running text; on a near-empty draft it can warn without cause.

Notes on the style checks. A caption with a semicolon is listed twice, once on its own page and once in the list of figures or tables: fixing the caption clears both. The paragraph count reads the chapter sources and counts blocks of unindented prose between blank lines, so a paragraph that starts with a `#` call is not counted: begin paragraphs with words or a reference. A reading guide that opens with `@fig:name:` counts as a paragraph, but not as the text between two figures or tables. The build does not check that each figure has one: look for it on the page. Future work and the three list sections, 1.4 "Contributions of the thesis", 1.5 "Thesis structure" and 5.1 "Summary of findings", are not counted, and only those three may hold list items. Every other section, 5.2 "Limitations" included, is checked for both. The acknowledgement is not checked for lists or paragraph counts. The 50-page body rule is the university's; the author prefers a concise thesis, so report the count rather than pad.

## What the template already does

Checked on 2026-11-24 with `typst` 0.15.2 (Python package) and placeholder text:

- A4; margins top 2.5 cm, bottom 3 cm, left 3 cm, right 2 cm; Times New Roman 13 pt; 19.4 pt line pitch; 6 pt between paragraphs; 1 cm first-line indent; justified.
- Cover and title page (with supervisor lines) in the same double black frame, a signed Authorship page written as a personal oath (title, supervisor, honesty, responsibility, then date, "Student" and the name on the right) (a Supervisor's approval page only with `supervisor-approval: true`, which this thesis does not use), Acknowledgement, optional Preface, Abstract at 12 pt, closed by a keywords line (author, 2026-12-06, replacing "no keywords line" of 2026-11-30): the template's `keywords` field in `main.typ`, 4 to 6 terms separated by commas, printed flush left after a bold "Keywords:" and not counted in the 360 words.
- Table of contents (three levels), lists of figures, tables and algorithms, sorted abbreviations.
- `Chapter N` plus an upper-case title on a new page; sections `1.1.`, `1.1.1.`.
- Figures, tables and equations numbered per chapter (`Figure 2.1.`, `Table 2.1.`, `(2.1)`), the label separated from the caption by a full stop; table captions above, figure captions below. Algorithms have their own numbers (`Algorithm 3.1.`), with the title at the top of the box. (`#show: appendix` exists but the thesis has no appendix.)
- Roman page numbers in the front matter (hidden on the cover and title page), Arabic from Chapter 1 to the end, centred at the bottom.
- `#algorithm(caption: [...], legend: symbols(...), (level, [code], [comment]), ...)` for pseudo-code, one tuple per line, with `none` for no comment.
- `figure-gap` (26 pt) above and below every figure, table, algorithm and `#formula` (see "Padding around figures").
- `#formula([$ ... $ <eq:label>], (sym, [meaning]), ...)` for a displayed equation with its legend.
- `#chapter-overview` for the unnumbered "Chapter overview" heading that opens Chapters 2, 3 and 4.
- `#tnote[...]` for the note under a table (11 pt, "_Note._" prefix): the setting and footnotes that do not fit the one-line caption.
- `#symbols((sym, [meaning]), ...)` for the one-line-per-symbol legend after every equation and pseudo-code listing (see "Equations and pseudo-code"); `size:` sets the text size (12 pt by default, 11 pt inside an algorithm).
- No list of algorithms: `list-of-algorithms: false` in `main.typ` (author, 2026-11-28). The abbreviations page is a table. The abstract is prose only, with no table or figure. (`#pending[...]` exists in the template but must not be used.)
- IEEE references through `#bibliography("refs.bib", title: [References], style: "ieee.csl")`, the last thing in `main.typ`. `thesis/src/ieee.csl` is the official IEEE CSL style without the "[Online]" tag before URLs (author, 2026-11-28) and without the doubled space it prints before the year of a conference paper that has no month (2026-12-03).

Not done by the template: the logo (pass `logo: image("../assets/logo.png", width: 2.6cm)` once the author supplies the file), landscape pages, and sub-figure grids (use a `grid` inside one `figure`, label parts (a), (b)).

## Done means

- The build exits 0 with no margin warning, no tight-padding warning, no caption over one line and no appendix.
- The build lists no em dash, no semicolon, no list item in the abstract and chapters outside Sections 1.4, 1.5 and 5.1, no section under three paragraphs (those three and Future work excepted), no stacked figures or tables, and an abstract within 360 words.
- 20 to 30 references are cited, every `refs.bib` entry among them and verified, numbered by first citation, with none in the abstract, no two markers side by side and no work cited twice in a section.
- Chapter 2 explains every building block before it is used, and holds none that the thesis does not use later.
- Every page of the chapters worked on is at least 90% full, or is named in the report with what was tried and why it was left (see "Page fill").
- Every figure is in colour with at most three palette colours, annotated, and has its reading guide directly above or below it.
- Every number in the PDF traces to an evidence file named in `thesis/content_tree.md`.
- The build lists no `[PENDING]` marker; front-matter placeholders (`[TO FILL]`, `[TO CONFIRM]`) are the only markers left in the PDF.
- Open checks on the writing are in the "Open items" of `thesis/content_tree.md`.
- No file path appears in the PDF (search the extracted text for `/`, `.py`, `.json`, `.toml`, `.md`).
- No uncited external claim and no reference without a checked source.
