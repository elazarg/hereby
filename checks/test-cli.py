"""Check exit status and output channels, optionally against a previous build."""
import argparse
import itertools
import json
import shlex
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# First column is the expected exit code. Keep cases independent of the host.
MATRIX = """\
0 check books/market.law
0 check books/dispatch.law
0 source books/market.law
0 types books/market.law
0 audit books/market.law --json
0 run books/market.law
0 explore books/market.law
0 plan books/inquiry.law correct district
0 reports books/inquiry.law correct east west district
0 inquire books/inquiry.law correct east west district --json
0 possible books/dispatch.law --json
0 ask books/market.law 'covered()'
0 ask books/market.law 'covered()' --all pass --full-json
0 ask books/dispatch.law 'needed()' --json
0 ask books/dispatch.law 'needed()' --full-json
0 why books/mandate.law 'review(Thu)' --json
0 why books/market.law 'covered()'
0 value books/market.law '1'
1 value books/market.law 'absent'
1 value books/market.law '1' --into Someone
1 ask books/market.law 'missing()'
1 ask books/market.law 'covered()' --bad
1 check books/dispatch.law --bad
1 run books/dispatch.law --all
1 ask books/market.law
1 ask books/market.law abc(
1 ask books/market.law absent() --bad
1 possible nowhere.law
0 review examples/decision/council.parts examples/decision/council-half.parts vote.passed
0 review examples/decision/pair.parts examples/decision/pair-half.parts disposition --json
0 distinguish examples/decision/council.parts examples/decision/participants.parts 'vote.passed(park)' --json
0 distinguish examples/decision/council.parts examples/decision/participants.parts 'vote.passed(park)'
0 snapshot why books/mandate.law 'review(Thu)'
0 snapshot review examples/decision/council.parts examples/decision/council-half.parts vote.passed
1 snapshot ask books/dispatch.law 'absent()'
0 verify examples/challenges/dispatch.parts
0 --backend diagram verify examples/challenges/dispatch.parts
2 verify examples/decision/pair-half.parts examples/decision/exclusive.contract
0 readings examples/edition/drivers.parts --json
0 inspect examples/edition/drivers.parts he views/overtime
1 trace examples/challenges/dispatch.parts nonsense
1 help
0 --help
0 --lexicon - check books/market.law
0 transcribe books/market.law -
1 transcribe examples/parts/drivers.parts -
0 readings examples/parts/drivers.parts
0 readings examples/edition/dairy.parts examples/edition/drivers.parts --on 'exempt(driver)' --issue distribution --json
0 inspect examples/edition/drivers.parts en views/overtime --styles
0 trace examples/parts/drivers.parts exempt
0 concepts examples/decision/council.parts
0 types books/ledger.law 'sum i:Item, a:Amount (payable(i,a))'
0 estimate books/ledger.law 'sum i:Item, a:Amount (payable(i,a))'
1 estimate books/market.law 'malformed'
2 value books/ledger.law 'sum i:Item, a:Amount (payable(i,a))' --into Amount
0 audit examples/parts/gift.parts דחה
0 reopen examples/parts/gift.parts 'דחה(טבעת)' 'response(Noa,Ari,טבעת,reject,3)' 'reasonable(טבעת,1,3)' --json
0 domains examples/decision/council.parts examples/decision/council-half.parts vote.passed
0 domains examples/decision/council.parts examples/decision/council-half.parts vote.passed --json
0 snapshot domains examples/decision/council.parts examples/decision/council-half.parts vote.passed
0 snapshot ask books/market.law 'covered()' --some pass
1 snapshot why books/market.law 'covered()' --some pass
1 why books/market.law 'covered()' --all pass
0 ask books/market.law 'covered()' --some pass --json
0 ask books/market.law 'covered()' --vary '8.2 Delay' --without '8.2 Shortfall' --full-json
0 possible books/dispatch.law
0 reports books/inquiry.law correct east west district --json
0 inquire books/inquiry.law correct east west district
0 plan books/inquiry.law correct
0 forget books/dispatch.law deliver called.1 --json
0 preserve books/dispatch.law deliver --from northern eastern western
2 preserve books/dispatch.law deliver --from -
0 verify examples/challenges/dispatch.parts --json
1 verify --json
1 --lexicon nowhere.tsv verify books/dispatch.law --json
1 --lexicon nowhere.tsv snapshot ask books/dispatch.law 'needed()'
1 --backend unknown verify examples/challenges/dispatch.parts
1 --solver cadical verify examples/challenges/dispatch.parts
2 verify examples/decision/pair-half.parts examples/decision/exclusive.contract --json
"""


