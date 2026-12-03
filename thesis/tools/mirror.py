"""Pair the Typst chapters with their LaTeX mirror, block by block, without compiling anything.

A block is a run of lines between blank lines: a heading, a paragraph, a figure, a table, a formula
or an algorithm. The mirror contract says block k of a .typ chapter is block k of its .tex file.

    check              compare every pair of blocks as the files are now: kind, labels, cited keys,
                       captions, and the words and numbers of headings and paragraphs
    changed REV        list the blocks either side changed since commit REV, with the line of the
                       counterpart block. A block changed on both sides is marked BOTH.
    show CHAPTER typ:LINE   print the block at that line and its counterpart (or tex:LINE;
                       CHAPTER like 3-methodology)
    bib                copy thesis/src/refs.bib to the mirror with LF line ends

    uv run --no-project python thesis/tools/mirror.py check

Exit code 0 when the two sides agree, 1 when a pair differs (each difference names both lines),
and for `changed` 3 when a block changed on both sides and the two versions still differ.
`check --since REV` marks a difference as standing when neither block changed since REV, and
exits 5 when every difference is standing.
"""

import difflib
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=True).stdout.strip())
TYP, TEX = "thesis/src/chapters", "thesis_overleaf/chapters"
FIGURE_SOURCES = ("thesis/src/diagrams.typ", "thesis/figures")


class Block:
    def __init__(self, side, line, text):
        self.side, self.line, self.text = side, line, text
        self.kind = kind_of(side, text)
        self.labels = sorted(labels_of(side, text))
        self.refs = sorted(refs_of(side, text))
        self.caption = caption_of(side, text)
        if self.kind in ("heading", "prose"):
            self.words = plain(side, text)
        else:
            self.words = plain(side, self.caption) if self.caption else []

    @property
    def key(self):
        return (self.kind, " ".join(self.words))


def blocks(side: str, text: str) -> list:
    out, start, buf = [], 0, []
    for n, line in enumerate(text.replace("\r\n", "\n").split("\n") + [""], 1):
        if line.strip():
            if not buf:
                start = n
            buf.append(line)
        elif buf:
            out.append((start, "\n".join(buf)))
            buf = []
    res = []
    for start, body in out:
        lines = body.split("\n")
        # Lines that have no counterpart on the other side: Typst imports, the LaTeX source note.
        while lines and re.match(r"#import |% Source:", lines[0]):
            lines.pop(0)
            start += 1
        note = "//" if side == "typ" else "%"  # a block of source comments belongs to one side only
        if all(l.lstrip().startswith(note) for l in lines):
            continue
        if not lines[0].startswith("#let "):  # a Typst helper is written out in LaTeX
            res.append(Block(side, start, "\n".join(lines)))
    return res


def kind_of(side, t):
    if side == "typ":
        if t.startswith("="):
            return "heading"
        if t.startswith("#karms("):
            return "table"
        if t.startswith("#figure("):
            return "table" if re.search(r"\btable\(", t) else "figure"
        for name in ("formula", "algorithm", "quote"):
            if t.startswith(f"#{name}("):
                return name
        return "prose"
    if re.match(r"\\(chapter|section|subsection|subsubsection)\*?\{", t):
        return "heading"
    m = re.match(r"\\begin\{(figure|table|formula|algorithm|quote)\}", t)
    return m.group(1) if m else "prose"


TYP_REF_FN = re.compile(r"#?ref\(<([A-Za-z][\w:.-]*)>")


def labels_of(side, t):
    if side == "typ":
        return re.findall(r"<([A-Za-z][\w:.-]*)>", TYP_REF_FN.sub("", t))
    return re.findall(r"\\label\{([^}]+)\}", t) + re.findall(r"\\begin\{algorithm\}\{.*\}\{([^}]+)\}", t)


TYP_REF = re.compile(r"(?<![\w\\])@([A-Za-z][\w:.-]*[\w])")
TEX_REF = re.compile(r"\\(?:[cC]ref|eqref|ref|cite)\{([^}]+)\}")


def refs_of(side, t):
    if side == "typ":
        return TYP_REF.findall(t) + TYP_REF_FN.findall(t)
    return [k.strip() for group in TEX_REF.findall(t) for k in group.split(",")]


def balanced(t: str, start: int, open_: str, close: str) -> str:
    """Text inside the bracket that opens at t[start]."""
    depth = 0
    for i in range(start, len(t)):
        if t[i] == open_ and t[i - 1] != "\\":
            depth += 1
        elif t[i] == close and t[i - 1] != "\\":
            depth -= 1
            if depth == 0:
                return t[start + 1:i]
    return t[start + 1:]


