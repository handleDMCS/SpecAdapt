"""Check the numbers of the thesis against the published result files. CPU only, no model, about a minute.

  uv run python thesis/verify_thesis.py                    # every check, exit code 1 if any fails
  uv run python thesis/verify_thesis.py --write-manifest   # also rewrite thesis/EVIDENCE.md

Five groups of checks:

1. Tables: every numeric cell of the result tables of Chapter 4 is read from the Typst source of the thesis
   and compared with the same cell recomputed from the result files under results/.
2. Text: numbers quoted in the abstract, Chapters 1, 4 and 5 are recomputed and the sentence that carries
   them must appear in the thesis as it is.
3. Provenance: adapters, stopping rules and oracle files hash to the values the runs and the lock file
   recorded, every run passed its own gate, every recorded commit is in this repository, per-prompt counts
   add up to the run totals, and every stored modeled cost equals (rounds + c x drafter steps) / tokens.
4. Final evaluation: training/heldout_report.py is run again (10,000 bootstrap draws, seed 42) and its
   output must equal results/heldout_test_report.json.
5. Figures: every thesis/figures/make_*.py is run again into a temporary folder and its SVG must carry
   the same text labels as the SVG in the thesis.

Pair names: the thesis's P3 is P4 in the code and the result files (see README).
"""

import argparse
import contextlib
import hashlib
import io
import json
import math
import re
import runpy
import struct
import subprocess
import sys
import tempfile
import tomllib
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESULTS = ROOT / "results"
CHAPTERS = ROOT / "thesis/src/chapters"
MANIFEST = ROOT / "thesis/EVIDENCE.md"

PAIRS = ("P1", "P2", "P3")
CODE_NAME = {"P1": "P1", "P2": "P2", "P3": "P4"}
TASKS = ("math", "code", "instruction", "summarization")
# The runs behind the thesis (run register of thesis/content_tree.md).
TRAIN = {"P1": "20261126T144529500687Z", "P2": "20261124T052050221490Z", "P3": "20261126T143216954422Z"}
BRIDGE = "20261124T063633692969Z"
RULES = {"P1": "20261127T021809418137Z", "P2": "20261126T142508996346Z", "P3": "20261127T021748338460Z"}
ARMS_RUN = {"P1": "20261204T050520390252Z", "P2": "20261126T142508996346Z", "P3": "20261127T021748338460Z"}
TEST = {"P1": "20261204T141206916194Z", "P2": "20261204T141156340929Z", "P3": "20261204T141142498639Z"}
REPEAT = "20261203T144555190521Z"
TESTS_RUN = "20261204T140934502024Z"
REPLAY_CHECK = "20261123T144002663579Z"
LIVE = {"P1": ("vicuna_7b", "P1"), "P2": ("qwen_7b", "P2"), "P3": ("qwen_7b", "P4")}
LIVE_DIR = "modal/20261123T141520817523Z"
ORACLE_DIR = "modal/20261123T154925641802Z/oracle-dump"
TARGET = {"P1": "vicuna_7b", "P2": "qwen_7b", "P3": "qwen_7b"}
SEVEN = ("B1-k3", "T0-b1-m1-entropy", "T2-k3", "T2-k3-m1", "T2-entropy", "T2-logistic", "T2-logistic-m1")
NINE = ("B1-k3", "T1-k3", "B1-k3-m1", "T0-b1-m1-entropy", "T2-k3", "T2-k3-m1", "T2-entropy", "T2-logistic",
        "T2-logistic-m1")


# ---------------------------------------------------------------- reading the result files

_cache = {}


def load(relative):
    """A JSON file under results/."""
    if relative not in _cache:
        _cache[relative] = json.loads((RESULTS / relative).read_text(encoding="utf-8"))
    return _cache[relative]


def summary(run):
    return load(f"runs/{run}/summary.json")


def report():
    return load("heldout_test_report.json")


def held(pair):
    return report()["pairs"][CODE_NAME[pair]]


def live(pair):
    target, name = LIVE[pair]
    data = load(f"{LIVE_DIR}/smoke-{target}.json")
    return data, data["pairs"][name]


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def tensor_parameters(path):
    """Number of values in a safetensors file, read from its header (no PyTorch needed)."""
    with open(path, "rb") as handle:
        size = struct.unpack("<Q", handle.read(8))[0]
        header = json.loads(handle.read(size))
    return sum(math.prod(entry["shape"]) for name, entry in header.items() if name != "__metadata__")


# ---------------------------------------------------------------- formatting as the thesis prints

def pct(value, digits=2):
    return f"{100 * value:.{digits}f}%"


def count(value):
    return f"{value:,}"


def dec(value, digits=3):
    return f"{value:.{digits}f}"


def signed(value, digits=2):
    return f"{value:+.{digits}f}"


def interval(low, high, scale=1.0):
    return f"[{scale * low:.2f}, {scale * high:.2f}]"


def span(values, digits=0, scale=100):
    """'lo–hi' of a set of values, each rounded as printed."""
    rounded = sorted(round(scale * value, digits) for value in values)
    form = f"{{:.{digits}f}}"
    return form.format(rounded[0]) + "–" + form.format(rounded[-1])


def cut(cost, reference):
    return 1 - cost / reference


# ---------------------------------------------------------------- reading the thesis

NUMBER = re.compile(r"[+-]?\d[\d,]*(?:\.\d+)?%?")


def numbers(cell):
    """The numbers of a table cell as printed, minus signs and Typst markup normalised."""
    cell = cell.replace("−", "-")
    cell = re.sub(r"#ci\[|#box\[|\\|\*", " ", cell)
    return [token.rstrip(",") for token in NUMBER.findall(cell)]


def plain(text):
    """Thesis text for phrase search: #box[...] unwrapped, minus signs normalised, whitespace collapsed."""
    text = text.replace("−", "-")
    while True:
        unwrapped = re.sub(r"#box\[([^\[\]]*)\]", r"\1", text)
        if unwrapped == text:
            break
        text = unwrapped
    return re.sub(r"\s+", " ", text)


def groups(source, start):
    """Top-level [...] groups from `start` until the enclosing call closes.

    Returns (groups, header_count): groups before the first top-level comma count as the header."""
    found, header, depth, parens, begin, comma_seen = [], None, 0, 0, None, False
    for index in range(start, len(source)):
        char = source[index]
        if char == "[":
            if depth == 0:
                begin = index + 1
            depth += 1
        elif char == "]":
            depth -= 1
            if depth == 0:
                found.append(source[begin:index])
        elif depth == 0:
            if char == "(":
                parens += 1
            elif char == ")":
                parens -= 1
                if parens < 0:
                    break
            elif char == "," and not comma_seen:
                comma_seen, header = True, len(found)
    return found, header


class Thesis:
    def __init__(self):
        self.chapters = {path.stem.split("-")[0] if path.stem[0] != "0" else path.stem: path.read_text(encoding="utf-8")
                         for path in sorted(CHAPTERS.glob("*.typ"))}
        self.ch4 = self.chapters["4"]

    def text(self, chapter):
        key = {"abstract": "0-abstract"}.get(chapter, chapter)
        return plain(self.chapters[key])

    def table(self, label):
        """Rows of cells of the table labelled `label` in Chapter 4, header removed."""
        end = self.ch4.index(f"<{label}>")
        start = max(self.ch4.rfind("#figure(", 0, end), self.ch4.rfind("#karms(", 0, end))
        if self.ch4.startswith("#karms(", start):
            cells, _ = groups(self.ch4, start + len("#karms("))
            cells, columns = cells[2:], 8  # caption, note, then the rows of the 8 columns of `karms`
        else:
            header = self.ch4.index("table.header", start)
            cells, columns = groups(self.ch4, header + len("table.header"))
            cells = cells[columns:]
        if len(cells) % columns:
            raise ValueError(f"{label}: {len(cells)} cells do not fill {columns} columns.")
        return [cells[row:row + columns] for row in range(0, len(cells), columns)]


