# Thesis format rules

Synthesised from the references below. No local copies are kept; the online links given here are the only ones.

- **VN**: "Quy định về trình bày đồ án tốt nghiệp" (University of Engineering and Technology, VNU Hanoi), 7 pages. The detailed rulebook.
- **EN**: "Quy định về trình bày khóa luận tốt nghiệp (dành cho sinh viên chương trình đào tạo đạt chuẩn quốc tế)", 23 pages. The English template with cover pages and guidance text.
- **Sample**: an accepted 2024 Vietnamese thesis (86 pages, typeset with Typst), noted here for how the rules are applied in practice. The rules below record what was read from it.
- **CLC**: "Quy định về trình bày khóa luận tốt nghiệp (dành cho sinh viên chương trình đào tạo chuẩn và chất lượng cao)", UET, 9 pages (https://uet.edu.vn/wp-content/uploads/2017/07/, file "Quy-định-về-trình-bày-khóa-luận-tốt-nghiệpCLC.pdf"). **This is the regulation for the author's programme**: the author is in class K66CB, Information Technology, a standard programme (author, 2026-11-28; the temporary 2021 class list showing K66C-CLC is outdated). EN is written for the international-standard programmes. Where CLC and EN disagree, CLC wins.

The thesis is written in **English**. Use EN for structure and wording of the fixed pages, VN for every measurable layout rule, and the sample to settle what VN and EN leave open.

## 1. Page and type

| Rule | Value | Source |
| --- | --- | --- |
| Paper | A4 (210 × 297 mm), printed single-sided | VN §1 |
| Margins | top 2.5 cm, bottom 3 cm, left 3 cm, right 2 cm | VN §5 |
| Body font size | 13 pt | VN §5 |
| Font | A Unicode font. Times New Roman is named for the abstract and used throughout EN. Other typesetting systems (LaTeX and similar) are allowed; the sample uses New Computer Modern. | VN §5, §6, App. 03; EN; sample |
| Line spacing | 1.3 lines (about 19.4 pt baseline to baseline at 13 pt) | VN §5; measured 19.3 pt in the sample |
| Paragraphs | 6 pt between paragraphs, first line indented 1 cm, justified | VN §5; sample |
| Page numbers | centred at the bottom | VN §2 |
| Page numbering | Arabic, continuous from the Introduction to the end of the appendix. Front matter in lower-case Roman (EN shows v, vii, viii…; the sample shows i, ii, iii…). | VN §2; EN; sample |
| Page fill | on every chapter page, at least 90% of the content area's height (the page minus its top and bottom margins) holds text or figures. Fixed with the smallest change to the content, never by padding, cutting content or adding spacing (see the skill's "Page fill") | mentor, 2026-11-29; author, 2026-11-29 |
| Length | at least about 35 to 50 pages ("35÷50 trang"), not counting tables, figures, references and appendices. VN asks 50 to 75 for the đồ án. The author prefers a concise thesis (2026-11-28): report the count, do not pad | CLC §5; VN §5 |

## 2. Order of parts

Use this order (EN, matched by the sample):

1. Cover
2. Title page (adds supervisor and co-supervisor)
3. Authorship declaration, signed (CLC §2: "Lời cam đoan", about 5 to 10 lines, required)
4. Acknowledgement
5. Abstract
6. Table of contents
7. List of figures
8. List of tables
9. Abbreviations (only if any; alphabetical; do not abbreviate long or rarely used phrases)
10. Chapters, in the structure of section 4
11. Related publications (only if the author has any; the sample has this page)
12. References

No supervisor's approval page (author, 2026-11-28): CLC does not list one, and a real UET thesis built on the faculty's LaTeX template (github.com/dohaison/graduate_thesis) has the declaration but no approval page. Only EN, for the international-standard programmes, has it. The template keeps it behind `supervisor-approval: true`. No list of algorithms: pseudo-code is listed as a figure.

VN and EN both allow appendices. This thesis has none (author, 2026-11-28): the run register, environment and full tables are in the project repository, cited once.

## 3. Fixed pages

