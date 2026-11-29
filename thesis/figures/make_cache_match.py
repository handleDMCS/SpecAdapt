"""Acceptance of continuation-cache proposals by matched ending length, LoRA drafter with M1.

(a) fixed K = 3, so a cache hit proposes 3 tokens; (b) logistic rule, so a cache hit proposes 8.
One line per pair (blue P1, orange P2, green P4), also told apart by marker and line style.
Callout: two-token matches are the weakest proposals. 320 validation prompts, oracle replay.
"""
from _style import K_POLICY, PAIRS, OUT, BLUE, ORANGE, GREEN, INK, load, setup, tidy, plt

STYLE = {"P1": ("o", "-", BLUE), "P2": ("s", "--", ORANGE), "P4": ("^", ":", GREEN)}
PANELS = [("T2-k3-m1", "(a) Cache proposes 3 tokens"), ("T2-logistic-m1", "(b) Cache proposes 8 tokens")]
setup()
fig, axes = plt.subplots(1, 2, figsize=(6.2, 2.35), sharey=True)
for ax, (arm, title) in zip(axes, PANELS):
    lowest = 100
    for pair in PAIRS:
        rows = load(K_POLICY[pair])["arms"][arm]["cache"]["by_match_length"]
        lengths = sorted(int(length) for length in rows)
        values = [100 * rows[str(length)]["acceptance"] for length in lengths]
        lowest = min(lowest, values[0])
        marker, style, colour = STYLE[pair]
        ax.plot(lengths, values, marker=marker, linestyle=style, color=colour, markerfacecolor=colour,
                markersize=5.5, linewidth=1.2, label=pair)
    ax.set_xticks(range(2, 9))
    ax.set_xlim(1.6, 8.4)
    ax.set_xlabel("Length of the matched ending (tokens)")
    ax.set_title(title, fontsize=10, color=INK)
    tidy(ax)
    if arm == "T2-logistic-m1":
        ax.annotate("two-token matches:\nweakest proposals", (2, lowest), xytext=(3.2, 6), fontsize=8.5,
                    color=INK, arrowprops=dict(arrowstyle="->", color=INK, linewidth=0.7))
axes[0].set_ylabel("Cache proposals accepted (%)")
axes[0].set_ylim(0, 75)
axes[0].legend(frameon=False, loc="lower right", fontsize=8.5, handlelength=2.6)
fig.tight_layout()
fig.savefig(OUT / "cache_match.svg")