# ---------------------------------------------------------------- the checks

class Results:
    def __init__(self):
        self.rows, self.failed = [], 0

    def add(self, group, name, passed, detail="", place="", source="", how=""):
        self.rows.append(dict(group=group, name=name, passed=passed, detail=detail, place=place, source=source,
                              how=how))
        self.failed += not passed
        mark = "PASS" if passed else "FAIL"
        print(f"  {mark}  {name}" + (f"  {detail}" if detail and (not passed or group == 'Text') else ""))


TABLES = []


def table(label, place, source, how, skip=1):
    def register(function):
        TABLES.append(dict(label=label, place=place, source=source, how=how, skip=skip, rows=function))
        return function
    return register


@table("tab:splits", "4.1.1", "training/dataset/splits.toml",
       "rows per set and source dataset in the split file; test = core + expansion")
def _splits():
    data = tomllib.loads((ROOT / "training/dataset/splits.toml").read_text(encoding="utf-8"))
    counts = {entry["path"]: Counter(row["source_dataset"] for row in entry["rows"]) for entry in data["files"]}
    sets = (counts["train/fit/base.jsonl"], counts["train/val.jsonl"],
            counts["test/core.jsonl"] + counts["test/expansion.jsonl"], counts["smoke.jsonl"])
    rows = [[count(column[source]) if column[source] else "–" for column in sets]
            for source in ("gsm8k", "mbpp", "humaneval", "alpaca", "xsum")]
    return rows + [[count(sum(column.values())) for column in sets]]


@table("tab:stage1", "4.3.1", f"results/{LIVE_DIR}/smoke-*.json, key pairs",
       "accepted / proposed and acceptance of B1 live; ratio (c); same_output_count of the 40 prompts")
def _stage1():
    rows = []
    for pair in PAIRS:
        data, entry = live(pair)
        rows.append([f"{pct(entry['acceptance'])} ({count(entry['accepted'])} / {count(entry['proposed'])})",
                     dec(entry["ratio"]), f"{entry['same_output_count']} / {len(data['references'])}"])
    return rows


@table("tab:b1-task", "4.3.2", "results/runs/<training run>/summary.json, tiers.B1",
       "acceptance over all tasks and per task (per_task)")
def _b1_task():
    rows = []
    for pair in PAIRS:
        tier = summary(TRAIN[pair])["tiers"]["B1"]
        rows.append([pct(tier["acceptance"])] + [pct(tier["per_task"][task]["acceptance"]) for task in TASKS])
    return rows


@table("tab:alignment-headline", "4.3.3", "results/runs/<training run>/summary.json, tiers",
       "accepted / proposed, acceptance, gain = 100 x (acceptance - acceptance of B1)", skip=2)
def _alignment():
    rows = []
    for pair in PAIRS:
        tiers = summary(TRAIN[pair])["tiers"]
        for tier in ("B1", "T1", "T2"):
            data = tiers[tier]
            gain = "–" if tier == "B1" else signed(100 * (data["acceptance"] - tiers["B1"]["acceptance"])) + " pp"
            rows.append([f"{count(data['accepted'])} / {count(data['proposed'])}", pct(data["acceptance"]), gain])
    return rows


def power(rate):
    """1e-3 -> '10^(-3)', 3e-4 -> '3 times 10^(-4)', as the thesis writes a learning rate."""
    exponent = math.floor(math.log10(rate) + 1e-9)
    mantissa = round(rate / 10 ** exponent)
    return f"10^({exponent})" if mantissa == 1 else f"{mantissa} times 10^({exponent})"


def shared_config(*keys):
    """A gpu_config value that the 3 training runs share."""
    values = []
    for pair in PAIRS:
        value = summary(TRAIN[pair])["gpu_config"]
        for key in keys:
            value = value[key]
        values.append(value)
    if any(value != values[0] for value in values):
        raise ValueError(f"gpu_config.{'.'.join(keys)} differs between the pairs: {values}")
    return values[0]


@table("tab:grid", "4.3.3", "results/runs/<training run>/summary.json, gpu_config.t1 and gpu_config.t2",
       "ranks, learning rates, epochs and checkpoints of the grid, identical on the 3 pairs")
def _grid():
    t1, t2 = shared_config("t1"), shared_config("t2")
    return [[str(t2["rank"]), "; ".join(map(power, t2["learning_rates"])), f"{max(t2['checkpoints'])} epochs",
             "epochs " + " and ".join(map(str, t2["checkpoints"]))],
            ["; ".join(map(str, t1["ranks"])), "; ".join(map(power, t1["learning_rates"])), f"{t1['epochs']} epochs",
             f"epoch {t1['epochs']}"]]


@table("tab:training", "4.3.3", "results/runs/<training run>/summary.json, gpu_config",
       "optimizer and weight_decay, warmup_fraction and learning_rate_schedule, training_precision and "
       "replay_precision, batch_sequences and batch_tokens per pair, seed")
def _training():
    if shared_config("optimizer") != "adamw" or shared_config("weight_decay") != 0.0:
        raise ValueError("the optimiser is not AdamW without weight decay")
    if shared_config("learning_rate_schedule") != "cosine":
        raise ValueError("the schedule is not cosine")
    bits = lambda name: "FP" + re.sub(r"\D", "", name)
    batch = {pair: summary(TRAIN[pair])["gpu_config"] for pair in PAIRS}
    if (batch["P1"]["batch_sequences"], batch["P1"]["batch_tokens"]) != (batch["P2"]["batch_sequences"], batch["P2"]["batch_tokens"]):
        raise ValueError("P1 and P2 differ in batch size")
    drafter = tomllib.loads((ROOT / "checkpoints_frozen.toml").read_text(encoding="utf-8"))["pairs"]["P4"]["draft"]
    return [[""],
            [f"linear warm-up over the first {100 * shared_config('warmup_fraction'):.0f}% of steps, then cosine decay"],
            [f"{bits(shared_config('training_precision'))} for training, {bits(shared_config('replay_precision'))} for replay"],
            [f"at most {batch['P1']['batch_sequences']} sequences and {count(batch['P1']['batch_tokens'])} tokens "
             f"{batch['P3']['batch_sequences']} sequences and {count(batch['P3']['batch_tokens'])} tokens for the "
             f"{drafter.split('_')[1].upper()} drafter"],
            [str(shared_config("seed"))]]


@table("tab:adapters", "4.3.3", "results/runs/<training run>/summary.json (config, gpu_config, merge_error), "
       "artifacts/t1.safetensors and t2.safetensors",
       "selected configuration of each tier, identical on the 3 pairs; parameters counted from the saved weights; "
       "largest logit change after merging, x 1e-5, 2 significant digits")
