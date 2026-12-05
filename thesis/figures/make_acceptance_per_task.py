"""Acceptance per task for B1, T1 and T2 (P2, 320 validation prompts, oracle replay, K = 3).

Colours: orange B1, green T1, blue T2. Callout: the two tasks with the largest LoRA gain.
"""
from _style import P2_FULL, OUT, TIER_COLOURS, BLUE, INK, load, setup, tidy, plt

summary = load(P2_FULL)
tasks = ["math", "code", "instruction", "summarization"]
tiers = [("B1", "B1 (untrained)"), ("T1", "T1 (output adapter)"), ("T2", "T2 (LoRA)")]
setup()
fig, ax = plt.subplots(figsize=(6.0, 2.75))
width = 0.26
for index, (tier, label) in enumerate(tiers):
    values = [100 * summary["tiers"][tier]["per_task"][task]["acceptance"] for task in tasks]
    xs = [position + (index - 1) * width for position in range(len(tasks))]
    ax.bar(xs, values, width - 0.03, color=TIER_COLOURS[tier], edgecolor=INK, linewidth=0.5, label=label)
for position, task in enumerate(tasks):
    gain = 100 * (summary["tiers"]["T2"]["per_task"][task]["acceptance"]
                  - summary["tiers"]["B1"]["per_task"][task]["acceptance"])
    top = 100 * summary["tiers"]["T2"]["per_task"][task]["acceptance"]
    ax.annotate(f"+{gain:.1f}", (position + width, top), xytext=(0, 3), textcoords="offset points",
                ha="center", fontsize=8.5, color=BLUE, fontweight="bold" if gain > 10 else "normal")
# Bracket over the LoRA bars of maths and code, the two largest gains, labelled at its right end.
left_bar, right_bar = 0 + width, 1 + width
ax.plot([left_bar, left_bar, right_bar, right_bar], [44.6, 45.6, 45.6, 44.6], color=BLUE, linewidth=0.8)
ax.text(right_bar + 0.12, 45.6, "largest LoRA gains", fontsize=9, color=BLUE, va="center")
ax.set_xticks(range(len(tasks)), tasks)
ax.set_ylabel("Acceptance (%)")
ax.set_ylim(0, 50)
tidy(ax)
ax.legend(frameon=False, ncol=3, loc="upper center", bbox_to_anchor=(0.5, 1.13), fontsize=9)
fig.tight_layout()
fig.savefig(OUT / "acceptance_per_task.svg")
