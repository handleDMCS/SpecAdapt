---
name: thesis-pdf
description: Write and build the SpecAdapt graduation thesis PDF (English, UET/VNU Hanoi format) from thesis/skeleton.md. Use when asked to draft, extend, format, rebuild or check the thesis PDF, a chapter of it, its figures or its references.
---

# Thesis PDF

Produces `thesis/build/thesis.pdf` from Typst sources in `thesis/src/`. Content comes from `thesis/skeleton.md`; layout comes from this skill.

The experiments are finished (author, 2026-11-28). The rest of the work is writing: nothing is left "to run later", so a result that does not exist is a limitation or future work, never a gap to fill.

## Read first

1. `thesis/skeleton.md`: the status of every section and the evidence file behind every number.
2. `thesis/content_tree.md`: the chapter tree, the plan of each chapter, the reference list and the open items. It records the author's review of 2026-11-28, which supersedes `thesis/mentor_note.md` where the two disagree.
3. [format-rules.md](format-rules.md): the format rules, their sources and the open points.

## Grounding rules

These outrank everything else in this skill.

- Write a fact only if `thesis/skeleton.md` lists it with an evidence file. Open that file and re-read the number before typing it. If the file and the skeleton disagree, stop and report; do not pick one.
- A section marked `BLANK` is left out of the PDF. A section marked `PARTIAL` gets the supported part only. What is missing is stated in the Limitations or Future work section if it matters to the reader, and otherwise simply not written. No estimates, no numbers carried over from another pair or setup, no "expected" results.
- Never put `#pending[...]`, `[PENDING]` or any other gap marker in the PDF.
- An open check on the writing (a number from another paper to re-read, a decision for the author) goes in the "Open items" list of `thesis/content_tree.md`. There is no separate pending file.
- Never fill a front-matter field (title, author, supervisor, major, degree, year, acknowledgement) that the skeleton marks `[TO FILL]` or `[TO CONFIRM]`. Leave the template placeholder.
- Cite only works in the reference list of `thesis/content_tree.md` that have a complete, checked BibTeX entry in `thesis/src/refs.bib`. A number quoted from another paper is re-read in that paper before it is typed, and follows the "Rules for every number" in `thesis/content_tree.md` (each number with its own setting, no measured speed-up next to our modeled cost). Never write a reference from memory. The project's GitHub repository (https://github.com/handleDMCS/SpecAdapt) is always in the references and is cited where the thesis says the code is available.
- Keep validation results labelled as validation, replay results as replay, and the October 4-bit demo apart from the November runs, exactly as the skeleton separates them.
- State the limits the skeleton lists (its "Limits to state", "Caveat" and "Do not claim" lines) next to the result they qualify.
- The thesis is in English. Neutral technical tone; no "I", "we" or "you" in the main text.

## Writing style

Set by the author on 2026-11-24 and 2026-11-28. These outrank the template and the skeleton's evidence pointers.

- **Concise.** Say each thing once, in the chapter the tree assigns it to. No over-explanation: no restating a table in prose, no repeating a caveat in every section, no paragraph that only announces what the next one says. Cut before adding.
- **No file paths anywhere in the PDF:** not in the body, captions or tables. No repository paths, script names, result-file names or job files. Cite the GitHub repository once instead (see the grounding rules). Code identifiers (class or function names) are also kept out of the prose; describe what the component does.
- **No appendix** (author, 2026-11-28). Run IDs, Git commits, pinned revisions, the environment, full sweeps and per-task tables are not in the PDF: the text says once that they are in the project repository and cites it.
- **Prose first, numbers in structured blocks.** The text explains the idea and the pattern intuitively, in natural language, and points to a table, chart or figure for the values. Do not string numbers through a paragraph. A sentence may carry one key number when it is the point of the sentence (the abstract may give the main results); everything else goes in a table or figure.
- Explain mechanisms before details: what problem a component solves, how it works in plain words, then its exact settings in a table.
- **Every caption is one line** (author, 2026-11-28), for figures and tables alike: a short title of about 60 to 80 characters saying what is shown ("Acceptance per task on pair P2"), with no trailing full stop. Captions never name the file a number came from.
  - A table's setting (pair, prompt counts, decoding, hardware), how to read it (bold = chosen, units) and its footnotes go in a `#tnote[...]` under the table, inside the same figure.
  - A figure's explanation (what the colours, hatching and callouts mean, what to look at) goes in the paragraph that refers to it, never in the caption.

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
- **No figure or table directly after another** (author, 2026-11-28). Between two figures, tables or pseudo-code blocks that follow each other down the page there is always a paragraph of text, normally the one that explains the first and introduces the second:

  ```text
  {figure or table}

  {explanation: what it shows, and what the next one adds}

  {next figure or table}
  ```

  Two small items may sit side by side in one figure (a `grid`, parts (a) and (b)). The build lists every stacked pair.

