"""Compile the thesis with Typst and check the PDF against the measurable format rules.

    uv run --no-project --with typst --with pymupdf python .claude/skills/thesis-pdf/scripts/build.py

Defaults: thesis/src/main.typ -> thesis/build/thesis.pdf, with thesis/ as the Typst root.
Exit code 0 when it compiled and no hard rule failed (warnings are printed), 1 otherwise.
"""

import argparse
from collections import Counter
from pathlib import Path
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")

CM = 72 / 2.54
A4 = (595.28, 841.89)
MARGIN = dict(left=3 * CM, right=2 * CM, top=2.5 * CM, bottom=3 * CM)
MARKERS = re.compile(r"\[(?:TO FILL|TO CONFIRM|TO ADD|PENDING)[^\]]*\]?")
# File paths must not appear in the PDF (author rule, 2026-11-24). URLs are allowed.
PATHS = re.compile(r"(?<![\w/:.])(?:[\w.-]+/)+[\w.-]*|\b[\w-]+\.(?:py|json|jsonl|toml|md|typ|safetensors|png|svg)\b")


# Visible white space between running text and a figure, table, algorithm, equation or code block
# (author rule, 2026-11-28: paragraph -> figure transitions must not look cramped). Measured on the
# rendered page, so it counts only ink the reader sees. Paragraph breaks are about 11 pt.
MIN_FIGURE_GAP = 18
# Page fill (mentor, 2026-11-29): at least 90% of the height of the content area (the page minus
# its top and bottom margins) is taken up by text or figures. Empty height is the blank space under
# the last visible content plus any blank band taller than MAX_BLANK_BAND inside the page (ordinary
# gaps around headings and figures are well under that). Checked on the pages of the chapters only.
MIN_PAGE_FILL = 0.90
MAX_BLANK_BAND = 48
# Caption labels end with a full stop: "Figure 2.1. Caption" (author, 2026-11-28).
CAPTION = re.compile(r"^(Figure|Table|Algorithm) [A-Z0-9]+\.\d+\.(?:\s|$)")
# A figure, table or pseudo-code block in a chapter source. Two of them with no paragraph of
# narrative prose in between are stacked back to back, which the author does not allow (2026-11-28).
FIGURE_START = re.compile(r"^#(?:figure|algorithm|karms)\(")
GUIDE = re.compile(r"^@(?:fig|tab|alg):[\w-]+:")

# Mentor's style rules (2026-11-28). Checked on the PDF: no em dash and no semicolon in the text
# (the en dash of caption labels and page ranges is allowed, reference entries are exempt).
# Checked on the chapter sources: prose instead of lists, and at least three paragraphs per
# numbered section (X.Y), counting the paragraphs of its subsections.
BANNED = {"—": "em dash", "―": "em dash", ";": "semicolon"}
# A semicolon may separate the values listed in a table cell (author, 2026-12-05), never prose.
CELL_OK = {";"}
MIN_PARAGRAPHS = 3

# Supervisor consultation (2026-12-03): 20 to 30 references in total (papers only since 2026-12-05), none of
# them cited in the abstract, numbered by first citation. Chapter 2 is a bottom-up foundation, so it is no
# longer required to be shorter than Methodology: chapter lengths are printed for information only.
REFERENCES = (20, 30)
# An invisible citation in main.typ fixes the reference order by hand.
FORCED_ORDER = re.compile(r"^(?!\s*//).*\bcite\([^)]*form:\s*none", re.M)
CITATION = re.compile(r"@([A-Za-z][\w:-]*[\w])")

