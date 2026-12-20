"""Compare the finite protocol tables to a separate GDL-III interpreter.

Only the table is used to generate rules. Traverse all plays independently,
checking the entire set of prefixes against Lean, including the empty one.
"""
from collections import Counter
from itertools import product
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

from gdl_problog import File_Format, GDLIIIEngine
from problog.logic import Term, Var


def rules(machine):
    """Ground GDL-II dynamics, plus GDL-III probes for position knowledge.

    The fixtures use plain alphanumeric names. Prefix each sort separately.
    Keep outcomes as predicates. A constant score gives players no preferences.
    """
    for role, _ in machine["initial"]["menus"]:
        yield f"(role r{role})"
        yield f"(goal r{role} 0)"
    yield f'(init (at p{machine["initial"]["name"]}))'
    for p in machine["positions"]:
        current = f'(true (at p{p["name"]}))'
        if p["terminal"]:
            yield f"(<= (terminal) {current})"
        for result in p["outcomes"]:
            yield f"(<= (outcome o{result}) {current})"
        for role, menu in p["menus"]:
            for move in menu:
                yield f"(<= (legal r{role} a{move}) {current})"
    for e in machine["edges"]:
        moves = " ".join(f"(does r{r} a{a})" for r, a in e["joint"])
        body = f'(true (at p{e["source"]})) {moves}'
        yield f'(<= (next (at p{e["target"]["name"]})) {body})'
        for r, signals in e["signals"]:
            for s in signals:
                yield f"(<= (sees r{r} s{s}) {body})"
    yield "(<= (place ?p) (true (at ?p)))"
    yield "(<= (informed ?r) (role ?r) (knows ?r (place ?p)))"
    yield "(<= (public) (knows (place ?p)))"


def histories(game, depth=0):
    # The pinned interpreter exposes a player's beliefs via its public API.
    # Use its actual node for the hidden position, signals and derived facts.
    rep = game._gdl_rep
    node = rep._cur_node
    roles = sorted(game.player_names, key=game.player_to_id)
    menus = game.get_legal_moves()

    def facts(name):
        return {str(t.args[0]) for t in rep._ask(node.db, Term(name, Var("X")))}

    informed = facts("informed")
    yield dict(
        state=set(map(str, node.state)),
        terminal=game.is_terminal(),
        outcomes=facts("outcome"),
        menus={r: set(map(str, moves)) for r, moves in menus.items()},
        views={r: [(str(a), set(map(str, seen))) for a, seen in view]
               for r, view in zip(roles, node.hist, strict=True)},
        known={r for r in roles if str(game.player_to_id(r)) in informed},
        common=rep._holds(node.db, Term("public")),
    )
    if not game.is_terminal():
        if depth >= 3 or any(not moves for moves in menus.values()):
            raise ValueError("expected a live joint move and termination within three moves")
        for moves in product(*(menus[r] for r in roles)):
            game.set_actions(dict(zip(roles, moves)))
            game.update_step()
            yield from histories(game, depth + 1)
            game.undo_step()


def expected(h):
    p = h["position"]
    return dict(
        state={f'at(p{p["name"]})'}, terminal=p["terminal"],
        outcomes={"o" + q for q in p["outcomes"]},
        menus={"r" + r: {"a" + a for a in menu} for r, menu in p["menus"]},
        views={"r" + r: [("a" + a, {"s" + s for s in seen}) for a, seen in view]
               for r, view in h["views"]},
        known={"r" + r for r in h["known"]}, common=h["common"],
    )


def index(rows):
    by_play = {}
    for row in rows:
        key = tuple((r, tuple(a for a, _ in view)) for r, view in sorted(row["views"].items()))
        if key in by_play:
            raise ValueError(f"repeated play {key}")
        by_play[key] = row
    return by_play


def compare(case, path):
    path.write_text("\n".join(rules(case["machine"])) + "\n")
    game = GDLIIIEngine(str(path), File_Format.PREFIX)
    actual = index(histories(game))
    reference = index(map(expected, case["histories"]))
    for key in actual.keys() | reference.keys():
        if actual.get(key) != reference.get(key):
            raise ValueError(f'{case["book"]} {case["disabled"]} {key}\n'
                             f'GDL {actual.get(key)}\nLean {reference.get(key)}')
    return len(actual)


def check(cases):
    # A count alone would accept six copies of the same two editions.
    inventory = Counter((c["book"], tuple(sorted(c["disabled"])), len(c["histories"]))
                        for c in cases)
    if inventory != Counter([
        ("receipt", (), 17), ("receipt", ("Name the desk",), 17),
        ("hearing", (), 5), ("hearing", ("Closing notice",), 5),
        ("hearing", ("Grant notice",), 5), ("hearing", ("Closing notice", "Grant notice"), 5),
    ]):
        raise ValueError(f"unexpected editions or prefix counts {inventory}")
    with TemporaryDirectory() as scratch:
        total = sum(compare(case, Path(scratch) / "game.gdliii") for case in cases)
    print(f"GDL-III agreement across {len(cases)} editions and {total} prefixes.")


if __name__ == "__main__":
    check(json.loads(Path(sys.argv[1]).read_text()))
