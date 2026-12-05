// Layout for an English graduation thesis following the rules in ../format-rules.md.
// Copy this file next to main.typ; do not edit the copy in the skill folder.
//
//   #import "uet-thesis.typ": *
//   #show: thesis.with(title: [...], author: [...], ...)
//   = Introduction
//   ...
//   #bibliography("refs.bib", title: [References], style: "ieee")
//   #show: appendix
//   = Reproducibility

#let in-appendix = state("thesis-in-appendix", false)

// "2.1" in chapters, "A.1" in appendices; used for figures, tables, algorithms and equations.
#let chapter-item(pattern-main, pattern-appendix) = n => {
  let chapter = counter(heading).get().first()
  numbering(if in-appendix.get() { pattern-appendix } else { pattern-main }, chapter, n)
}

// A visible marker for content that is not available yet. build.py lists every one.
#let pending(body) = text(fill: rgb("#a3302a"), weight: "bold")[\[PENDING: #body\]]

// Cheat-sheet legend after an equation or pseudo-code listing: one line per symbol.
#let symbols(size: 12pt, ..rows) = block(above: 0.5em, below: 1em, inset: (left: 1cm), breakable: false, {
  set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
  set text(size: size)
  grid(columns: (auto, auto, 1fr), column-gutter: 0.5em, row-gutter: 0.55em,
    ..rows.pos().map(r => (r.at(0), [–], r.at(1))).flatten())
})

// Vertical padding between running text and any figure, table, algorithm or displayed equation.
// About one blank line of white space; build.py checks the visible gap.
#let figure-gap = 26pt

// A displayed equation with its cheat-sheet legend, kept on one page and padded like a figure:
//   #formula([$ a = b / c $ <eq:x>], ($b$, [meaning]), ($c$, [meaning]))
#let formula(eq, size: 12pt, ..rows) = block(breakable: false, above: figure-gap, below: figure-gap, {
  eq
  symbols(size: size, ..rows)
})

// Note under a table: the setting (pair, prompts, decoding) and footnotes that do not fit the
// one-line caption. Used inside the figure body, after the table.
// Items stacked one per line in a table cell, each with a bullet and a hanging indent.
#let items(..xs) = {
  set list(marker: [•], indent: 0pt, body-indent: 0.35em, spacing: 0.6em)
  list(..xs.pos())
}

#let tnote(body) = block(width: 100%, above: 0.35em, {
  set par(first-line-indent: 0pt, justify: true, leading: 0.5em)
  set text(size: 11pt)
  align(left, body)
})

// Heading of the overview paragraph that opens Chapters 2, 3 and 4 (author, 2026-12-03). It has no number, so
// the sections keep theirs, and it is left out of the table of contents.
#let chapter-overview = heading(level: 2, numbering: none, outlined: false)[Chapter overview]

// Pseudo-code in the usual form of a paper (author, 2026-12-03): "Algorithm 3.1. Title" between two rules,
// numbered lines in mathematical notation, vertical guides for the nesting and comments on the right, closed
// by a third rule. It is not a figure: it has its own counter and is in no list. The legend follows the box.
//   #algorithm(caption: [...], legend: symbols(...),
//     (0, [#kw[if] $n > 0$ #kw[then]], [comment]),   // (nesting level, code, comment or none)
//     (1, [$s <- t$], none),
//   ) <alg:name>
#let kw(body) = strong(body)
#let fn(body) = text(font: "New Computer Modern", smallcaps(body))
#let algorithm(caption: none, legend: none, row: 17.5pt, ..lines) = figure(
  kind: "algorithm",
  supplement: [Algorithm],
  caption: caption,
  {
    set text(size: 12pt)
    set par(first-line-indent: 0pt, justify: false)
    block(width: 100%, stroke: (bottom: 1pt), inset: (top: 4pt, bottom: 5pt), above: 0pt, below: 0pt,
      grid(columns: (1.7em, 1fr, auto), rows: row, align: (right + horizon, left + horizon, right + horizon),
        ..lines.pos().enumerate().map(((i, (level, code, note))) => (
          text(size: 10pt, str(i + 1)),
          grid(columns: (0.8em,) + (1.3em,) * level + (1fr,), rows: row, align: left + horizon,
            [], ..range(level).map(_ => grid.cell(stroke: (left: 0.5pt + luma(120)))[]), code),
          if note != none { text(size: 10.5pt, fill: luma(70))[$triangle.stroked.small.r$ #note] },
        )).flatten()))
    legend
  },
)

#let front-heading(body, outlined: false) = heading(numbering: none, outlined: outlined, body)

#let cover-page(framed: true, university: (), logo: none, author: [], title: [], thesis-type: none,
                major: [], supervisors: none, place-year: []) = page(numbering: none)[
  #set par(first-line-indent: 0pt, justify: false, leading: 0.6em, spacing: 0.9em)
  #set align(center)
  #let inner = {
    for line in university { text(size: 12pt, weight: "bold", upper(line)); linebreak() }
    if logo != none { v(0.8cm); logo }
    v(1fr)
    text(size: 14pt, weight: "bold", author)
    v(1fr)
    text(size: 18pt, weight: "bold", upper(title))
    v(1fr)
    if thesis-type != none { text(size: 14pt, weight: "bold", upper(thesis-type)); v(0.4cm) }
    text(size: 14pt, weight: "bold")[Major: #major]
    if supervisors != none {
      v(1fr)
      align(left, pad(left: 1.5cm, text(size: 14pt, weight: "bold", supervisors)))
    }
    v(2fr)
    text(size: 12pt, weight: "bold", upper(place-year))
  }
  #if framed {
    rect(width: 100%, height: 100%, stroke: 2.5pt, inset: 3pt,
      rect(width: 100%, height: 100%, stroke: 0.8pt, inset: 0.8cm, inner))
  } else { inner }
]