HEADING = re.compile(r"^(=+) (.+?)(?:\s*<[\w:.-]+>)?\s*$")
# One source per concept and one marker per work in a section (author, 2026-12-03).
CITED_AGAIN_OK = re.compile(r"\[Source: |^\s*tnote\[")
# The three sections written as a lead-in and a hyphenated list (author, 2026-12-03): 1.4, 1.5 and 5.1, as
# (chapter number, title). They skip the list and paragraph-count checks, and every other section is checked.
LIST_SECTIONS = {("1", "contributions of the thesis"), ("1", "thesis structure"), ("5", "summary of findings")}
LIST_ITEM = re.compile(r"^\s*(?:[-+]|\d+\.) \S")
PROSE = re.compile(r"^(?:[A-Za-z0-9@*_\"“]|\$\S)")


def citation_style(chapters, keys):
    """(adjacent markers, repeated markers) in the numbered chapter files, as (file, line, text).

    Two markers with only space or a comma between them cite one concept from two works. A repeat is a work
    cited twice in one numbered section at its lowest level (X.Y or X.Y.Z), not counting source lines and table notes.
    """
    adjacent, repeated = [], []
    for path in sorted(chapters.glob("[1-9]-*.typ")):
        seen = set()
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            heading = HEADING.match(line)
            if heading:
                seen = set()
            found = [match for match in CITATION.finditer(line) if match.group(1) in keys]
            for first, second in zip(found, found[1:]):
                if not line[first.end():second.start()].strip(" ,~"):
                    adjacent.append((path.name, number, f"{first.group()} {second.group()}"))
            if CITED_AGAIN_OK.search(line):
                continue
            for match in found:
                if match.group(1) in seen:
                    repeated.append((path.name, number, match.group()))
                seen.add(match.group(1))
    return adjacent, repeated


def source_style(chapters):
    """(list items, thin sections, stacked figures) from the abstract and the numbered chapter files.

    A paragraph is a block of lines between blank lines whose first line is unindented prose.
    Blocks that start with `#`, a list marker, a bracket or indentation (figures, tables,
    equations, code) are not counted. Appendices and the acknowledgement are not checked.
    A figure (or table, or pseudo-code) that follows another with no prose paragraph between them
    is reported as stacked, with its file and line.
    """
    items, thin, stacked = [], [], []
    for path in sorted(chapters.glob("[0-9]-*.typ")):
        if "acknowledgement" in path.name:
            continue
        counted = not path.name.startswith("0-")
        section, in_raw, block_start, last_block, lists_allowed = None, False, True, None, False
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if line.strip().startswith("```"):
                in_raw, block_start = not in_raw, False
                continue
            if in_raw:
                continue
            if not line.strip():
                block_start = True
                continue
            heading = HEADING.match(line)
            if heading:
                level = len(heading.group(1))
                if level <= 2:
                    if section and section[2] < MIN_PARAGRAPHS:
                        thin.append(tuple(section))
                    # Future work is two short paragraphs by the mentor's rule, so it is not counted.
                    # The sections of LIST_SECTIONS are a short lead-in and a list.
                    title = heading.group(2).strip().lower()
                    lists_allowed = level == 2 and (path.name.split("-")[0], title) in LIST_SECTIONS
                    exempt = title == "future work" or lists_allowed
                    section = [path.name, heading.group(2), 0] if level == 2 and counted and not exempt else None
                block_start = True
                continue
            if FIGURE_START.match(line):
                if last_block == "figure":
                    stacked.append((path.name, number, line.strip()))
                last_block = "figure"
            elif LIST_ITEM.match(line):
                if not lists_allowed:
                    items.append((path.name, number, line.strip()))
            elif block_start and PROSE.match(line):
                # A reading guide belongs to its figure and does not separate two blocks (2026-12-05).
                if not GUIDE.match(line):
                    last_block = "prose"
                if section:
                    section[2] += 1
            block_start = False
        if section and section[2] < MIN_PARAGRAPHS:
            thin.append(tuple(section))
    return items, thin, stacked