def _adapters():
    configs = {pair: summary(TRAIN[pair]) for pair in PAIRS}
    first = configs["P1"]
    for pair, data in configs.items():
        for tier in ("T1", "T2"):
            if data["tiers"][tier]["config"] != first["tiers"][tier]["config"]:
                raise ValueError(f"{pair} selected another {tier} setting than P1.")
    t1, t2 = first["tiers"]["T1"]["config"], first["tiers"]["T2"]["config"]
    ranks = first["gpu_config"]["t1"]["ranks"]
    exponent = lambda rate: f"10^({round(math.log10(rate))})"
    weights = {pair: {tier: tensor_parameters(RESULTS / f"runs/{TRAIN[pair]}/artifacts/{tier}.safetensors")
                      for tier in ("t1", "t2")} for pair in PAIRS}
    if weights["P1"] != weights["P2"]:
        raise ValueError("P1 and P2 adapters differ in size.")
    merge = {tier: "; ".join(f"{summary(TRAIN[pair])['tiers'][tier]['merge_error'] * 1e5:.2g}" for pair in PAIRS)
             for tier in ("T1", "T2")}
    return [None,
            [f"{ranks[0]} or {ranks[1]} (selected: {t1['rank']})", str(t2["rank"])],
            [exponent(t1["lr"]), exponent(t2["lr"])],
            [str(t1["epochs"]), str(t2["epochs"])],
            [count(weights["P1"]["t1"]), count(weights["P1"]["t2"])],
            [count(weights["P3"]["t1"]), count(weights["P3"]["t2"])],
            [merge["T1"], merge["T2"]]]


@table("tab:gains", "4.3.3", "results/runs/<training run>/summary.json, tiers.*.per_task",
       "per task, 100 x (acceptance of the adapter - acceptance of B1)", skip=2)
def _gains():
    rows = []
    for pair in PAIRS:
        tiers = summary(TRAIN[pair])["tiers"]
        for tier in ("T1", "T2"):
            rows.append([signed(100 * (tiers[tier]["per_task"][task]["acceptance"] -
                                       tiers["B1"]["per_task"][task]["acceptance"])) for task in TASKS])
    return rows


@table("tab:m1-arms", "4.3.4", f"results/runs/{BRIDGE}/summary.json, arms",
       "accepted / proposed, acceptance, rounds, tokens_per_round, draft_steps, cache_rounds "
       "(cache_round_share), modeled_cost_per_token")
def _m1_arms():
    rows = []
    for arm in ("B1-baseline", "B1-m1", "T2-baseline", "T2-m1"):
        data = summary(BRIDGE)["arms"][arm]
        hits = "0" if not data["cache_rounds"] else f"{count(data['cache_rounds'])} ({pct(data['cache_round_share'], 1)})"
        rows.append([f"{count(data['accepted'])} / {count(data['proposed'])}", pct(data["acceptance"]),
                     count(data["rounds"]), dec(data["tokens_per_round"]), count(data["draft_steps"]), hits,
                     dec(data["modeled_cost_per_token"])])
    return rows


@table("tab:k-auc", "4.3.5", "results/runs/<stopping-rule run>/summary.json, policy_fit.fit and policy_fit.val",
       "labels, label_acceptance, logistic_auc, entropy_auc", skip=2)
def _k_auc():
    rows = []
    for pair in PAIRS:
        fit = summary(RULES[pair])["policy_fit"]
        for part in ("fit", "val"):
            data = fit[part]
            rows.append([count(data["labels"]), pct(data["label_acceptance"]), dec(data["logistic_auc"]),
                         dec(data["entropy_auc"])])
    return rows


@table("tab:k-ceiling", "4.3.5", "results/runs/<stopping-rule run>/summary.json, ceiling; arms of the final "
       "validation replay",
       "fixed_k_max_cost_per_token; modeled cost of T2-k3 and T2-logistic; ceiling_cost_per_token; "
       "cuts = 1 - cost / cost of T2-k3")
def _k_ceiling():
    rows = []
    for pair in PAIRS:
        ceiling, arms = summary(RULES[pair])["ceiling"], summary(ARMS_RUN[pair])["arms"]
        fixed3, rule = arms["T2-k3"]["modeled_cost_per_token"], arms["T2-logistic"]["modeled_cost_per_token"]
        bound = ceiling["ceiling_cost_per_token"]
        rows.append([dec(ceiling["fixed_k_max_cost_per_token"]), dec(fixed3), dec(rule), dec(bound),
                     pct(cut(rule, fixed3), 1), pct(cut(bound, fixed3), 1)])
    return rows


def _k_arms(pair):
    arms = summary(ARMS_RUN[pair])["arms"]
    rows = []
    for arm in SEVEN:
        data = arms[arm]
        rows.append([pct(data["acceptance"]), dec(data["tokens_per_round"]), count(data["draft_steps"]),
                     dec(data["mean_k"], 2), pct(data["cache_round_share"], 1), dec(data["modeled_cost_per_token"]),
                     dec(data["cost_vs_b1_k3"])])
    return rows


for _pair in PAIRS:
    table(f"tab:k-arms-{_pair.lower()}", "4.3.6", f"results/runs/{ARMS_RUN[_pair]}/summary.json, arms",
          "acceptance, tokens_per_round, draft_steps, mean_k, cache_round_share, modeled_cost_per_token, "
          "cost_vs_b1_k3")(lambda pair=_pair: _k_arms(pair))


@table("tab:k-cache", "4.3.6", "results/runs/<final validation replay>/summary.json, arms.*.cache",
       "acceptance of cache proposals with a 2- and an 8-token match (by_match_length), draft_round_acceptance; "
       "rows T2-k3-m1 (3 tokens) and T2-logistic-m1 (8 tokens)", skip=2)
def _k_cache():
    rows = []
    for pair in PAIRS:
        for arm in ("T2-k3-m1", "T2-logistic-m1"):
            cache = summary(ARMS_RUN[pair])["arms"][arm]["cache"]
            rows.append([pct(cache["by_match_length"]["2"]["acceptance"]),
                         pct(cache["by_match_length"]["8"]["acceptance"]), pct(cache["draft_round_acceptance"])])
    return rows


@table("tab:heldout-acceptance", "4.3.7", "results/heldout_test_report.json, arms and claims C1, C2",
       "acceptance on validation and test; gains in pp with the 95% bootstrap interval", skip=2)
def _heldout_acceptance():
    rows = []
    for pair in PAIRS:
        data = held(pair)
        for arm, claim, name in (("B1-k3", None, None), ("T1-k3", "C2", "output_adapter_gain_pp"),
                                 ("T2-k3", "C1", "lora_gain_pp")):
            row = [pct(data["arms"][arm]["validation"]["acceptance"]), pct(data["arms"][arm]["test"]["acceptance"])]
            if claim is None:
                row += ["–", "–"]
            else:
                test = data["claims"][claim]["test"][name]
                row += [signed(data["claims"][claim]["validation"][name]["value"]),
                        f"{signed(test['value'])} {interval(test['low'], test['high'])}"]
            rows.append(row)
    return rows


@table("tab:heldout-tasks", "4.3.7", "results/heldout_test_report.json, gains.validation and gains.test",
       "gain_pp of T2-k3 per task and code source, with the 95% interval on test", skip=2)
