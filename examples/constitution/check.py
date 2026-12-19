"""Run the provision index, contracts and independent examples from the repo root."""
from collections import Counter
from functools import cache
from itertools import product
import json
from pathlib import Path
import sys
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
LAW = HERE.parents[1] / ".lake/build/bin/law"
sys.path.insert(0, str(HERE.parents[1] / "lawbooks/us-constitution"))
from provisions import index as provisions

QUERIES = {
    "I.2.1": ("congress", "house_elector(Lee,Maine)"),
    "I.2.2": ("congress", "house_qualifications(Lee,Maine)"),
    "I.3.3": ("congress", "senate_qualifications(Reed,Maine)"),
    "A.XVII": ("congress", "senate_elector(Lee,Maine)"),
    "I.3.1": ("presidency", "full_count(for_president)"),
    "I.7.2": ("legislation", "enacted()"),
    "II.1.2": ("presidency", "full_count(for_vice)"),
    "II.1.5": ("presidency", "eligible_for_office(Adams)"),
    "III.3.1": ("treason", "clears_treason_tests()"),
    "IV.3.1": ("union", "admission_clears_test()"),
    "V": ("amendment", "valid(Z,20300102)"),
    "VI.2": ("legislation", "federal_priority()"),
    "VII": ("union", "established_between(DE,PA)"),
    "A.I": ("legislation", "speech_violation()"),
    "A.XII": ("eligibility", "eligible_for_vice(Johnson)"),
    "A.XV.1": ("grounds", "race_violation(federal_general)"),
    "A.XVIII.1": ("prohibition", "prohibition(19200117)"),
    "A.XVIII.3": ("prohibition", "timely(XVIII)"),
    "A.XIX": ("grounds", "sex_violation(federal_primary)"),
    "A.XX.1": ("presidency", "new_term_authority(Johnson,720)"),
    "A.XX.3": ("presidency", "acting_at_start(Johnson)"),
    "A.XXI.1": ("prohibition", "repealed(XVIII,19331205)"),
    "A.XXI.3": ("prohibition", "timely(XXI)"),
    "A.XXII.1": ("presidency", "election_bar(Adams)"),
    "A.XXIII.1": ("presidency", "district_electors(3)"),
    "A.XXIV.1": ("voting", "readings_differ(federal_primary)"),
    "A.XXV.1": ("presidency", "president_now(Johnson)"),
    "A.XXV.2": ("presidency", "vice_now(Clay)"),
    "A.XXV.3": ("presidency", "acting_now(Johnson)"),
    "A.XXV.4": ("dispute", "unable(Adams)"),
    "A.XXVI.1": ("voting", "age_violation(municipal)"),
    "A.XXVII": ("legislation", "pay_delay()"),
}


def index():
    rows = provisions()
    if set(QUERIES) != {k for k, (_, _, file, _) in rows.items() if file}:
        raise ValueError("Every executable provision needs a developer check")
    for key, (_, query) in QUERIES.items():
        if query.split("(")[0] != rows[key][3].split("(")[0]:
            raise ValueError((key, query, rows[key]))
    return {key: (point, grade, *QUERIES.get(key, (None, "")))
            for key, (point, grade, _, _) in rows.items()}


def law(command, book, *args, status=0):
    file = book if isinstance(book, Path) else HERE / (book + ".parts")
    call = [LAW, command, file, *args]
    result = subprocess.run(call, text=True, capture_output=True)
    if result.returncode != status:
        raise AssertionError((call, result.stdout, result.stderr))
    return result.stdout.strip()


@cache
def question(book, target):
    answer = json.loads(law("why", book, target, "--json"))
    if answer["domain"] is not True:
        raise AssertionError((book, target, "unexpected restriction of the fixture"))
    return answer


def evaluate(tree, facts):
    while not isinstance(tree, bool):
        tree = tree["yes" if facts[tree["finding"]] else "no"]
    return tree


def compare(book, names, reference):
    for bits in product([False, True], repeat=len(names)):
        facts = dict(zip(names, bits))
        for target, expected in reference(*bits).items():
            observed = evaluate(question(book, target)["condition"], facts)
            if observed != expected:
                raise AssertionError((book, target, facts, expected, observed))