def body_text_lines(page, footer):
    """Lines of running text and headings (Times, 13 pt or more), leaving out caption paragraphs."""
    lines = []
    for block in page.get_text("dict")["blocks"]:
        for line in block.get("lines", []):
            text = "".join(span["text"] for span in line["spans"]).strip()
            if not text or line["bbox"][1] >= footer:  # the last text line may dip just below the margin
                continue
            body = sum(len(span["text"].strip()) for span in line["spans"]
                       if span["font"].startswith("TimesNewRoman") and span["size"] > 12.7)
            lines.append((line["bbox"][1], line["bbox"][3], body * 2 >= len(text.replace(" ", "")), text))
    lines.sort()
    kept, in_caption, previous_bottom = [], False, None
    for y0, y1, body, text in lines:
        if not body:
            previous_bottom = None
            continue
        if previous_bottom is None or y0 - previous_bottom > 8:  # a new paragraph starts
            in_caption = bool(CAPTION.match(text))
        previous_bottom = y1
        if not in_caption:
            kept.append((y0, y1, text))
    return kept


def long_captions_on(page, footer):
    """(caption start, line count) for every figure or table caption on the page longer than one line
    (author rules, 2026-11-28: a caption fits on one line; a table's setting goes in a note, and a
    figure's explanation goes in the paragraph that refers to it)."""
    lines = []
    for block in page.get_text("dict")["blocks"]:
        for line in block.get("lines", []):
            text = "".join(span["text"] for span in line["spans"]).strip()
            if text and line["bbox"][1] < footer:
                lines.append((line["bbox"][1], line["bbox"][3], text))
    lines.sort()
    found = []
    for index, (y0, y1, text) in enumerate(lines):
        if not CAPTION.match(text):
            continue
        count, bottom = 1, y1
        for next_y0, next_y1, _ in lines[index + 1:]:
            # Caption lines sit about 6.4 pt apart. A table's header row starts about 10 pt below, and
            # the text after a figure caption at least the figure gap below.
            if next_y0 - bottom > 8 or next_y0 <= y0:
                break
            count, bottom = count + 1, next_y1
        if count > 1:
            found.append((text, count))
    return found


def figure_gaps(page, top, footer):
    """(gap in pt, 'above'/'below', nearby text) for each text -> figure and figure -> text transition."""
    import pymupdf

    pixmap = page.get_pixmap(dpi=72, colorspace=pymupdf.csGRAY)
    width, samples = pixmap.width, pixmap.samples
    text_at = [None] * pixmap.height
    for y0, y1, text in body_text_lines(page, footer):
        for y in range(max(int(y0), 0), min(int(y1) + 1, pixmap.height)):
            text_at[y] = text
    found, last_text, last_ink, in_figure = [], None, None, False
    for y in range(int(top), min(int(footer), pixmap.height)):
        if text_at[y] is not None:
            if in_figure:
                found.append((y - last_ink, "below", text_at[y]))
            in_figure, last_text = False, (y, text_at[y])
        elif min(samples[y * width:(y + 1) * width]) < 204:  # ink that is not running text
            if not in_figure and last_text is not None:
                found.append((y - last_text[0], "above", last_text[1]))
            in_figure, last_ink = True, y
    return found


def page_fill(page, top, footer):
    """(share of the content area's height that is filled, empty pt at the bottom, empty pt in bands inside)."""
    import pymupdf

    pixmap = page.get_pixmap(dpi=72, colorspace=pymupdf.csGRAY)
    width, samples = pixmap.width, pixmap.samples
    # A few points of tolerance on both sides: a first or last line may sit just over the margin.
    rows = range(max(int(top) - 6, 0), min(int(footer) + 6, pixmap.height))
    ink = [y for y in rows if min(samples[y * width:(y + 1) * width]) < 245]
    height = footer - top
    if not ink:
        return 0.0, height, 0.0
    bottom = max(footer - ink[-1] - 1, 0)
    edges = [int(top) - 1] + ink
    bands = sum(gap for gap in (b - a - 1 for a, b in zip(edges, edges[1:])) if gap > MAX_BLANK_BAND)
    return max(1 - (bottom + bands) / height, 0.0), bottom, bands


