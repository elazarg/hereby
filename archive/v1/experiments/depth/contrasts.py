"""Finite contrasts. Python specifies the target and the observation map.
Lean receives only distinct records, with no answers or hidden world IDs."""
from collections import Counter, defaultdict
from itertools import product, permutations
from pathlib import Path
import json
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CORPUS = ROOT / "trials/23"


def template(path):
    return (CORPUS / (path + ".book")).read_text().split("\n\nReading ")[0]


def edit(text, *pairs):
    for old, new in pairs:
        if text.count(old) != 1:
            raise ValueError(f"expected one occurrence of {old!r}")
        text = text.replace(old, new)
    return text


def fact(name, *args):
    return f'Yes "{name}" for ' + ", ".join(f'"{x}"' for x in args)


def selected(values, mask):
    return [x for i, x in enumerate(values) if mask & (1 << i)]


def coded_pair(spinner):
    """Two sets of five IDs. Ask if their intersection is nonempty."""
    if spinner:
        path = "fiction-tales/name-bargain"
        base = edit(template(path),
                    ('fixed "promised"', 'varying "promised"'),
                    ('fixed "performed"', 'varying "performed"'),
                    ('Yes "promised" for "Queen", "Spinner"\nYes "performed" for "Spinner"\n', ''))
        names = ("promised", "performed")
        parties = [("Queen", "Spinner"), ("Spinner",)]
        constant = []
        target = ["promise covers", "Queen", "Spinner", "First"]
        clause, role = "First child under the bargain", "bargain"
    else:
        path = "games/chess"
        base = template(path)
        names = ("touches", "intends move or capture")
        parties = [("B", "G"), ("B", "G")]
        constant = [fact("offered", "A", "G", "t1")]
        target = ["offer open", "A", "G"]
        clause, role = "Rejection by conduct", "occasion"
    ids = list("12345")
    heading = f'under "{clause}"' + ('' if spinner else ' for some "rival"')
    rich = edit(base, ("\n\nFindings", f'\n  "{role}" from "ids"\n\nFindings'),
                ('Evidence\n', 'Evidence\nDomain "ids" contains "1", "2", "3", "4", "5"\n'),
                (heading, heading + (' for some ' if spinner else ', ') + f'"{role}"'))
    for name in names:
        line, = [s for s in rich.splitlines() if s.startswith(f'  varying "{name}" for')]
        rich = edit(rich, (line, line + f', "{role}"'))
    worlds = []
    for masks in product(range(32), repeat=2):
        coarse = constant + [fact(n, *p) for n, p, m in zip(names, parties, masks) if m]
        exact = constant + [fact(n, *p, i) for n, p, m in zip(names, parties, masks)
                            for i in selected(ids, m)]
        match = bool(masks[0] & masks[1])
        worlds.append(([selected(ids, m) for m in masks], match == spinner, coarse, exact))
    return path, target, worlds, [("summary", base), ("shared ID", rich)]


def attendance():
    path = "traditions/ex-parte"
    base = template(path)
    timed = edit(base,
        ('\n\nFindings', '\n  "enter" from "ticks"\n  "exit" from "ticks"\n\nFindings'),
        ('  varying "arrived" for "party", "suit"\n  varying "left" for "party", "suit"',
         '  varying "entered" for "party", "suit", "enter"\n  varying "left" for "party", "suit", "exit"'),
        ('Complete "arrived"', 'Complete "entered"'),
        ('Evidence\n', 'Evidence\nDomain "ticks" contains "1", "2", "3", "4"\n' +
         ''.join(f'At {t} in "ticks" place "{t}"\n' for t in range(1, 5))),
        ('  "present" for "party", "suit"\n    under "Arrived and still here" if "arrived" and not "left"',
         '''  "arrived" for "party", "suit"
    under "At least one entry" for some "enter" if "entered"
  "ended" for "party", "suit", "enter"
    under "Later departure" for some "exit" if "entered" and "left" and "enter" precedes "exit"
  "present" for "party", "suit"
    under "Open visit" for some "enter" if "entered" and not "ended"'''))
    worlds = []
    for a, b in product(range(16), repeat=2):
        trace = [f"{m:04b}" for m in (a, b)]
        coarse, exact = set(), []
        for party, bits in zip(["Ada", "Dan"], trace):
            for t, (x, y) in enumerate(zip("0"+bits, bits), 1):
                if x == y:
                    continue
                coarse.add(fact("arrived" if y == "1" else "left", party, "X"))
                exact.append(fact("entered" if y == "1" else "left", party, "X", t))
        worlds.append((trace, bool(a & 1 and not b & 1), sorted(coarse), exact))
    return path, ["[must not →] hear", "Jo", "Ada", "X"], worlds, [("ever", base), ("dated", timed)]


