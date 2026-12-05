"""Modeled cost per token of the seven arms, one panel per pair (320 validation prompts, oracle replay).

Colours: orange untrained drafter, blue LoRA drafter; hatched bars use the vocabulary bridge (M1).
Callout: the cheapest configuration of each pair is outlined and labelled in green. The dashed line
is the target alone (cost 1).
"""
from _style import K_POLICY, PAIRS, PAIR_LABELS, OUT, ORANGE, BLUE, GREEN, HATCH, INK, MUTED, GRID, load, setup, plt

ARMS = [  # summary key, label, LoRA drafter, bridge on
    ("B1-k3", "B1 (fixed K = 3)", False, False),
    ("T0-b1-m1-entropy", "T0: B1 + M1 + entropy rule", False, True),
    ("T2-k3", "T2 (fixed K = 3)", True, False),
    ("T2-k3-m1", "T2 + M1 (fixed K = 3)", True, True),
    ("T2-entropy", "T2 + entropy rule", True, False),
    ("T2-logistic", "T2 + logistic rule", True, False),
    ("T2-logistic-m1", "T2 + logistic rule + M1", True, True),
]
setup()
fig, axes = plt.subplots(1, 3, figsize=(6.3, 2.55), sharey=True)
ys = list(range(len(ARMS)))[::-1]
for ax, pair in zip(axes, PAIRS):
    arms = load(K_POLICY[pair])["arms"]
    values = [arms[key]["modeled_cost_per_token"] for key, *_ in ARMS]
    best = min(values)
    for y, value, (_, _, lora, bridge) in zip(ys, values, ARMS):
        cheapest = value == best
        ax.barh(y, value, 0.68, color=BLUE if lora else ORANGE, hatch=HATCH if bridge else "",
                edgecolor=GREEN if cheapest else INK, linewidth=1.8 if cheapest else 0.5, zorder=3)
        ax.annotate(f"{value:.3f}" + ("  cheapest" if cheapest else ""), (value, y), xytext=(3, 0),
                    textcoords="offset points", va="center", fontsize=8,
                    color=GREEN if cheapest else INK, fontweight="bold" if cheapest else "normal", zorder=4,
                    bbox=dict(facecolor="white", edgecolor="none", pad=0.6))
    ax.axvline(1.0, color=MUTED, linewidth=0.8, linestyle="--", zorder=1)
    ax.annotate("target alone", (1.0, ys[0] + 0.55), xytext=(2, 0), textcoords="offset points",
                fontsize=7.5, color=MUTED, va="center")
    ax.set_xlim(0, 1.45)
    ax.set_ylim(-0.6, len(ARMS) - 0.1)
    ax.set_xticks([0, 0.5, 1.0])
    ax.set_title(PAIR_LABELS[pair], fontsize=9.5, color=INK)
    ax.grid(axis="x", color=GRID, linewidth=0.5)
    ax.set_axisbelow(True)
    ax.tick_params(axis="y", length=0)
axes[0].set_yticks(ys, [label for _, label, *_ in ARMS], fontsize=8.5)
axes[1].set_xlabel("Modeled cost per token (target alone = 1, lower is better)")
fig.tight_layout(w_pad=0.6)
fig.savefig(OUT / "k_arms_cost.svg")
