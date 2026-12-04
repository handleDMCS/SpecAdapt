"""Teacher-forced top-1 agreement per configuration (P2, 320 validation prompts).

Colours: blue LoRA (T2), green output adapter (T1). Callout: the selected configuration in each panel,
which is the largest learning rate tried (edge of the grid).
"""
from _style import P2_FULL, OUT, BLUE, GREEN, INK, load, setup, tidy, plt

trials = load(P2_FULL)["trials"]
setup()
fig, (left, right) = plt.subplots(1, 2, figsize=(6.2, 2.9), sharey=True)
panels = [
    (left, "T2", "epochs", [(2, "o", "--", "epoch 2"), (4, "s", "-", "epoch 4")], BLUE),
    (right, "T1", "rank", [(8, "^", "--", "rank 8"), (16, "D", "-", "rank 16")], GREEN),
]
for ax, tier, field, series, colour in panels:
    best = max(trials[tier], key=lambda t: t["top1_agreement"])
    for value, marker, style, label in series:
        rows = sorted((t["config"]["lr"], t["top1_agreement"]) for t in trials[tier] if t["config"][field] == value)
        filled = value == series[-1][0]
        ax.plot([r[0] for r in rows], [r[1] for r in rows], marker=marker, linestyle=style, color=colour,
                markersize=6, markerfacecolor=colour if filled else "white", linewidth=1.2)
        ax.annotate(label, (rows[-1][0], rows[-1][1]), xytext=(6, -4), textcoords="offset points",
                    fontsize=9, color=colour)
    ax.annotate("selected", (best["config"]["lr"], best["top1_agreement"]), xytext=(-46, 10),
                textcoords="offset points", fontsize=9, color=INK, fontweight="bold",
                arrowprops=dict(arrowstyle="->", color=INK, linewidth=0.7))
for ax, title in ((left, "(a) T2, LoRA rank 16"), (right, "(b) T1, output adapter, 2 epochs")):
    ax.set_xscale("log")
    ax.set_xlabel("Learning rate (largest tried on the right)")
    ax.set_title(title, fontsize=10, color=INK)
    tidy(ax)
left.set_ylabel("Top-1 agreement")
# Headroom above the highest point, so the "selected" callout stays clear of the panel title.
left.set_ylim(0.44, 0.63)
left.set_xlim(6e-5, 4e-3)
right.set_xlim(6e-4, 4e-2)
fig.tight_layout()
fig.savefig(OUT / "top1_sweep.svg")