### Mentor's style rules

Set by the mentor at the review of 2026-11-28 (`thesis/mentor_note.md`). They apply to the abstract, every chapter, and every caption, table note and legend. Where an older line in this skill disagrees, these win, except where the author's review of the same day (above, and the reference and chapter rules below) says otherwise.

- **Abstract: short, and about the results.** One or two sentences for the context and the method, then the main results and what they mean. The 360 words of the format rules are a ceiling, not a target.
- **Introduction: not long.** It has the five sections of the tree, each a few short paragraphs. Section 1.2 names the families of related work and the gap without numbers. Detail belongs to the later chapters.
- **Methodology: short, the method only.** The idea of each component, one figure or algorithm, and the design choices. Background, experimental design and settings live in the chapters `thesis/content_tree.md` assigns them to.
- **At least three paragraphs per numbered section** (1.1, 3.2, and so on). Paragraphs of its subsections count. No section is one long paragraph: split it where the idea changes. If a section cannot fill three paragraphs, merge it into its neighbour. Future work is the one exception: two short paragraphs.
- **Paragraphs, not lists.** No bullet or numbered lists in the abstract and chapters. Contributions, limitations and future work are written as paragraphs. A procedure with ordered steps becomes a figure or an algorithm listing, with prose that walks through it. Tables and the `#symbols` legend of an equation are not lists under this rule.
- **Every figure is annotated and explained.** Inside the figure: direct labels on the series or boxes, and a short callout on the feature the text is about (the chosen setting, the cheapest configuration, the step that fails). In the text: the paragraph that refers to the figure says what to look at and what it shows. A figure the text only mentions is not finished.
- **Figures are in colour, with at most three colours each.** No figure is only black, white and grey. See "Colour in figures".
- **No em dash and no semicolon.** Rewrite the sentence with a full stop, a comma, a colon or brackets. In Typst source `---` produces an em dash, so do not type it. The en dash stays where the format needs it: number ranges and page ranges. Caption labels end with a full stop (`Figure 2.1.`).

### References

Set by the author on 2026-11-28, replacing the mentor's "citations throughout".

- **6 to 10 references in total**, the repository included. A university thesis cites the few works it builds on or compares with, not a survey of the field.
- Pick each reference for a job in the thesis: the method it builds on (speculative decoding, LoRA), the baseline it uses (the string-level bridge), the closest work it is compared with, the benchmark or survey that frames the field, the precedent of a component (copying from the prompt, an entropy stopping rule).
- Background terms (transformer, tokenizer, key-value cache, distillation) and the models and datasets are named without a citation of their own. Their exact versions are in the repository.
- Other families of methods are described in a sentence each, through the survey, not one citation per paper.
- Every entry in `refs.bib` is cited. The build counts the cited entries and lists any that are not.
- **Numbered by relevance, not by first citation** (author, 2026-11-28): [1] is the project repository, [2] OmniDraft, then the rest in order of how closely they bear on this thesis. `main.typ` fixes the order with invisible citations (`cite(key, form: none)`) before the first chapter, in the order kept in the reference table of `thesis/content_tree.md`. A new reference is added to both.

### Colour in figures

One palette for charts and diagrams, so the thesis reads as one document. Define it once in the shared style of the figure scripts and once at the top of the diagrams file, and use it by name.

| Name | Hex | Typical use |
| --- | --- | --- |
| blue | `#0072B2` | the main series, the target model, the method of the thesis |
| orange | `#E69F00` | the comparison or baseline, the drafter |
| green | `#009E73` | a third series or the highlighted element |

- A figure uses at most these three. Two is better when two series are enough. Sub-figures of one figure share the same three.
- Black text, grey axes and gridlines and the white background are neutral and do not count. A lighter tint of a palette colour (for a box fill behind text) counts as that colour.
- Keep a colour's meaning the same across figures: if blue is the LoRA drafter in one chart, it is the LoRA drafter in the next. State the convention once in the text, at the first diagram, rather than in every caption.
- Colour never carries the meaning alone. Keep direct labels, and distinct markers, line styles or hatches, so a figure still reads on a monochrome laser print.
- This palette replaces the default palette of the `dataviz` skill for the thesis. The rest of that skill still applies.

### Equations and pseudo-code: cheat-sheet format