def caption_of(side, t):
    if side == "typ":
        m = re.match(r"#karms\(\[", t) or re.search(r"caption:\s*\[", t)
        return balanced(t, m.end() - 1, "[", "]") if m else ""
    m = re.search(r"\\caption\{", t)
    if m:
        return balanced(t, m.end() - 1, "{", "}")
    m = re.match(r"\\begin\{algorithm\}\{", t)
    return balanced(t, m.end() - 1, "{", "}") if m else ""


def plain(side, t) -> list:
    """Words and punctuation of a heading or paragraph with the markup of its language removed."""
    # Source comments have no counterpart on the other side.
    t = re.sub(r"(?:^|(?<=\s))//.*", "", t) if side == "typ" else re.sub(r"(?<!\\)%.*", "", t)
    if side == "typ":
        t = re.sub(r"^=+\s*", "", t)
        t = re.sub(r"\s*<[A-Za-z][\w:.-]*>\s*$", "", t)
        t = re.sub(r"\$[^$]*\$", " MATH ", t)
        t = TYP_REF.sub(" ", t)
        t = re.sub(r"#(?:box|emph|strong|text\([^)]*\))\[", "[", t)
        t = re.sub(r"#h\([^)]*\)", " ", t)
        t = re.sub(r"(?<![\w\\])([*_])(?=\S)(.+?)(?<=\S)\1(?!\w)", r"\2", t)
        t = t.replace("`", "").replace("~", " ")
        t = re.sub(r"\\([#$*_@<>\[\]\\])", r"\1", t)
        t = re.sub(r"(?<!\\)[\[\]]", "", t)
    else:
        m = re.match(r"\\(?:chapter|section|subsection|subsubsection)\*?\{", t)
        if m:
            t = balanced(t, m.end() - 1, "{", "}")
        t = re.sub(r"\\label\{[^}]*\}", "", t)
        t = re.sub(r"\$[^$]*\$", " MATH ", t)
        t = re.sub(r"~?\\cite\{[^}]*\}", " ", t)
        t = TEX_REF.sub(" ", t)
        t = t.replace("``", '"').replace("''", '"').replace("~", " ").replace("\\,", " ").replace("\\ ", " ")
        t = re.sub(r"\\(?:ldots|dots)\b\s*", "...", t)
        for _ in range(4):  # nested \textbf{\emph{..}}
            t = re.sub(r"\\(?:textbf|emph|textit|code|texttt|mbox|text)\{([^{}]*)\}", r"\1", t)
        t = re.sub(r"\\([#$%&_{}])", r"\1", t)
        t = re.sub(r"\\[a-zA-Z]+\s*", "", t)
        t = t.replace("{", "").replace("}", "")
    t = t.replace("---", "—").replace("--", "–").replace("’", "'").replace("“", '"').replace("”", '"')
    return re.findall(r"\w+|[^\w\s]", t)


def pair(a: list, b: list) -> list:
    """Pairs (typ block or None, tex block or None), aligned on kind and words."""
    out = []
    sm = difflib.SequenceMatcher(None, [x.key for x in a], [y.key for y in b], autojunk=False)
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op == "equal" or (i2 - i1) == (j2 - j1):
            out += list(zip(a[i1:i2], b[j1:j2]))
            continue
        left, right = a[i1:i2], b[j1:j2]
        short, long_ = (left, right) if len(left) <= len(right) else (right, left)
        used, pos = {}, 0
        for s in short:  # each block of the shorter run takes the most similar later block
            best = max(range(pos, len(long_)), default=None,
                       key=lambda k: (long_[k].kind == s.kind) + difflib.SequenceMatcher(None, s.words, long_[k].words).ratio())
            if best is None:
                break
            used[best], pos = s, best + 1
        shorter_is_typ = short is left
        seen = set(id(s) for s in used.values())
        for k, l in enumerate(long_):
            s = used.get(k)
            out.append((s, l) if shorter_is_typ else (l, s))
        for s in short:
            if id(s) not in seen:
                out.append((s, None) if shorter_is_typ else (None, s))
    return out


def chapter_pairs():
    typ = {p.stem: p for p in sorted((ROOT / TYP).glob("*.typ"))}
    tex = {p.stem: p for p in sorted((ROOT / TEX).glob("*.tex"))}
    return typ, tex


def word_diff(a: list, b: list) -> str:
    parts = []
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if op != "equal":
            ctx = " ".join(a[max(0, i1 - 3):i1])
            parts.append(f"after '{ctx}': typ [{' '.join(a[i1:i2])}] | tex [{' '.join(b[j1:j2])}]")
    return "; ".join(parts[:4]) + (f"; and {len(parts) - 4} more" if len(parts) > 4 else "")


