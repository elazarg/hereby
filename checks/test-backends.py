"""Exercise solver selection and the public command contracts on a wide record."""
import argparse
import json
from pathlib import Path
import re
import shutil
from subprocess import run
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
LAW = ROOT / ".lake/build/bin/law"
REGISTER = "experiments/scale/register.parts"
BULLETIN = "experiments/observations/bulletin.parts"
BOARD = "experiments/scale/board.parts"


def invoke(*args, code=0, contains=""):
    result = run([LAW, *args], cwd=ROOT, text=True, capture_output=True, timeout=60)
    if result.returncode != code or contains not in result.stdout + result.stderr:
        raise AssertionError((args, result.returncode, result.stdout[:500], result.stderr[:500]))
    return result.stdout


def bulletin(report):
    """Replay the pair as sets of publication rows without using a Law evaluator."""
    assert "records" not in report and "summaries" not in report
    pair = report["difference"]
    match = re.fullmatch(r"required\((\w+), (\d+)\)", pair["question"])
    topic, year = match.groups()
    visible = []
    for record in (pair["first"], pair["second"]):
        selected, published = set(), set()
        assert len(set(record["settings"])) == 84
        for setting in record["settings"]:
            field, item, y, value = re.fullmatch(
                r"awaiting (selected|published)\((\w+), (\d+)\)=(true|false)", setting
            ).groups()
            if value == "true":
                (published if field == "published" else selected).add((item, y))
        years = {y for _, y in published}
        assert len(selected) == len({y for _, y in selected})
        assert set(record["rows"]) == {f"published({item}, {y})" for item, y in published}
        assert set(pair["summary"]) == {f"published({y})" for y in years}
        assert record["holds"] == ((topic, year) in selected & published)
        visible.append((selected, years))
    assert visible[0] == visible[1] and pair["first"]["holds"] != pair["second"]["holds"]


def check_reports(tmp, sat):
    """A partial answer, an exact decoder, and the assumption that makes it work."""
    register = (ROOT / REGISTER).with_suffix(".law").read_text()
    reports = (ROOT / BULLETIN).with_suffix(".law").read_text()
    multiple = tmp / "multiple.law"
    limit = "assume every y:Year (count t:Topic (selected(t,y)) <= 1)"
    assert register.count(limit) == 1
    multiple.write_text(register.replace(limit, "") + "\n" + reports)
    contract = (ROOT / BULLETIN).with_suffix(".contract")
    invoke("--backend", "diagram", "verify", multiple, contract,
           code=2, contains="contract failed at agrees(")
    for method in ["diagram"] + (["sat"] if sat else []):
        backend = ["--backend", method]
        result = invoke(*backend, "verify", BULLETIN)
        for prop in ("negative_sound", "both_possible", "agrees"):
            assert f"{prop} · 42 tuples" in result
        invoke(*backend, "preserve", BULLETIN, "required", "--from", "selection", "bulletin",
               code=2, contains="answers differ for required(")
        invoke(*backend, "preserve", BULLETIN, "hit", "--from", "notices",
               code=2, contains="answers differ for hit(")
    if sat:
        # Diagram construction for this two-record task can exceed its node budget.
        invoke("--backend", "sat", "preserve", BULLETIN, "required", "--from", "selection", "hit",
               contains="1 refutation checked")
        invoke("--backend", "sat", "preserve", multiple, "required", "--from", "selection", "hit",
               code=2, contains="answers differ for required(")


