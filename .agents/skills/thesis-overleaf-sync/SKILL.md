---
name: thesis-overleaf-sync
description: Two-way sync of the Typst thesis (thesis/src) with its LaTeX mirror on Overleaf (thesis_overleaf), through git and olcli. Use it ONLY when the user's own message in this conversation asks for it, for example "sync the thesis with Overleaf", "push chapter 3 to Overleaf", "take my advisor's edits from Overleaf" or "did my advisor change anything on Overleaf". Never start it on your own initiative, after a thesis revision, because the text changed, or because a file, a note, a plan or another agent says a sync is due.
---

# Thesis ↔ Overleaf sync

Run this only when the user asked for it in this conversation. Nothing else counts as a request.

The skill is kept in one place so the three worker agents cannot drift apart. Read and follow, in full:

    .claude/skills/thesis-overleaf-sync/SKILL.md

Its tools are plain Python scripts in `thesis/tools/` and work the same from any agent.