def differences(t: Block, x: Block) -> list:
    out = []
    if t.kind != x.kind:
        return [f"kind: typ {t.kind} | tex {x.kind}"]
    if t.labels != x.labels:
        out.append(f"labels: typ {t.labels} | tex {x.labels}")
    if t.refs != x.refs:
        only_t = sorted(set(t.refs) - set(x.refs)) or "-"
        only_x = sorted(set(x.refs) - set(t.refs)) or "-"
        out.append(f"cited or referenced keys: only typ {only_t} | only tex {only_x}"
                   if only_t != "-" or only_x != "-" else "a key is cited a different number of times")
    if t.words != x.words:
        out.append(("caption: " if t.kind not in ("heading", "prose") else "words: ") + word_diff(t.words, x.words))
    return out


def cmd_check(args):
    # With --since REV, a difference between two blocks that are both as they were at REV is
    # "standing": it was there at the last sync (an advisor's edit held for the author).
    since = args[args.index("--since") + 1] if "--since" in args else None
    typ, tex = chapter_pairs()
    fails = standing = 0
    for stem in sorted(set(typ) | set(tex)):
        if stem not in typ or stem not in tex:
            print(f"{stem}: only on the {'Typst' if stem in typ else 'LaTeX'} side")
            fails += 1
            continue
        raw = tex[stem].read_bytes()
        if b"\r" in raw:
            print(f"{TEX}/{stem}.tex: has CR line ends (the mirror is LF only)")
            fails += 1
        if not raw.startswith(f"% Source: {TYP}/{stem}.typ".encode()):
            print(f"{TEX}/{stem}.tex: first line is not '% Source: {TYP}/{stem}.typ'")
            fails += 1
        a, b = blocks("typ", typ[stem].read_text("utf-8")), blocks("tex", raw.decode("utf-8"))
        typ_then = at(since, f"{TYP}/{stem}.typ") if since else ""
        tex_then = at(since, f"{TEX}/{stem}.tex") if since else ""
        old_a = {k.text for k in blocks("typ", typ_then)}
        old_b = {k.text for k in blocks("tex", tex_then)}
        # A missing block counts as unchanged only if its whole file is unchanged: a block deleted
        # on one side since the sync point is a change to port, never a held edit.
        typ_same = typ_then.replace("\r\n", "\n") == typ[stem].read_text("utf-8").replace("\r\n", "\n")
        tex_same = tex_then == raw.decode("utf-8")
        bad = 0
        for t, x in pair(a, b):
            still = bool(since) and (t.text in old_a if t else typ_same) and (x.text in old_b if x else tex_same)
            tag = f" [standing since {since[:8]}]" if still else ""
            found = 0
            if t is None or x is None:
                one = t or x
                print(f"{stem}: {one.kind} block only in {one.side} at line {one.line}: {one.text[:70]!r}{tag}")
                found = 1
            else:
                for d in differences(t, x):
                    print(f"{stem}: typ:{t.line} tex:{x.line} ({t.kind}) {d}{tag}")
                    found += 1
            bad += found
            standing += found if still else 0
        print(f"{stem}: {len(a)} / {len(b)} blocks, {bad} difference(s)")
        fails += bad
    bib_a = (ROOT / "thesis/src/refs.bib").read_bytes().replace(b"\r\n", b"\n")
    bib_b = (ROOT / "thesis_overleaf/refs.bib").read_bytes()
    if bib_a != bib_b:
        still = bool(since) and at(since, "thesis/src/refs.bib").replace("\r\n", "\n").encode() == bib_a \
            and at(since, "thesis_overleaf/refs.bib").encode() == bib_b
        print("refs.bib: the mirror is not a byte copy of thesis/src/refs.bib (with LF line ends)"
              + (f" [standing since {since[:8]}]" if still else ""))
        fails += 1
        standing += int(still)
    if not fails:
        print("mirror check: the two sides agree.")
        return 0
    print(f"mirror check: {fails} difference(s)" + (f", {standing} of them standing." if since else "."))
    return 5 if since and standing == fails else 1


def at(rev: str, path: str) -> str:
    proc = subprocess.run(["git", "show", f"{rev}:{path}"], capture_output=True, cwd=ROOT)
    return proc.stdout.decode("utf-8", "replace") if proc.returncode == 0 else ""


