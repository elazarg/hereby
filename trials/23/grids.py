"""Post-authorship differential checks. Exhaust these finite factors only."""
from itertools import product
from pathlib import Path
from tempfile import TemporaryDirectory
from check import HERE, assess, execute, metadata, require, verify


def subsets(xs):
    for bits in product([False, True], repeat=len(xs)):
        yield {x for x, present in zip(xs, bits) if present}


def witnesses():
    # Two audiences and one set of people who completed their own acts.
    people = ["Wren", "Kai", "Jem"]
    for a, b, signed in product(subsets(people), repeat=3):
        facts = [("testator signs", "Elm", "event A"),
                 ("testator acknowledges", "Elm", "event B")]
        for who in people:
            if who in a:
                facts.append(("present at act", "Elm", who, "event A"))
            if who in b:
                facts.append(("present at act", "Elm", who, "event B"))
            if who in signed:
                facts.append(("attests and signs before testator", "Elm", who))
        ok = max(len(a & signed), len(b & signed)) >= 2
        yield facts, [["witness formalities met", "Elm"]] if ok else []


def inheritance():
    for alive in subsets(["Ezra", "Ari", "Ben", "Leah", "Gad", "Ora", "Ruth", "Eli"]):
        # First living person in each line of this particular pedigree.
        def first(*line):
            return [p for p in line if p in alive][:1]
        heirs = (first("Ari", "Gad", "Ora") + first("Ben", "Ruth")
                 or first("Leah", "Eli") or first("Ezra"))
        yield [("alive", p) for p in sorted(alive)], [["inherits", "David", p] for p in heirs]


def arbitrate():
    votes = [("member approves", p, "Date") for p in ["Chair", "Lina", "Khalid"]]
    letters = [("written authorization", p, "Date") for p in ["Firm", "Vendor"]]
    veto = ("contrary agreement", "Date")
    for given in subsets(votes + letters + [veto]):
        ok = (set(votes) <= given or set(letters) <= given) and veto not in given
        yield sorted(given), [["[may] issue decision", "Chair", "Date"]] if ok else []


def orders():
    ranks = [("descendant", 1), ("parent", 2), ("sibling", 2),
             ("sibling descendant", 2), ("other ascendant", 3),
             ("other collateral", 4), ("successible spouse", 0)]
    for given in subsets([name for name, _ in ranks]):
        best = min((rank for name, rank in ranks if name in given), default=0)
        facts = [(name, "Estate", who) for (name, _), who in
                 zip(ranks, ["Jo", "Lou", "Jules", "Ida", "Ray", "Flo", "Pat"]) if name in given]
        yield facts, [["first occupied order", "Estate", str(best)]] if best else []


def robots():
    facts = [("human harmed by omission", "R", "X", "A"), ("human harmed by act", "R", "X", "B"),
             ("orders action", "R", "X", "A"), ("orders inaction", "R", "X", "B"),
             ("inaction destroys robot", "R", "X"), ("act destroys robot", "R", "X")]
    for bits in product([False, True], repeat=6):
        # Take the first decisive tier. Destruction by both moves gives no survival preference.
        tiers = [bits[:2], bits[2:4], bits[4:] if bits[4] != bits[5] else (False, False)]
        go, stop = next((tier for tier in tiers if any(tier)), (False, False))
        answer = [("must", go), ("must not", stop)]
        rows = [[f"[{kind}] intervene", "R", "X"] for kind, applies in answer if applies]
        if go and stop:
            rows.append(["incompatible directives", "R", "X"])
        yield [f for f, on in zip(facts, bits) if on], rows


def chess():
    for player, timely, withdrawn, reply in product("AB", [False, True], [False, True], range(8)):
        other = "B" if player == "A" else "A"
        touch = ("touches", other, "G")
        intent = ("intends move or capture", other, "G")
        replies = [[], [("accepts", other, "G")], [("declines orally", other, "G")],
                   [touch, intent], [touch], [("game otherwise ended", "G")],
                   [("accepts", other, "H")], [("declines orally", other, "H")]]
        facts = [("moved", player, "G", "t1"), ("offered", player, "G", "t2" if timely else "t3"),
                 ("pressed", player, "G", "t3" if timely else "t2")]
        if withdrawn:
            facts.append(("tries withdrawal", player, "G"))
        rows = [["timing proper", player, "G"]] if timely else []
        if reply in (0, 4, 6, 7):
            rows.append(["offer open", player, "G"])
        yield facts + replies[reply], rows


GRIDS = {"emea/ew-witnesses": (witnesses, 512), "traditions/inheritance": (inheritance, 256),
         "emea/fr-orders": (orders, 128), "emea/sa-arbitration": (arbitrate, 64),
         "fiction-robots/three-laws": (robots, 64), "games/chess": (chess, 64)}


def main():
    verify(HERE / "language.sha256")
    jobs = {}
    with TemporaryDirectory() as tmp:
        for unit, (generator, size) in GRIDS.items():
            text = (HERE / (unit + ".book")).read_text()
            prefix, _ = text.split('\n\nReading "', 1)
            spec = metadata(HERE / (unit + ".json"))
            cases = {}
            sections = [prefix]
            for i, (facts, expected) in enumerate(generator()):
                name = f"Grid {i}"
                cases[name] = expected
                lines = [f'Reading "{name}"']
                for pred, *args in facts:
                    lines.append(f'Yes "{pred}" for ' + ", ".join(f'"{a}"' for a in args))
                sections.append("\n".join(lines))
            require(len(cases) == size, "incomplete grid")
            target = Path(tmp) / (unit.replace("/", "-") + ".book")
            target.write_text("\n\n".join(sections) + "\n")
            jobs[target] = (unit, dict(spec, cases=cases))
        runs = execute(list(jobs))
    for (unit, spec), run in zip(jobs.values(), runs, strict=True):
        issues = assess(spec, run)
        require(not issues, f"{unit} {issues[:3]}")
        print(unit, len(spec["cases"]), "cases agree")


if __name__ == "__main__":
    main()
