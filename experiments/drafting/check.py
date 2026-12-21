"""Independent checks for controlled drafting. Requires a built law executable."""
from contextlib import contextmanager
from dataclasses import replace
from itertools import permutations, product
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from draft import parse, read, render
from project import conjuncts, project
from provision import LAW, Interface, compile_book, hereby
from wording import Lexicon

HERE = Path(__file__).resolve().parent
LOST = HERE.parents[1] / "examples/parts/lost.parts"
HEADS = ("owner", "returned_to", "returned_to_all", "finder_reported", "occupier_request",
         "must_hand_to_occupier", "finder_duty", "sale_notice_condition")
REFUSALS = []


def run(*args, text=None):
    p = subprocess.run([LAW, *args], input=text, text=True, capture_output=True, timeout=60)
    if p.returncode:
        raise AssertionError((args, p.stdout, p.stderr))
    return p.stdout


def check_draft(name, restore=None):
    path = HERE / name
    source, book, grounds, native = read(path, restore)
    languages = ("en", "he", "de") if path.parent.name == "handover" else ("en", "he")
    for language in languages:
        lex = Lexicon(path.parent, book, language)
        for explicit in (False, True):
            printed = render(grounds, lex, explicit)
            if not explicit and path.suffix == "." + language:
                assert printed == source, printed
        # Independently start at the native book with just the vocabulary.
        # For lost property this book existed before the experiment.
        names = HEADS if restore else book.missing
        assert project(restore or native, path.parent, language, names) == render(grounds, lex)
        if not restore and language in ("en", "he"):
            # Use the same checked predicate vocabulary with the existing
            # publisher. It has its own syntax and independent inverse.
            words = path.with_name("words.terms")
            page = run("publish", "/dev/stdin", language, words, text=native)
            restored = run("--prose", language, words, "source", "/dev/stdin", text=page)
            assert restored == native, (name, language, restored)
    return native


def settings(names):
    for values in product([False, True], repeat=len(names)):
        yield dict(zip(names, values))


def holds(tree, world):
    while isinstance(tree, dict):
        tree = tree["yes" if world[tree["finding"]] else "no"]
    assert type(tree) is bool
    return tree


def check_grounds(native, query, worlds, oracle):
    answer = json.loads(run("why", "/dev/stdin", query, "--json", text=native))
    assert answer["domain"] is True
    for w in worlds:
        actual = [(g["label"], tuple(v for _, v in g["witnesses"]))
                  for g in answer["grounds"] if holds(g["condition"], w)]
        expected = oracle(w)
        assert sorted(actual) == sorted(expected), (query, w, actual, expected)
        assert holds(answer["condition"], w) == bool(expected), (query, w)


def people(world, prefix):
    return {p for p in ("Ari", "Bo") if world[prefix + p[0]]}


def handover(reading, finder, item, world):
    """Sets of actual people and orders of pairs, independent of the grammar."""
    owners = people(world, "owner") if item == "Ring" else {"Ari"}
    given, told = set(), set()
    if (finder, item) == ("Ada", "Ring"):
        given, told = people(world, "gave"), people(world, "told")
    if (finder, item) in [("Cy", "Ring"), ("Ada", "Watch")]:
        given = told = {"Ari"}
    received, informed = owners & given, owners & told
    witnesses = {
        "same": [(p,) for p in received & informed],
        "any": list(product(received, informed)),
        "another": [(p, q) for p in received for q in informed if p != q],
        "every": [()] if owners <= informed else [],
        "nonempty": [(p,) for p in informed if owners <= informed],
    }
    return [("§1", args) for args in witnesses[reading]]


def panel(motion, board, w):
    seated = people(w, "seated") if board == "East" else {"Cy"}
    backed = people(w, "backed") | {"Cy"} if motion == "M" else {"Ari", "Bo"}
    signed = people(w, "signed") | {"Cy"} if motion == "M" else set()
    acts = [("§2(a)", ())] if len(seated & backed) >= 2 else []
    if motion == "N" or w["signedD"]:
        acts += [("§2(b)", (person,)) for person in seated & backed & signed]
    return acts