def _heldout_tasks():
    rows = []
    for pair in PAIRS:
        gains = held(pair)["gains"]
        validation = [signed(gains["validation"][part]["T2-k3"]["gain_pp"]["value"])
                      for part in ("math", "code")] + ["–"] + \
                     [signed(gains["validation"][part]["T2-k3"]["gain_pp"]["value"]) for part in TASKS[2:]]
        test = []
        for part in ("math", "code/mbpp", "code/humaneval", "instruction", "summarization"):
            gain = gains["test"][part]["T2-k3"]["gain_pp"]
            test.append(f"{signed(gain['value'])} {interval(gain['low'], gain['high'])}")
        rows += [validation, test]
    return rows


@table("tab:heldout-cost", "4.3.7", "results/heldout_test_report.json, arms.*.validation and arms.*.test",
       "relative_cost (modeled cost / modeled cost of B1-k3)")
def _heldout_cost():
    rows = []
    for arm in NINE:
        row = []
        for pair in PAIRS:
            data = held(pair)["arms"][arm]
            row += ["–" if data["validation"] is None else dec(data["validation"]["relative_cost"]),
                    dec(data["test"]["relative_cost"])]
        rows.append(row)
    return rows


@table("tab:heldout-t0", "4.4", "results/heldout_test_report.json, arms.B1-k3.test and arms.T0-b1-m1-entropy.test",
       "acceptance (change in pp, 95% interval), tokens_per_call (change in %), draft_steps (change in %)", skip=2)
def _heldout_t0():
    rows = []
    for pair in PAIRS:
        b1, t0 = (held(pair)["arms"][arm]["test"] for arm in ("B1-k3", "T0-b1-m1-entropy"))
        rows.append([pct(b1["acceptance"]), dec(b1["tokens_per_call"]), count(b1["draft_steps"])])
        band = t0["acceptance_interval"]
        rows.append([f"{pct(t0['acceptance'])} ({signed(100 * (t0['acceptance'] - b1['acceptance']))}) "
                     f"{interval(band['low'], band['high'], 100)}",
                     f"{dec(t0['tokens_per_call'])} ({signed(100 * (t0['tokens_per_call'] / b1['tokens_per_call'] - 1), 1)}%)",
                     f"{count(t0['draft_steps'])} ({signed(100 * (t0['draft_steps'] / b1['draft_steps'] - 1), 1)}%)"])
    return rows


@table("tab:rw-omnidraft", "4.4", f"P2: results/runs/{TRAIN['P2']}/summary.json (validation, tiers.*.per_task) "
       "and results/heldout_test_report.json (test, gains.test); OmniDraft rows from its paper, not checked here",
       "acceptance per task in whole percent")
def _rw_omnidraft():
    tiers, gains = summary(TRAIN["P2"])["tiers"], held("P2")["gains"]["test"]
    return [None, None,
            [pct(tiers["B1"]["per_task"][task]["acceptance"], 0) for task in TASKS],
            [pct(tiers["T2"]["per_task"][task]["acceptance"], 0) for task in TASKS],
            [pct(gains[task]["B1-k3"]["acceptance"], 0) for task in TASKS],
            [pct(gains[task]["T2-k3"]["acceptance"], 0) for task in TASKS]]


def check_tables(thesis, results):
    for spec in TABLES:
        label = spec["label"]
        try:
            printed, expected = thesis.table(label), spec["rows"]()
        except (KeyError, ValueError, FileNotFoundError) as error:
            results.add("Tables", label, False, f"cannot compare: {error}", spec["place"], spec["source"], spec["how"])
            continue
        problems, checked = [], 0
        if len(printed) != len(expected):
            problems.append(f"{len(printed)} rows in the thesis, {len(expected)} computed")
        for index, (row, want) in enumerate(zip(printed, expected)):
            if want is None:
                continue
            have = [token for cell in row[spec["skip"]:] for token in numbers(cell)]
            need = [token for cell in want for token in numbers(cell)]
            checked += len(need)
            if have != need:
                problems.append(f"row {index + 1}: thesis {have}, results {need}")
        results.add("Tables", f"{label} ({checked} numbers)", not problems, "; ".join(problems), spec["place"],
                    spec["source"], spec["how"])


# ---------------------------------------------------------------- numbers in the text

FACTS = []


def fact(place, chapters, source, how):
    """`function` returns (phrase, ok): the phrase must appear in each chapter, ok is an extra condition."""
    def register(function):
        FACTS.append(dict(place=place, chapters=chapters, source=source, how=how, phrase=function))
        return function
    return register


def cross_pairs():
    return ("P2", "P3")


def test_arm(pair, arm):
    return held(pair)["arms"][arm]["test"]


def claim(pair, number, name, part="test"):
    return held(pair)["claims"][number][part][name]


@fact("abstract", ["abstract"], "results/heldout_test_report.json, arms.B1-k3.test.acceptance (P2, P3)",
      "1 - acceptance of the untrained drafter on the cross-tokenizer pairs, test prompts")
def _rejects():
    return f"the target rejects {span(1 - test_arm(pair, 'B1-k3')['acceptance'] for pair in cross_pairs())}% of proposed tokens", True


@fact("abstract, 1.4, 5.1", ["abstract", "1", "5"], "results/heldout_test_report.json, arms.*.test.acceptance",
      "acceptance of B1-k3 and of T2-k3 on the test prompts, range over the 3 pairs")
def _lora_range():
    before = span(test_arm(pair, "B1-k3")["acceptance"] for pair in PAIRS)
    after = span(test_arm(pair, "T2-k3")["acceptance"] for pair in PAIRS)
    return f"from {before}% to {after}%", True


@fact("abstract", ["abstract"], "results/heldout_test_report.json, claims C1 and C2",
      "test gain of LoRA / test gain of the output adapter, rounded, on every pair")
def _times():
    ratios = [claim(pair, "C1", "lora_gain_pp")["value"] / claim(pair, "C2", "output_adapter_gain_pp")["value"]
              for pair in PAIRS]
    return "about 3 times the output-layer adapter's gain", all(round(ratio) == 3 for ratio in ratios)


@fact("abstract", ["abstract"], "results/heldout_test_report.json, claim C3",
      "logistic_cost_cut and entropy_cost_cut on test, range over the 3 pairs")
def _rules_abstract():
    values = [claim(pair, "C3", name)["value"] for pair in PAIRS for name in ("logistic_cost_cut", "entropy_cost_cut")]
    return f"by {span(values, 1)}%", True


@fact("4.3.7, 4.4", ["4"], "results/heldout_test_report.json, claim C3", "the same, written 'x% to y%'")
def _rules_text():
    values = [claim(pair, "C3", name)["value"] for pair in PAIRS for name in ("logistic_cost_cut", "entropy_cost_cut")]
    low, high = span(values, 1).split("–")
    return f"{low}% to {high}%", True


@fact("abstract", ["abstract"], "results/heldout_test_report.json, claim C6",
      "full_method_cut_vs_b1 on test, range over the 3 pairs")
def _full_abstract():
    return f"cut it by {span(claim(pair, 'C6', 'full_method_cut_vs_b1')['value'] for pair in PAIRS)}% from the baseline", True


@fact("abstract, 5.1", ["abstract", "5"], "results/heldout_test_report.json, arms.T0-b1-m1-entropy.test, claim C7",
      "acceptance of T0 on test, range over the 3 pairs")
def _t0_abstract():
    return f"at {span(test_arm(pair, 'T0-b1-m1-entropy')['acceptance'] for pair in PAIRS)}%", True


@fact("abstract, 5.1", ["abstract", "5"], "results/heldout_test_report.json, claim C7",
      "t0_share_recovered on test, range over the 3 pairs")