def check_status(tmp, sat):
    """A shared signature, a category contract and a property have different jobs."""
    book = ROOT / "examples/typed/status.law"
    spec = book.with_suffix(".contract")
    source = book.read_text()
    changed = tmp / "relabelled.law"
    changed.write_text(source.replace("= Classification", "= Applicability"))
    invoke("check", changed)
    invoke("verify", changed, spec, code=1, contains="expected Classification for lost_property")

    unguarded = tmp / "unguarded.law"
    unguarded.write_text(source.replace("in_scope(i) and involuntary_loss(i)", "involuntary_loss(i)"))
    partial = tmp / "partial.law"
    partial.write_text(unguarded.read_text().replace("define lost_property(i:Item)",
                                                    "define lost_property(i:Item) when in_scope(i)"))
    for method in ["reference", "diagram"] + (["sat"] if sat else []):
        backend = ["--backend", method]
        invoke(*backend, "verify", book, spec)
        invoke(*backend, "preserve", book, "lost_property", "--from", "in_scope", "involuntary_loss")
        invoke(*backend, "preserve", book, "involuntary_loss", "--from", "in_scope", "lost_property",
               code=2, contains="same summary []")
        for variant in [unguarded, partial]:
            report = json.loads(invoke(*backend, "verify", variant, spec, "--json", code=2))
            failure = report["contracts"][0]["properties"][0]["failure"]
            assert failure["replayed"] and failure["tuple"] == "confined(Ring)"
            settings = failure["settings"]
            assert {"finding": "exception", "value": True} in settings
            if variant == partial:
                provider = {"key": "in_scope(Ring)", "subject": "lost_property(Ring)"}
                assert {"provider": provider, "value": True} in settings
            else:
                assert {"finding": "missing", "value": True} in settings
                assert {"finding": "voluntary", "value": False} in settings