def distinguish(first, second, query):
    with TemporaryDirectory() as directory:
        left, right = (Path(directory) / name for name in ("a.law", "b.law"))
        left.write_text(first, encoding="utf-8")
        right.write_text(second, encoding="utf-8")
        data = json.loads(run("distinguish", left, right, query, "--json"))
    assert data["gained"] is False and data["lost"] is False
    return data


def replay(native, world, query):
    # Fix the reported facts in the actual book. Ask a closed question.
    lines = []
    for line in native.splitlines():
        if line.startswith("vary "):
            cell, key = line[5:].split(" = ")
            # Leave irrelevant findings open. The query must close anyway.
            if key in world:
                line = ("yes " if world[key] else "no ") + cell
        lines.append(line)
    result = json.loads(run("ask", "/dev/stdin", query, "--full-json", text="\n".join(lines)))
    assert result["domain"] is True and not result["parameters"]
    return result["condition"]


def same_signer(order, worlds):
    # Naming a participant imposes no inequality. Give Dan a seat and
    # make him the only supporter and the only signatory.
    extra = "yes member(Dan,East)\nyes supported(M,Dan)\n"
    changed = order.replace("define adopted", extra + "define adopted")
    world = dict.fromkeys(worlds[0], False)
    query = "adopted(M,East)"
    assert replay(changed, world, query) is False
    world["signedD"] = True
    assert replay(order, world, query) is False
    assert replay(changed, world, query) is True


def compare(drafts, worlds):
    query = "met(Ada,Ring)"
    for a, b in [("same", "any"), ("same", "another"), ("any", "another"), ("every", "nonempty")]:
        result = distinguish(drafts[a], drafts[b], query)
        differences = 0
        for w in worlds:
            expected = bool(handover(a, "Ada", "Ring", w)) != bool(handover(b, "Ada", "Ring", w))
            assert holds(result["disagreement"], w) == expected, (a, b, w)
            differences += int(expected)
        witness = result["witness"]
        assignment = {x["finding"]: x["value"] for x in witness["settings"]}
        assert replay(drafts[a], assignment, query) == witness["before"]
        assert replay(drafts[b], assignment, query) == witness["after"]
        assert witness["before"] != witness["after"]
        print(f"  {a} vs {b} differ on {differences}/{len(worlds)} records. Replayed one.")


def lost():
    original = hereby("source", LOST)
    redraft = check_draft("lost/sections.he", LOST)
    before = json.loads(hereby("structure", original))
    after = json.loads(hereby("structure", redraft))
    # Only one local binder has a new spelling. Check both of its uses
    # explicitly. All other declarations, bodies and labels must be identical.
    for tree, binder in ((before, "p"), (after, "w2")):
        all_owners = next(r for r in tree["relations"] if r["name"] == "returned_to_all")
        scope = all_owners["clauses"][0]["body"][2]
        ref = ["role", binder]
        assert scope == ["every", binder, "Person", ["or",
                         ["not", ["call", "owner", [["role", "i"], ref]]],
                         ["call", "returned_to", [["role", "sender"], ["role", "i"], ref]]]]
        scope[:] = ["checked scope"]
    assert before == after
    for query in ("returned_to_all(לוי,ארנק)", "must_hand_to_occupier(ראובן,מפתח,לוי)",
                  "finder_reported(לוי,שעון,IsraelPolice)", "sale_notice_condition(לוי,שעון)"):
        assert distinguish(original, redraft, query)["disagreement"] is False
    with refuses("no test follows"):
        project(LOST, HERE / "lost", "en", ["returned_to_any"])
    print("Lost property matches the existing assembly up to one local variable name.")


def inventory():
    """Measure syntax before making any assumptions about translation quality."""
    cases = HERE.parents[1] / "cases"
    files = sorted(cases.glob("*/rules.law"))
    total = simple = with_negation = 0
    for path in files:
        dictionaries = {t[8:] for f in path.parent.glob("*.cases")
                        for t in f.read_text(encoding="utf-8").splitlines() if t.startswith("lexicon ")}
        assert len(dictionaries) <= 1
        options = ["--lexicon", path.parent / dictionaries.pop()] if dictionaries else []
        for r in json.loads(run(*options, "structure", path))["relations"]:
            for c in r["clauses"]:
                total += 1
                if not c["witnesses"]:
                    nodes = list(conjuncts(c["body"]))
                    if all(n[0] == "call" for n in nodes):
                        simple += 1
                    elif all(n[0] == "call" or n[0] == "not" and n[1][0] == "call" for n in nodes):
                        with_negation += 1
    print(f"{len(files)} primary files, {total} clauses. Without witnesses, {simple} are direct "
          f"calls or conjunctions of calls and {with_negation} more allow a negated call.")