def offices(chosen, dead, barred, left, notice):
    # Assign one title and one exerciser separately, in chronological order.
    successor = chosen and dead
    start = "Johnson" if successor else "Adams" if chosen and not barred else None
    now = "Johnson" if start == "Adams" and left else start
    powers = "Adams" if now == "Adams" and not notice else "Johnson"
    return {
        "president_elect(Adams)": chosen, "vice_elect(Johnson)": True,
        "succeeds_at_start(Johnson)": successor, "acting_at_start(Johnson)": start is None,
        "new_term_authority(Johnson,719)": False, "new_term_authority(Johnson,720)": start != "Adams",
        "president_now(Johnson)": now == "Johnson", "president_now(Adams)": now == "Adams",
        "acting_now(Johnson)": powers == "Johnson" and now != "Johnson",
        "exercises(Johnson)": powers == "Johnson", "exercises(Adams)": powers == "Adams",
        "vice_now(Clay)": now == "Johnson", "must_nominate()": now == "Johnson",
    }


def bill(timely, prevented, votes, election, speech):
    enacted = votes if timely else not prevented
    return {"enacted()": enacted, "pay_delay()": enacted and not election,
            "speech_violation()": enacted and speech,
            "federal_priority()": enacted and election and not speech}


def proposals(votes, application, text, ratified, consent):
    proposed = votes or (application and text)
    return {"must_call()": application, "proposed()": proposed,
            "valid(Z,20300101)": False, "operative(Z,20300102)": proposed and ratified and consent}


def examples():
    compare("congress", ["twenty_five", "seven", "home", "elector", "thirty", "nine"],
            lambda age, citizen, home, elector, mature, nine: {
                "house_elector(Lee,Maine)": elector, "senate_elector(Lee,Maine)": elector,
                "house_qualifications(Lee,Maine)": age and citizen and home,
                "house_qualifications(Lee,Vermont)": age and citizen and not home,
                "senate_qualifications(Lee,Maine)": False,
                "house_qualifications(Reed,Maine)": True,
                "senate_qualifications(Reed,Maine)": mature and nine})
    compare("presidency", ["thirteenth", "death", "long_service", "resigned", "notice"], offices)
    compare("eligibility", ["thirteenth", "long_service", "broad"], lambda chosen, barred, broad: {
        "eligible_for_vice(Johnson)": not broad, "eligible_for_election(Johnson)": False,
        "needs_statutory_rule()": broad and (not chosen or barred)})
    compare("dispute", ["thirteenth", "long_service", "last_vote"], lambda chosen, barred, votes: {
        "unable(Adams)": chosen and not barred and votes,
        "exercises(Adams)": chosen and not barred and not votes,
        "president_now(Adams)": chosen and not barred})
    compare("legislation", ["timely_return", "prevented", "last_vote", "election", "abridges"], bill)
    compare("amendment", ["last_vote", "third_application", "convention_text", "third_assent", "consent"],
            proposals)
    compare("voting", ["unpaid", "other", "sufficient", "eighteen"], lambda unpaid, other, broad, adult: {
        "tax_violation(federal_general)": unpaid, "tax_violation(municipal)": False,
        "tax_violation(federal_primary)": unpaid and (not other or broad),
        "readings_differ(federal_primary)": unpaid and other, "voting_violation(municipal)": adult})
    compare("treason", ["aid", "same_act", "confession"], lambda aid, same, confession: {
        "clears_treason_tests()": aid and (same or confession)})
    compare("union", ["ninth", "second", "admitted"], lambda ninth, consent, act: {
        "established_between(DE,PA)": ninth, "established_between(DE,VA)": False,
        "admission_clears_test()": consent and act})
    compare("prohibition", [], lambda: {"prohibition(19200116)": False, "prohibition(19200117)": True,
            "repealed(XVIII,19331205)": True, "prohibition(19331205)": False})
    for election, ground in [("federal_primary", "Denial under XIX"), ("federal_general", "Denial under XV")]:
        grounds = question("grounds", f"voting_violation({election})")["grounds"]
        if [g["label"] for g in grounds if g["condition"] is not False] != [ground]:
            raise AssertionError(grounds)