def clocks():
    path = "emea/rw-notification"
    base = template(path)
    first = edit(base, ('\n\nIn each reading', '\nIn "became aware" keep earliest "knowledge" per "sender", "incident"\n\nIn each reading'))
    times = [1, 4, 49, 50, 52]
    worlds = []
    for m, t in product(range(1, 32), times):
        aware = selected(times, m)
        record = [fact("became aware", "Host", "Leak", f"h{x}") for x in aware]
        record.append(f'Yes "Host" did "notify" towards "Store" concerning "Leak" at "h{t}"')
        worlds.append(([aware, t], 0 <= t-min(aware) <= 48, record, record))
    return path, ["timely notice", "Host", "Store", "Leak"], worlds, [("any time", base), ("first time", first)]


def cache():
    path = "standards/cache"
    base = template(path)
    measured = edit(base, ('\n\nFindings', '\n  "age" from "minutes"\n  "lifetime" from "minutes"\n\nFindings'),
        ('  varying "stale" for "response"', '''  varying "age measured" for "response", "age"
  varying "fresh for" for "response", "lifetime"'''),
        ('In each reading\n', '''In each reading
  "stale" for "response"
    under "At expiry" for some "age", "lifetime" if "age measured" and "fresh for" and "age" equals "lifetime"
    under "After expiry" for some "age", "lifetime" if "age measured" and "fresh for" and "lifetime" is less than "age"
'''),
        ('Complete "stale"', 'Complete "age measured"\nComplete "fresh for"'),
        ('Evidence\n', 'Evidence\nDomain "minutes" contains "0", "1", "2", "3", "4", "5", "6", "7"\n'))
    worlds = []
    for age, ttl, validated, mandatory in product(range(8), range(8), range(2), range(2)):
        visible = [fact("requires revalidation", "A")] * mandatory + [fact("validated", "A")] * validated
        supplied = visible + [fact("stale", "A")] * (age >= ttl)
        raw = visible + [fact("age measured", "A", age), fact("fresh for", "A", ttl)]
        worlds.append(([age, ttl, validated, mandatory], bool(mandatory and not validated and age >= ttl),
                       supplied, visible, raw))
    return path, ["[must not] reuse", "Edge", "A"], worlds, [
        ("supplied stale", base), ("withheld", base), ("measured", measured)]