def _t0_share():
    return f"recover {span(claim(pair, 'C7', 't0_share_recovered')['value'] for pair in PAIRS)}%", True


@fact("1.4", ["1"], "results/heldout_test_report.json, arms.T2-logistic-m1.test.relative_cost",
      "relative cost of the full method on test, range over the 3 pairs")
def _full_relative():
    return f"to {span(test_arm(pair, 'T2-logistic-m1')['relative_cost'] for pair in PAIRS)}% of the untrained baseline", True


@fact("5.1", ["5"], "results/runs/<training run>/artifacts/t2.safetensors and summary.json, minutes_per_phase",
      "parameters of the LoRA adapters in millions; job minutes summed over the phases")
def _lora_size():
    sizes = [tensor_parameters(RESULTS / f"runs/{TRAIN[pair]}/artifacts/t2.safetensors") / 1e6 for pair in PAIRS]
    minutes = [sum(summary(TRAIN[pair])["minutes_per_phase"].values()) for pair in PAIRS]
    return (f"A LoRA adapter of {min(sizes):.2f} to {max(sizes):.1f} million parameters, trained in a run of "
            f"{min(minutes):.0f} to {max(minutes):.0f} minutes"), True


@fact("4.1.1", ["4"], f"results/runs/{ARMS_RUN['P2']}/summary.json and {ARMS_RUN['P1']}, arms.B1-k3.generated_tokens",
      "response tokens of the oracle on the 320 validation prompts")
def _oracle_tokens():
    tokens = {pair: summary(ARMS_RUN[pair])["arms"]["B1-k3"]["generated_tokens"] for pair in PAIRS}
    return f"{count(tokens['P2'])} response tokens, against {count(tokens['P1'])}", tokens["P2"] == tokens["P3"]


@fact("4.1.2", ["4"], "results/oracle_runtime_comparison.json, measurements",
      "1 - job seconds of each replay / job seconds of the live run (90.1% and 91.2%)")
def _replay_saving():
    runs = {entry["phase"]: entry["submission_seconds"] for entry in load("oracle_runtime_comparison.json")["measurements"]}
    cuts = [cut(runs[phase], runs["full"]) for phase in ("replay1", "replay2")]
    return "cut the running time of the evaluation by about 90%", all(0.895 <= value < 0.92 for value in cuts)


@fact("4.1.2", ["4"], f"results/submission-{TESTS_RUN}.json, run_log",
      "the unittest summary of the run: 'Ran N tests' and 'OK (skipped=k)'")
def _tests():
    log = json.dumps(load(f"submission-{TESTS_RUN}.json")["run_log"])
    ran = re.search(r"Ran (\d+) tests", log).group(1)
    skipped = re.search(r"OK \(skipped=(\d+)\)", log).group(1)
    return f"the {ran} automated tests ran without a failure before the final evaluation, {skipped} of them skipped", True


@fact("4.3.1", ["4"], f"results/{LIVE_DIR}/smoke-*.json, single_tokens_per_second",
      "target tokens per second at batch size 1 (28.7 and 28.3)")
def _speed():
    speeds = [load(f"{LIVE_DIR}/smoke-{target}.json")["single_tokens_per_second"] for target in ("vicuna_7b", "qwen_7b")]
    return "about 28 tokens per second", all(28 <= speed < 29 for speed in speeds)


@fact("4.3.1", ["4"], f"results/runs/{REPEAT}/summary.json, targets.*.pairs",
      "matched prompts of the repeat on T4s; largest FP32 margin between the two tokens at a first difference")
def _repeat():
    pairs = {name: data for target in summary(REPEAT)["targets"].values() for name, data in target["pairs"].items()}
    matched = [pairs[CODE_NAME[pair]]["matched"].split("/")[0] for pair in PAIRS]
    margins = [abs(top[0][2] - top[1][2]) for data in pairs.values() for mismatch in data["mismatches"]
               for top in [mismatch["fp32"]["top"]]]
    return f"({matched[0]}, {matched[1]} and {matched[2]} matches)", max(margins) < 0.03


@fact("4.3.1", ["4"], f"results/submission-{REPLAY_CHECK}.json, outputs.smoke_replay.json; results/{LIVE_DIR}/smoke-*.json",
      "|replay acceptance - live acceptance| per pair (0.0011, 0.0018, 0.0005), the live values those of the live run")
def _replay_live():
    replay = load(f"submission-{REPLAY_CHECK}.json")["outputs"]["smoke_replay.json"]
    gaps, same_live = [], True
    for pair in PAIRS:
        entry = replay[CODE_NAME[pair]]
        gaps.append(abs(entry["acceptance"] - entry["live_acceptance"]))
        same_live &= entry["live_acceptance"] == live(pair)[1]["acceptance"]
    return "agreed with live acceptance to within 0.5 percentage points on all 3 pairs", same_live and max(gaps) < 0.005


@fact("4.3.1", ["4"], f"results/{LIVE_DIR}/smoke-*.json, same_output_count", "40 - same_output_count, range")
def _mismatch_range():
    missing = [len(live(pair)[0]["references"]) - live(pair)[1]["same_output_count"] for pair in PAIRS]
    return f"The {min(missing)} to {max(missing)} of 40 responses per pair", True


@fact("4.3.3", ["4"], "results/runs/<training run>/summary.json, minutes_per_phase", "summed job minutes per pair")
def _minutes():
    minutes = [f"{sum(summary(TRAIN[pair])['minutes_per_phase'].values()):.0f}" for pair in PAIRS]
    return f"took about {minutes[0]} minutes on P1, {minutes[1]} on P2 and {minutes[2]} on P3", True


@fact("4.3.3", ["4"], "results/runs/<training run>/summary.json, tiers", "gain of T2 / gain of T1 (2.64 to 2.91)")
def _ratio():
    ratios = [(summary(TRAIN[pair])["tiers"]["T2"]["acceptance"] - summary(TRAIN[pair])["tiers"]["B1"]["acceptance"]) /
              (summary(TRAIN[pair])["tiers"]["T1"]["acceptance"] - summary(TRAIN[pair])["tiers"]["B1"]["acceptance"])
              for pair in PAIRS]
    return "LoRA raises it 2.5 to 3 times as much as the output adapter", all(2.5 <= ratio <= 3 for ratio in ratios)


@fact("4.3.4", ["4"], f"results/runs/{BRIDGE}/summary.json, arms.*.generated_tokens", "identical in the 4 arms")
def _bridge_tokens():
    tokens = {data["generated_tokens"] for data in summary(BRIDGE)["arms"].values()}
    return f"All 4 produced the same {count(next(iter(tokens)))} tokens", len(tokens) == 1


@fact("4.3.5", ["4"], "results/runs/<stopping-rule run>/summary.json, policy_fit.val", "range of the validation AUCs")
def _auc_range():
    values = [summary(RULES[pair])["policy_fit"]["val"][name] for pair in PAIRS for name in ("logistic_auc", "entropy_auc")]
    return f"validation AUCs between {min(values):.2f} and {max(values):.2f}", True


@fact("4.3.5", ["4"], "results/runs/<stopping-rule run>/summary.json, policy_fit.val",
      "logistic AUC - entropy AUC on validation: 0.009, 0.008, 0.002 (the largest is about 0.01)")
