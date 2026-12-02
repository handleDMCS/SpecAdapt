"""Compare the content of two thesis PDFs: the Typst build and the Overleaf (LaTeX) mirror.

Layout is free (line and page breaks, float positions). Content must match: headings, captions,
counts of figures, tables and equations, the reference list, and per chapter the numbers and words.

    uv run --no-project --with pymupdf python thesis/tools/parity.py \
        thesis/build/reference-typst.pdf thesis/build/overleaf/main.pdf

Exit code 0 when nothing differs, 1 when something does (read the differences by eye).
"""

import collections
import difflib
import re
import sys
import unicodedata

import pymupdf

NUM = re.compile(r"(?<![\w.])\d[\d,]*(?:\.\d+)?")
CAPTION = re.compile(r"^(Figure|Table) (\d+\.\d+)\. (.+)$", re.M)
EQNUM = re.compile(r"^\((\d+\.\d+)\)$", re.M)


def norm(s: str) -> str:
    # A soft hyphen marks a word Typst broke at a line end: join the two halves.
    s = re.sub(r"­\s*", "", unicodedata.normalize("NFC", s)).replace("⁠", "")
    # An italic maths letter is extracted glued to the next word in one of the two PDFs.
    s = re.sub(r"([ℎ\U0001D400-\U0001D7FF])(?=\w)", r"\1 ", s)
    for a, b in (("’", "'"), ("‘", "'"), ("“", '"'), ("”", '"'), ("−", "-"), ("ﬁ", "fi"), ("ﬂ", "fl")):
        s = s.replace(a, b)
    return s


def load(path: str):
    doc = pymupdf.open(path)
    pages = [norm(p.get_text()) for p in doc]
    # Running page numbers: a last line of digits or roman numerals.
    pages = [re.sub(r"\n\s*[ivxlc\d]+\s*\n?$", "\n", p) for p in pages]
    toc = [(lvl, norm(t), pg) for lvl, t, pg in doc.get_toc()]
    return pages, toc


def chapters(pages, toc):
    """Text of each numbered chapter, keyed by its number, from the outline's page numbers."""
    tops = [(t, pg) for lvl, t, pg in toc if lvl == 1]
    out = {}
    for i, (title, pg) in enumerate(tops):
        m = re.match(r"(?:Chapter )?(\d+)\.?\s", title)
        if not m:
            continue
        end = tops[i + 1][1] if i + 1 < len(tops) else len(pages) + 1
        out[m.group(1)] = "\n".join(pages[pg - 1:end - 1])
    return out


def words(text: str, other_vocab: set) -> list:
    """Word tokens. A word broken at a line end is joined when the joined form is a word elsewhere."""
    raw = re.findall(r"\S+", text)
    out, i = [], 0
    while i < len(raw):
        w = raw[i]
        if w.endswith("-") and i + 1 < len(raw):
            # Line-end hyphen: drop it ("compari- son") or keep it ("string- level"), whichever
            # form the other PDF has.
            for joined in (w[:-1] + raw[i + 1], w + raw[i + 1]):
                if joined in other_vocab or joined.strip(".,:;()") in other_vocab:
                    out.append(joined)
                    i += 2
                    break
            else:
                out.append(w)
                i += 1
            continue
        out.append(w)
        i += 1
    return out


def heading_key(t: str) -> str:
    t = re.sub(r"^(Chapter )?[\d.]+\s*", "", t).strip().lower()
    return re.sub(r"\s+", " ", t)


def compare_words(a: list, b: list, label: str) -> int:
    sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
    dels, ins = [], []
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op in ("delete", "replace"):
            dels.append(" ".join(a[i1:i2]))
        if op in ("insert", "replace"):
            ins.append(" ".join(b[j1:j2]))
    # A run deleted in one place and inserted in another is a moved float or paragraph, not a change.
    moved = 0
    for d in list(dels):
        for k, x in enumerate(ins):
            if d == x or (len(d) > 40 and difflib.SequenceMatcher(None, d, x).ratio() > 0.97):
                dels.remove(d)
                ins.pop(k)
                moved += 1
                break
    leftover = collections.Counter(" ".join(dels).split()) - collections.Counter(" ".join(ins).split())
    extra = collections.Counter(" ".join(ins).split()) - collections.Counter(" ".join(dels).split())
    if leftover or extra:
        print(f"  {label}: words only in Typst: {' '.join(leftover.elements())[:300] or '-'}")
        print(f"  {label}: words only in LaTeX: {' '.join(extra.elements())[:300] or '-'}")
    print(f"  {label}: {len(a)} / {len(b)} words, {moved} moved runs, "
          f"{sum(leftover.values())} / {sum(extra.values())} unmatched")
    return int(bool(leftover or extra))