Set by the author on 2026-11-28. Every displayed equation and every pseudo-code listing is followed by a symbol legend, like a physics cheat sheet:

- One line per symbol or variable: the symbol on the left, a short plain-words meaning on the right. Every symbol that appears is listed, including ones defined earlier in the text; each equation's legend stands on its own.
- One line means one line: keep each meaning short enough not to wrap (about 70 characters). Units or ranges go in the same line, briefly ("a fraction of a target step", "0 to 1").
- Use the template's `#symbols(...)` helper, placed right after the equation (or inside the `#algorithm` block, after the code), never a "where $A$ is ..., $B$ is ..." sentence. In pseudo-code legends, write variable names in raw text (`` `key` ``) to match the listing.
- The prose before the equation still says what the equation is for; the legend only names the symbols. Displayed equations carry no trailing punctuation.
- Display only the equations the thesis uses later. A formula that is mentioned once can stay in the prose.
- Pseudo-code has no separate "Input:" and "Output:" lines (author, 2026-11-28). Inputs, settings and outputs are rows of its legend, marked "input:", "setting:" or "output:" at the start of the meaning.
- Pseudo-code is a figure: the template's `#algorithm(...)` numbers it as a figure and lists it in the list of figures. The text refers to it by its label (`@fig:alg-...`) and walks through its lines.

- Write every displayed equation with the template's `#formula(...)` helper: it puts the equation and its legend in one unbreakable block (a page break never separates them) with figure padding above and below. The label goes inside the equation's content block. For an algorithm, put `#symbols(size: 11pt, ...)` inside the `#algorithm` block, after the code.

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

1. **Reorder around the block.** Move the paragraph that follows the figure or table to before it, so text fills the hole. The block must still come after its first mention and still have a paragraph between it and the next block.
2. **Resize the block.** Change a figure's width, or a chart's height in its script, so it fits on the page it was pushed from, while every label stays readable at print size.
3. **Reword by a line or two.** When a page misses by a few lines, tighten or complete sentences in the paragraphs before it. The paragraph says the same facts afterwards, with the same numbers and caveats.
4. **Move a block within its section.** Place the figure or table one paragraph earlier or later, if the text reads as well in the new order.

Never do any of the following to fill or empty a page:

- Add filler: a sentence that repeats another, restates a table, or announces the next paragraph.
- Remove a result, a limit, a caveat or an explanation the reader needs.
- Change a claim, a number or the order of an argument.
- Add `#v(...)`, `#pagebreak()` or empty lines, or change the margins, font size, line spacing, `figure-gap` or paragraph spacing.
- Stretch a figure beyond the text width, or shrink one until its labels are hard to read.
- Break another rule of this skill to gain space (one-line captions, three paragraphs per section, no stacked figures, 6 to 10 references).

If no change in the list tightens a page without one of these costs, leave the page as it is and report it: the page, its fill, what was tried and why it was left. A loose page is a smaller fault than a weakened text. This is most often the case on the last page of a chapter, where the only fixes are the rewording of step 3 across the chapter's final pages or pulling a short tail back onto the previous page.

Work from the first loose page of a chapter to the last and rebuild after each change, because a fix moves every page after it. Do not touch a chapter that was not part of the task only to tighten it: list its loose pages in the report.

## Chapter structure

Five chapters, set by the author's review of 2026-11-28 on top of the mentor's tree of the same day. `thesis/content_tree.md` holds the sections inside each chapter. Do not rename, merge, split or reorder chapters.

| Part | What goes in it |
| --- | --- |
| Front matter | cover, title page, authorship, acknowledgement, abstract, table of contents, lists of figures and tables, abbreviations |
| 1. Introduction | problem statement, overview of related research, objectives and scope, contributions, structure of the thesis |
| 2. Background and related work | a brief survey: speculative decoding and its cost model, the families of methods, and the work this thesis builds on and is compared with. **Shorter than Methodology**, which the build checks |
| 3. Methodology | short, the method only: overview, vocabulary bridge and caches, logit alignment, adaptive draft length |
| 4. Experiments and results | datasets (sources, how a row becomes a prompt, the sets per task), model pairs and training, how the experiments are run, results |
| 5. Conclusion | contributions, limitations, future work in two short paragraphs |
| References | IEEE style, 6 to 10 entries |

There is no appendix and no separate Discussion chapter. Inside the results section, report first and interpret after: each subsection states what was measured and reads its tables, and the section ends with the answer to the research question and the relation to Chapter 2. Every interpreting sentence points back to a table or figure. A cause that no experiment tested is left out or labelled as a hypothesis. Threats to validity go to the Limitations section.