@contextmanager
def refuses(part):
    try:
        yield
    except ValueError as e:
        assert part in str(e), (part, str(e))
        REFUSALS.append(part)
    else:
        raise AssertionError(f"accepted a case requiring {part}")


def scope_checks():
    path = HERE / "handover/same.en"
    source, book, grounds, _ = read(path)
    lex = Lexicon(path.parent, book, "en")
    title, result, first, second = source.splitlines()
    intro = "\n".join([title, result]) + "\n"
    no_prior = second.replace("and notified", "if the finder notified")
    count = first.replace("an owner", "at least 2 owners")
    another = second.replace("that owner", "another owner of the item")
    for body in (
        no_prior, no_prior.replace("that owner", "another owner of the item"),
        first.replace("an owner", "every owner") + "\n" + second, count + "\n" + second,
        first.replace("the finder", "an owner of the item") + ".",
        first.replace("the finder ", "") + ".",
        first + "\n" + second.replace("that owner", "the owner"),
        first + "\n" + second.replace("notified that owner", "did not notify every owner of the item"),
        first + "\n" + second.replace("notified that owner", "did not notify an owner of the item"),
        first + ".\n\n[§2]\n" + result + "\n" + no_prior,
    ):
        with refuses("no well-scoped reading"):
            parse(intro + body, lex)
    for next_step in [second, another]:
        with refuses("ambiguous phrase or antecedent"):
            parse(intro + first + "\n" + another[:-1] + "\n" + next_step, lex)
    with refuses("repeats"):
        parse(source + "\n" + source, lex)
    with refuses("incomplete set"):
        Interface(LOST, ["1 Title"])
    with refuses("existing clause"):
        Interface(LOST, ["1 Typo"])
    with refuses("coverage"):
        Interface(HERE.parents[1] / "books/mandate.law", heads=["effective"])
    negative = parse(source.replace("notified", "did not notify"), lex)
    assert "not notified(finder, i, w1)" in compile_book(book, negative)
    assert "לא הודיע על האבדה לאותו אדם" in render(negative, Lexicon(path.parent, book, "he"))
    # An explicit actor change and a repeated actor are different.
    changed = source.replace("notified that owner", "that owner notified the finder")
    other = parse(changed, lex)
    assert "notified(w1, i, finder)" in compile_book(book, other)
    assert "אותו אדם הודיע על האבדה למוצא" in render(other, Lexicon(path.parent, book, "he"))
    assert "and the finder notified" in render(grounds, lex, True)
    quoted = parse(source.replace("§1", 'for "return" if given'), lex)
    assert 'under "for ""return"" if given"' in compile_book(book, quoted)
    print("Rejected dangling references, hidden scope, ambiguous antecedents and incomplete edits.")


def visible_people():
    path = HERE / "handover/same.en"
    source, book, _, _ = read(path)
    lex = Lexicon(path.parent, book, "en")
    start = source.split("if ", 1)[0]
    singular = start + "if the finder notified an owner of the item about the item."
    count = singular.replace("an owner", "at least one owner")
    books = [compile_book(book, parse(text, lex)) for text in (singular, count)]
    query = "met(Ada,Ring)"
    assert distinguish(*books, query)["disagreement"] is False
    # At least one owner was notified, and in this record both were.
    world = dict(ownerA=True, ownerB=True, toldA=True, toldB=True)
    for native, expected in zip(books, [[["w1", "Ari"], ["w1", "Bo"]], []]):
        why = json.loads(run("why", "/dev/stdin", query, "--json", text=native))
        active = [g for g in why["grounds"] if holds(g["condition"], world)]
        assert len(active) == (len(expected) or 1)
        assert [w for g in active for w in g["witnesses"]] == expected
    more = "\nand handed the item to that owner."
    parse(singular[:-1] + more, lex)
    with refuses("no well-scoped reading"):
        parse(count[:-1] + more, lex)
    print("One witness and a count of at least one agree on answers but expose different people.")