def check_verification(tmp, sat):
    """Portable inventories, valid declaration-only contracts and non-vacuity."""
    def write(name, text):
        path = tmp / name
        path.write_text(text)
        return path

    base = """type T = 1, 2
unit T = day
input provided(t:T) open
category provided = Event
define ok(t:T)
  under Rule if provided(t)
"""
    book = write("days.law", base)
    money = write("money.law", base.replace("day", "EUR"))
    changed = write("roster.law", base.replace("1, 2", "1, 3"))
    blank = write("blank.contract", "")
    comment = write("comment.contract", "# intended checks\n")
    unit = write("unit.contract", "unit T = day")
    roster = write("roster.contract", "type T = 1, 2")
    port = write("port.contract", "define ok(t:T)")
    echo = "define echo(t:T)\n  under Echo if not provided(t) or ok(t)\n"
    reverse = "define reverse(t:T)\n  under Other if provided(t) or not ok(t)\n"
    signature = "input provided(t:T) open\ncategory provided = Event\n"
    full = write("both.contract", signature + echo + reverse)
    moved = write("moved.contract", signature + reverse + echo)
    deleted = write("deleted.contract", signature + echo)
    stripped = write("stripped.contract", echo + reverse)
    unclassified = write("unclassified.contract", "input provided(t:T) open\n" + echo + reverse)
    revised = write("revised.law", base.replace("unit T = day", "unit T = hour * day / hour"))
    malformed = write("bad.json", "not JSON")
    extra = write("extra.json", "[]")
    wrong = write("wrong.contract", """define deny(t:T)
  under No if not provided(t)
define require(t:T)
  under Yes if provided(t)
""")
    write("valid.parts", "book days.law\ncontract unit.contract\n")
    inherited = write("empty.parts", "include valid.parts\ncontract blank.contract\n")
    for ext in ("lib", "law", "contract"):
        shutil.copy(ROOT / "library" / f"performance.{ext}", tmp)
    write("empty.lib", (tmp / "performance.lib").read_text().replace(
        "performance.contract", "blank.contract"))
    write("duties.law", """type Petition = park
input original(Petition) closed
category original = Obligation
input appeal(Petition) closed
category appeal = Obligation
input served(Petition) closed
category served = Conduct
yes original(park)
yes served(park)
""")
    client = write("client.contract", """define service_counts(p:Petition)
  under Client if not original(p) or not served(p) or work.met(p)
""")
    parts = """book duties.law
use performance.lib as work
bind work.Subject Petition
bind work.required appeal
bind work.conforms served
"""
    misbound = write("library.parts", parts)
    joint = write("joint.parts", parts + "contract client.contract\n")
    correct = write("correct.parts", parts.replace("required appeal", "required original")
                    + "contract client.contract\n")
    bad_library = write("bad-library.parts", parts.replace("performance.lib", "empty.lib"))
    inventory = write("reference.json", invoke("verify", book, full, "--json"))
    expected = json.loads(inventory.read_text())["obligations"]
    assert expected[0]["declarations"] == ["category provided = Event", "input provided(t:T) open"]
    assert {"type T = 1, 2", "unit T = day"} <= set(expected[0]["observed"])
    assert [p["name"] for p in expected[0]["properties"]] == ["echo", "reverse"]
    lock = write("obligations.json", json.dumps(expected))
    dispatch = ROOT / "examples/challenges"
    for method in ["reference", "diagram"] + (["sat"] if sat else []):
        def verify(*args, code=0):
            out = invoke("--backend", method, "verify", *args, "--json", code=code)
            data = json.loads(out)
            assert data["format"] == "law.verify/1" and data["backend"] == method
            assert data["status"] == {0: "verified", 1: "error", 2: "counterexample"}[code]
            if code == 1:
                assert "contracts" not in data and data["diagnostic"]
                assert data["failure"]["reason"] == "invalid", data
                assert data["failure"]["stage"] in ("load", "contract", "validation", "arguments"), data
            return data

        for args, source in [((book, blank), blank), ((book, comment), comment),
                             ((inherited,), blank), ((inherited, full), blank),
                             ((bad_library,), blank)]:
            error = verify(*args, code=1)["diagnostic"]
            assert source.name in error and "empty contract" in error
        invoke("--backend", method, "verify", book, blank, code=1, contains=blank.name)
        assert "no attached contracts" in verify(book, code=1)["diagnostic"]
        for file, declaration, count in [(unit, "unit T = day", 0), (roster, "type T = 1, 2", 0),
                                         (port, "define ok(t:T)", 1)]:
            result = verify(book, file)
            assert result["obligations"][0]["declarations"] == [declaration]
            assert result["contracts"] == [{"source": str(file), "signatures": count,
                                            "declarations": 1, "properties": []}]
        assert "expected unit T = day" in verify(money, unit, code=1)["diagnostic"]
        assert "domain mismatch" in verify(changed, roster, code=1)["diagnostic"]
        assert verify(book, moved, "--expect", inventory)["obligations"] == expected
        assert verify(book, moved, "--expect", lock)["obligations"] == expected
        verify(revised, full, "--expect", lock)
        for target, contract, missing in [(book, deleted, "reverse"),
                                          (book, unclassified, "category provided = Event"),
                                          (book, stripped, "declarations"),
                                          (money, full, "unit T = day"),
                                          (changed, full, "type T = 1, 2")]:
            verify(target, contract)
            error = verify(target, contract, "--expect", lock, code=1)["diagnostic"]
            assert "missing or changed contract obligations" in error and missing in error
        assert "unexpected contract" in verify(book, full, "--expect", extra, code=1)["diagnostic"]
        assert "bad.json" in verify(book, full, "--expect", malformed, code=1)["diagnostic"]
        verify(book, full, "--expect", lock, "--expect", lock, code=1)
        verify(book, full, "--expect", code=1)
        verify(book, full, "--json", code=1)
        result = verify(book, wrong, code=2)["contracts"][0]
        assert [p["name"] for p in result["properties"]] == ["deny", "require"]
        for p, value in zip(result["properties"], (True, False)):
            assert (p["checked"], p["tuples"]) == (1, 2)
            assert p["failure"] == {"tuple": p["name"] + "(1)", "replayed": True,
                                    "settings": [{"pending": "provided(1)", "value": value}]}

        # A valid library instance can be connected to the wrong obligation.
        library = verify(misbound)["contracts"]
        assert len(library) == 1 and library[0]["source"] == "duty.performance@1 as work"
        assert verify(correct)["status"] == "verified"
        together = verify(joint, code=2)["contracts"]
        assert together[0] == library[0]
        assert together[1]["properties"][0]["failure"]["tuple"] == "service_counts(park)"
        alone = verify(misbound, client, code=2)
        assert alone["selection"] == "explicit" and alone["skipped"] == [library[0]["source"]]
        assert len(alone["contracts"]) == 1 and alone["contracts"][0]["source"] == str(client)

        # Release may be impossible while every actual release is authorized.
        reachable = verify(dispatch / "reachable.parts")
        assert reachable["selection"] == "attached" and not reachable["skipped"]
        blocked = verify(dispatch / "blocked.parts", code=2)
        assert blocked["obligations"] == reachable["obligations"]
        rows = [c["properties"][0] for c in blocked["contracts"]]
        assert [(p["name"], p["checked"], p["tuples"]) for p in rows] == [
            ("unique_custody", 3, 3), ("signed_release", 2, 2), ("release_possible", 2, 2)]
        assert [p["failure"] for p in rows[:2]] == [None, None]
        assert rows[2]["failure"] == {"tuple": "release_possible(rice)", "replayed": True,
                                      "settings": [{"finding": "other", "value": False}]}
        explicit = verify(dispatch / "blocked.parts", dispatch / "dispatch.contract")
        assert explicit["skipped"] == ["keys.contract", "dispatch.contract", "reachable.contract"]
        assert len(explicit["contracts"]) == 1
        assert explicit["contracts"][0]["properties"] == [rows[1]]
        attached = write("attached.json", json.dumps(reachable["obligations"][::-1]))
        verify(dispatch / "blocked.parts", "--expect", attached, code=2)
        verify(dispatch / "blocked.parts", dispatch / "dispatch.contract", "--expect", attached,
               code=1)
        invoke("--backend", method, "verify", dispatch / "blocked.parts", dispatch / "dispatch.contract",
               contains="skipped attached contract · reachable.contract")