Until `thesis/skeleton.md` is renumbered, its section numbers are those of the old draft. Take the facts and evidence from the skeleton and the place in the thesis from `thesis/content_tree.md`.

The signed authorship page is not in the generic structure, but UET's regulation for standard and high-quality programmes requires it, so it stays. There is no supervisor's approval page (author, 2026-11-28): that regulation does not ask for one (see format-rules.md).

## Files

```text
thesis/
├── skeleton.md          content and evidence (read-only for this skill unless asked to update it)
├── content_tree.md      the chapter tree, the per-chapter plan, the reference list and the open items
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

1. Read the skeleton and the content tree, and list which sections you will write, their status and their place in the tree. Work on the sections asked for; do not rewrite others.
2. For each section, open its evidence files and draft the text in `thesis/src/chapters/`, as paragraphs, under the style rules. Write it short, then cut.
3. Tables: build them from the result files, with counts as well as percentages where the skeleton gives both. Caption above, one line.
4. Figures: one script per figure in `thesis/figures/`, reading the result files named in the skeleton's "Figures and tables plan" and writing SVG. Load the `dataviz` skill before writing chart code. Every chart is in colour, with at most three colours from the thesis palette, direct labels and a callout on the feature the text discusses (see "Colour in figures"). Markers, line styles or hatches stay distinct, so no meaning is carried by colour alone. Caption below, one line.
5. Diagrams of mechanisms (inference flow, bridge steps, caches, adapter placement, pipelines) go in `thesis/src/diagrams.typ`, drawn with CeTZ (`@preview/cetz:0.4.2`): dark strokes, fills in at most three palette colours (tints allowed), labels on every box and arrow, dashed outlines for optional or held-back parts. Inside CeTZ helpers call `draw.rect`/`draw.content` explicitly (`import draw: *` shadows a `fill` parameter), and set `par(first-line-indent: 0pt, justify: false)` for box text. Example tokens in a diagram are made up, but neither the caption nor the figure tags them "illustrative" (author, 2026-11-28: redundant). Never show a made-up number that could be read as a result, such as a threshold value: label the idea instead ("stop once the entropy passes the threshold"). A process the method depends on gets one diagram; do not draw what a sentence can say.
6. Mention every figure, table and pseudo-code block in the text before it appears, by reference (`@fig:name`, `@tab:name`, `@eq:name`), never by a typed number. Put a paragraph between any two of them that follow each other.
7. Build and check (next section). Fix every `FAIL`, every margin warning, every tight-padding warning, every caption over one line, every stacked figure or table, every em dash, semicolon, list item and thin section, the reference count, the chapter-length check and any appendix the build lists. Then tighten the pages the build lists as under 90% full in the chapters you worked on, following "Page fill": smallest change first, and a page that cannot be tightened without a cost to the content is left and reported.
8. Look at the PDF once: render the pages you changed to PNG and read them for overflow, orphaned headings, captions on the wrong side, and figures that sit too close to the text. For each figure on those pages, check that it is in colour, uses at most three colours, carries its labels and callout, and is explained in the text next to it. Inside each figure, check the spacing at a zoom where the text is readable: no label touching or crossing a box edge, an arrow or another label, no text running out of its box, no callout far from what it points at, and no large empty band.
9. Add any open check on the writing to the "Open items" of `thesis/content_tree.md`, then report: what was written, what was cut, the pages still under 90% full and why each was left, the `[TO FILL]` markers from the build, and the open format points that affect this draft.

## Build and check

```powershell
uv run --no-project --with typst --with pymupdf python .claude/skills/thesis-pdf/scripts/build.py
```

It compiles `thesis/src/main.typ` to `thesis/build/thesis.pdf` (Typst root `thesis/`) and prints: page counts, body pages before the references against the 35 to 50 page rule of UET's regulation for high-quality programmes, the length of each chapter in pages (and a warning when Background and related work is not shorter than Methodology), body font and size, line pitch, text outside the margins, how many chapter pages are at least 90% full and each page that is not (its fill, its empty height, and whether it is the last page of its chapter), text-to-figure transitions with less than 18 pt of visible white space (page, gap, nearby text), figure and table captions that run over one line, figures or tables that follow another with no paragraph between (file and line), lines with an em dash or a semicolon (page and text; reference entries, code and mathematics are exempt), the number of cited references against 6 to 10 and any `refs.bib` entry never cited, list items in the abstract and chapter sources (file and line), numbered sections with fewer than three paragraphs, any appendix, abstract word count against the 360-word ceiling, and every `[TO FILL]`, `[TO CONFIRM]`, `[TO ADD]` and `[PENDING]` marker with its page. Exit code 1 means it did not compile or a hard rule failed.

To view pages:

```powershell
uv run --no-project --with pymupdf python -c "import pymupdf; d = pymupdf.open('thesis/build/thesis.pdf'); [d[i].get_pixmap(dpi=80).save(f'thesis/build/p{i + 1}.png') for i in (0, 11)]"
```

The line-pitch check needs a page of running text; on a near-empty draft it can warn without cause.

Notes on the style checks. A caption with a semicolon is listed twice, once on its own page and once in the list of figures or tables: fixing the caption clears both. The paragraph count reads the chapter sources and counts blocks of unindented prose between blank lines, so a paragraph that starts with a `#` call is not counted: begin paragraphs with words. A section headed "Future work" is not counted. The acknowledgement is not checked for lists or paragraph counts. The 50-page body rule is the university's; the author prefers a concise thesis, so report the count rather than pad.