def _auc_lead():
    leads = [summary(RULES[pair])["policy_fit"]["val"]["logistic_auc"] - summary(RULES[pair])["policy_fit"]["val"]["entropy_auc"]
             for pair in PAIRS]
    return "ahead of entropy alone by about 0.01", all(lead > 0 for lead in leads) and round(max(leads), 2) == 0.01


@fact("4.3.5", ["4"], "results/runs/<stopping-rule run>/summary.json, policy_fit.gap.label_acceptance_pp",
      "share of accepted labels, training - validation, in pp")
def _label_gap():
    gaps = [summary(RULES[pair])["policy_fit"]["gap"]["label_acceptance_pp"] for pair in PAIRS]
    low, high = sorted(round(gap) for gap in gaps[:2])
    return f"by {low} to {high} percentage points on P1 and P2 and by {round(gaps[2])} on P3", True


@fact("4.3.5", ["4"], "results/runs/<final validation replay>/summary.json, arms",
      "1 - modeled cost of T2-logistic (T2-entropy) / modeled cost of T2-k3")
def _rule_cuts():
    arms = {pair: summary(ARMS_RUN[pair])["arms"] for pair in PAIRS}
    cuts = {name: [pct(cut(arms[pair][name]["modeled_cost_per_token"], arms[pair]["T2-k3"]["modeled_cost_per_token"]), 1)
                   for pair in PAIRS] for name in ("T2-logistic", "T2-entropy")}
    logistic, entropy = cuts["T2-logistic"], cuts["T2-entropy"]
    gaps = [abs(arms[pair]["T2-logistic"]["modeled_cost_per_token"] - arms[pair]["T2-entropy"]["modeled_cost_per_token"])
            for pair in PAIRS]
    return (f"by {logistic[0]} on P1, {logistic[1]} on P2 and {logistic[2]} on P3, and the entropy rule by "
            f"{entropy[0]}, {entropy[1]} and {entropy[2]}"), max(gaps) < 0.005


@fact("4.3.5", ["4"], "results/runs/<stopping-rule run>/summary.json, sweeps.*.chosen.percentile",
      "percentiles kept for the T2 rules")
def _kept():
    chosen = {name: sorted({summary(RULES[pair])["sweeps"][name]["chosen"]["percentile"] for pair in PAIRS})
              for name in ("logistic-t2", "entropy-t2")}
    return (f"lie at the {chosen['logistic-t2'][0]}th or {chosen['logistic-t2'][1]}th percentile for the logistic "
            f"rule and the {chosen['entropy-t2'][0]}th or {chosen['entropy-t2'][1]}th for the entropy rule"), True


@fact("4.3.6", ["4"], f"results/runs/{RULES['P3']}/summary.json, sweeps.entropy-b1-m1",
      "percentile kept for T0 on P3, and the lowest percentile tried")
def _t0_edge():
    sweep = summary(RULES["P3"])["sweeps"]["entropy-b1-m1"]
    lowest = min(point["percentile"] for point in sweep["points"])
    return f"On P3 the kept one is the {sweep['chosen']['percentile']}th percentile, the lowest tried", \
        sweep["chosen"]["percentile"] == lowest


@fact("4.3.6", ["4"], f"results/runs/{ARMS_RUN['P1']}/summary.json, arms",
      "P1: 1 - cost of T2-k3-m1 / cost of T2-k3, and 1 - cost of T2-logistic-m1 / cost of T2-logistic")
def _p1_bridge():
    arms = summary(ARMS_RUN["P1"])["arms"]
    cost = lambda arm: arms[arm]["modeled_cost_per_token"]
    return (f"by {pct(cut(cost('T2-k3-m1'), cost('T2-k3')), 1)} with a fixed draft length of 3 and by "
            f"{pct(cut(cost('T2-logistic-m1'), cost('T2-logistic')), 1)} with the logistic rule"), True


for _pair in PAIRS:
    @fact("4.3.6", ["4"], f"results/runs/{ARMS_RUN[_pair]}/summary.json, cost_ratio and arms.*.generated_tokens",
          f"step ratio and generated tokens of {_pair} in the table note")
    def _note(pair=_pair):
        data = summary(ARMS_RUN[pair])
        tokens = {arm["generated_tokens"] for arm in data["arms"].values()}
        return f"$c = {data['cost_ratio']}$, {count(next(iter(tokens)))} generated tokens", len(tokens) == 1


@fact("4.3.6", ["4"], "results/runs/<final validation replay>/summary.json, arms.*.cache.by_match_length",
      "share of cache hits with a 2-token match, T2-k3-m1 and T2-logistic-m1, range over the pairs")
def _two_token_share():
    shares = {}
    for arm in ("T2-k3-m1", "T2-logistic-m1"):
        values = []
        for pair in PAIRS:
            lengths = summary(ARMS_RUN[pair])["arms"][arm]["cache"]["by_match_length"]
            values.append(lengths["2"]["rounds"] / sum(entry["rounds"] for entry in lengths.values()))
        shares[arm] = span(values).split("–")
    three, eight = shares["T2-k3-m1"], shares["T2-logistic-m1"]
    return (f"Matches of 2 tokens are {three[0]}% to {three[1]}% of the cache hits with 3-token proposals and "
            f"{eight[0]}% to {eight[1]}% with 8"), True


@fact("4.3.7", ["4"], "results/heldout_test_report.json, arms.*.validation and arms.*.test",
      "|test - validation| acceptance of T2 (at most 0.6), B1 test - validation, and validation gain - test gain")
def _drift():
    lora = [abs(held(p)["arms"]["T2-k3"]["test"]["acceptance"] - held(p)["arms"]["T2-k3"]["validation"]["acceptance"])
            for p in PAIRS]
    base = [100 * (held(p)["arms"]["B1-k3"]["test"]["acceptance"] - held(p)["arms"]["B1-k3"]["validation"]["acceptance"])
            for p in PAIRS]
    smaller = [claim(p, "C1", "lora_gain_pp", "validation")["value"] - claim(p, "C1", "lora_gain_pp")["value"] for p in PAIRS]
    return (f"by {min(base):.1f} to {max(base):.1f} points, so LoRA's gain over it is smaller, by "
            f"{min(smaller):.1f} to {max(smaller):.1f} points"), 100 * max(lora) <= 0.6


@fact("4.3.7", ["4"], "results/heldout_test_report.json, gains", "largest |test - validation| LoRA gain on the "
      "shared sources (maths, MBPP, instruction, summarization)")
def _shared_sources():
    worst = max(abs(held(p)["gains"]["test"][part]["T2-k3"]["gain_pp"]["value"] -
                    held(p)["gains"]["validation"][source]["T2-k3"]["gain_pp"]["value"])
                for p in PAIRS for part, source in (("math", "math"), ("code/mbpp", "code"),
                                                    ("instruction", "instruction"), ("summarization", "summarization")))
    return "LoRA's gain is within 1.5 points of its validation value on every pair", worst <= 1.5


@fact("4.3.7", ["4"], "results/heldout_test_report.json, gains.test, P1, T1-k3",
      "test gains of the output adapter on instruction and summarization, P1; both intervals contain 0")
def _t1_p1():
    gains = held("P1")["gains"]["test"]
    instruction, summarization = (gains[task]["T1-k3"]["gain_pp"] for task in ("instruction", "summarization"))
    zero = all(gain["low"] < 0 < gain["high"] for gain in (instruction, summarization))
    return (f"instruction following ({signed(instruction['value'])} points) and summarization "
            f"({signed(summarization['value'])} points)"), zero