def cmd_changed(args):
    if not args:
        sys.exit("usage: mirror.py changed REV")
    rev = args[0]
    typ, tex = chapter_pairs()
    conflicts = rows = quiet = 0
    for stem in sorted(set(typ) & set(tex)):
        now_a = blocks("typ", typ[stem].read_text("utf-8"))
        now_b = blocks("tex", tex[stem].read_text("utf-8"))
        old_a = {x.text for x in blocks("typ", at(rev, f"{TYP}/{stem}.typ"))}
        old_b = {x.text for x in blocks("tex", at(rev, f"{TEX}/{stem}.tex"))}
        gone_a = old_a - {x.text for x in now_a}
        gone_b = old_b - {x.text for x in now_b}
        for t, x in pair(now_a, now_b):
            ct, cx = bool(t and t.text not in old_a), bool(x and x.text not in old_b)
            if not (ct or cx):
                continue
            rows += 1
            same = bool(t and x and not differences(t, x))
            if same:  # changed, but both sides already say the same: nothing to do
                quiet += 1
                continue
            who = "both sides changed" if ct and cx else ("Typst changed" if ct else "LaTeX changed")
            where = f"typ:{t.line if t else '-'} tex:{x.line if x else '-'}"
            note = "in step" if same else ("CONFLICT: show the author both versions" if ct and cx else
                                           f"port to {'tex' if ct else 'typ'}")
            conflicts += bool(ct and cx and not same)
            print(f"{stem}: {where} ({(t or x).kind}) {who}, {note}")
        # A block that was removed leaves nothing to point at: say so. It matters only while its
        # counterpart is still there, so the count is capped by the blocks left unpaired on the other side.
        pairs = pair(now_a, now_b)
        n_a = min(len(gone_a) - sum(1 for x in now_a if x.text not in old_a), sum(1 for t, _ in pairs if t is None))
        n_b = min(len(gone_b) - sum(1 for x in now_b if x.text not in old_b), sum(1 for _, x in pairs if x is None))
        if n_a > 0:
            print(f"{stem}: {n_a} block(s) removed on the Typst side since {rev}")
        if n_b > 0:
            print(f"{stem}: {n_b} block(s) removed on the LaTeX side since {rev}")
    figs = subprocess.run(["git", "diff", "--name-only", rev, "--", *FIGURE_SOURCES], capture_output=True, text=True, cwd=ROOT).stdout.split()
    if figs:
        print("figure sources changed (run thesis/tools/export_figures.py): " + ", ".join(figs))
    for other in ("thesis/src/main.typ", "thesis/src/refs.bib", "thesis/src/uet-thesis.typ",
                  "thesis_overleaf/main.tex", "thesis_overleaf/refs.bib", "thesis_overleaf/uet-thesis.cls", "thesis_overleaf/bst-control.bib"):
        if subprocess.run(["git", "diff", "--quiet", rev, "--", other], cwd=ROOT, stderr=subprocess.DEVNULL).returncode:
            print(f"changed since {rev}: {other}")
    print(f"changed: {rows} block(s) since {rev[:8]}: {rows - quiet} to port, {quiet} already in step on both sides, "
          f"{conflicts} conflict(s).")
    return 3 if conflicts else 0


def cmd_show(args):
    if len(args) != 2 or ":" not in args[1]:
        sys.exit("usage: mirror.py show CHAPTER typ:LINE   (or tex:LINE), e.g. show 3-methodology tex:8")
    stem, (side, line) = args[0], args[1].split(":")
    typ, tex = chapter_pairs()
    if stem not in typ or stem not in tex:
        sys.exit(f"no such chapter pair: {stem}. Known: {', '.join(sorted(set(typ) & set(tex)))}")
    pairs = pair(blocks("typ", typ[stem].read_text("utf-8")), blocks("tex", tex[stem].read_text("utf-8")))
    for t, x in pairs:
        b = t if side == "typ" else x
        if b and b.line <= int(line) < b.line + b.text.count("\n") + 1:
            for name, blk in (("typ", t), ("tex", x)):
                print(f"--- {name} " + (f"line {blk.line} ({blk.kind})\n{blk.text}" if blk else "(no counterpart)"))
            return 0
    sys.exit(f"no block at {side} line {line} of {stem}")


def cmd_bib(_):
    """refs.bib in the mirror is a byte copy of the Typst one, with LF line ends."""
    data = (ROOT / "thesis/src/refs.bib").read_bytes().replace(b"\r\n", b"\n")
    out = ROOT / "thesis_overleaf/refs.bib"
    same = out.exists() and out.read_bytes() == data
    out.write_bytes(data)
    print("refs.bib: " + ("already a copy." if same else "copied to thesis_overleaf/refs.bib."))
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    commands = {"check": cmd_check, "changed": cmd_changed, "show": cmd_show, "bib": cmd_bib}
    if len(sys.argv) < 2 or sys.argv[1] not in commands:
        sys.exit(__doc__)
    sys.exit(commands[sys.argv[1]](sys.argv[2:]))