def main(path_a: str, path_b: str) -> int:
    (pa, ta), (pb, tb) = load(path_a), load(path_b)
    fails = 0

    print("== Headings (from the PDF outline)")
    ha = [heading_key(t) for _, t, _ in ta]
    hb = [heading_key(t) for _, t, _ in tb]
    diff = [l for l in difflib.unified_diff(ha, hb, "typst", "latex", lineterm="", n=0) if l[:1] in "+-" and l[:3] not in ("+++", "---")]
    print(f"  {len(ha)} / {len(hb)} headings" + ("" if not diff else "; differences:\n    " + "\n    ".join(diff)))
    fails += bool(diff)

    print("== Captions and counts")
    ca = {(k, n): c.strip() for k, n, c in CAPTION.findall("\n".join(pa))}
    cb = {(k, n): c.strip() for k, n, c in CAPTION.findall("\n".join(pb))}
    for kind in ("Figure", "Table"):
        print(f"  {kind}s: {sum(k == kind for k, _ in ca)} / {sum(k == kind for k, _ in cb)}")
    for key in sorted(set(ca) | set(cb)):
        if ca.get(key) != cb.get(key):
            print(f"  {key[0]} {key[1]}: typst {ca.get(key)!r} | latex {cb.get(key)!r}")
            fails += 1
    ea, eb = sorted(set(EQNUM.findall("\n".join(pa)))), sorted(set(EQNUM.findall("\n".join(pb))))
    print(f"  Equations: {ea} / {eb}")
    fails += ea != eb

    print("== References")
    ra = re.split(r"\n?\[(\d+)\]\s*", " ".join(pa[[i for i, p in enumerate(pa) if "REFERENCES" in p.upper().split("\n")[0]][-1]:]))
    rb = re.split(r"\n?\[(\d+)\]\s*", " ".join(pb[[i for i, p in enumerate(pb) if "REFERENCES" in p.upper().split("\n")[0]][-1]:]))
    refs_a = {n: re.sub(r"\s+", " ", t).strip() for n, t in zip(ra[1::2], ra[2::2])}
    refs_b = {n: re.sub(r"\s+", " ", t).strip() for n, t in zip(rb[1::2], rb[2::2])}
    print(f"  {len(refs_a)} / {len(refs_b)} entries")
    # The two bibliography styles differ in title case and in what they print after the title
    # (a known, accepted difference). Authors, title and URL must match; --strict-refs compares all.
    def ref_key(t: str):
        head = t[:t.rfind('"') + 1] if '"' in t else t
        url = re.search(r"Available:\s*(.+)$", t)
        return re.sub(r"[\W_]+", "", head).lower(), re.sub(r"\s+", "", url.group(1)) if url else ""

    styled = 0
    for n in sorted(set(refs_a) | set(refs_b), key=int):
        a, b = refs_a.get(n, ""), refs_b.get(n, "")
        if a.replace(" ", "") == b.replace(" ", ""):
            continue
        if ref_key(a) != ref_key(b) or STRICT_REFS:
            print(f"  [{n}] typst: {a}\n  [{n}] latex: {b}")
            fails += 1
        else:
            styled += 1
    if styled:
        print(f"  {styled} entries differ only in bibliography style (title case, text after the title)")

    print("== Front matter: cover, authorship, acknowledgement, abstract, abbreviations")
    for head in ("VIETNAM NATIONAL UNIVERSITY", "AUTHORSHIP", "ACKNOWLEDGEMENT", "ABSTRACT", "ABBREVIATIONS"):
        fa = next((p for p in pa if p.lstrip().upper().startswith(head)), "")
        fb = next((p for p in pb if p.lstrip().upper().startswith(head)), "")
        fails += compare_words(words(fa, set(fb.split())), words(fb, set(fa.split())), head.title())

    print("== Chapters: numbers and words")
    xa, xb = chapters(pa, ta), chapters(pb, tb)
    for ch in sorted(set(xa) | set(xb)):
        a, b = xa.get(ch, ""), xb.get(ch, "")
        na, nb = collections.Counter(NUM.findall(a)), collections.Counter(NUM.findall(b))
        if na != nb:
            print(f"  Chapter {ch} numbers only in Typst: {dict(na - nb)} | only in LaTeX: {dict(nb - na)}")
            fails += 1
        else:
            print(f"  Chapter {ch}: {sum(na.values())} numbers, identical")
        va, vb = set(re.findall(r"\S+", a)), set(re.findall(r"\S+", b))
        fails += compare_words(words(a, vb), words(b, va), f"Chapter {ch}")
    return int(fails > 0)


STRICT_REFS = "--strict-refs" in sys.argv

if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main(*[a for a in sys.argv[1:] if not a.startswith("--")][:2]))
