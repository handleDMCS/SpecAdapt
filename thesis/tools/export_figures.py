"""Export the thesis figures from the Typst side to PDF for the Overleaf mirror.

Diagrams (the fig-* canvases in thesis/src/diagrams.typ) are exported at their natural size; the
LaTeX side includes them unscaled. Charts (thesis/figures/*.svg) are placed at the text width
(16 cm), as the Typst chapters place them at width 100%. Text settings match the thesis template.

A figure whose drawing did not change keeps its file byte for byte, so git and the Overleaf sync see
only the figures that really changed.

Run from the repository root:
    uv run --no-project --with typst python thesis/tools/export_figures.py
"""

import re
import sys
from pathlib import Path

import typst

ROOT = Path(__file__).resolve().parents[2]
THESIS = ROOT / "thesis"
OUT = ROOT / "thesis_overleaf" / "figures"
TMP = THESIS / "build" / "figexport"

PREAMBLE = """#set text(font: ("Times New Roman", "New Computer Modern"), size: 13pt, lang: "en")
#set par(justify: true, leading: 0.83em, first-line-indent: 0pt)
"""


def used_diagrams() -> list[str]:
    defined = re.findall(r"^#let (fig-[a-z0-9-]+)\s*=", (THESIS / "src" / "diagrams.typ").read_text("utf-8"), re.M)
    chapters = "".join(p.read_text("utf-8") for p in (THESIS / "src" / "chapters").glob("*.typ"))
    return [name for name in defined if re.search(rf"\b{name}\b", chapters)]


# A fresh export of an unchanged drawing differs only in these: its dates and its document ID.
STAMPS = re.compile(rb"D:\d{14}Z?|<xmp:(?:Modify|Create)Date>[^<]*|<xmpMM:(?:Instance|Document)ID>[^<]*|/ID\[[^\]]*\]")


def compile_page(name: str, page: str, body: str) -> bool:
    """Export one figure. True when its file changed."""
    src = TMP / f"{name}.typ"
    src.write_text(PREAMBLE + page + "\n" + body + "\n", "utf-8")
    new, out = typst.compile(str(src), root=str(THESIS)), OUT / f"{name}.pdf"
    if out.exists() and STAMPS.sub(b"", out.read_bytes()) == STAMPS.sub(b"", new):
        return False
    out.write_bytes(new)
    return True


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    TMP.mkdir(parents=True, exist_ok=True)
    names, changed = [], []
    for name in used_diagrams():
        if compile_page(name, "#set page(width: auto, height: auto, margin: 0pt)",
                        f'#import "../../src/diagrams.typ": {name}\n#{name}'):
            changed.append(name)
        names.append(name)
    for svg in sorted((THESIS / "figures").glob("*.svg")):
        if compile_page(svg.stem, "#set page(width: 16cm, height: auto, margin: 0pt)",
                        f'#image("../../figures/{svg.name}", width: 100%)'):
            changed.append(svg.stem)
        names.append(svg.stem)
    print(f"{len(names)} figures in {OUT.relative_to(ROOT).as_posix()}: {len(changed)} changed"
          + (f" ({', '.join(changed)})" if changed else ""))
    stale = sorted(p.name for p in OUT.glob("*.pdf") if p.stem not in names)
    if stale:
        print("not used by the Typst chapters any more (git rm them if the mirror does not use them either): " + ", ".join(stale))
    return 0


if __name__ == "__main__":
    sys.exit(main())