def check_catalogue(tmp, sat):
    """Reading a selector during manifest loading must not expand the record."""
    book = tmp / "badge.law"
    manifest = tmp / "badge.parts"
    contract = tmp / "badge.contract"
    issue = tmp / "evenings.json"
    contract.write_text("define escorted()\n")
    issue.write_text(json.dumps({
        "id": "evenings", "kind": "interpretation",
        "passage": {"id": "p", "citation": "Rule 1", "jurisdiction": "Island",
                    "source": "Notice", "excerpt": "Stay with staff at night."},
        "question": "Is the desk open after dark?",
        "choices": [{"id": key, "title": name, "byWhom": "Desk", "status": "proposed",
                     "reason": "Evening rule", "reference": "p", "grounds": []}
                    for key, name in [("yes", "Open"), ("no", "Closed")]]
    }))
    manifest.write_text("book badge.law\nreadings evenings.json by afterhours() yes no\n")
    small = ("type Color = green, amber\ninput afterhours()\nvary afterhours() = night\n"
             "define escorted()\n  under Rule if afterhours()\n")
    methods = ["reference", "diagram"] + (["sat"] if sat else [])
    book.write_text(small)
    invoke("ask", manifest, "escorted()", contains="?night")
    for method in methods:
        backend = ["--backend", method, "verify"]
        invoke(*backend, manifest, contract, contains="matched 1 signatures")
        for args in [[], ["--expect", "inventory.json"], [""]]:
            result = json.loads(invoke(*backend, *args, "--json", code=1))
            assert result["status"] == "error" and result["book"] is None
            assert result["failure"]["stage"] == "arguments" and "contracts" not in result
    book.write_text(small + f'input stripe({", ".join(["Color"]*17)}) closed\n')
    assert invoke("estimate", book, code=1) == invoke("estimate", manifest, code=1)
    assert "131073 input tuples" in invoke("estimate", manifest, code=1)
    for path in [book, manifest]:
        saved = json.loads(invoke("snapshot", "ask", path, "escorted()", code=1))
        assert saved["status"] == "limit" and "result" not in saved
        assert saved["failure"]["stage"] == "grounding" and saved["failure"]["requested"] == 131073
        for method in methods:
            result = json.loads(invoke("--backend", method, "verify", path, contract, "--json", code=1))
            why = result["failure"]
            assert (why["reason"], why["stage"], why["requested"]) == ("limit", "grounding", 131073)
            assert why["context"][-1] == "input stripe" and "contracts" not in result


