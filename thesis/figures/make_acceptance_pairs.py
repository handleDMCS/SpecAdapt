"""Acceptance of B1, T1 and T2 on the three pairs (320 validation prompts each, oracle replay, K = 3).

Colours: orange B1, green T1, blue T2. Callout: the LoRA gain over B1 on each pair.
"""
from _style import TRAIN, PAIRS, PAIR_LABELS, OUT, TIER_COLOURS, BLUE, INK, load, setup, tidy, plt

tiers = [("B1", "B1 (untrained)"), ("T1", "T1 (output adapter)"), ("T2", "T2 (LoRA)")]
setup()
fig, ax = plt.subplots(figsize=(6.0, 2.75))
width = 0.26
for index, (tier, label) in enumerate(tiers):
    values = [100 * load(TRAIN[pair])["tiers"][tier]["acceptance"] for pair in PAIRS]
    xs = [position + (index - 1) * width for position in range(len(PAIRS))]
    bars = ax.bar(xs, values, width - 0.03, color=TIER_COLOURS[tier], edgecolor=INK, linewidth=0.5, label=label)
    for bar, value in zip(bars, values):
        ax.annotate(f"{value:.1f}", (bar.get_x() + bar.get_width() / 2, value), xytext=(0, 2),
                    textcoords="offset points", ha="center", fontsize=8.5, color=INK)
for position, pair in enumerate(PAIRS):
    gain = load(TRAIN[pair])["t2_gain_pp"]
    ax.annotate(f"LoRA +{gain:.1f} pp", (position + width, 100 * load(TRAIN[pair])["tiers"]["T2"]["acceptance"]),
                xytext=(0, 13), textcoords="offset points", ha="center", fontsize=8.5, color=BLUE,
                fontweight="bold")
ax.set_xticks(range(len(PAIRS)), [PAIR_LABELS[pair] for pair in PAIRS])
ax.set_ylabel("Acceptance (%)")
ax.set_ylim(0, 52)
tidy(ax)
ax.legend(frameon=False, ncol=3, loc="upper center", bbox_to_anchor=(0.5, 1.13), fontsize=9)
fig.tight_layout()
fig.savefig(OUT / "acceptance_pairs.svg")