def exercise(law, against, line):
    code, cmd = line.split(" ", 1)
    args = shlex.split(cmd)

    def run(binary):
        r = subprocess.run([binary, *args], capture_output=True, cwd=ROOT, timeout=30)
        return r.returncode, r.stdout, r.stderr

    status, out, err = run(law)
    if status != int(code):
        raise ValueError(f"{cmd} exited {status}, expected {code}\n{(err or out)[:500]!r}")
    if against and (status, out, err) != run(against):
        raise ValueError(f"{cmd} changed its exit status or output")
    structured = ("snapshot" in args or args[0] in {"inspect", "explore"}
                  or args[-1] in {"--json", "--full-json"})
    if status == 1 and not structured:
        if out or not err:
            raise ValueError(f"{cmd} should report an error on stderr")
    else:
        if err or not out:
            raise ValueError(f"{cmd} should write to stdout only")
        if structured:
            json.loads(out)
    return out


def check_structure(law):
    # No roster, no facts and no external definition. Reading the syntax must
    # neither invent a record nor require a linked executable interpretation.
    with tempfile.TemporaryDirectory() as tmp:
        book = Path(tmp) / "fragment.law"
        book.write_text("""input released(Person, Item) open
define due(x:Person) when covered(x)
  under "A or B" for y:Item if not released(x,y) and outside(@A,x)
""")
        def read():
            return subprocess.run([law, "structure", book], capture_output=True, timeout=10)
        result = read()
        assert result.returncode == 0 and not result.stderr, result.stderr
        data = json.loads(result.stdout)
        assert data["format"] == "hereby.structure/1" and not data["declarations"].strip()
        assert data["inputs"][0]["mode"] == "open"
        assert data["types"] == {"domains": [], "sorts": [], "categories": []}
        relation, = data["relations"]
        assert relation["roles"] == [["x", "Person"]]
        assert relation["coverage"] == ["call", "covered", [["role", "x"]]]
        clause, = relation["clauses"]
        assert clause["label"] == "A or B" and clause["witnesses"] == [["y", "Item"]]
        assert clause["body"] == ["and", ["not", ["call", "released", [["role", "x"], ["role", "y"]]]],
                                 ["call", "outside", [["value", "A"], ["role", "x"]]]]
        located = json.loads(subprocess.check_output([law, "structure", book, "--origins"]))
        assert located.pop("concepts") == [] and located.pop("origins") == []
        assert [key for key, _ in located.pop("source")] == ["input.released", "", "r0", "r0.c0"]
        assert located == data
        # These declarations can be inspected even without their carrier or definition.
        book.write_text("role Examiner = Person\ncategory visited = Event\nunit Ratio = 1\n")
        result = read()
        assert result.returncode == 0 and not result.stderr, result.stderr
        assert json.loads(result.stdout)["types"] == {
            "domains": [],
            "sorts": [["Examiner", ["role", "Person"]], ["Ratio", ["unit", [], []]]],
            "categories": [["visited", "Event"]]}
        book.write_text("define broken(\n")
        result = read()
        assert result.returncode and result.stderr and not result.stdout
    watch = json.loads(subprocess.check_output([law, "structure", "books/watch.law"], cwd=ROOT))
    assert watch["relations"][0]["clauses"][0]["body"] == [
        "compare", "=", ["count", "k", "Keeper", ["call", "assigned", [["role", "k"]]]], ["value", "1"]]
    assert "vary assigned(Bo) = not shift" in watch["declarations"]
    delivery = json.loads(subprocess.check_output(
        [law, "structure", "examples/typed/delivery.law"], cwd=ROOT))
    types = delivery["types"]
    assert types["domains"][0] == ["Person", ["Ada", "Bo"]]
    assert types["categories"] == [["delivered", "Event"], ["owes", "Obligation"]]
    assert types["sorts"] == [
        ["Person", ["kind", "Entity"]], ["Sender", ["role", "Person"]],
        ["Recipient", ["role", "Person"]], ["Parcel", ["kind", "Entity"]],
        ["Date", ["point", "day"]], ["Days", ["unit", ["day"], []]],
        ["Rate", ["unit", ["crown"], ["day"]]], ["Amount", ["unit", ["crown"], []]]]
    assert delivery["inputs"][0]["roles"][:2] == [["sender", "Sender"], ["recipient", "Recipient"]]

    book = "examples/parts/survival.parts"
    def load(*args):
        return json.loads(subprocess.check_output([law, *args], cwd=ROOT))
    located = load("structure", book, "--origins")
    inspected = load("inspect", book, "he", "@", "--styles", "--structure")
    for key in ("concepts", "origins", "source"):
        assert inspected[key] == located.pop(key) and inspected[key]
    assert inspected.pop("structure") == located == load("structure", book)
    mentions = dict(inspected.pop("mentions"))
    assert mentions["order_claim"] == dict(name="actually_survived", sorts=["Person"] * 2, slots=[2, 3])
    assert mentions["!established"] == mentions["established"]
    assert inspected.pop("subjects") == []
    assert inspected == load("inspect", book, "he", "@", "--styles")
    for lang in ("he", "en"):
        inspection = load("inspect", "examples/reading/inspection.law", lang,
                          "views/inspection", "--structure")
        assert dict(inspection["subjects"]) == {"visited": 2, "signed": 1}


