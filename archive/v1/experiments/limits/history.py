"""Which facts about past turns may the engine discard?

Reference semantics enumerate complete prefixes. The candidate machine receives
only its current square and four counters. Both offer an optional claim on
visits three and four. The fifth visit ends the run before any further choice.
This four-square example isolates repetition. It does not implement chess.
"""

from collections import defaultdict

SQUARES = "ABCD"


def options(path):
    """Full history oracle. A and C belong to Sun, B and D to Moon."""
    n = path.count(path[-1])
    if n == 5:
        return ()
    moves = ("B", "D") if path[-1] in "AC" else ("A", "C")
    return moves + (("claim",) if n in (3, 4) else ())


def step(square, counts):
    """Independent small-state implementation. Move to either neighbor."""
    here = SQUARES.index(square)
    if counts[here] >= 5:
        return {}
    moves = {}
    for delta in (-1, 1):
        dst = (here + delta) % 4
        updated = list(counts)
        updated[dst] += 1
        moves[SQUARES[dst]] = (SQUARES[dst], tuple(updated))
    if counts[here] >= 3:
        moves["claim"] = None
    return moves


def check(condition, message):
    if not condition:
        raise ValueError(message)


def run():
    # Intern complete future trees, including action names and terminal cause.
    # Equal trees give the same result for every possible continuation.
    trees = {}
    groups = {name: defaultdict(set) for name in ("board", "here", "all")}
    prefixes = claims = automatic = 0

    def visit(path, state):
        nonlocal prefixes, claims, automatic
        prefixes += 1
        square, counts = state
        check(square == path[-1] and counts == tuple(map(path.count, SQUARES)), path)
        choices = options(path)
        next_states = step(*state)
        check(set(choices) == next_states.keys(), path)
        futures = []
        if not choices:
            automatic += 1
        for move in choices:
            if move == "claim":
                claims += 1
                check(next_states[move] is None, path)
                child = "claimed draw"
            else:
                child = visit(path + move, next_states[move])
            futures.append((move, child))
        shape = (square, tuple(futures) or "automatic draw")
        future = trees.setdefault(shape, len(trees))
        for method, key in (("board", square), ("here", (square, path.count(square))), ("all", state)):
            groups[method][key].add(future)
        return future

    visit("A", ("A", (1, 0, 0, 0)))
    print(f"Repetition · {prefixes} prefixes, {claims} optional claims, {automatic} automatic ends")
    for method, keys in groups.items():
        bad = sum(len(group) > 1 for group in keys.values())
        print(f"{method:5}  {len(keys):4} keys, {bad:3} merging different futures")
        check((bad == 0) == (method == "all"), method)

    # Equal time, turn, current position, current count and immediate choices.
    # On returning to B only the first history allows a claim.
    x, y = "ABABA", "ADADA"
    check(options(x) == options(y) and x.count("A") == y.count("A") == 3, "pair")
    check("claim" in options(x + "B") and "claim" not in options(y + "B"), "extension")
    check((prefixes, claims, automatic, len(trees)) == (24091, 11268, 12046, 240), "fixture changed")
    print(f"{len(trees)} distinct futures. {x} and {y} diverge after B.")


if __name__ == "__main__":
    run()