def cell_boxes(page):
    """Rectangles of table cells: areas closed by drawn horizontal and vertical rules."""
    horizontal, vertical = [], []
    for drawing in page.get_drawings():
        for item in drawing["items"]:
            if item[0] != "l":
                continue
            start, end = item[1], item[2]
            if abs(start.y - end.y) < 0.5:
                horizontal.append((min(start.x, end.x), max(start.x, end.x), start.y))
            elif abs(start.x - end.x) < 0.5:
                vertical.append((min(start.y, end.y), max(start.y, end.y), start.x))
    return horizontal, vertical


def in_cell(bbox, rules):
    """True when a text line has a rule above, below, left and right of it, as inside a table."""
    horizontal, vertical = rules
    x0, y0, x1, y1 = bbox
    middle_x, middle_y = (x0 + x1) / 2, (y0 + y1) / 2
    above = any(left <= middle_x <= right and y <= y0 + 1 for left, right, y in horizontal)
    below = any(left <= middle_x <= right and y >= y1 - 1 for left, right, y in horizontal)
    left = any(top <= middle_y <= bottom and x <= x0 + 1 for top, bottom, x in vertical)
    right = any(top <= middle_y <= bottom and x >= x1 - 1 for top, bottom, x in vertical)
    return above and below and left and right


def text_lines(page):
    for block in page.get_text("dict")["blocks"]:
        for line in block.get("lines", []):
            text = "".join(span["text"] for span in line["spans"]).strip()
            if text:
                yield line["bbox"], text, line["spans"]