def check_contrast(law):
    # Cross-check the joint table against independently queried conditions.
    # Replacing a setting with a new fact would change a rule over alternatives.
    def key(p):
        return json.dumps({k: v for k, v in p.items() if k not in ("yes", "no")}, sort_keys=True)

    def evaluate(tree, world):
        while isinstance(tree, dict):
            tree = tree["yes" if world[key(tree)] else "no"]
        assert type(tree) is bool
        return tree

    def check(book, questions, expected, *flags):
        def read(*args):
            return json.loads(subprocess.check_output([law, *args], cwd=ROOT, timeout=20))
        data = read("contrast", book, *questions, *flags, "--json")
        columns = [read("ask", book, q, *flags, "--full-json") for q in questions]
        assert data["questions"] == [col["target"] for col in columns]
        for option in ("vary", "without"):
            assert all(col[option] == data[option] for col in columns)
        keys = list(map(key, data["parameters"]))
        assert len(keys) == len(set(keys))

        def observed(values):
            world = dict(zip(keys, values, strict=True))
            admitted = [evaluate(col["domain"], world) for col in columns]
            assert len(set(admitted)) == 1
            if admitted[0]:
                return "".join("1" if evaluate(col["condition"], world) else "0" for col in columns)

        possible = {observed(v) for v in itertools.product((False, True), repeat=len(keys))}
        possible.discard(None)
        assert possible == set(expected.split()), (book, possible)
        seen = set()
        for row in data["examples"]:
            assert all(type(v) is bool for v in row["answers"] + row["values"])
            answers = "".join("1" if v else "0" for v in row["answers"])
            assert observed(row["values"]) == answers and answers not in seen
            seen.add(answers)
        assert seen == possible
        return data

    depot = "examples/typed/status.law"
    claims = ["involuntary_loss(Ring)", "in_scope(Ring)", "lost_property(Ring)"]
    check(depot, claims, "000 010 100 111")
    check(depot, claims, "000 010 100 110", "--without", "Statutory definition")
    check(depot, claims, "000 010 100 110 111", "--vary", "Statutory definition")
    check("examples/parts/lost.parts", ["owner_received(מפתח,שמעון)", "finder_returned_to(מפתח,שמעון)",
          "finder_duty(ראובן,מפתח)", "finder.met(ראובן,מפתח)"], "1010 1111 1000 1100")
    pending = check("cases/il-lost/owners.parts",
                    ["owner_received(מפתח,שמעון)", "finder_returned_to(מפתח,שמעון)"], "00 10 11")
    assert all("pending" in p for p in pending["parameters"])
    check("books/registry.law", ["recorded(Ada,rent,first)", "violation(Ada,rent,first)",
          "release(rent,first)", "live(rent,second)"], "1101 1110")
    check("examples/parts/generic.parts", ["conflict()", "preempted()"], "01 11")
    check("books/mandate.law", ["effective(Wed)", "inactive(Wed)"], "01 10")
    outside = check("books/mandate.law", ["effective(Thu)", "inactive(Thu)"], "00 01 10 11")
    assert all("provider" in p for p in outside["parameters"])
    check(depot, [claims[0], claims[0]], "00 11")
    # Agreement in every record does not settle what may vary together.
    title = Path("examples/relations/title")
    pair = ["listed(Ada,north)", "entitled(Ada,north)"]
    triple = [*pair, "robust(Ada,north)"]
    for name in ["alias", "accurate", "constitutive"]:
        book = title / (name + ".law")
        check(book, pair, "00 11")
        check(book, triple, "000 111" if name == "accurate" else "000 110")
        check(book, ["robust(Bo,south)", "robust(Ada,south)"], "10")
    check(title / "constitutive.law", triple, "000 100", "--without", "Entry is title")
    check(title / "constitutive.law", triple, "000 100 110", "--vary", "Entry is title")
    with tempfile.TemporaryDirectory() as tmp:
        book = Path(tmp) / "constraint.law"
        book.write_text("""input sent() open
input received() open
assume not received() or sent()
define dispatch()
  under Sent if sent()
define receipt()
  under Received if received()
define --delivered()
  under "--json" if received()
""")
        check(book, ["dispatch()", "receipt()"], "00 10 11")
        check(book, ["--delivered()", "receipt()"], "00 01 11", "--vary", "--json")
        book.write_text(book.read_text() + "assume received() and not sent()\n")
        for args in [(book, "dispatch()", "receipt()"), (depot, claims[0]),
                     (depot, claims[0], "unknown(Ring)"), (depot, *claims, "--some", "missing")]:
            r = subprocess.run([law, "contrast", *args], capture_output=True, cwd=ROOT, timeout=10)
            assert r.returncode == 1 and not r.stdout and r.stderr


