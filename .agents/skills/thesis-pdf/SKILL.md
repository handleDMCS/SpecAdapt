---
name: thesis-pdf
description: Write and build the SpecAdapt graduation thesis PDF (English, UET/VNU Hanoi format) from thesis/content_tree.md. Use when asked to draft, extend, format, rebuild or check the thesis PDF, a chapter of it, its figures or its references.
---

# Thesis PDF

The skill is kept in one place so the worker agents cannot drift apart. Read and follow, in full:

    .claude/skills/thesis-pdf/SKILL.md

Paths in that file are relative to `.claude/skills/thesis-pdf/`: its format rules are `.claude/skills/thesis-pdf/format-rules.md` and the build script is `.claude/skills/thesis-pdf/scripts/build.py`. The build command it gives runs from the repository root and works the same from any agent.

Where it says to load the `dataviz` skill before writing chart code and that skill is not available to you, follow its "Colour in figures" rules and the shared style in `thesis/figures/_style.py` instead.

A finished revision is not a request to sync with Overleaf. Do not run the `thesis-overleaf-sync` skill unless the user asks for a sync; at most say "Overleaf is not updated; ask for a sync when you want it."