def check_grounding(tmp, sat):
    """Stop before materializing even an unreferenced, entirely settled input."""
    book, contract = tmp / "product.law", tmp / "product.contract"
    contract.write_text("define tests()\n  under Test if ready()\n")

    def cube(arity):
        positions = ", ".join(["Bit"] * arity)
        book.write_text(f"type Bit = lo, hi\ninput cube({positions}) closed\n"
                        "define ready()\n  under Always if 1 = 1\n")

    cube(16)
    invoke("estimate", book, contains="65536 input tuples")
    invoke("estimate", "books/market.law", "count g:Ground (incurred(g))", contains="2 aggregate terms")
    invoke("estimate", book, "count x:Missing (ready())", code=1, contains="unknown domain")
    cube(17)
    for cmd in ["estimate", "audit", "possible", "explore"]:
        invoke(cmd, book, code=1, contains="131072 input tuples")
    for method in ["reference", "diagram"] + (["sat"] if sat else []):
        report = json.loads(invoke("--backend", method, "verify", book, contract, "--json", code=1))
        why = report["failure"]
        assert report["status"] == "error" and "contracts" not in report
        assert (why["reason"], why["stage"], why["resource"]) == ("limit", "grounding", "input tuples")
        assert why["context"][-1] == "input cube" and (why["requested"], why["bound"]) == (131072, 65536)
    cube(70)
    saved = json.loads(invoke("snapshot", "ask", book, "ready()", code=1))
    assert saved["status"] == "limit" and saved["failure"]["requested"] == str(2**70)
    assert saved["failure"]["context"] == ["ready()", "input cube"] and "result" not in saved


def check_witness_products(tmp):
    """An exact limit, one extra application, one extra binding, or a larger body."""
    book = tmp / "disputes.law"

    def roster(name, prefix, size):
        return f"type {name} = " + ", ".join(f"{prefix}{i+1}" for i in range(size)) + "\n"

    # 32 × 64² applications, each retaining both choices in its ground.
    districts = roster("District", "D", 32) + roster("Elector", "E", 64) + """input reported(Elector,District) closed
input objected(Elector,District) closed
yes reported(E1,D1)
vary objected(E2,D1) = challenge
yes reported(E3,D2)
yes objected(E3,D2)
define disputed(d:District)
  under "Opposing accounts" for a:Elector, b:Elector if reported(a,d) and objected(b,d) and not a = b
"""
    book.write_text(districts)
    invoke("estimate", book, contains="131072 applications · 262144 witness bindings")
    answer = json.loads(invoke("why", book, "disputed(D1)", "--json"))
    condition = {"finding": "challenge", "no": False, "yes": True}
    assert answer["condition"] == condition and len(answer["grounds"]) == 64**2
    assert [g for g in answer["grounds"] if g["condition"] is not False] == [
        {"label": "Opposing accounts", "witnesses": [["a", "E1"], ["b", "E2"]], "condition": condition}]
    assert invoke("ask", book, "disputed(D2)").strip() == "never"

    def reject(source, question, resource, count, bound):
        book.write_text(source)
        reply = json.loads(invoke("snapshot", "ask", book, question, code=1))
        assert reply["status"] == "limit" and "result" not in reply
        why = reply["failure"]
        assert (why["stage"], why["resource"], why["requested"], why["bound"]) == (
            "grounding", resource, count, bound)

    # A definition that the question never reads does not count. The whole
    # book is still over the limit, and so is a question that reads both.
    book.write_text(districts + "define extra()\n  under Another if 1 = 1\n")
    invoke("estimate", book, code=1, contains="131073 clause applications")
    assert invoke("ask", book, "disputed(D2)").strip() == "never"
    assert json.loads(invoke("why", book, "disputed(D1)", "--json"))["grounds"] == answer["grounds"]
    # If the question only reads the pairs, each condition is grounded alone.
    # If it asks for them, every pair is a ground and the count stands.
    book.write_text(districts + "  under Another if d = @D3\n"
                    "define extra(d:District)\n  under Reads if disputed(d)\n")
    for district, reply in [("D1", "?challenge"), ("D2", "never"), ("D3", "always")]:
        assert invoke("ask", book, f"extra({district})").strip() == reply
    reject(districts + "  under Another if 1 = 1\n",
           "disputed(D1)", "clause applications", 131104, 131072)
    # Four witnesses use the full binding allowance in only 65,536 applications.
    places = roster("Place", "P", 16) + """type Only = here
define enough()
  under "Four places" for a:Place, b:Place, c:Place, d:Place if a = b and c = d
  under "One more" for e:Only if e = @here
"""
    reject(places, "enough()", "witness bindings", 262145, 262144)
    # The same witness roster does not buy extra expression space.
    body = " and reported(a,d) and objected(b,d) and not a = b and reported(a,d) and objected(b,d)"
    reject(districts.rstrip() + body + "\n", "disputed(D1)", "expression nodes", 17 * 131072, 2097152)