def check_positions(law):
    def notices(book):
        text = subprocess.check_output([law, "concepts", book], cwd=ROOT, text=True, timeout=10)
        return [line.strip() for line in text.splitlines() if "check positions in " in line]

    assert notices("examples/relations/returns/desk.parts") == [
        "check positions in route → permitted (Person) · 2 Actor → actor, 3 Recipient → recipient",
        "check positions in performed → returned (Person) · 1 Actor → actor, 3 Recipient → recipient",
    ]
    assert not notices("examples/relations/attribution/open.parts")  # named fields in provider order
    with tempfile.TemporaryDirectory() as tmp:
        # A template with two directional inputs. Only one gains a leading context.
        p = Path(tmp)
        (p / "direct.lib").write_text("concept direct@1\nsorts Actor Recipient\nrules direct.law\n")
        (p / "direct.law").write_text("""input sent(Actor,Recipient)
input permits(Actor,Recipient)
define delivered(a:Actor,r:Recipient)
  under Delivery if sent(a,r) and permits(a,r)
""")
        (p / "record.law").write_text("""type Person = A, B
input observed(caller:Person,recipient:Person,actor:Person) closed
input allowed(Person,Person) closed
""")
        (p / "client.parts").write_text("""book record.law
use direct.lib as mail within caller:Person sharing permits
bind mail.Actor Person
bind mail.Recipient Person
bind mail.sent observed
bind mail.permits allowed
""")
        assert notices(p / "client.parts") == [
            "check positions in sent → observed (Person) · 2 Actor → recipient, 3 Recipient → actor",
            "check positions in permits → allowed (Person) · 1 Actor → (unnamed), 2 Recipient → (unnamed)",
        ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--against", type=Path, help="compare both streams byte for byte with another law executable")
    args = parser.parse_args()
    against = args.against.resolve() if args.against else None
    law = ROOT / ".lake/build/bin/law"
    check_structure(law)
    check_contrast(law)
    check_positions(law)
    lines = MATRIX.splitlines()
    comparisons = {}
    for line in lines:
        out = exercise(law, against, line)
        if line.startswith("0 distinguish "):
            comparisons[line.endswith(" --json")] = out
    # This pair differs only when the objection is false. Exercise both
    # presentations against the same hand-checked setting and outcomes.
    w = json.loads(comparisons[True])["witness"]
    if (w != {"settings": [{"finding": "objection", "value": False}], "before": False, "after": True}
            or b"[?objection=false] gives false vs true" not in comparisons[False]):
        raise ValueError("the two presentations must show the council counterexample")
    with tempfile.TemporaryDirectory() as temp:
        # Read the freshly printed pages from outside the checkout.
        for lang in ("en", "he"):
            page = Path(temp) / lang
            line = f"0 publish examples/edition/drivers.parts {lang} views/overtime"
            page.write_bytes(exercise(law, against, line))
            exercise(law, against, f"0 --prose {lang} views/overtime check {shlex.quote(str(page))}")
    print(f"Checked exit codes and output channels for {len(lines) + 4} commands"
          + (" and matched both streams against the previous build." if against else "."))


if __name__ == "__main__":
    main()
