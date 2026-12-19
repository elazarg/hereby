"""Build a guide with compiled answers and links into Law's unmodified book explorer."""
from pathlib import Path
import sys

from check import HERE, index, question
from provisions import source

sys.path.insert(0, str(HERE.parents[1] / "views"))
from audit import payload_of, standalone

# Editorial prompts and starting settings only. All outcomes and grounds
# come from the same CLI as the tests. Names are local to each assembly.
chapters = {
    "presidency": ("Who exercises the powers?",
        "In a hypothetical federation of 24 states, no presidential candidate has an electoral majority. "
        "Twelve states back Adams in the House. Johnson has won the vice presidency. "
        "Try removing the thirteenth vote, then compare death before noon with inability after noon.",
        ["thirteenth"], [
        ("A.XII", "president_elect(Adams)", "Has the House chosen Adams?"),
        ("A.XXII.1", "election_bar(Adams)", "Does the election limit bar Adams?"),
        ("A.XX.3", "president_at_start(Johnson)", "Does Johnson become President at noon?"),
        ("A.XX.3", "acting_at_start(Johnson)", "Does Johnson act as President at noon?"),
        ("A.XXV.1", "president_now(Adams)", "Does Adams still hold the office at review?"),
        ("A.XXV.1", "president_now(Johnson)", "Does Johnson hold the office at review?"),
        ("A.XXV.3", "exercises(Johnson)", "Does Johnson exercise presidential powers at review?"),
        ("A.XXV.2", "vice_now(Clay)", "Does the confirmed nominee Clay take the vacant vice presidency?")]),
    "eligibility": ("A former President",
        "Johnson, the vice-presidential choice, has already won two presidential elections. "
        "Compare two readings of the connection between Amendments XII and XXII.", [], [
        ("A.XXII.1", "eligible_for_election(Johnson)", "Can Johnson be elected President again?"),
        ("A.XII", "eligible_for_vice(Johnson)", "Does Johnson meet the vice-presidential test?"),
        ("A.XX.3", "needs_statutory_rule()", "Does this case require a further succession rule?")]),
    "dispute": ("Contested restoration",
        "Adams declares recovery. Johnson and the required majority renew their declaration on day four. "
        "With Congress in session, the decision comes on day 21. The House votes six of nine in favor of inability.",
        ["thirteenth"], [
        ("A.XXV.4", "vote.passed(Senate)", "Does the Senate reach two thirds?"),
        ("A.XXV.4", "president_now(Adams)", "Does Adams hold the office?"),
        ("A.XXV.4", "unable(Adams)", "Does the inability determination stand?"),
        ("A.XXV.4", "exercises(Johnson)", "Does Johnson exercise the powers?")]),
    "congress": ("Voters and members",
        "In Maine, vary Lee’s qualifications as a voter separately from the tests for holding office. "
        "Reed is an inhabitant of Maine at election. The two candidates are near different thresholds.",
        ["home", "twenty_five", "seven", "elector", "thirty"], [
        ("I.2.1", "house_elector(Lee,Maine)", "Does Lee meet the state voter standard for the House?"),
        ("A.XVII", "senate_elector(Lee,Maine)", "And for the Senate?"),
        ("I.2.2", "house_qualifications(Lee,Maine)", "Does Lee meet the House qualifications for Maine?"),
        ("I.2.2", "house_qualifications(Lee,Vermont)", "And for Vermont?"),
        ("I.3.3", "senate_qualifications(Reed,Maine)", "Does Reed meet the Senate qualifications for Maine?")]),
    "legislation": ("From bill to binding law",
        "Both houses pass a bill changing congressional pay. The President returns it on day 12 or 13. "
        "Days 3 and 10 are Sundays. A conflicting state rule is stipulated. Speech abridgment is an outside judgment.",
        ["timely_return", "last_vote"], [
        ("I.7.2", "veto()", "Was the return timely?"),
        ("I.7.2", "enacted()", "Did the bill become law under the procedure?"),
        ("A.XXVII", "pay_delay()", "Is the pay change still delayed?"),
        ("A.I", "speech_violation()", "Does the speech restriction apply?"),
        ("VI.2", "federal_priority()", "Does the federal measure prevail in this dispute?")]),
    "amendment": ("Changing the Constitution",
        "Four states. A proposal would take equal Senate suffrage from Delaware. Two legislatures have ratified. "
        "A convention vote in the third state cannot replace the required legislative ratification.",
        ["last_vote", "third_assent"], [
        ("V", "must_call()", "Is Congress required to call a convention?"),
        ("V", "proposed()", "Is there a proposal through either route?"),
        ("V", "entrenched(Z)", "Does the equal suffrage proviso block the change?"),
        ("V", "valid(Z,20300102)", "Is the amendment valid by the second day?")]),
    "prohibition": ("A rule repeals a rule",
        "The stipulated historical dates place ratification, commencement and repeal at three distinct points.", [], [
        ("A.XVIII.3", "valid(XVIII,19190116)", "Was XVIII ratified by 16 January 1919?"),
        ("A.XVIII.1", "prohibition(19200116)", "Is the prohibition in effect on the first anniversary?"),
        ("A.XVIII.1", "prohibition(19200117)", "And on the following day?"),
        ("A.XXI.1", "repealed(XVIII,19331205)", "Has XXI repealed XVIII by 5 December 1933?"),
        ("A.XXI.1", "prohibition(19331205)", "Does the federal prohibition still apply then?")]),
    "voting": ("Why was a voter excluded?",
        "The state imposes a tax condition. Compare a test asking whether payment would change the outcome "
        "with one asking whether the tax ground applies at all. These are illustrative readings.",
        ["unpaid", "other"], [
        ("A.XXIV.1", "denied(federal_primary)", "Is the citizen excluded from the federal primary?"),
        ("A.XXIV.1", "tax_decisive(federal_primary)", "Would payment alone reverse the denial?"),
        ("A.XXIV.1", "tax_violation(federal_primary)", "Does the denial fail the selected constitutional test?"),
        ("A.XXIV.1", "readings_differ(federal_primary)", "Do the two readings disagree?"),
        ("A.XXVI.1", "voting_violation(municipal)", "Does the separate municipal age exclusion fail the age test?")]),
    "grounds": ("Grounds of denial",
        "A separate record supplies the grounds for two denials. Open each result to compare the amendments.", [], [
        ("A.XV.1", "voting_violation(federal_general)", "Is the general election denial covered?"),
        ("A.XIX", "voting_violation(federal_primary)", "Is the primary denial covered?")]),
    "treason": ("Two witnesses to what?",
        "Ada testifies to the first overt act. Bea testifies to one of two acts. The record supplies adherence "
        "to enemies and excludes levying war. These are necessary tests for a conviction.", ["aid"], [
        ("III.3.1", "conduct()", "Is the conduct threshold met?"),
        ("III.3.1", "corroborated(first)", "Do two witnesses identify the first act?"),
        ("III.3.1", "proof()", "Is either form of proof present?"),
        ("III.3.1", "clears_treason_tests()", "Are both conditions met?")]),
    "union": ("Forming a union",
        "Two separate situations. Eight conventions have ratified at founding. In a later hypothetical junction, "
        "Congress and one of the two affected legislatures have consented.", [], [
        ("VII", "established_between(DE,PA)", "Is the Constitution established between Delaware and Pennsylvania?"),
        ("VII", "established_between(DE,VA)", "And between Delaware and the nonratifying Virginia?"),
        ("IV.3.1", "consents_complete()", "Have all required parties consented to the junction?"),
        ("IV.3.1", "admission_clears_test()", "Did an admission take place with those consents?")])
}