def participants(path, world):
    """Try actual recipients for each successive mention in a ring record."""
    owners = people(world, "owner")
    recipients = (owners & people(world, "gave"), owners & people(world, "told"))
    ways = [()]
    for i, phrase in enumerate(path):
        eligible = recipients[i % 2]
        if phrase == "an owner":
            ways = [w + (p,) for w in ways for p in eligible]
        elif phrase == "that owner":
            ways = [w for w in ways if w[0] in eligible]
        elif phrase == "another owner":
            ways = [w + (p,) for w in ways for p in eligible if p != w[0]]
        elif phrase == "every owner":
            if eligible != owners:
                return []
        elif len(eligible) < {"at least one owner": 1, "at least 2 owners": 2}[phrase]:
            return []
    return ways


def sequences(worlds):
    """Cross language and scope boundaries, independently of which evidence is true."""
    folder = HERE / "handover"
    book = Interface(folder / "book.law")
    en, he, de = (Lexicon(folder, book, lang) for lang in ("en", "he", "de"))
    start = (folder / "same.en").read_text(encoding="utf-8").split("if ")[0]
    phrases = ["an owner", "that owner", "another owner", "every owner",
               "at least one owner", "at least 2 owners"]
    accepted, rejected = [], 0
    for length in range(1, 5):
        for path in product(phrases, repeat=length):
            lines, live, valid = [], 0, True
            for i, phrase in enumerate(path):
                if phrase in ("that owner", "another owner") and live != 1:
                    valid = False
                live += int(phrase in ("an owner", "another owner"))
                noun = phrase if phrase == "that owner" else phrase + " of the item"
                prefix = "and" if i else "if the finder"
                lines.append(prefix + (f" notified {noun} about the item" if i % 2
                                       else f" handed the item to {noun}"))
            source = start + "\n".join(lines) + ".\n"
            if valid:
                grounds = parse(source, en)
                assert render(grounds, en) == source
                render(grounds, he)
                render(grounds, de)
                accepted.append((path, replace(grounds[0], label=" / ".join(path))))
            else:
                try:
                    parse(source, en)
                except ValueError as e:
                    assert "ambiguous" in str(e) or "no well-scoped" in str(e)
                    rejected += 1
                else:
                    raise AssertionError(source)
    # Give each sequence a separate label. One native explanation per
    # batch then exposes every successful sequence and all of its witnesses.
    for start in range(0, len(accepted), 60):
        batch = accepted[start:start+60]
        native = compile_book(book, [g for _, g in batch])
        check_grounds(native, "met(Ada,Ring)", worlds,
                      lambda w: [(g.label, args) for path, g in batch for args in participants(path, w)])
    print(f"Up to four steps. {len(accepted)} sequences recovered in three languages, {rejected} refused."
          f" {len(accepted)*len(worlds)} sets of witnesses matched.")


def inflection(native):
    reverse = check_draft("handover/reversed.de")
    assert distinguish(native, reverse, "met(Ada,Ring)")["disagreement"] is False
    folder = HERE / "handover"
    source, book, grounds, _ = read(folder / "reversed.de")
    de = Lexicon(folder, book, "de")
    assert "einem Eigentümer der Fundsache" in project(native, folder, "de", ["met"])
    assert "diesen Eigentümer" in project(native, folder, "de", ["met"])
    assert "diesem Eigentümer" in render(grounds, de)
    with refuses("no well-scoped"):
        parse(source.replace("diesem Eigentümer", "diesen Eigentümer"), de)
    with TemporaryDirectory() as tmp:
        for name in ("words.terms", "nouns.terms"):
            (Path(tmp) / name).write_bytes((folder / name).read_bytes())
        with refuses("missing form"):
            render(grounds, Lexicon(Path(tmp), book, "de"))
    print("Case follows the receiving field when the two events exchange places.")