**Cover** (EN App. 01): a double-line frame around the page; all lines centred and bold.

| Line | Style |
| --- | --- |
| `VIETNAM NATIONAL UNIVERSITY, HANOI` / `UNIVERSITY OF ENGINEERING AND TECHNOLOGY` | upper case, 12 pt |
| University logo | below the university lines |
| Author's name | lower case, 14 pt |
| THESIS TITLE | upper case, 18 pt |
| Thesis type line. VN: `ĐỒ ÁN TỐT NGHIỆP ĐẠI HỌC HỆ CHÍNH QUY`, upper case, 14 pt. EN's cover has no such line. | see "Open points" |
| `Major: <exact programme name>` | lower case, 14 pt |
| `HA NOI - 20<last two digits of the defense year>` | upper case, 12 pt |

**Title page** (EN App. 02): the cover again, without the frame, plus `Supervisor:` and `Co-Supervisor:` (lower case, bold, 14 pt) with room for signatures.

**Authorship** (CLC §2 "Lời cam đoan", author, 2026-11-28): a personal oath, about 5 to 10 lines, in the form of accepted UET theses. It names the thesis title and the supervisor, states that the content is honest and copies nothing without citation, that the code is the student's own with others' work credited, and that the student accepts responsibility under UET's regulations. Under it, on the right: "Ha Noi, <date>", "Student", room to sign, and the student's name. The date is left as dots, to be written when signing, unless the author gives it (`declaration-date`). EN's impersonal "I hereby declare that the work contained in this thesis..." text is no longer used.

**Supervisor's approval** (EN only, not printed for this thesis), verbatim except the degree name:

> "I hereby approve that the thesis in its current form is ready for committee examination as a requirement for the Bachelor of Computer Science degree at the University of Engineering and Technology."
>
> Signature: ………

**Acknowledgement** (EN): supervisors, tutor, colleagues and friends, the department or lab, the university, any funding ("This thesis was partly supported by … under the project …"). The author writes this; do not invent names.

**Abstract** (EN + VN App. 03):

- Heading `ABSTRACT`, upper case, bold, centred.
- At most about 360 words, 12 pt (VN). One page, two at most (EN). The mentor asked on 2026-11-28 for a short abstract focused on the results, so 360 words is a ceiling.
- A keywords line closes the abstract (author, 2026-12-06, replacing "no keywords line" of 2026-11-30, and as VN asks): 4 to 6 terms, set in `main.typ` (`keywords:`), not counted in the 360 words.
- Cover these seven points in order (EN): context; the problem; motivation and idea; methodology; the methods used with their main parameters; results (at most the 3 most important); conclusions and their impact on the problem and the wider context.

**Preface** (EN, optional): the only place for personal remarks such as tasks that could not be finished. Goes before the abstract.

## 4. Headings and numbering

- Chapters, sections and subsections use Arabic numerals, never Roman: `Chapter 1`, `1.1.`, `1.1.1.` (VN §3). EN also shows a fourth level `1.1.1.1.`; the sample uses four levels sparingly. Prefer three.
- A chapter opens on a new page with `Chapter N` and then the title in upper case (EN).
- Chapter structure: the mentor's tree of 2026-11-28 as revised by the author the same day (Background and Related work merged into one chapter). The supervisor consultation of 2026-12-03 makes Chapter 2 bottom-up and lifts the rule that it is shorter than Methodology. The sections inside each chapter are in `thesis/content_tree.md`.
  1. Introduction
  2. Background and related work (a concise bottom-up foundation first, only the building blocks used later)
  3. Methodology (short, the method only)
  4. Experiments and results
  5. Conclusion
- EN's own chapter names are INTRODUCTION (Motivation; Contributions and thesis overview), RELATED WORK, THE METHOD, RESULTS AND DISCUSSIONS, CONCLUSIONS (Conclusions; Future Works). The thesis keeps that order, folds the background into the related-work chapter, and keeps results and discussion in one chapter as EN does. The sample also renames and adds chapters, so EN's names are a default, not a requirement.
- VN requires the introduction to state why the topic is needed, its scientific and practical significance, the object and method of study and the content; and the conclusion to state the main results and assess them.