def check(pdf_path, chapters=None):
    import pymupdf

    document = pymupdf.open(pdf_path)
    failures, warnings = [], []
    banned, in_references = [], False
    fonts, gaps = Counter(), Counter()
    labels = [page.get_label() or str(index + 1) for index, page in enumerate(document)]
    # Body pages are the Arabic-numbered pages after the last Roman-numbered front-matter page.
    roman = [index for index, label in enumerate(labels) if re.fullmatch(r"[ivxlc]+", label)]
    body_start = roman[-1] + 1 if roman else 0
    markers, margin_pages, paths, tight, long_captions, chapter_starts = [], [], [], [], [], []
    appendix_pages, fills = [], []
    references_label = abstract_words = None
    for index, page in enumerate(document):
        label = labels[index]
        width, height = page.rect.width, page.rect.height
        if abs(width - A4[0]) > 1 or abs(height - A4[1]) > 1:
            failures.append(f"page {index + 1} is {width:.0f} x {height:.0f} pt, not A4")
        lines = list(text_lines(page))
        text = "\n".join(entry[1] for entry in lines)
        markers.extend((label, found) for found in MARKERS.findall(text))
        if references_label is None and any(entry[1] == "REFERENCES" for entry in lines):
            references_label, in_references = label, True
        # Skip the cover, the title page and the reference list, whose URLs break across lines.
        if index >= 2 and not in_references:
            # Web addresses are not file paths: the repositories are footnotes printed without "https://" (2026-12-05).
            paths.extend((label, found) for found in PATHS.findall(re.sub(r"(?:https?://|github\.com/)\S+", "", text)))
        if any(re.fullmatch(r"Appendix [A-Z]", entry[1]) for entry in lines):
            appendix_pages.append(label)
        if index >= 2 and not in_references:
            rules = cell_boxes(page)
            for bbox, line_text, spans in lines:
                # Times spans only: code listings and mathematics are set in other fonts.
                prose = "".join(span["text"] for span in spans if span["font"].startswith("TimesNewRoman"))
                found = set(prose) & set(BANNED)
                if found & CELL_OK and in_cell(bbox, rules):
                    found -= CELL_OK
                for character in sorted(found):
                    banned.append((label, BANNED[character], line_text))
        if any(entry[1] == "ABSTRACT" for entry in lines):
            body = text.split("ABSTRACT", 1)[1]
            # The closing sentence with the project address is a pointer, not abstract prose, and is not
            # counted (author, 2026-12-06).
            body = re.sub(r"[^.]*https://github\.com/handleDMCS/SpecAdapt\S*", "", body)
            # Nor is the keywords line that closes the page (author, 2026-12-06).
            body = body.split("Keywords:", 1)[0]
            abstract_words = len(body.split())
        if index < body_start:
            continue  # front matter: cover frames and centred pages are laid out by the template
        footer_top = height - MARGIN["bottom"]
        long_captions.extend((label, text, count) for text, count in long_captions_on(page, footer_top))
        texts = [entry[1] for entry in lines]
        for position, line_text in enumerate(texts[:-1]):
            if re.fullmatch(r"Chapter \d+", line_text):
                chapter_starts.append((index, line_text, texts[position + 1]))
        for gap, side, near in figure_gaps(page, MARGIN["top"] - 6, footer_top):
            if gap < MIN_FIGURE_GAP:
                tight.append((label, gap, side, near))
        if not in_references:  # the reference list ends where it ends
            fills.append((index, label, *page_fill(page, MARGIN["top"], footer_top)))
        body_lines = [entry for entry in lines if entry[0][1] < footer_top - 1]
        previous = None
        for (x0, y0, x1, y1), _, spans in body_lines:
            for span in spans:
                fonts[(span["font"], round(span["size"], 1))] += len(span["text"])
            baseline = spans[0]["origin"][1]
            if previous is not None and 10 < baseline - previous < 30:
                gaps[round(baseline - previous, 1)] += 1
            previous = baseline
        if body_lines:
            left = min(entry[0][0] for entry in body_lines)
            right = max(entry[0][2] for entry in body_lines)
            top = min(entry[0][1] for entry in body_lines)
            bottom = max(entry[0][3] for entry in body_lines)
            # Justified lines overhang the right margin by a few points of trailing space.
            if (left < MARGIN["left"] - 3 or right > width - MARGIN["right"] + 6
                    or top < MARGIN["top"] - 6 or bottom > footer_top + 6):
                margin_pages.append(label)
    print(f"Pages: {len(labels)} total, {body_start} front matter, {len(labels) - body_start} numbered")
    if references_label and references_label.isdigit():
        body_pages = int(references_label) - 1
        # UET's regulation for standard and high-quality (CLC) programmes: "35 to 50 pages" at least.
        print(f"Body pages before the references: {body_pages} (rule: at least about 35 to 50, "
              "not counting figures, tables, references and appendices)")
        if body_pages < 35:
            warnings.append(f"body is {body_pages} pages; the rule asks for at least about 35 to 50")
    else:
        warnings.append("no REFERENCES heading found; add the bibliography")
    if fonts:
        (font, size), _ = fonts.most_common(1)[0]
        print(f"Body font: {font} {size} pt (rule: 13 pt)")
        if abs(size - 13) > 0.2:
            failures.append(f"dominant body size is {size} pt, not 13 pt")
    if gaps:
        gap = gaps.most_common(1)[0][0]
        print(f"Line pitch: {gap} pt (rule: 1.3 lines, about 19.4 pt)")
        if not 18.4 <= gap <= 20.4:
            warnings.append(f"line pitch {gap} pt is outside 18.4 to 20.4 pt")
    if margin_pages:
        warnings.append("text outside the margins on page(s) " + ", ".join(margin_pages[:20])
                        + " (wide table, figure or unbreakable line)")
    if chapter_starts:
        ends = [start for start, *_ in chapter_starts[1:]] + [
            labels.index(references_label) if references_label in labels else len(labels)]
        lengths = {title: end - start for (start, _, title), end in zip(chapter_starts, ends)}
        print("Chapter lengths (pages): " + ", ".join(f"{title.title()} {pages}" for title, pages in lengths.items()))
    loose = [entry for entry in fills if entry[2] < MIN_PAGE_FILL]
    if fills:
        print(f"Page fill (rule: at least {MIN_PAGE_FILL:.0%} of the content area's height on every chapter page): "
              f"{len(fills) - len(loose)} of {len(fills)} pages pass")
    if loose:
        # A chapter starts on a new page, so the page before a chapter start or the references is a chapter's last.
        last_pages = {start - 1 for start, *_ in chapter_starts} | (
            {labels.index(references_label) - 1} if references_label in labels else set())
        for index, label, fill, bottom, bands in loose:
            empty = " and ".join(part for part in (f"{bottom:.0f} pt empty at the bottom" if bottom >= 1 else "",
                                                   f"{bands:.0f} pt in blank bands inside" if bands else "") if part)
            print(f"  p.{label}: {fill:.0%} full, {empty}" + (" (last page of its chapter)" if index in last_pages else ""))
        warnings.append(f"{len(loose)} chapter page(s) under {MIN_PAGE_FILL:.0%} full; see \"Page fill\" in the skill: "
                        "tighten with the smallest change, never pad, cut content or add spacing")
    if appendix_pages:
        warnings.append("appendix found on page(s) " + ", ".join(appendix_pages[:10])
                        + "; the thesis has no appendix (author, 2026-11-28), point to the repository instead")
    if long_captions:
        print(f"Captions longer than one line: {len(long_captions)}")
        for label, text, count in long_captions[:40]:
            print(f"  p.{label}: {count} lines, \"{text[:60]}\"")
        warnings.append(f"{len(long_captions)} caption(s) run over one line; shorten the caption, move a "
                        "table's setting into a #tnote[...] and a figure's explanation into the text")
    if tight:
        print(f"Tight figure padding (visible gap under {MIN_FIGURE_GAP} pt between text and a figure, "
              "table, algorithm, equation or code): " + str(len(tight)))
        for label, gap, side, near in tight[:40]:
            where = "after the text" if side == "above" else "before the text"
            print(f"  p.{label}: {gap} pt, figure {where} \"{near[:60]}\"")
        warnings.append(f"{len(tight)} text/figure transition(s) with less than {MIN_FIGURE_GAP} pt of white space; "
                        "see the list above")
    if banned:
        kinds = Counter(kind for _, kind, _ in banned)
        print("Lines with an em dash or a semicolon: " + ", ".join(f"{count} {kind}" for kind, count in kinds.items()))
        for label, kind, text in banned[:40]:
            print(f"  p.{label}: {kind}, \"{text[:70]}\"")
        warnings.append(f"{len(banned)} line(s) with an em dash or a semicolon; rewrite the sentence "
                        "(full stop, comma, colon or brackets)")
    if chapters is not None and chapters.is_dir():
        bib = chapters.parent / "refs.bib"
        if bib.exists():
            # Papers are in refs.bib, one list. GitHub repositories are footnotes since 2026-12-05.
            sources = "\n".join(path.read_text(encoding="utf-8") for path in sorted(chapters.parent.glob("*.bib")))
            keys = set(re.findall(r"^@\w+\{([^,\s]+),", sources, re.M))
            cited_in = {path.name: {key for key in CITATION.findall(path.read_text(encoding="utf-8")) if key in keys}
                        for path in chapters.glob("*.typ")}
            cited = set().union(*cited_in.values())
            print(f"References cited: {len(cited)} (rule: {REFERENCES[0]} to {REFERENCES[1]}, papers only)")
            if not REFERENCES[0] <= len(cited) <= REFERENCES[1]:
                warnings.append(f"{len(cited)} references cited; the rule is {REFERENCES[0]} to {REFERENCES[1]}: "
                                "building blocks, models, datasets, frameworks and key related methods")
            if cited_in.get("0-abstract.typ"):
                warnings.append("the abstract cites " + ", ".join(sorted(cited_in["0-abstract.typ"]))
                                + "; keep it free of citations")
            main_file = chapters.parent / "main.typ"
            if main_file.exists() and FORCED_ORDER.search(main_file.read_text(encoding="utf-8")):
                warnings.append("main.typ fixes the reference order with invisible citations; remove them, "
                                "references are numbered by first citation")
            if keys - cited:
                warnings.append("entries in refs.bib that are never cited: " + ", ".join(sorted(keys - cited)))
            for entries, what, fix in zip(citation_style(chapters, keys), (
                    "Citation markers side by side", "Works cited more than once in a section"), (
                    "cite each concept from one source", "name the work without a marker after the first")):
                if entries:
                    print(f"{what}: {len(entries)}")
                    for name, number, text in entries[:40]:
                        print(f"  {name}:{number}: {text}")
                    warnings.append(f"{what.lower()}: {len(entries)}; {fix}")
        items, thin, stacked = source_style(chapters)
        if stacked:
            print(f"Figures or tables stacked with no text between: {len(stacked)}")
            for name, number, text in stacked[:40]:
                print(f"  {name}:{number}: {text[:70]}")
            warnings.append(f"{len(stacked)} figure(s) or table(s) follow another with no paragraph between; "
                            "write the explanation of the first between them, or set the two side by side")
        if items:
            print(f"List items in the abstract and chapters: {len(items)}")
            for name, number, text in items[:40]:
                print(f"  {name}:{number}: {text[:70]}")
            warnings.append(f"{len(items)} list item(s) in the abstract and chapters; write paragraphs, "
                            "or move a procedure into a figure or an algorithm")
        if thin:
            print(f"Sections with fewer than {MIN_PARAGRAPHS} paragraphs: {len(thin)}")
            for name, title, count in thin[:60]:
                print(f"  {name}: \"{title[:60]}\" has {count}")
            warnings.append(f"{len(thin)} section(s) with fewer than {MIN_PARAGRAPHS} paragraphs; "
                            "split long paragraphs or merge the section into its neighbour")
    if abstract_words is not None:
        print(f"Abstract: {abstract_words} words (rule: short, at most about 360)")
        if abstract_words > 360:
            warnings.append(f"abstract has {abstract_words} words; the rule is short, at most about 360")
    if markers:
        print(f"Unfilled markers: {len(markers)}")
        for label, found in markers[:60]:
            print(f"  p.{label}: {found[:100]}")
    pending = [entry for entry in markers if "PENDING" in entry[1]]
    if pending:
        failures.append(f"{len(pending)} [PENDING] marker(s) in the PDF; leave the gap out of the PDF")
    if paths:
        print(f"File-path-like strings: {len(paths)}")
        for label, found in paths[:40]:
            print(f"  p.{label}: {found}")
        warnings.append("file paths must not appear in the PDF; check the strings above (model and dataset IDs such as org/name are allowed)")
    for message in warnings:
        print(f"WARNING: {message}")
    for message in failures:
        print(f"FAIL: {message}")
    return not failures


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("source", nargs="?", default="thesis/src/main.typ")
    parser.add_argument("output", nargs="?", default="thesis/build/thesis.pdf")
    parser.add_argument("--root", default=None, help="Typst root; default is the folder above the source folder")
    args = parser.parse_args(argv)
    import typst

    source, output = Path(args.source).resolve(), Path(args.output).resolve()
    root = Path(args.root).resolve() if args.root else source.parent.parent
    output.parent.mkdir(parents=True, exist_ok=True)
    try:
        typst.compile(str(source), output=str(output), root=str(root))
    except Exception as error:
        print(f"FAIL: Typst did not compile:\n{error}", file=sys.stderr)
        return 1
    print(f"Compiled: {output}")
    return 0 if check(output, source.parent / "chapters") else 1


if __name__ == "__main__":
    raise SystemExit(main())