def charges():
    path = "pacific/finder"
    base = template(path)
    worlds = []
    for value in range(1, 25):
        for fee in range(1 + (2 * value)//3):
            raw = [fact("commonly traded", "tea"), fact("owner unlocatable with reasonable diligence", "Asha", "tea")]
            threshold = 3*fee == 2*value
            supplied = raw + [fact("lawful charges equal two thirds of value", "Asha", "tea")] * threshold
            worlds.append(([value, fee], threshold, supplied, raw))
    return path, ["[may] sell", "Asha", "tea"], worlds, [("supplied ratio", base), ("withheld", base)]


def ballot():
    path = "pacific/ballot"
    worlds = []
    for votes in permutations([20, 29, 30, 35, 45, 50, 51], 3):
        record = [fact("received", "P", p, k) for p, k in zip(["Ada", "Bora", "Cem"], votes)]
        worlds.append((list(votes), 2*votes[0] > sum(votes), record))
    return path, ["elected outright", "P", "Ada"], worlds, [("fixed half", template(path))]


def wages():
    path = "traditions/wages"
    base = template(path)
    changed = edit(base, (' and "employer" differs from "alternate"', ''))
    people = ["Jo", "Ada", "Ben"]
    worlds = []
    for m, n in product(range(8), repeat=2):
        refs, accepts = selected(people, m), selected(people, n)
        record = [fact("full", "harvest", "day"), fact("observed", "dawn"),
                  fact("demanded", "Dan", "harvest"), fact("money", "Jo", "harvest")]
        record += [fact("referred", "Jo", "Dan", "harvest", p) for p in refs]
        record += [fact("accepted", p, "Dan", "harvest") for p in accepts]
        worlds.append(([refs, accepts], not (set(refs) & set(accepts) - {"Jo"}), record, record))
    return path, ["violation", "Jo", "Dan", "harvest", "dawn"], worlds, [
        ("authored", base), ("inequality deleted", changed)]


def witnesses():
    path = "emea/ew-witnesses"
    worlds = []
    names = ["Wren", "Kai", "Jem"]
    for x, y, z in product(range(8), repeat=3):
        record = [fact("testator signs", "Elm", "event A"), fact("testator acknowledges", "Elm", "event B")]
        for event, m in [("event A", x), ("event B", y)]:
            record += [fact("present at act", "Elm", name, event) for name in selected(names, m)]
        record += [fact("attests and signs before testator", "Elm", name) for name in selected(names, z)]
        worlds.append(([x, y, z], max((x & z).bit_count(), (y & z).bit_count()) >= 2, record))
    return path, ["witness formalities met", "Elm"], worlds, [("authored", template(path))]


def robots():
    path = "fiction-robots/three-laws"
    base = template(path)
    worlds = []
    for a, b, c, d, e, f in product(range(4), range(4), range(4), range(4), range(2), range(2)):
        facts = [[fact(name, "R", "X", p) for p in selected(["A", "B"], m)] for name, m in zip(
            ["human harmed by act", "human harmed by omission", "orders action", "orders inaction"], [a, b, c, d])]
        other = facts[2]+facts[3]+[fact("act destroys robot", "R", "X")]*e+[fact("inaction destroys robot", "R", "X")]*f
        # First rank having any demand wins. At the survival rank both
        # alternatives can be equally bad, which creates no preference.
        clash = bool(a and b) if a or b else bool(c and d)
        worlds.append(([a, b, c, d, e, f], clash, facts[0]+facts[1]+other, other))
    return path, ["incompatible directives", "R", "X"], worlds, [("supplied harm", base), ("withheld", base)]


def grids():
    return [coded_pair(False), coded_pair(True), attendance(), clocks(),
            cache(), charges(), ballot(), wages(), witnesses(), robots()]


def run(lean):
    jobs = []
    with tempfile.TemporaryDirectory() as tmp:
        for path, target, worlds, variants in grids():
            for variant, (label, header) in enumerate(variants):
                groups = defaultdict(list)
                for description, expected, *records in worlds:
                    groups[tuple(sorted(records[variant]))].append((description, expected))
                file = Path(tmp) / f"probe{len(jobs)}.book"
                body = [header] + ["\n".join([f'Reading "{i}"', *record]) for i, record in enumerate(groups)]
                file.write_text("\n\n".join(body) + "\n")
                jobs.append((file, path, label, target, groups))
        result = subprocess.run([lean, "--run", CORPUS / "Run.lean", *(j[0] for j in jobs)],
                                text=True, capture_output=True, check=True)
    results = []
    for (_, path, label, target, groups), line in zip(jobs, result.stdout.splitlines(), strict=True):
        response = json.loads(line)
        if "error" in response or response["recovery"] is not None:
            raise ValueError((path, label, response.get("error", response.get("recovery"))))
        if len(response["rows"]) != len(groups):
            raise ValueError("missing readings")
        counts = Counter()
        samples = {}
        for i, (record, instances) in enumerate(groups.items()):
            actual = any(h[1:] == target for h in response["rows"][str(i)])
            positive = sum(outcome for _, outcome in instances)
            counts["records"] += 1
            counts["worlds"] += len(instances)
            counts["positives"] += positive
            minority = min(positive, len(instances)-positive)
            counts["minimum_errors"] += minority
            counts["mixed_records"] += int(minority > 0)
            counts["ambiguous_worlds"] += len(instances) if minority else 0
            if minority and "collision" not in samples:
                samples["collision"] = dict(record=record, yes=next(d for d, v in instances if v),
                                            no=next(d for d, v in instances if not v))
            for description, expected in instances:
                if actual != expected:
                    counts["false_positive" if actual else "false_negative"] += 1
                    samples.setdefault("miss", dict(world=description, record=record, actual=actual))
        errors = counts["false_positive"] + counts["false_negative"]
        if errors < counts["minimum_errors"]:
            raise AssertionError("inconsistent scoring")
        results.append(dict(book=path, variant=label, target=target, counts=dict(counts, errors=errors), samples=samples))
    return results


if __name__ == "__main__":
    print(json.dumps(run("lean"), ensure_ascii=False, indent=2))