## 5. Figures, tables, equations, algorithms

- Numbered per chapter, separately per kind: `Figure 2.1`, `Table 2.1`, `(2.10)` (VN §4; EN).
- **Table captions go above the table. Figure captions go below the figure** (VN §4; EN).
- Caption form: `Figure 2.1. Caption text`, bold label, a full stop between the label and the caption (author, 2026-11-28). EN prints figures as `Figure 2-1 –` and tables as `Table 2.1 –`; the sample uses `Hình 2.3 — …`. The author chose the full stop over these dashes.
- Sub-figures are labelled (a), (b). Every caption, of a figure or a table, fits on one line (author, 2026-11-28): how to read a figure goes in its reading guide (next rule), the setting of a table in a note under it.
- Reading guide: what a figure depicts and how to read it (colours, hatching, panels, callouts) is a short paragraph of its own directly above or below the figure, opening with the reference and a colon (`Figure 2.1: Blue marks ...`). It holds no narrative analysis, which stays in the paragraphs around it (author, 2026-12-03).
- Landscape tables or figures: their top is the page's left edge (VN §4).
- Equations are numbered at the right margin, `(chapter.number)` (EN).
- Every figure and table is mentioned in the text, and appears after its first mention (EN). A reading guide below its figure does not count as that mention, one above it does.
- No figure or table directly follows another down the page: a paragraph of text, such as a reading guide, always sits between them (author, 2026-11-28). Side by side in one figure is allowed.
- Pseudo-code is an algorithm, not a figure: `Algorithm 3.1. Title` at the top of its box, numbered on its own and left out of the list of figures (author, 2026-12-03). There is no list of algorithms (author, 2026-11-28).
- Refer to them by cross-reference, never by typed numbers (EN).
- Anything taken from another source (figure, table, quotation) carries a citation (VN §1; EN).
- Figures are in colour, never only black, white and grey, with at most 3 colours per figure. Every figure carries an explanation (annotation) (mentor, 2026-11-28): labels and a callout inside it, and its reading guide.

## 6. Writing rules

- Mentor's rules of 2026-11-28, spelled out in the skill's "Mentor's style rules": a short abstract focused on the results, an introduction that is not long, a short methodology, at least 3 paragraphs per section, paragraphs instead of bullet lists (except the hyphenated lists of 1.4 Contributions of the thesis, 1.5 Thesis structure and 5.1 Summary of findings, author, 2026-12-03), and no em dash or semicolon. The author's review of the same day adds: concise text, one-line captions, no appendix. The supervisor consultation of 2026-12-03 adds: Chapter 2 does not assume that the reader knows Transformers, key-value caching, the cost of autoregressive decoding or speculative decoding, and 20 to 30 references.

- Neutral, technical tone from the abstract to the references. Avoid "I", "we", "you" (EN).
- The main text is a complete technical document: a stated problem and its solution, nothing else (EN).
- Methods are described so that a peer could repeat the work: equipment, procedure in order, what was measured, sources of error (EN).
- Concise and clean; no corrections by hand (VN §1).
- Supplementary results go to the project repository, not to an appendix (author, 2026-11-28).

## 7. References