settings = {
    "twenty_five": "Lee is 25 instead of 24",
    "seven": "Lee has been a citizen for seven years instead of six",
    "home": "Lee inhabited Maine at election instead of Vermont",
    "elector": "Lee meets the state voter standard in Maine",
    "thirty": "Reed is 30 instead of 29",
    "nine": "Reed has been a citizen for nine years instead of eight",
    "thirteenth": "A thirteenth state backs Adams",
    "long_service": "Adams served over two years of another’s term before one prior election",
    "death": "Adams dies before the term begins",
    "resigned": "Adams resigns if in office",
    "notice": "Adams declares inability if in office",
    "broad": "Apply the election limit to vice-presidential eligibility",
    "last_vote": "Four of six senators agree, up from three",
    "timely_return": "Return on day 12 instead of day 13",
    "prevented": "Adjournment prevents timely return in the late branch",
    "election": "A House election intervenes after enactment",
    "abridges": "The measure abridges freedom of speech",
    "third_application": "A third state applies for a convention",
    "convention_text": "The convention proposes this text if properly called",
    "third_assent": "The third legislature ratifies on day two",
    "consent": "Delaware consents to the loss",
    "unpaid": "The citizen has not paid the tax",
    "other": "A second ground excludes the voter in the primary",
    "sufficient": "Count the tax ground even if payment would not help",
    "eighteen": "The voter has turned 18",
    "aid": "Aid and comfort are established",
    "same_act": "Bea also testifies to the first act",
    "confession": "There is a confession in open court",
    "ninth": "A ninth convention ratifies",
    "second": "The second legislature consents",
    "admitted": "Congress acts to admit the new state",
}


def variables(tree):
    if isinstance(tree, bool):
        return set()
    return {tree["finding"]} | variables(tree["yes"]) | variables(tree["no"])


def main():
    out = Path(".lake/constitution-dev")
    out.mkdir(parents=True, exist_ok=True)
    rows = index()
    books = {}
    for book, (title, intro, initial, queries) in chapters.items():
        answers = []
        used = set()
        for unit, query, prompt in queries:
            if unit not in rows:
                raise ValueError(unit)
            result = question(book, query)
            active = [g for g in result["grounds"] if g["condition"] is not False]
            for entry in [result, *active]:
                used |= variables(entry["condition"])
            answers.append(dict(unit=unit, source=source(unit), prompt=prompt, query=query,
                                condition=result["condition"], grounds=active))
        if used - settings.keys() or set(initial) - used:
            raise ValueError((book, used, initial))
        books[book] = dict(title=title, intro=intro, initial=initial, answers=answers,
                           settings={k: v for k, v in settings.items() if k in used})
        page = standalone(Path("examples/constitution") / (book + ".parts"))
        (out / (book + ".html")).write_text(page)
    catalogue = [dict(key=k, point=p, grade=g, book=b, query=q, source=source(k))
                 for k, (p, g, b, q) in rows.items()]
    data = payload_of(dict(books=books, catalogue=catalogue))
    (out / "index.html").write_text((HERE / "guide.html").read_text().replace("/*DATA*/{}", data))
    print(out / "index.html")


if __name__ == "__main__":
    main()
