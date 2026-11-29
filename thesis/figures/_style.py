"""Shared print style. Thesis palette (mentor, 2026-11-28): at most three colours per figure.

Meaning is fixed across figures: orange = untrained drafter (baseline), green = output adapter (T1)
or a highlighted element, blue = LoRA drafter (T2) and the method. Hatching marks the vocabulary
bridge (M1). Markers and hatches keep every figure readable in monochrome. Data come from result files only."""
from pathlib import Path
import json
import matplotlib
matplotlib.use("svg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[2]
P2_FULL = ROOT / "results/runs/20261124T052050221490Z/summary.json"
P2_COMBO = ROOT / "results/runs/20261124T063633692969Z/summary.json"
# Training runs (B1, T1, T2 at fixed K = 3) and stopping-rule runs (seven arms), per pair.
TRAIN = {"P1": ROOT / "results/runs/20261126T144529500687Z/summary.json",
         "P2": P2_FULL,
         "P4": ROOT / "results/runs/20261126T143216954422Z/summary.json"}
K_POLICY = {"P1": ROOT / "results/runs/20261127T021809418137Z/summary.json",
            "P2": ROOT / "results/runs/20261126T142508996346Z/summary.json",
            "P4": ROOT / "results/runs/20261127T021748338460Z/summary.json"}
PAIRS = ["P1", "P2", "P4"]
PAIR_LABELS = {"P1": "P1, same tokenizer", "P2": "P2, different tokenizers", "P4": "P4, larger drafter"}
OUT = Path(__file__).resolve().parent
INK, MUTED, GRID = "#1a1a1a", "#555555", "#d0d0d0"
BLUE, ORANGE, GREEN = "#0072B2", "#E69F00", "#009E73"
TIER_COLOURS = {"B1": ORANGE, "T1": GREEN, "T2": BLUE}
HATCH = "////"

def load(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))

def setup():
    plt.rcParams.update({"font.family": "serif", "font.serif": ["Times New Roman", "DejaVu Serif"],
                         "font.size": 10, "axes.edgecolor": MUTED, "axes.labelcolor": INK,
                         "xtick.color": MUTED, "ytick.color": MUTED, "axes.spines.top": False,
                         "axes.spines.right": False, "svg.fonttype": "none", "hatch.color": "white",
                         "hatch.linewidth": 0.8})

def tidy(ax):
    ax.grid(axis="y", color=GRID, linewidth=0.5)
    ax.set_axisbelow(True)