def changes(tmp):
    # Change the evidence in the assembled source, retaining every rule and assumption.
    @cache
    def source(book):
        return law("source", book)

    def alter(book, *pairs):
        text = source(book)
        for old, new in pairs:
            if text.splitlines().count(old) != 1:
                raise AssertionError((book, old))
            text = "\n".join(new if s == old else s for s in text.splitlines())
        file = tmp / "variant.law"
        file.write_text(text + "\n")
        return file

    def expect(book, target, expected, *flags):
        got = law("ask", book, target, *flags)
        if got != expected:
            raise AssertionError((target, expected, got))

    # The constitutional test must work independently of our local denial rule.
    client = tmp / "provider.parts"
    client.write_text(f"include {HERE.parents[1]}/lawbooks/us-constitution/voting.parts\nrecord provider.law\n")
    (tmp / "provider.law").write_text("""type Election = primary
type Age = 21
yes voter_age(21)
yes federal_primary_election(primary)
yes sufficient_ground_counts()
yes tax_ground(primary)
no tax_decisive(primary)
vary tax_unpaid() = unpaid
vary denied(primary) = refused
""")
    expect(client, "tax_violation(primary)", "(?refused ∧ ?unpaid)")

    for key, before, after in [("age", 35, 34), ("residence", 14, 13)]:
        under = alter("presidency", (f"yes {key}(Adams, {before})", f"yes {key}(Adams, {after})"))
        expect(under, "eligible_for_office(Adams)", "never")
    expect("presidency", "eligible_for_office(Adams)", "always")
    expect("presidency", "district_base(1)", "always")
    excess = alter("presidency", ("yes poll.tally(for_president, Adams, 37)",
                                 "yes poll.tally(for_president, Adams, 38)"),
                   ("type poll.V = 3, 15, 16, 23, 26, 33, 34, 37, 41, 47, 77, 84, 99, 147",
                    "type poll.V = 3, 15, 16, 23, 26, 33, 34, 38, 41, 47, 77, 84, 99, 147"))
    expect(excess, "full_count(for_president)", "never")
    expect("congress", "house_elector(Lee,Maine)", "?elector", "--without", "XVII State elector standard")
    expect("congress", "senate_elector(Lee,Maine)", "never", "--without", "XVII State elector standard")
    equal = alter("presidency", ("yes district_house_equivalent(2)", "yes district_house_equivalent(1)"))
    expect(equal, "full_count(for_president)", "always")
    missing = alter("presidency", ("yes final_count(for_president)", "no final_count(for_president)"))
    if "awaiting certified(for_president)" not in law("ask", missing, "president_elect(Adams)"):
        raise AssertionError("missing certification became a lost election")
    if "returns_checked" not in law("verify", missing, HERE / "presidency.contract", status=2):
        raise AssertionError("incomplete record passed the contract")
    expect(alter("presidency", ("yes majority_confirms(Senate)", "")), "vice_now(Clay)", "never")
    expect(alter("dispute", ("yes renewal_gap(4)", "yes renewal_gap(5)")), "unable(Adams)", "never")
    for sitting, day, expected in [(True, 22, "never"), (False, 23, "?last_vote"), (False, 24, "never")]:
        case = alter("dispute", ("yes sitting()", "yes sitting()" if sitting else "no sitting()"),
                     ("yes since_renewal(21)", f"yes since_renewal({day})"),
                     ("yes decision_after(21)", f"yes decision_after({day})"))
        expect(case, "continues()", expected)
    for d, expected in [(20, "always"), (21, "never")]:
        case = alter("dispute", ("yes since_renewal(21)", f"yes since_renewal({d})"),
                     ("yes decision_after(21)", ""))
        expect(case, "continues()", expected)
    expect("legislation", "expired(11)", "never")
    expect("legislation", "expired(12)", "always")
    signed = alter("legislation", ("vary returned_with_objections(12) = timely_return", "yes signed(12)"),
                   ("vary returned_with_objections(13) = not timely_return", ""))
    expect(signed, "enacted()", "always")
    incomplete = alter("legislation", ("yes counted(House, 9)", ""))
    if "awaiting vote.reported(House)" not in law("ask", incomplete, "vote.passed(House)"):
        raise AssertionError("empty roll silently decided the vote")
    expect("prohibition", "prohibition(19331205)", "always", "--without", "XXI.1 Repeal")
    expect("grounds", "voting_violation(federal_primary)", "never", "--without", "XIX Sex")
    expect("grounds", "voting_violation(federal_general)", "always", "--without", "XIX Sex")
    expect("voting", "tax_ground(federal_primary)", "never", "--without", "Local tax qualification")


def main():
    rows = index()
    print("Indexed", len(rows), "units", dict(Counter(r[1] for r in rows.values())))
    for _, _, book, target in rows.values():
        if book:
            question(book, target)
    for book in ["presidency", "dispute"]:
        law("verify", book, HERE / "presidency.contract")
    for book in ["amendment", "legislation", "dispute", "prohibition"]:
        law("verify", book)
    law("concepts", "amendment", HERE / "legislation.parts", HERE / "dispute.parts")
    examples()
    with TemporaryDirectory() as directory:
        changes(Path(directory))
    print("Constitution · indexed questions, contracts, paired readings, timelines and evidence changes passed")


if __name__ == "__main__":
    main()