## What the template already does

Checked on 2026-11-24 with `typst` 0.15.2 (Python package) and placeholder text:

- A4; margins top 2.5 cm, bottom 3 cm, left 3 cm, right 2 cm; Times New Roman 13 pt; 19.4 pt line pitch; 6 pt between paragraphs; 1 cm first-line indent; justified.
- Cover and title page (with supervisor lines) in the same double black frame, a signed Authorship page written as a personal oath (title, supervisor, honesty, responsibility, then date, "Student" and the name on the right) (a Supervisor's approval page only with `supervisor-approval: true`, which this thesis does not use), Acknowledgement, optional Preface, Abstract at 12 pt with no keywords line (author, 2026-11-30).
- Table of contents (three levels), lists of figures, tables and algorithms, sorted abbreviations.
- `Chapter N` plus an upper-case title on a new page; sections `1.1.`, `1.1.1.`.
- Figures, tables and equations numbered per chapter (`Figure 2.1.`, `Table 2.1.`, `(2.1)`), the label separated from the caption by a full stop; table captions above, figure captions below. Pseudo-code is numbered as a figure. (`#show: appendix` exists but the thesis has no appendix.)
- Roman page numbers in the front matter (hidden on the cover and title page), Arabic from Chapter 1 to the end, centred at the bottom.
- `#algorithm(caption: [...])[...]` for pseudo-code, numbered and listed as a figure, caption below.
- `figure-gap` (26 pt) above and below every figure, table, algorithm and `#formula` (see "Padding around figures").
- `#formula([$ ... $ <eq:label>], (sym, [meaning]), ...)` for a displayed equation with its legend.
- `#tnote[...]` for the note under a table (11 pt, "_Note._" prefix): the setting and footnotes that do not fit the one-line caption.
- `#symbols((sym, [meaning]), ...)` for the one-line-per-symbol legend after every equation and pseudo-code listing (see "Equations and pseudo-code"); `size:` sets the text size (12 pt by default, 11 pt inside an algorithm).
- No list of algorithms: `list-of-algorithms: false` in `main.typ` (author, 2026-11-28). The abbreviations page is a table. The abstract is prose only, with no table or figure. (`#pending[...]` exists in the template but must not be used.)
- IEEE references through `#bibliography("refs.bib", title: [References], style: "ieee.csl")`, the last thing in `main.typ`. `thesis/src/ieee.csl` is the official IEEE CSL style without the "[Online]" tag before URLs (author, 2026-11-28).

Not done by the template: the logo (pass `logo: image("../assets/logo.png", width: 2.6cm)` once the author supplies the file), landscape pages, and sub-figure grids (use a `grid` inside one `figure`, label parts (a), (b)).

## Done means

- The build exits 0 with no margin warning, no tight-padding warning, no caption over one line and no appendix.
- The build lists no em dash, no semicolon, no list item in the abstract and chapters, no section under three paragraphs, no stacked figures or tables, and an abstract within 360 words.
- 6 to 10 references are cited, every `refs.bib` entry among them, and Background and related work is shorter than Methodology.
- Every page of the chapters worked on is at least 90% full, or is named in the report with what was tried and why it was left (see "Page fill").
- Every figure is in colour with at most three palette colours, annotated, and explained in the text.
- Every number in the PDF traces to an evidence file named in the skeleton.
- The build lists no `[PENDING]` marker; front-matter placeholders (`[TO FILL]`, `[TO CONFIRM]`) are the only markers left in the PDF.
- Open checks on the writing are in the "Open items" of `thesis/content_tree.md`.
- No file path appears in the PDF (search the extracted text for `/`, `.py`, `.json`, `.toml`, `.md`).
- No uncited external claim and no reference without a checked source.