def check_rebound_loop(tmp, sat):
    """Binding witnesses separately must not turn an invalid book into a verified one."""
    book, contract = tmp / "loop.law", tmp / "loop.contract"
    text = """type P = a, b, c, d, e, f
input live(P) closed
yes live(a)
define wide()
  under Wide for u:P, v:P, w:P, x:P, y:P, z:P if u = v and w = x and y = z
define goal()
  under G if wide()"""
    contract.write_text("define holds()\n  under Holds if goal()\n")
    methods = ["reference", "diagram"] + (["sat"] if sat else [])
    book.write_text(text + "\n")
    for method in methods:
        invoke("--backend", method, "verify", book, contract,
               contains="verified" if method == "reference" else "no counterexample")
    # The grounds of the wide definition are needed only to explain it.
    assert invoke("ask", book, "wide()").strip() == "always"
    assert invoke("value", book, "count p:P (wide())").split() == ["6", "always"]
    invoke("why", book, "wide()", code=1, contains="279936 witness bindings")
    book.write_text(text + " and bad()\ndefine bad()\n  under Bad for x:P if live(x) or not bad()\n")
    for method in methods:
        invoke("--backend", method, "verify", book, contract, code=1, contains="cycle through negation")
    invoke("ask", book, "goal()", code=1, contains="cycle through negation")


def check_dated_changes(tmp, sat):
    """Twenty-two amendments name their section, old date and replacement."""
    book = tmp / "changes.law"
    contract = tmp / "changes.contract"
    sections = ", ".join(f"S{i}" for i in range(14))
    dates = ", ".join(f"D{i}" for i in range(18))
    clauses = [
        f"  under Shift{i} if effective(y) and s = @S{i % 14}"
        f" and x = @D{i % 18} and z = @D{(i + 1) % 18}"
        for i in range(22)
    ]
    book.write_text(f"""type Section = {sections}
type Date = {dates}
type Year = 1, 2
input signed() open
vary signed() = signature
define effective(y:Year)
  under Commencement if y = 2 and signed()
define changed(s:Section,x:Date,z:Date,y:Year)
""" + "\n".join(clauses) + "\n")
    growth = invoke("estimate", book)
    assert "199586 applications" in growth and "45 expanded bodies" in growth
    question = "changed(S0,D0,D1,2)"
    saved = json.loads(invoke("snapshot", "why", book, question))["result"]
    signature = {"finding": "signature", "yes": True, "no": False}
    assert saved["condition"] == signature
    assert saved["grounds"] == [
        {"label": f"Shift{i}", "witnesses": [], "condition": signature if i == 0 else False}
        for i in range(22)
    ]
    contract.write_text("""define before()
  under Previous if not changed(@S0,@D0,@D1,@1)
define after()
  under Following if not signed() or changed(@S0,@D0,@D1,@2)
define unaffected()
  under NoShift if not changed(@S0,@D0,@D2,@2)
""")
    for method in ["reference", "diagram"] + (["sat"] if sat else []):
        report = json.loads(invoke("--backend", method, "verify", book, contract, "--json"))
        assert report["status"] == "verified" and len(report["contracts"][0]["properties"]) == 3
    source = book.read_text()
    for test in ["2 = y", "2:Year = y", "y = 2:Year"]:
        book.write_text(source.replace("y = 2", test))
        assert invoke("estimate", book) == growth
    for test, problem in [("y = 02:Year", "noncanonical amount"), ("y = 2:Date", "not a natural amount")]:
        book.write_text(source.replace("y = 2", test))
        invoke("estimate", book, code=1, contains=problem)
    book.write_text(source.replace("1, 2\n", "1, 02\n"))
    invoke("estimate", book, code=1, contains="noncanonical amount")

    # A client that supplies both years should have no incentive to
    # weaken a required register to get the closed table's cost.
    supplied = source[:source.index("input signed")] + (
        "input effective(y:Year)\nyes effective(2)\nno effective(1)\n"
    ) + source[source.index("define changed"):]
    book.write_text(supplied)
    cost = invoke("estimate", book, contains="44 expanded bodies")
    assert invoke("ask", book, question).strip() == "always"
    book.write_text(supplied.replace("effective(y:Year)", "effective(y:Year) closed"))
    assert invoke("estimate", book) == cost
    # Stay within the dense budget to see the missing-cell diagnostic.
    book.write_text(supplied.split("  under Shift1 ")[0].replace("no effective(1)\n", ""))
    invoke("ask", book, question, code=1, contains="missing effective(1)")