@fact("4.3.7", ["4"], "results/heldout_test_report.json, claim C6", "full_method_cut_vs_b1, test then validation")
def _full_cuts():
    test = [pct(claim(p, "C6", "full_method_cut_vs_b1")["value"], 1) for p in PAIRS]
    validation = [pct(claim(p, "C6", "full_method_cut_vs_b1", "validation")["value"], 1) for p in PAIRS]
    return (f"It costs {test[0]} less than the untrained baseline on P1, {test[1]} on P2 and {test[2]} on P3, "
            f"against {validation[0]}, {validation[1]} and {validation[2]} on the validation prompts"), True


@fact("4.3.7", ["4"], "results/heldout_test_report.json, claim C4", "|logistic - entropy| modeled cost on test")
def _rules_level():
    gaps = [abs(claim(p, "C4", "logistic_minus_entropy_cost")["value"]) for p in PAIRS]
    return "their modeled costs stay within 0.005 of each other", max(gaps) < 0.005


@fact("4.3.7", ["4"], "results/heldout_test_report.json, claim C8", "bridge_cut_untrained and bridge_gain_untrained_pp")
def _bridge_untrained():
    cuts = [pct(claim(p, "C8", "bridge_cut_untrained")["value"], 1) for p in PAIRS]
    gains = [claim(p, "C8", "bridge_gain_untrained_pp") for p in PAIRS]
    p3 = gains[2]
    ok = cuts[0] == cuts[1] and p3["low"] < 0 < p3["high"]
    return (f"by {cuts[0]} on P1 and P2 and {cuts[2]} on P3. It raises acceptance on P1 and P2 by "
            f"{min(g['value'] for g in gains[:2]):.1f} to {max(g['value'] for g in gains[:2]):.1f} points"), ok


@fact("4.3.7", ["4"], "results/heldout_test_report.json, arms.B1-k3, P3", "modeled cost of B1 on validation and test")
def _p3_baseline():
    arm = held("P3")["arms"]["B1-k3"]
    return (f"({dec(arm['validation']['modeled_cost'])} target steps per token), is level with it on the test "
            f"prompts ({dec(arm['test']['modeled_cost'])})"), True


@fact("4.3.7", ["4"], "results/heldout_test_report.json, arms.*.test.relative_cost_interval",
      "largest distance from a test relative cost to either end of its interval")
def _cost_intervals():
    reach = max(max(data["test"]["relative_cost"] - data["test"]["relative_cost_interval"]["low"],
                    data["test"]["relative_cost_interval"]["high"] - data["test"]["relative_cost"])
                for p in PAIRS for data in held(p)["arms"].values())
    return f"reach at most {reach:.3f} to either side", True


@fact("4.4", ["4"], "results/heldout_test_report.json, arms (B1-k3, T0-b1-m1-entropy) and claim C1",
      "|acceptance of T0 - acceptance of B1| on test; LoRA's test gains rounded; largest adapter in millions")
def _discussion():
    t0 = [abs(test_arm(p, "T0-b1-m1-entropy")["acceptance"] - test_arm(p, "B1-k3")["acceptance"]) for p in PAIRS]
    gains = [claim(p, "C1", "lora_gain_pp")["value"] for p in PAIRS]
    largest = max(tensor_parameters(RESULTS / f"runs/{TRAIN[p]}/artifacts/t2.safetensors") for p in PAIRS) / 1e6
    return (f"with at most {largest:.1f} million trained parameters, adds {min(gains):.0f} to {max(gains):.0f} points"), \
        100 * max(t0) < 3


@fact("4.4", ["4"], f"results/runs/{ARMS_RUN['P1']}/summary.json, arms.*.tokens_per_round",
      "P1 tokens per target call of B1-k3, T2-k3 and T2-logistic")
def _p1_calls():
    arms = summary(ARMS_RUN["P1"])["arms"]
    values = [dec(arms[arm]["tokens_per_round"]) for arm in ("B1-k3", "T2-k3", "T2-logistic")]
    return f"from {values[0]} to {values[1]}, and the stopping rule to {values[2]}", True


@fact("4.4", ["4"], "results/heldout_test_report.json, gains.test.*.B1-k3.acceptance, P2",
      "acceptance of the untrained drafter per task on test, P2, range")
def _untrained_tasks():
    values = [held("P2")["gains"]["test"][task]["B1-k3"]["acceptance"] for task in TASKS]
    low, high = span(values).split("–")
    return f"at {low}% to {high}% on the test prompts", True


def check_text(thesis, results):
    for spec in FACTS:
        try:
            phrase, ok = spec["phrase"]()
        except (KeyError, ValueError, AttributeError, FileNotFoundError) as error:
            results.add("Text", spec["place"], False, f"cannot compute: {error!r}", spec["place"], spec["source"],
                        spec["how"])
            continue
        missing = [chapter for chapter in spec["chapters"] if plain(phrase) not in thesis.text(chapter)]
        detail = f'"{phrase}"'
        if missing:
            detail += f" not found in {', '.join(missing)}"
        if not ok:
            detail += " (the condition stated with it does not hold)"
        results.add("Text", f"{spec['place']}: {phrase[:70]}", not missing and bool(ok), detail, spec["place"],
                    spec["source"], spec["how"])


# ---------------------------------------------------------------- provenance

def git_has(commit):
    try:
        return subprocess.run(["git", "cat-file", "-e", f"{commit}^{{commit}}"], cwd=ROOT,
                              capture_output=True).returncode == 0
    except FileNotFoundError:
        return None