def vocabulary_checks():
    folder = HERE / "handover"
    source, book, grounds, native = read(folder / "same.en")
    words = (folder / "words.terms").read_text(encoding="utf-8")
    nouns = (folder / "nouns.terms").read_text(encoding="utf-8")
    with TemporaryDirectory() as tmp:
        work = Path(tmp)

        def using(table=words, phrases=nouns):
            (work / "words.terms").write_text(table, encoding="utf-8")
            (work / "nouns.terms").write_text(phrases, encoding="utf-8")
            return Lexicon(work, book, "en")

        for table, reason in (
            (words.replace("sender:Person, recipient:Person", "recipient:Person, sender:Person"), "wording"),
            (words.replace("$(sender) handed", "$(recipient) handed"), "one mention"),
            (words.replace("$(sender) handed", "someone handed"), "one mention"),
            (words.replace("subject notified | 1", "subject notified | 2"), "come first"),
            (words.replace("noun role finder", "noun role absent"), "declared role"),
        ):
            with refuses(reason):
                using(table)
        with refuses("one mention"):
            using(phrases=nouns.replace("an owner of $(item)", "an owner"))
        # There is still one English reading, but the target vocabulary
        # gives handover and notice exactly the same Hebrew form.
        collision = words.replace("הודיע על $(item)", "מסר את $(item)")
        assert parse(source, using(collision)) == grounds
        with refuses("ambiguous"):
            render(grounds, Lexicon(work, book, "he"))
        # An article is not a test on the first letter of a name.
        using(words + "value Ada | Helen | הלן | Helen\n")
        hebrew = Lexicon(work, book, "he")
        assert hebrew.realize("ל$(recipient)", "notified", {"recipient": "@Ada"}) == "להלן"
        # Word order can change freely if the slots keep their meanings.
        exact = "$(sender) notified $(recipient) about $(item)"
        for order in permutations(("$(sender)", "$(recipient)", "$(item)")):
            lex = using(words.replace(exact, " / ".join(order)).replace("subject notified | 1", "subject notified | -"))
            render(grounds, lex)
        # Swapping two people in a *well-typed* gloss fools even a
        # bidirectional grammar. The case comparison must catch this.
        wrong = using(words.replace(exact, "$(recipient) notified $(sender) about $(item)")
                      .replace("subject notified | 1", "subject notified | 3"))
        reversed_roles = parse(source, wrong)
        assert render(reversed_roles, wrong) == source
        assert reversed_roles != grounds
        erroneous = compile_book(book, reversed_roles)
        assert distinguish(native, erroneous, "met(Ada,Ring)")["witness"] is not None
        page = run("publish", "/dev/stdin", "en", work / "words.terms", text=erroneous)
        assert run("--prose", "en", work / "words.terms", "source", "/dev/stdin", text=page) == erroneous
        print("Six slot orders preserved. A reversed gloss passed recovery and failed the case test.")


def main():
    rings = list(settings("ownerA ownerB gaveA gaveB toldA toldB".split()))
    drafts = {}
    for name in ("same.en", "any.en", "another.he", "every.he", "nonempty.en"):
        reading = name.split(".")[0]
        drafts[reading] = check_draft("handover/" + name)
        for f, i in product(("Ada", "Ari", "Bo", "Cy"), ("Ring", "Watch")):
            check_grounds(drafts[reading], f"met({f},{i})", rings, lambda w: handover(reading, f, i, w))
    print("Handover agrees on answers, labels and witnesses for 5 drafts × 8 questions × 64 records.")
    compare(drafts, rings)
    order = check_draft("panel/order.he")
    worlds = list(settings("seatedA seatedB backedA backedB signedA signedB signedD".split()))
    for m, b in product(("M", "N"), ("East", "West")):
        check_grounds(order, f"adopted({m},{b})", worlds, lambda w: panel(m, b, w))
    same_signer(order, worlds)
    print("Standing orders agree on answers, labels and witnesses for 4 questions × 128 records.")
    lost()
    scope_checks()
    visible_people()
    vocabulary_checks()
    inflection(drafts["same"])
    sequences(rings)
    print(f"{len(REFUSALS)} expected refusals checked.")
    inventory()


if __name__ == "__main__":
    main()