def check_replay_budget(tmp, sat):
    """Enumeration width alone does not bound copies of earlier writes."""
    book, contract = tmp / "filing.law", tmp / "filing.contract"
    book.write_text("""type Voter = a,b,c,d,e,f,g,h,i,j,k,l,m,n,o
input signed(Voter) open
define filed()
  under Signed for v:Voter if signed(v)
define possible()
  under Possible if across some record (filed())
define ready()
  under Validate if 1 = 1
""")
    contract.write_text("define available()\n  under CanSign if possible()\n")
    assert invoke("ask", book, "ready()").strip() == "always"
    saved = json.loads(invoke("snapshot", "ask", book, "possible()", code=1))
    expected = {"reason": "limit", "stage": "across", "resource": "replay copies",
                "bound": 524288, "requested": 31 * 2**15}
    assert saved["status"] == "limit" and saved["failure"] == dict(expected, context=["possible()"])
    for backend in [["reference"], ["diagram"]] + ([["sat"], ["sat", "--scopes", "diagram"]] if sat else []):
        expand = backend[-1] != "diagram"
        out = invoke("--backend", *backend, "verify", book, contract, "--json", code=1 if expand else 0)
        report = json.loads(out)
        if expand:
            assert report["status"] == "error" and "contracts" not in report
            assert report["failure"] == dict(expected, context=[str(contract)])
        else:
            assert report["status"] == "verified" and report["contracts"][0]["properties"][0]["checked"] == 1


def check_output_budget(tmp):
    """A small verdict can have an oversized program of labelled grounds."""
    book = tmp / "addresses.law"
    roster = ", ".join(f"p{i}" for i in range(220))
    label = "w" * 80000
    book.write_text(f'type Person = {roster}\ndefine ok()\n  under "{label}" for x:Person if x = x\n')
    assert invoke("ask", book, "ok()").strip() == "always"
    saved = json.loads(invoke("snapshot", "ask", book, "ok()", code=1))
    why = saved["failure"]
    assert saved["status"] == "limit" and "result" not in saved and "books" not in saved
    assert why["stage"] == "output" and why["resource"] == "UTF-8 bytes"
    assert why["requested"] > why["bound"] == 16 * 1024 * 1024