def check_provenance(results):
    group = "Provenance"
    lock_path = ROOT / "checkpoints_frozen.toml"
    lock = tomllib.loads(lock_path.read_text(encoding="utf-8"))
    lock_hash = sha256(lock_path)

    for pair in PAIRS:
        run = summary(TRAIN[pair])
        for tier in ("t1", "t2"):
            path = RESULTS / f"runs/{TRAIN[pair]}/artifacts/{tier}.safetensors"
            digest = sha256(path)
            same = digest == run["tiers"][tier.upper()]["weights_sha256"] == lock["pairs"][CODE_NAME[pair]][f"{tier}_sha256"]
            results.add(group, f"{pair} {tier.upper()} weights hash to the training run and the lock", same, digest[:16])
        for name, entry in lock["pairs"][CODE_NAME[pair]]["policies"].items():
            digest = sha256(RESULTS / f"runs/{RULES[pair]}/artifacts/policy-{name}.json")
            results.add(group, f"{pair} stopping rule {name} hashes to the lock", digest == entry["sha256"], digest[:16])

    oracle = RESULTS / ORACLE_DIR
    for pair in PAIRS:
        recorded = summary(TRAIN[pair])["provenance"]["oracle_sha256"]
        same = all(sha256(oracle / TARGET[pair] / "train" / f"{name}.jsonl") == digest
                   for name, digest in recorded.items())
        results.add(group, f"{pair} training and validation oracle files hash to the training run", same)
        recorded = summary(TEST[pair])["provenance"]["test_oracle_sha256"]
        same = all(sha256(oracle / TARGET[pair] / "test" / name) == digest for name, digest in recorded.items())
        results.add(group, f"{pair} test oracle files hash to the test run", same)

    stamps = [report()["lock_sha256"]] + [summary(TEST[pair])["lock_sha256"] for pair in PAIRS]
    results.add(group, "the lock file hashes to the value in the report and the 3 test runs",
                all(stamp == lock_hash for stamp in stamps), lock_hash[:16])

    runs = sorted(set(TRAIN.values()) | set(RULES.values()) | set(ARMS_RUN.values()) | set(TEST.values()) | {BRIDGE})
    for run in runs:
        data = summary(run)
        commit = data["provenance"]["git_sha"]
        known = git_has(commit)
        state = "dirty" if data["provenance"].get("git_dirty") else "clean"
        passed = data["verdict"] == "pass" and known is not False
        results.add(group, f"run {run} ({data['pair']}): verdict {data['verdict']}, commit {commit[:7]} ({state})"
                    + (" not in this repository" if known is False else ""), passed)
    for pair in PAIRS:
        data = summary(TEST[pair])
        results.add(group, f"{pair} test run used a clean commit and passed its controls",
                    not data["provenance"]["git_dirty"] and all(c["passed"] for c in data["controls"].values()))

    sys.path.insert(0, str(ROOT / "training"))
    from heldout_report import COUNTS, check_counts, read_arms
    for run in sorted(set(ARMS_RUN.values()) | set(TEST.values())):
        data = summary(run)
        try:
            check_counts(data, read_arms(RESULTS / "runs" / run, data["arms"]))
            results.add(group, f"run {run}: per-prompt counts add up to the totals of every arm", True)
        except ValueError as error:
            results.add(group, f"run {run}: per-prompt counts", False, str(error))

    worst = 0.0
    for run in runs:
        data = summary(run)
        ratio = data.get("cost_ratio") or data.get("job", {}).get("cost_ratio")
        for arm in data.get("arms", {}).values():
            if ratio and "modeled_cost_per_token" in arm:
                model = (arm["rounds"] + ratio * arm["draft_steps"]) / arm["generated_tokens"]
                worst = max(worst, abs(model - arm["modeled_cost_per_token"]))
    results.add(group, "every stored modeled cost equals (rounds + c x drafter steps) / generated tokens",
                worst < 1e-12, f"largest difference {worst:.1e}")
    return COUNTS


# ---------------------------------------------------------------- final evaluation, figures

def same(a, b, path="report"):
    if isinstance(a, dict) and isinstance(b, dict):
        if a.keys() != b.keys():
            return f"{path}: keys differ"
        return next((found for key in a if (found := same(a[key], b[key], f"{path}.{key}"))), None)
    if isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            return f"{path}: lengths differ"
        return next((found for i, (x, y) in enumerate(zip(a, b)) if (found := same(x, y, f"{path}[{i}]"))), None)
    if isinstance(a, float) and isinstance(b, float):
        return None if math.isclose(a, b, rel_tol=1e-9, abs_tol=1e-12) else f"{path}: {a} != {b}"
    return None if a == b else f"{path}: {a!r} != {b!r}"


def check_report(results):
    sys.path.insert(0, str(ROOT / "training"))
    import heldout_report
    with tempfile.TemporaryDirectory() as folder:
        output = Path(folder) / "report.json"
        with contextlib.redirect_stdout(io.StringIO()):
            heldout_report.main([TEST[pair] for pair in PAIRS] + ["--output", str(output)])
        difference = same(json.loads(output.read_text(encoding="utf-8")), report())
    results.add("Final evaluation", "training/heldout_report.py run again reproduces results/heldout_test_report.json",
                difference is None, difference or "")


def svg_text(path):
    return re.findall(r"<text[^>]*>(.*?)</text>", Path(path).read_text(encoding="utf-8"), re.S)


def svg_shape(path):
    text = Path(path).read_text(encoding="utf-8")
    text = re.sub(r"<metadata>.*?</metadata>", "", text, flags=re.S)
    text = re.sub(r'(id|xlink:href|clip-path)="[^"]*"', "", text)
    return re.sub(r"url\(#[^)]*\)", "", text)


def check_figures(results):
    folder = ROOT / "thesis/figures"
    sys.path.insert(0, str(folder))
    import _style
    with tempfile.TemporaryDirectory() as output:
        _style.OUT = Path(output)
        for script in sorted(folder.glob("make_*.py")):
            with contextlib.redirect_stdout(io.StringIO()):
                runpy.run_path(str(script))
            _style.plt.close("all")
        for made in sorted(Path(output).glob("*.svg")):
            printed = folder / made.name
            labels = svg_text(made) == svg_text(printed)
            layout = "identical" if svg_shape(made) == svg_shape(printed) else "same labels, layout differs (fonts)"
            results.add("Figures", f"{made.name} regenerated from the result files", labels,
                        layout if labels else "the text labels differ")


# ---------------------------------------------------------------- manifest

def write_manifest(results):
    lines = ["# Evidence manifest", "",
             "Generated by `uv run python thesis/verify_thesis.py --write-manifest`. Each row is one check of that",
             "script: where the number is printed in the thesis, the result file it is recomputed from, and how.",
             "Paths are relative to the repository root. The thesis's P3 is P4 in the result files.", "",
             "Runs named by their role below (all under `results/runs/`):", "",
             "| Role | P1 | P2 | P3 |", "| --- | --- | --- | --- |"]
    for role, runs in (("training run", TRAIN), ("stopping-rule run", RULES), ("final validation replay", ARMS_RUN),
                       ("test run", TEST)):
        lines.append(f"| {role} | " + " | ".join(f"`{runs[pair]}`" for pair in PAIRS) + " |")
    lines += ["", f"The bridge experiment is `{BRIDGE}` (P2 only), the T4 repeat of the live check `{REPEAT}`.", ""]
    for group in ("Tables", "Text"):
        lines += [f"## {group}", "", "| Where | Check | Source | Derivation |", "| --- | --- | --- | --- |"]
        cell = lambda text: text.replace("|", "\\|")
        for row in results.rows:
            if row["group"] == group:
                name = row["detail"].split('"')[1] if group == "Text" else row["name"]
                lines.append(f"| {row['place']} | {cell(name)} | {cell(row['source'])} | {cell(row['how'])} |")
        lines.append("")
    lines += ["## Other checks", ""]
    lines += [f"- {row['group']}: {row['name']}" for row in results.rows if row["group"] not in ("Tables", "Text")]
    MANIFEST.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"\nWrote {MANIFEST.relative_to(ROOT)}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--write-manifest", action="store_true", help="rewrite thesis/EVIDENCE.md")
    parser.add_argument("--skip-figures", action="store_true", help="leave out the figures (needs matplotlib)")
    args = parser.parse_args(argv)
    with contextlib.suppress(AttributeError, ValueError):
        sys.stdout.reconfigure(encoding="utf-8")
    if not (RESULTS / "heldout_test_report.json").exists():
        sys.exit("results/ is missing: run this from a clone of the repository.")
    thesis, results = Thesis(), Results()
    print("== Tables of Chapter 4, cell by cell")
    check_tables(thesis, results)
    print("\n== Numbers in the text")
    check_text(thesis, results)
    print("\n== Provenance of the result files")
    check_provenance(results)
    print("\n== Final evaluation recomputed")
    check_report(results)
    if not args.skip_figures:
        print("\n== Figures regenerated")
        check_figures(results)
    total = len(results.rows)
    print(f"\n{total - results.failed} of {total} checks passed.")
    if args.write_manifest:
        write_manifest(results)
    return 1 if results.failed else 0


if __name__ == "__main__":
    sys.exit(main())
