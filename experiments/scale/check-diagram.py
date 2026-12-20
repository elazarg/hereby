"""Replay portable diagrams against the reference truth tables, including grounds."""
import json
from itertools import product
from pathlib import Path
from subprocess import check_output

ROOT = Path(__file__).resolve().parents[2]


def check(book, target, flag, name, extra=()):
    args = [f"books/{book}.law", target]
    diagram = json.loads(check_output(["bash", "experiments/scale/check.sh", "--backend",
                                       "diagram", *args, flag, name, "--json"], cwd=ROOT))
    # why reports grounds before quantification. Project its admitted rows here.
    hidden = [{"finding": name}] if flag in ("--all", "--some") else []
    pins = [] if hidden else [flag, name]
    ref = json.loads(check_output([".lake/build/bin/law", "why", *args, *pins, "--json"], cwd=ROOT))
    assert diagram["format"] == "law.diagram/0" and diagram["target"] == ref["target"]
    for option in ("all", "some", "vary", "without"):
        assert diagram[option] == ([name] if flag == "--" + option else [])
    params = diagram["parameters"] + hidden
    expected = ref["parameters"] + [{"finding": key} for key in extra]
    assert len(params) == len(expected) and all(params.count(p) == 1 for p in expected), params

    def tree(t, bits):
        while isinstance(t, dict):
            key = {k: v for k, v in t.items() if k not in ("no", "yes")}
            t = t["yes" if bits[params.index(key)] else "no"]
        return t

    def ports(d, field):
        result = {target: d[field]}
        for g in d["grounds"]:
            name = (g["label"], tuple(map(tuple, g["witnesses"])))
            assert name not in result
            result[name] = g[field]
        return result

    roots, trees = ports(diagram, "answer"), ports(ref, "condition")
    assert roots.keys() == trees.keys()
    nodes = diagram["nodes"]
    width = len(diagram["parameters"])
    used = set()
    for i, (level, low, high) in enumerate(nodes):
        assert type(level) is int and 0 <= level < width and low != high
        for child in (low, high):
            assert type(child) is int and 0 <= child < 2 * (i + 1)
            if child >= 2:
                used.add(child // 2 - 1)
                assert nodes[child // 2 - 1][0] > level
    for root in [diagram["domain"], *roots.values()]:
        assert type(root) is int and 0 <= root < 2 * (len(nodes) + 1)
        if root >= 2:
            used.add(root // 2 - 1)
    assert used == set(range(len(nodes))), "unused construction nodes"

    quantify = any if flag == "--some" else all
    for setting in product((False, True), repeat=width):
        values = [False, True]
        for level, low, high in nodes:
            bit = values[high if setting[level] else low]
            values.extend([bit, not bit])
        rows = [setting + rest for rest in product((False, True), repeat=len(hidden))
                if tree(ref["domain"], setting + rest)]
        assert values[diagram["domain"]] == bool(rows), (args, flag, setting)
        if rows:
            for key, root in roots.items():
                want = quantify(tree(trees[key], r) for r in rows)
                assert values[root] == want, (args, flag, setting, key)


if __name__ == "__main__":
    check("dispatch", "needed()", "--some", "north")
    check("market", "covered()", "--all", "pass")
    check("mandate", "review(Wed)", "--vary", "Route A")
    # The full schedule retains a finding even when a particular answer ignores it.
    check("mandate", "review(Thu)", "--without", "Route A", extra=("reinstated",))
    print("Portable diagrams agree on scope, answers and grounds under every retained setting.")