def check(tmp, sat):
    check_catalogue(tmp, sat)
    check_output_budget(tmp)
    check_replay_budget(tmp, sat)
    check_grounding(tmp, sat)
    check_witness_products(tmp)
    check_rebound_loop(tmp, sat)
    check_dated_changes(tmp, sat)
    check_verification(tmp, sat)
    check_status(tmp, sat)
    check_reports(tmp, sat)
    dispatch = "examples/challenges/dispatch.parts"
    ordinary = invoke("verify", dispatch)
    assert ordinary == invoke("--backend", "reference", "verify", dispatch)
    assert "unique_custody" in ordinary and "signed_release" in ordinary
    invoke("verify", REGISTER, code=1, contains="42 Boolean parameters")
    invoke("--backend", "diagram", "--solver", "cadical", "verify", REGISTER, code=1)
    invoke("--backend", "diagram", "ask", BOARD, "possible()", code=1)
    invoke("--backend", "unknown", "verify", REGISTER, code=1, contains="unknown backend")
    spec = tmp / "board.contract"
    spec.write_text('define test()\n  under "Both" if possible() and implication()\n')
    bad = tmp / "reversed.contract"
    bad.write_text('define reversed()\n  under "Wrong" if not some y:Year (bulletin(y))\n')
    narrowed = tmp / "narrow.contract"
    narrowed.write_text("assume 1 = 1\n")
    for method in ["diagram"] + (["sat"] if sat else []):
        backend = ["--backend", method]
        inherit = invoke(*backend, "verify", dispatch)
        assert all(key in inherit for key in ("unique_custody", "signed_release"))
        invoke(*backend, "verify", REGISTER, contains="recorded · 6 tuples")
        invoke(*backend, "verify", REGISTER, bad, code=2, contains="contract failed at reversed()")
        invoke(*backend, "verify", REGISTER, narrowed, code=1, contains="cannot supply evidence")
        invoke(*backend, "forget", REGISTER, "required", "published.invalid", code=1)
        lost = invoke(*backend, "forget", REGISTER, "required", "published.topic", "--json")
        bulletin(json.loads(lost))
        safe = invoke(*backend, "forget", REGISTER, "bulletin", "published.1", "--json")
        assert json.loads(safe)["difference"] is None
        invoke(*backend, "preserve", "books/dispatch.law", "deliver", "--from", "northern", "eastern")
        invoke(*backend, "preserve", "books/dispatch.law", "needed", "--from", "-", "--grounds",
               code=2, contains="answers differ for")
        if method == "sat":
            invoke(*backend, "verify", BOARD, spec, code=1, contains="across needs 20 parameters")
            backend += ["--scopes", "diagram"]
        invoke(*backend, "verify", BOARD, spec, contains="test · 1 tuple")
        invoke(*backend, "preserve", BOARD, "separate", "--from", "possible",
               code=2, contains="answers differ for")
    if sat:
        # A selected executable must actually run. A bare negative exit is inconclusive.
        adapter = tmp / "solver wrapper"
        adapter.write_text('#!/bin/sh\n[ "$#" = 2 ] && [ -s "$1" ] || exit 3\nexit 20\n')
        adapter.chmod(0o700)
        invoke("--backend", "sat", "--solver", adapter, "verify", REGISTER,
               code=1, contains="missing LRAT")
        failed = json.loads(invoke("--backend", "sat", "--solver", adapter, "verify", REGISTER,
                                   "--json", code=1, contains="missing LRAT"))
        assert failed["status"] == "error" and "contracts" not in failed
        assert failed["failure"]["reason"] == "incomplete" and failed["failure"]["stage"] == "search"
        for output, exit_code, reason in [("no admissible world", 124, "timeout"),
                                          ("solver timed out", 137, "incomplete"),
                                          ("v broken", 10, "rejected"),
                                          ("query needs 20 Boolean parameters, enumeration limit is 16", 3, "incomplete")]:
            adapter.write_text(f"#!/bin/sh\necho '{output}'\nexit {exit_code}\n")
            failed = json.loads(invoke("--backend", "sat", "--solver", adapter, "verify", REGISTER,
                                       "--json", code=1))
            assert failed["status"] == "error" and "contracts" not in failed
            why = failed["failure"]
            assert (why["reason"], why["stage"]) == (reason, "search"), failed
            if reason == "timeout":
                assert why["seconds"] == 10
        no_contracts = tmp / "none.json"
        no_contracts.write_text("[]")
        invoke("--backend", "sat", "--solver", adapter, "verify", REGISTER,
               "--expect", no_contracts, code=1, contains="unexpected contract obligations")
        adapter.write_text('#!/bin/sh\nexec "$(lean --print-prefix)/bin/cadical" -q --lrat --plain "$@"\n')
        invoke("--backend", "sat", "--solver", adapter, "verify", REGISTER,
               contains="6 refutations checked")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--sat", action="store_true")
    args = parser.parse_args()
    with TemporaryDirectory() as directory:
        check(Path(directory), args.sat)
    print("CLI backends agree on inherited contracts and replay an 84-input projection.")
