"""Solve the graph emitted by Lean and build a self-contained board."""

from collections import Counter
from functools import cache
import json
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BOOK = HERE / "lantern.book"
CONTRACT = HERE / "lantern.steps"


def require(test, message):
    if not test:
        raise ValueError(message)


def solve(graph):
    """Backward induction for a finite, acyclic, two-player game."""
    active = set()

    @cache
    def visit(i):
        require(i not in active, "cycle in game graph")
        active.add(i)
        row = graph[i]
        if row["winner"]:
            winner, distance, paths = row["winner"], 0, Counter({row["winner"]: 1})
        else:
            children = [visit(j) for _, j in row["edges"]]
            wins = [d for player, d, _ in children if player == row["turn"]]
            winner = row["turn"] if wins else children[0][0]
            distance = 1 + (min(wins) if wins else max(d for _, d, _ in children))
            paths = sum((p for _, _, p in children), Counter())
        row.update(best=winner, distance=distance)
        active.remove(i)
        return winner, distance, paths

    result = visit(0)
    require(visit.cache_info().currsize == len(graph), "unreachable position")
    return result


def verify(graph):
    """Independent board specification. Only the Lean output supplies playable edges."""
    letters = "ABCDEFGHIJKL"
    bridges = "AB BC CD EF FG GH JK KL AE CG DH EI GK".split()
    arrows = "FB LH FJ JI AF CH EJ GL".split()
    routes = bridges + [s[::-1] for s in bridges] + arrows
    index = {}
    for i, node in enumerate(graph):
        state = node["state"]
        lit, = (x for k, (x,) in state if k == "lantern")
        dark = frozenset(x for k, (x,) in state if k == "dark")
        actor = "Moon" if len(dark) % 2 else "Sun"
        require(lit in letters and lit not in dark and dark <= set(letters), "bad square")
        require(actor == node["turn"] and (lit, dark) not in index, "bad turn or duplicate state")
        index[lit, dark] = i
    require(index["F", frozenset()] == 0, "wrong start")
    for (lit, dark), i in index.items():
        node = graph[i]
        expected = {b: index[b, dark | {lit}] for a, b in routes if a == lit and b not in dark}
        require(sorted(expected.items()) == sorted(map(tuple, node["edges"])), f"bad move at {i}")
        winner = None if expected else ("Moon" if node["turn"] == "Sun" else "Sun")
        require(node["winner"] == winner, f"bad terminal at {i}")
    winner, distance, paths = solve(graph)
    starts = [m for m, j in graph[0]["edges"] if graph[j]["best"] == winner]
    require((winner, starts, paths) == ("Sun", ["J"], {"Sun": 37, "Moon": 41}), "strategy changed")
    print(f"{len(graph)} positions, {sum(len(n['edges']) for n in graph)} moves, "
          f"{sum(bool(n['winner']) for n in graph)} terminals, {sum(paths.values())} plays, "
          f"{winner} in {distance} with best play")
    return dict(bridges=bridges, arrows=arrows, letters=letters)


def check_boundaries(folder):
    """Probe runner errors with books that still pass ordinary rule checking."""
    original = BOOK.read_text()
    cases = [
        ('"next dark" for', '"other dark" for', "missing or incompatible result"),
        ('if "turn" and "reachable"', 'if "opponents" and "reachable"', "out of turn"),
        ('"move" equals "square"', '"move" differs from "square"', "Require exactly one"),
        ('and not "can play" using', 'and "can play" using', "premature terminal"),
        ('if "reachable" and "lantern"', 'if "route" and "lantern"', "update for illegal choice"),
    ]
    for old, new, reason in cases:
        bad = original.replace(old, new)
        if reason == "out of turn":
            bad = bad.replace('under "Take a turn"', 'under "Take a turn" for some "rival"')
        if reason == "update for illegal choice":
            bad += 'Yes "dark" for "B"\n'
        book = folder / "invalid.book"
        book.write_text(bad)
        run = subprocess.run(["lake", "env", "lean", "--run", HERE / "Explore.lean", book, CONTRACT,
                              folder / "invalid.json"], cwd=ROOT, text=True, capture_output=True)
        require(run.returncode and reason in run.stdout + run.stderr,
                f"Expected {reason}. {run.stdout} {run.stderr}")
    print(f"{len(cases)} inconsistent games rejected")


def build(output):
    subprocess.run(["lake", "build", "Law.AuditReport", "Law.Steps"], cwd=ROOT, check=True)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "graph.json"
        subprocess.run(["lake", "env", "lean", "--run", HERE / "Explore.lean", BOOK, CONTRACT, path],
                       cwd=ROOT, check=True)
        graph = json.loads(path.read_text())
        if output is None:
            check_boundaries(Path(tmp))
    board = verify(graph)
    if output:
        data = dict(board=board, graph=graph, source=BOOK.read_text())
        payload = json.dumps(data, separators=(",", ":")).replace("<", r"\u003c")
        output.write_text((HERE / "board.html").read_text().replace("/*GAME*/", payload))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: python3 experiments/turns/build.py OUTPUT.html | --check")
    build(None if sys.argv[1] == "--check" else Path(sys.argv[1]))
