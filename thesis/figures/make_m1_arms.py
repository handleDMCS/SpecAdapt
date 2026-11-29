"""Tokens per target call and drafter steps for the four M1 x T2 arms (P2, 80 validation prompts).

Colours: orange untrained drafter, blue LoRA drafter; hatched bars use the full bridge (M1).
Callouts: (a) the bridge leaves the LoRA drafter's tokens per call unchanged; (b) drafter steps saved.
"""
from _style import P2_COMBO, OUT, ORANGE, BLUE, GREEN, HATCH, INK, load, setup, tidy, plt

arms = load(P2_COMBO)["arms"]
order = [("B1-baseline", "B1"), ("B1-m1", "B1 + M1"), ("T2-baseline", "T2"), ("T2-m1", "T2 + M1")]
colours = [ORANGE, ORANGE, BLUE, BLUE]
hatches = ["", HATCH, "", HATCH]
setup()
fig, (left, right) = plt.subplots(1, 2, figsize=(6.2, 2.9))
for ax, key, title, fmt in ((left, "tokens_per_round", "(a) Tokens per target call", "{:.3f}"),
                            (right, "draft_steps", "(b) Drafter steps", "{:,}")):
    values = [arms[name][key] for name, _ in order]
    bars = ax.bar(range(4), values, 0.62, color=colours, edgecolor=INK, linewidth=0.5, hatch=hatches)
    for bar, value in zip(bars, values):
        ax.annotate(fmt.format(value), (bar.get_x() + bar.get_width() / 2, value), xytext=(0, 3),
                    textcoords="offset points", ha="center", fontsize=8.5, color=INK)
    ax.set_xticks(range(4), [label for _, label in order], fontsize=9)
    ax.set_title(title, fontsize=10, color=INK)
    ax.set_ylim(0, max(values) * 1.32)
    tidy(ax)
    if key == "tokens_per_round":
        top = max(values[2], values[3]) * 1.12
        ax.annotate("", xy=(3, top), xytext=(2, top), arrowprops=dict(arrowstyle="-", color=GREEN, linewidth=1))
        ax.annotate("unchanged", (2.5, top), xytext=(0, 3), textcoords="offset points", ha="center",
                    fontsize=8.5, color=GREEN, fontweight="bold")
    else:
        for start in (0, 2):
            cut = 100 * (1 - values[start + 1] / values[start])
            top = values[start] * 1.12
            ax.annotate("", xy=(start + 1, top), xytext=(start, top),
                        arrowprops=dict(arrowstyle="->", color=GREEN, linewidth=1))
            ax.annotate(f"-{cut:.0f}%", (start + 0.5, top), xytext=(0, 3), textcoords="offset points",
                        ha="center", fontsize=8.5, color=GREEN, fontweight="bold")
fig.tight_layout()
fig.savefig(OUT / "m1_arms.svg")