#let thesis(
  title: [\[TO FILL: thesis title\]],
  author: [\[TO FILL: author\]],
  major: [\[TO FILL: major\]],
  supervisor: [\[TO FILL: supervisor\]],
  co-supervisor: none,
  university: ("Vietnam National University, Hanoi", "University of Engineering and Technology"),
  place-year: [Ha Noi - 20\_\_],
  degree: [\[TO FILL: degree name\]],
  supervisor-approval: false, // only the international-standard programmes require this page
  // Place and date over the signature on the authorship page, filled in by hand when signing by default.
  declaration-date: [Ha Noi, #box(width: 4.5cm, repeat[.])],
  thesis-type: none,          // optional cover line, see "Open points" in format-rules.md
  logo: none,                 // content, for example image("../assets/logo.png", width: 2.6cm)
  preface: none,
  acknowledgement: [\[TO FILL: acknowledgement, written by the author\]],
  abstract: [\[TO FILL: abstract\]],
  keywords: none,
  abbreviations: (),          // array of (short, long) pairs
  list-of-algorithms: false,
  body-font: ("Times New Roman", "New Computer Modern"),
  body,
) = {
  set document(title: title, author: ())
  set page(paper: "a4", margin: (top: 2.5cm, bottom: 3cm, left: 3cm, right: 2cm),
           numbering: "i", number-align: center + bottom)
  set text(font: body-font, size: 13pt, lang: "en")
  // 1.3 lines at 13 pt is about 19.4 pt baseline to baseline; 6 pt more between paragraphs.
  set par(justify: true, leading: 0.83em, spacing: 0.83em + 6pt, first-line-indent: (amount: 1cm, all: true))
  // The only lists of the thesis are in 1.4, 1.5 and 5.1 (author, 2026-12-03).
  set list(marker: [-], indent: 1cm, body-indent: 0.5em, spacing: 0.83em + 6pt)
  show raw: set text(font: ("Consolas", "DejaVu Sans Mono"), size: 10.5pt)

  set heading(numbering: "1.1.")
  show heading.where(level: 1): set heading(supplement: [Chapter])
  show heading: set par(first-line-indent: 0pt, justify: false)
  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    counter(figure.where(kind: image)).update(0)
    counter(figure.where(kind: table)).update(0)
    counter(figure.where(kind: "algorithm")).update(0)
    counter(math.equation).update(0)
    if it.numbering == none {
      block(above: 0pt, below: 1cm, width: 100%, align(center, text(size: 16pt, weight: "bold", upper(it.body))))
    } else {
      block(above: 0pt, below: 1cm, {
        v(1cm)
        text(size: 16pt, weight: "bold", context {
          if in-appendix.get() [Appendix #counter(heading).display("A")] else [Chapter #counter(heading).display("1")]
        })
        v(0.5cm)
        text(size: 18pt, weight: "bold", upper(it.body))
      })
    }
  }
  show heading.where(level: 2): set text(size: 14pt)
  show heading.where(level: 2): set block(above: 1.4em, below: 0.9em)
  show heading.where(level: 3): set text(size: 13pt)
  show heading.where(level: 3): set block(above: 1.2em, below: 0.8em)
  show heading.where(level: 4): set text(size: 13pt, style: "italic")

  set figure(numbering: chapter-item("1.1", "A.1"))
  // Label and caption are separated by a full stop, "Figure 2.1. Caption" (author, 2026-11-28).
  set figure.caption(separator: [. ])
  show figure.caption: it => context {
    set par(first-line-indent: 0pt, justify: false)
    [*#it.supplement #it.counter.display(it.numbering)*#it.separator#it.body]
  }
  show figure.where(kind: table): set figure.caption(position: top)
  // The caption of an algorithm stands between the two upper rules of its box.
  show figure.where(kind: "algorithm"): it => block(width: 100%, breakable: false, above: figure-gap, below: figure-gap, {
    block(width: 100%, stroke: (top: 1pt, bottom: 0.5pt), inset: (y: 5pt), above: 0pt, below: 0pt, align(left, it.caption))
    align(left, it.body)
  })
  show figure: set block(above: figure-gap, below: figure-gap)
  set figure(gap: 12pt)
  // Footnotes (the repositories, author 2026-12-05): clear of the text above, like a figure.
  set footnote.entry(clearance: 20pt)
  show footnote.entry: set par(justify: false)
  show table: set text(size: 12pt)
  show table: set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
  show figure: set par(first-line-indent: 0pt)
  set table(stroke: 0.5pt, inset: 6pt)
  set math.equation(numbering: chapter-item("(1.1)", "(A.1)"))

  // Fixed pages.
  cover-page(framed: true, university: university, logo: logo, author: author, title: title,
             thesis-type: thesis-type, major: major, place-year: place-year)
  // The title page carries the same double frame as the cover (author, 2026-11-30).
  cover-page(framed: true, university: university, logo: logo, author: author, title: title,
             thesis-type: thesis-type, major: major, place-year: place-year,
             supervisors: {
               [Supervisor: #supervisor]
               if co-supervisor != none { v(1.6cm); [Co-Supervisor: #co-supervisor] }
             })

  // A personal, signed oath in the form of UET's "Lời cam đoan" (author, 2026-11-28): the title, the
  // supervisor, honesty, no copying, and responsibility under the university's rules, then place, date
  // and the student's signature and name on the right.
  front-heading[Authorship]
  [I declare that this graduation thesis, entitled "#title", is my own work, carried out under the supervision of #supervisor. Everything written in it is honest and accurate. It copies nothing from other documents and uses no result of another person without citing it. The software and experiments were built by me for this project, and the code, models and data of others that they rely on are credited. If any of these commitments is broken, I accept full responsibility under the regulations of the University of Engineering and Technology, Vietnam National University, Hanoi.]
  v(1.5cm)
  align(right, block(width: 8cm, {
    set align(center)
    set par(first-line-indent: 0pt, justify: false)
    declaration-date
    v(0.4cm)
    [Student]
    v(2.6cm)
    author
  }))

  // UET's regulation for standard and high-quality (CLC) programmes requires the signed declaration
  // above but no supervisor's approval page. That page comes from the international-standard template only.
  if supervisor-approval {
    front-heading[Supervisor's approval]
    ["I hereby approve that the thesis in its current form is ready for committee examination as a requirement for the #degree degree at the University of Engineering and Technology."]
    v(1.5cm)
    [Signature: #box(width: 7cm, repeat[.])]
  }

  front-heading[Acknowledgement]
  acknowledgement

  if preface != none {
    front-heading[Preface]
    preface
  }

  front-heading[Abstract]
  {
    set text(size: 12pt)
    abstract
    // The keywords line closes the abstract page (author, 2026-12-06, replacing "no keywords line").
    if keywords != none {
      par(first-line-indent: 0pt, justify: false)[#text(weight: "bold")[Keywords:] #keywords]
    }
  }

  {
    show outline.entry.where(level: 1): set text(weight: "bold")
    outline(title: [Table of contents], depth: 3)
  }
  {
    show heading: set heading(outlined: true)
    outline(title: [List of figures], target: figure.where(kind: image))
    outline(title: [List of tables], target: figure.where(kind: table))
    if list-of-algorithms { outline(title: [List of algorithms], target: figure.where(kind: "algorithm")) }
    if abbreviations.len() > 0 {
      front-heading(outlined: true)[Abbreviations]
      set par(first-line-indent: 0pt, justify: false)
      table(columns: (3cm, 1fr), align: (left, left), inset: (x: 6pt, y: 5pt),
        table.header[*Abbreviation*][*Meaning*],
        ..abbreviations.sorted(key: pair => lower(pair.at(0))).map(pair => (strong(pair.at(0)), pair.at(1))).flatten())
    }
  }

  // Main matter: Arabic page numbers from the first chapter to the end of the appendices.
  set page(numbering: "1")
  counter(page).update(1)
  body
}

// Everything after `#show: appendix` is lettered: Appendix A, Figure A.1, Table A.1.
#let appendix(body) = {
  set heading(numbering: "A.1.")
  show heading.where(level: 1): set heading(supplement: [Appendix])
  counter(heading).update(0)
  in-appendix.update(true)
  body
}

// A web address in a footnote (the repositories are footnotes, not references, author 2026-12-05):
// printed without "https://", in blue like the titles in the reference list, as a link, and never broken over two lines.
#let web(url) = link(url, box(text(fill: rgb("#0072B2"), url.trim("https://", at: start))))