- Cited in the text by number in square brackets: `[12]` (VN App. 04 §7; EN).
- Only works actually read and cited or used (VN §2).
- 20 to 30 references in total (supervisor, 2026-12-03, replacing 6 to 10), papers only, in one list. GitHub repositories are footnotes at their first mention (author, 2026-12-05, replacing the separate list of 2026-12-04). The title of every entry is its link, without "Available: URL" (advisor and author, 2026-12-04).
- Named architectures, algorithms, pretrained models, datasets and core frameworks are cited at their first substantive mention in the prose, and again in Chapter 2 where formally defined or where a specific equation, figure or baseline number is used. Not on every occurrence of a keyword (supervisor, 2026-12-03).
- One source per concept, never two markers side by side, and at most one marker per work in a numbered section at its lowest level (2.1.3), source lines and table notes aside (author, 2026-12-03).
- A citation stands directly after the method, model, dataset or author it belongs to, not at the end of the sentence (author, 2026-12-03).
- No citation in the abstract, a heading or a caption. Textbook primitives (softmax, entropy, cross-entropy, logistic regression, ROC-AUC) are not cited.
- Every BibTeX entry is verified against an authoritative source, never written from memory.
- Each entry: number in brackets, authors, title, source (journal, volume, issue, year or publisher), pages (VN App. 04 §3).
- Books and theses: title in italics. Articles: title in double quotes, journal or proceedings name in italics, then volume, year, `pp.` and pages (VN App. 04 §5, §6).
- EN gives IEEE-format examples, for instance:
  - `[9] H. Schimanski and C. Thanner, "Raiders of the lost ark," IEEE Trans. Electromagn. Compat., vol. 51, no. 5, pp. 543–547, May 2003.`
  - `[10] J. Matula and R. Franck, "A case for two," in Proc. 15th Int. Zurich Symp. …, Zurich, Switzerland, Feb. 2003, vol. 1, pp. 347–350.`
  - `[11] F.T. Ulaby, Fundamentals of Applied Electromagnetics, 2nd edn., Prentice Hall, 2004`
- No "[Online]" tag before a URL (author, 2026-11-28): the thesis uses `thesis/src/ieee.csl`, the official IEEE CSL style with that tag removed, instead of Typst's built-in `ieee`.
- Use IEEE style, numbered by first citation, as EN and the sample do (2026-12-03, replacing the order by relevance of 2026-11-28).
- Foreign-language titles stay in the original language (VN App. 04 §2).

## 8. Printing and submission

- One hard-bound copy with gold lettering for the faculty, three soft-bound copies (committee, supervisor, reviewer) (VN §7).
- Laser printed, single-sided (VN §1).

## Open points to confirm with the supervisor

The references disagree or are silent here. The template follows the first option; say so when delivering a PDF.

| Point | Chosen | Alternative |
| --- | --- | --- |
| Chapter names | settled on 2026-11-28: Introduction, Background and related work, Methodology, Experiments and results, Conclusion | no longer open |
| Reference order | settled on 2026-12-03: IEEE format, numbered by first citation (EN, sample) | no longer open. Not used: by relevance (author, 2026-11-28), or grouped by language and alphabetical (VN App. 04 §2, §4) |
| Appendix | none, the repository instead (author) | appendices after the references (EN, sample) |
| Thesis type line on the cover | omitted, as on EN's cover | an English equivalent of VN's "ĐỒ ÁN TỐT NGHIỆP ĐẠI HỌC HỆ CHÍNH QUY" (the sample prints "KHÓA LUẬN TỐT NGHIỆP ĐẠI HỌC HỆ CHÍNH QUY") |
| Font | Times New Roman 13 pt | New Computer Modern 13 pt, as in the sample |
| Figure label form | `Figure 2.1.` (author) | `Figure 2.1 –` or `Figure 2-1 –` as printed in EN |
| Front-matter page numbers | Roman, counted from the cover, hidden on the cover and title page (EN) | Roman starting at the declaration (sample) |
| Supervisor's approval page | omitted: CLC does not require it | EN's page, with the degree name set by the author |
| Major line on the cover | "K66CB - Information Technology" (author) | "Information Technology" alone |
| Vietnamese title page and abstract | not included: the thesis is in English | CLC lists a Vietnamese title page and abstract for every student, and requires the English ones only from high-quality-programme students. Ask the supervisor |
| Abstract length | short, at most about 360 words (VN, mentor) | up to 2 pages (EN) |
| Pages covered by the 90% fill rule | the pages of the five chapters, the last page of each chapter included. The front matter and the reference list are not checked | every page, or the last page of a chapter exempt. Ask the mentor |
| Colour count in a figure | black text, grey axes and the white background are not counted in the 3 colours, and a lighter tint counts as its base colour | every distinct shade counts |
| Figure "annotation" | labels and a callout inside the figure, plus its reading guide, a short paragraph directly above or below it. The caption is one line (author) | the explanation in the caption |
