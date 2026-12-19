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
    "II.1.4": ("electoral", "uniform_day()"),
    "A.XX.4": ("electoral", "death_case(House,Cy)"),
    "I.4.2": ("assembly", "original_day(19321205)"),
    "A.XX.2": ("assembly", "proper_start(19340104,719)"),
    "A.XX.5": ("assembly", "sections_in_force(19331015)"),
    "I.2.1": ("congress", "house_elector(Lee,Maine)"),
    "I.2.2": ("congress", "house_qualifications(Lee,Maine)"),
    "I.2.4": ("chambers", "election_writ(House)"),
    "I.2.5": ("impeachment", "impeached(bribery)"),
    "I.3.1": ("presidency", "full_count(for_president)"),
    "I.3.3": ("congress", "senate_qualifications(Reed,Maine)"),
    "I.3.4": ("chambers", "vice_vote()"),
    "I.3.5": ("chambers", "pro_tempore()"),
    "I.3.6": ("impeachment", "convicted(bribery)"),
    "I.3.7": ("impeachment", "excessive_judgment()"),
    "I.4.1": ("chambers", "federal_election_rule()"),
    "I.5.1": ("chambers", "business_quorum(House)"),
    "I.5.2": ("chambers", "expulsion_threshold(House)"),
    "I.5.3": ("chambers", "journal_required(House)"),
    "I.5.4": ("chambers", "adjournment_bar(House)"),
    "I.6.1": ("offices", "arrest_privilege()"),
    "I.6.2": ("offices", "appointment_bar()"),
    "I.7.1": ("review", "origination_bar(budget)"),
    "I.7.2": ("legislation", "enacted(pay)"),
    "I.7.3": ("chambers", "present_resolution()"),
    "I.8.1": ("powers", "fiscal_power(excise)"),
    "I.8.2": ("powers", "credit_power(loan)"),
    "I.8.3": ("powers", "commerce_power(trade)"),
    "I.8.4": ("powers", "uniform_law_power(bankruptcy)"),
    "I.8.5": ("powers", "monetary_power(coinage)"),
    "I.8.6": ("powers", "counterfeiting_power(counterfeit)"),
    "I.8.7": ("powers", "postal_power(road)"),
    "I.8.8": ("powers", "creative_power(patent)"),
    "I.8.9": ("powers", "court_power(court)"),
    "I.8.10": ("powers", "offences_power(offence)"),
    "I.8.11": ("powers", "war_power(declaration)"),
    "I.8.12": ("powers", "army_power(force)"),
    "I.8.13": ("powers", "navy_power(fleet)"),
    "I.8.14": ("powers", "forces_power(orders)"),
    "I.8.15": ("powers", "call_power(callout)"),
    "I.8.16": ("powers", "militia_power(command)"),
    "I.8.17": ("powers", "enclave_power(fort)"),
    "I.8.18": ("review", "incidental_power(records)"),
    "I.9.2": ("limits", "suspension_bar(pause)"),
    "I.9.3": ("limits", "forbidden_legislation(penalty)"),
    "I.9.4": ("limits", "apportionment_bar(head)"),
    "I.9.5": ("limits", "export_bar(shipment)"),
    "I.9.6": ("limits", "port_bar(harbor)"),
    "I.9.7": ("limits", "treasury_bar(draw)"),
    "I.9.8": ("limits", "nobility_bar(honor)"),
    "I.10.1": ("limits", "unconditional_state_bar(tender)"),
    "I.10.2": ("limits", "state_duty_bar(border)"),
    "I.10.3": ("limits", "state_consent_bar(mobilize)"),
    "II.1.2": ("presidency", "full_count(for_vice)"),
    "II.1.5": ("presidency", "eligible_for_office(Adams)"),
    "II.1.7": ("service", "pay_violation(executive)"),
    "II.1.8": ("service", "entry_violation()"),
    "II.2.1": ("service", "commands(militia)"),
    "II.2.2": ("offices", "appointment_route(court)"),
    "II.2.3": ("offices", "commission_current()"),
    "II.3": ("chambers", "presidential_adjournment()"),
    "II.4": ("impeachment", "removal_due(Adams)"),
    "III.1": ("service", "pay_violation(judiciary)"),
    "III.2.1": ("civil", "judicial_head()"),
    "III.2.2": ("civil", "original_jurisdiction()"),
    "III.2.3": ("process", "trial_defect()"),
    "III.3.1": ("treason", "clears_treason_tests()"),
    "III.3.2": ("service", "treason_penalty_bar()"),
    "IV.1": ("states", "recognition(judgment,Ohio)"),
    "IV.2.2": ("states", "delivery(Maine,Ohio)"),
    "IV.3.1": ("union", "admission_clears_test()"),
    "IV.3.2": ("states", "property_power(territory)"),
    "IV.4": ("states", "protection(Ohio)"),
    "V": ("amendment", "valid(Z,20300102)"),
    "VI.2": ("legislation", "federal_priority(pay,local)"),
    "VI.3": ("offices", "test_violation()"),
    "VII": ("union", "established_between(DE,PA)"),
    "A.I": ("legislation", "first_violation(pay)"),
    "A.III": ("civil", "quartering_violation()"),
    "A.IV": ("process", "warrant_defect()"),
    "A.V": ("process", "grand_violation()"),
    "A.VI": ("process", "sixth_defect()"),
    "A.VII": ("civil", "civil_jury()"),
    "A.VIII": ("process", "penalty_violation()"),
    "A.X": ("review", "reserved(training)"),
    "A.XI": ("civil", "eleventh_bar()"),
    "A.XII": ("eligibility", "eligible_for_vice(Johnson)"),
    "A.XIII.1": ("civil", "thirteenth_violation()"),
    "A.XIII.2": ("enforcement", "enforcement_power(relief,abolition)"),
    "A.XIV.1": ("civil", "state_violation()"),
    "A.XIV.3": ("offices", "office_disability()"),
    "A.XIV.5": ("enforcement", "enforcement_power(relief,reconstruction)"),
    "A.XV.1": ("grounds", "race_violation(federal_general)"),
    "A.XV.2": ("enforcement", "enforcement_power(ballot,racial_ballot)"),
    "A.XVI": ("review", "income_power(payroll)"),
    "A.XVII": ("congress", "senate_elector(Lee,Maine)"),
    "A.XVIII.1": ("prohibition", "prohibition(19200117)"),
    "A.XVIII.2": ("prohibition", "enforcement_available(state,19200117)"),
    "A.XVIII.3": ("prohibition", "timely(XVIII)"),
    "A.XIX": ("grounds", "sex_violation(federal_primary)"),
    "A.XX.1": ("presidency", "new_term_authority(Johnson,720)"),
    "A.XX.3": ("presidency", "acting_at_start(Johnson)"),
    "A.XX.6": ("prohibition", "timely(XX)"),
    "A.XXI.1": ("prohibition", "repealed(XVIII,19331205)"),
    "A.XXI.2": ("prohibition", "shipment_bar(19331205)"),
    "A.XXI.3": ("prohibition", "timely(XXI)"),
    "A.XXII.1": ("presidency", "election_bar(Adams)"),
    "A.XXII.2": ("prohibition", "timely(XXII)"),
    "A.XXIII.1": ("presidency", "district_electors(3)"),
    "A.XXIII.2": ("enforcement", "enforcement_power(district,district_vote)"),
    "A.XXIV.1": ("voting", "readings_differ(federal_primary)"),
    "A.XXIV.2": ("enforcement", "enforcement_power(ballot,tax_ballot)"),
    "A.XXV.1": ("presidency", "president_now(Johnson)"),
    "A.XXV.2": ("presidency", "vice_now(Clay)"),
    "A.XXV.3": ("presidency", "acting_now(Johnson)"),
    "A.XXV.4": ("dispute", "unable(Adams)"),
    "A.XXVI.1": ("voting", "age_violation(municipal)"),
    "A.XXVI.2": ("enforcement", "enforcement_power(ballot,adult_ballot)"),
    "A.XXVII": ("legislation", "pay_delay(pay)"),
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
    return {"enacted(pay)": enacted, "pay_delay(pay)": enacted and not election,
            "speech_violation(pay)": enacted and speech, "first_violation(pay)": enacted and speech,
            "federal_priority(pay,local)": enacted and election and not speech}


def handover(resignation, inability, deputy_signed):
    successor_acts = resignation or inability
    effective = deputy_signed == successor_acts
    return {
        "president_now(deputy)": resignation, "acting_now(deputy)": inability and not resignation,
        "authorized(Alex,1)": True, "authorized(Blair,1)": False,
        "authorized(Alex,2)": not successor_acts, "authorized(Blair,2)": successor_acts,
        "approved_by(mail,Alex)": True, "approved_by(mail,Blair)": False,
        "approved_by(mint,Alex)": effective and not deputy_signed,
        "approved_by(mint,Blair)": effective and deputy_signed,
        "enacted(mail)": True, "enacted(mint)": effective,
        "federal_priority(mail,postal)": True, "federal_priority(mint,currency)": effective,
        "federal_priority(mail,currency)": False, "federal_priority(mint,postal)": False,
    }


def proposals(votes, application, text, ratified, consent):
    proposed = votes or (application and text)
    return {"must_call()": application, "proposed()": proposed,
            "valid(Z,20300101)": False, "operative(Z,20300102)": proposed and ratified and consent}


def procedure():
    compare("process", ["particular", "active", "danger", "local", "lawyer", "excessive"],
            lambda particular, active, danger, local, counsel, excess: {
                "warrant_defect()": not particular, "intrusion_violation(home)": False,
                "grand_violation()": not (active and danger), "jeopardy_objection()": False,
                "compulsion_violation()": False, "trial_defect()": not local, "sixth_defect()": not counsel,
                "penalty_violation()": excess,
                "criminal_objection()": not all([particular, active, danger, local, counsel]) or excess})
    compare("civil", ["citizen", "away", "heard", "above", "conflict", "conviction"],
            lambda citizen, away, heard, above, war, convicted: {
                "judicial_head()": True, "national_citizen()": citizen, "state_citizen(Maine)": citizen and away,
                "eleventh_bar()": citizen and away, "original_jurisdiction()": not (citizen and away),
                "state_violation()": not heard, "process_violation(union,property)": False,
                "civil_jury()": above, "review_violation()": True, "taking_violation()": True,
                "quartering_violation()": not war, "thirteenth_violation()": not convicted})


def public_service():
    compare("offices", ["last_vote", "raise_pay", "junior", "ended", "uprising"],
            lambda relief, raised, junior, ended, oath: {
                "appointment_route(court)": junior, "appointment_route(president)": not junior,
                "disability_removed()": relief, "office_disability()": oath and not relief,
                "appointment_clears(court)": junior and not raised and (not oath or relief),
                "appointment_bar()": raised, "incompatible()": False, "commission_current()": not ended,
                "arrest_privilege()": True, "speech_protection()": True, "test_violation()": True,
                "benefit_violation()": True})
    compare("service", ["change", "decrease", "affirmation", "called", "removal_case", "inheritance"],
            lambda raise_pay, cut, affirmed, federal, impeachment, forfeit: {
                "pay_violation(executive)": raise_pay, "pay_violation(judiciary)": cut,
                "commands(army)": True, "commands(militia)": federal, "entry_violation()": not affirmed,
                "clemency()": not impeachment, "treason_penalty_bar()": forfeit})
    compare("states", ["matching", "unavailable", "request", "invaded", "needed"],
            lambda matching, unavailable, request, invasion, needed: {
                "recognition(judgment,Ohio)": True, "recognition(judgment,Maine)": False,
                "delivery(Maine,Ohio)": matching, "delivery(Vermont,Ohio)": False,
                "protection(Ohio)": invasion or request or unavailable,
                "property_power(territory)": needed})


def enforcement():
    ends = ["abolition", "reconstruction", "racial_ballot", "equal_ballot", "district_vote",
            "tax_ballot", "adult_ballot"]

    def expected(*fit):
        result = {"delegated(relief)": any(fit[:2]), "delegated(district)": fit[4],
                  "delegated(ballot)": any(fit[i] for i in [2, 3, 5, 6]), "delegated(mismatch)": False}
        for end, bill, test in zip(ends, ["relief", "relief", "ballot", "ballot", "district", "ballot", "ballot"], fit):
            result[f"enforcement_power({bill},{end})"] = test
        return result

    compare("enforcement", [end + "_fit" for end in ends], expected)


def examples():
    procedure()
    public_service()
    enforcement()
    compare("supremacy", ["valid", "code_conflict", "charter_conflict", "certified", "additional"],
            lambda valid, code, charter, complete, other: {
                "displaced(funding,previous)": False, "displaced(funding,current)": valid and code,
                "displaced(funding,charter)": valid and charter,
                "ref.indexed(contrary,spending)": code or charter,
                "ref.clear(contrary,spending)": not (code or charter or (not complete and other)),
                "displaces_any(funding)": valid and (code or charter or (not complete and other))})
    compare("chambers", ["quorum", "strict", "acting", "fourth", "disagreement", "temporary", "break_vote"],
            lambda quorum, strict, acting, fourth, disagree, temporary, adjourn: {
                "business_quorum(House)": quorum, "journal_required(House)": not quorum,
                "expulsion_threshold(House)": quorum and not strict, "vice_vote()": True,
                "pro_tempore()": acting, "adjournment_bar(House)": fourth, "adjournment_bar(Senate)": True,
                "presidential_adjournment()": disagree, "temporary_appointment()": temporary,
                "election_writ(House)": True, "election_writ(Senate)": True,
                "federal_election_rule()": True, "present_resolution()": not adjourn})
    compare("impeachment", ["thirteenth", "long_service", "six", "presides", "penalty"],
            lambda chosen, barred, six, justice, fine: {
                "impeached(bribery)": chosen and not barred, "concurrence()": six,
                "convicted(bribery)": chosen and not barred and six and justice,
                "excessive_judgment()": fine,
                "removal_due(Adams)": chosen and not barred and six and justice,
                "president_now(Johnson)": chosen and not barred and six and justice,
                "acting_now(Johnson)": not chosen or barred})
    compare("handover", ["leaves_office", "inability", "deputy_signed"], handover)
    compare("removal", ["six", "presides", "deputy_signed"], lambda six, chairs, deputy: {
        "concurrence()": six, "convicted(bribery)": six and chairs,
        "removal_due(top)": six and chairs, "president_now(deputy)": six and chairs,
        "authorized(Blair,2)": six and chairs, "enacted(mint)": deputy == (six and chairs),
        "federal_priority(mint,currency)": deputy == (six and chairs),
        "federal_priority(mail,postal)": True})
    compare("review", ["house_first", "same_end", "two_years"], lambda house, end, duration: {
        "enacted(budget)": True, "origination_bar(budget)": not house, "income_power(payroll)": True,
        "apportionment_bar(payroll)": False, "incidental_power(records)": end,
        "delegated(training)": end, "reserved(training)": not end, "army_power(facilities)": True,
        "army_limit(facilities)": not duration, "federal_priority(budget,local)": house and end and duration})
    compare("powers", ["credit", "interstate", "nationwide", "expires", "federal_service", "site_consent"],
            lambda credit, trade, uniform, expires, service, consent: {
                "fiscal_power(excise)": True, "credit_power(loan)": credit,
                "commerce_power(trade)": trade, "uniform_law_power(bankruptcy)": uniform,
                "monetary_power(coinage)": True, "counterfeiting_power(counterfeit)": True,
                "postal_power(road)": True, "creative_power(patent)": expires, "court_power(court)": True,
                "offences_power(offence)": True, "war_power(declaration)": True, "army_power(force)": True,
                "navy_power(fleet)": True, "forces_power(orders)": True, "call_power(callout)": True,
                "militia_power(command)": service, "enclave_power(fort)": consent})
    compare("limits", ["attack", "safety", "imminent", "border_consent", "inspection", "remitted"],
            lambda invasion, safety, danger, consent, exception, paid: {
                "suspension_bar(pause)": not (invasion and safety),
                "state_consent_bar(mobilize)": not (invasion or danger),
                "forbidden_legislation(penalty)": True, "apportionment_bar(head)": True,
                "export_bar(shipment)": True, "port_bar(harbor)": True, "treasury_bar(draw)": True,
                "nobility_bar(honor)": True, "unconditional_state_bar(tender)": True,
                "state_duty_bar(border)": not (exception or consent), "proceeds_violation(border)": not paid})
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
    compare("electoral", ["joint", "late", "ben_local", "split", "died"], lambda joint, late, local, split, died: {
        "uniform_day()": not split, "timely_ballot(One,for_vice)": joint or not late,
        "distinct_papers(One)": not joint, "home_test(One)": not local,
        "ballot_checks(One)": not (joint or late or local or split),
        "certified(for_president)": True, "certified(for_vice)": True,
        "devolves(House)": True, "devolves(Senate)": True,
        "may_provide(House,Cy)": True, "may_provide(Senate,Cy)": False,
        "may_provide(House,Drew)": False, "death_case(House,Cy)": died,
        "death_case(Senate,Cy)": False})
    compare("assembly", ["move", "noon", "early", "precise"], lambda move, noon, early, precise: {
        "sections_in_force(19331014)": False, "sections_in_force(19331015)": True,
        "original_day(19321205)": True, "original_day(19331204)": False,
        "proper_start(19321205,719)": True, "ordinary_due(19340103)": not move,
        "due_day(19340104)": move, "annual_minimum(1934)": noon or early,
        "proper_start(19340103,720)": noon and not move,
        "proper_start(19340104,719)": early and move and not precise})
    compare("prohibition", [], lambda: {"prohibition(19200116)": False, "prohibition(19200117)": True,
            "timely(XX)": True, "timely(XXII)": True, "repealed(XVIII,19331205)": True,
            "enforcement_available(state,19200117)": True, "enforcement_available(congress,19200117)": True,
            "enforcement_available(state,19331205)": False, "shipment_bar(19331205)": True,
            "shipment_bar(19200117)": False, "prohibition(19331205)": False})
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

    # An omission has to preserve uncertainty when two legitimate
    # completions of that same record give opposite answers.
    def coverage(book, target, gate, field, selector, yes, no, *fixed, subject=None):
        def variant(row):
            return alter(book, *fixed, (field, row), (selector, ""))
        expect(variant(yes), target, "always")
        expect(variant(no), target, "never")
        result = json.loads(law("why", variant(""), target, "--json"))
        expected = {"provider": {"key": gate, "subject": subject or target}, "yes": True, "no": False}
        if result["domain"] is not True or result["condition"] != expected:
            raise AssertionError((target, result, expected))

    attendance = ("vary present(House, 7) = quorum", "vary present(House, 5) = not quorum")
    reading = "vary include_abstentions() = strict"
    target = "expulsion_threshold(House)"
    coverage("chambers", target, "expulsion_reported(House)", *attendance,
             "yes present(House, 6)", "yes present(House, 7)", (reading, "yes include_abstentions()"))
    coverage("chambers", target, "attendance_reported(House)", *attendance,
             "yes present(House, 6)", "yes present(House, 5)", (reading, "no include_abstentions()"),
             subject="business_quorum(House)")
    coverage("impeachment", "concurrence()", "roll_reported()",
             "vary present(Senate, 6) = six", "vary present(Senate, 7) = not six",
             "yes present(Senate, 6)", "yes present(Senate, 7)")

    # A client can have a unique signer even on a defective election.
    # Preserve the include tree so inherited properties are exercised.
    manifest = tmp / "dual.parts"
    for name, before, after in [
        ("ballot", "tally(for_vice,deputy,6)", "tally(for_vice,top,6)"),
        ("officers", "candidate(for_vice,deputy)", "candidate(for_vice,top)"),
    ]:
        data = (HERE / (name + ".law")).read_text()
        if data.count(before) != 1:
            raise AssertionError(before)
        (tmp / (name + ".law")).write_text(data.replace(before, after))
    lines = []
    for line in (HERE / "handover.parts").read_text().splitlines():
        kind, file, *rest = line.split()
        if file not in {"ballot.law", "officers.law"}:
            file = str(HERE / file)
        lines.append(" ".join([kind, file, *rest]))
    manifest.write_text("\n".join(lines) + "\n")
    expect(manifest, "president_now(top)", "always")
    law("verify", manifest, HERE / "handover.contract")
    report = law("verify", manifest, status=2)
    if "failed at one_choice(top)" not in report or "failed at separation(top)" not in report:
        raise AssertionError(report)

    # Vary one role of an act, holding the other two roles fixed.
    blair = "vary signed(mint, Blair, 2) = deputy_signed"
    alex = "vary signed(mint, Alex, 2) = not deputy_signed"
    for column, changed in [("actor", blair), ("day", "vary signed(mint, Alex, 1) = deputy_signed"),
                            ("bill", "vary signed(mail, Alex, 2) = deputy_signed")]:
        file = alter("handover", (blair, changed))
        report = json.loads(law("forget", file, "approved", "signed." + column, "--json"))
        diff = report["difference"]
        if not diff or diff["question"] != "approved(mint)" or diff["first"]["holds"] == diff["second"]["holds"]:
            raise AssertionError(("no separating pair for signature", column))

    # Omit the identity of the successor. A missing link cannot count as rejection.
    unknown = alter("handover", ("yes identifies(Blair, deputy)", ""),
                    ("vary left_office(top, resignation) = leaves_office", "yes left_office(top, resignation)"),
                    (blair, "yes signed(mint, Blair, 2)"), (alex, ""))
    expect(unknown, "approved(mint)", "authorized(Blair, 2) awaiting single_executive(2)")
    expect(unknown, "approved(mail)", "always")
    # Nothing about the other bill supplies a missing passage, deadline or vote.
    expect(alter("handover", ("yes passed_bill(mail, Senate, 0)", "")), "approved(mail)", "never")
    expect(alter("handover", ("yes presented(mail, 0)", "yes presented(mail, 2)")), "approved(mail)", "never")
    expect(alter("handover", ("yes signed(mail, Alex, 1)", "yes returned_with_objections(mail, Alex, Senate, 1)")),
           "veto(mail)", "never")
    conflict = alter("handover", ("yes signed(mail, Alex, 1)",
                      "yes signed(mail, Alex, 1)\nyes returned_with_objections(mail, Alex, House, 1)"))
    expect(conflict, "enacted(mail)", "enacted(mail) awaiting consistent_response(mail)")
    expect("removal", "approved_by(mint,Blair)", "never", "--without", "I.2.5 House acts")
    expect("removal", "approved_by(mint,Blair)", "never", "--without", "II.4 Removal upon conviction")
    expect("removal", "approved(mail)", "always", "--without", "II.4 Removal upon conviction")

    expect("prohibition", "shipment_bar(19331205)", "always", "--without", "XXI.1 Repeal")
    expect("prohibition", "enforcement_available(state,19331205)", "always", "--without", "XXI.1 Repeal")
    expect(alter("prohibition", ("yes use_there()", "no use_there()")), "shipment_bar(19331205)", "never")
    expect(alter("civil", ("yes suit_at_law()", "no suit_at_law()")), "eleventh_bar()", "never")
    expect(alter("civil", ("yes suit_at_law()", "no suit_at_law()"),
                 ("no suit_in_equity()", "yes suit_in_equity()")), "eleventh_bar()", "(?away ∧ ?citizen)")
    expect(alter("offices", ("yes arrest_ground(other)", "yes arrest_ground(felony)")), "arrest_privilege()", "never")
    expect(alter("offices", ("yes prior_oath(congress)", "")), "office_disability()", "never")
    expect(alter("offices", ("no congress_consented()", "yes congress_consented()")), "benefit_violation()", "never")
    expect(alter("process", ("no indictment()", "yes indictment()")), "grand_violation()", "never")
    expect(alter("process", ("yes issued()", "no issued()")), "warrant_defect()", "never")
    expect(alter("process", ("no unreasonable(home)", "yes unreasonable(home)")), "intrusion_violation(home)", "always")
    expect("process", "sixth_defect()", "never", "--without", "VI counsel")
    expect("enforcement", "delegated(district)", "never", "--without", "XXIII.2 Enforcement")
    for freedom in ["establishment", "exercise", "press", "assembly", "petition"]:
        case = alter("review", (f"no abridgment(budget, {freedom})", f"yes abridgment(budget, {freedom})"))
        expect(case, "speech_violation(budget)", "never")
        expect(case, "first_violation(budget)", "always")
        expect(case, "federal_priority(budget,local)", "never")

    mismatch = alter("impeachment", ("yes trying(bribery)", "yes trying(treason)"))
    expect(mismatch, "president_now(Johnson)", "never")
    expect("impeachment", "president_now(Johnson)", "never", "--without", "I.2.5 House acts")
    expect("impeachment", "president_now(Johnson)", "never", "--without", "II.4 Removal upon conviction")
    expect(alter("chambers", ("no other_approves(Senate)", "yes other_approves(Senate)")),
           "adjournment_bar(Senate)", "never")
    # A single act can be supported by two different heads of power.
    supported_twice = alter("enforcement", ("yes act(district, legislate)",
                              "yes act(district, establish)\nyes concerns(district, post_office)"))
    expect(supported_twice, "delegated(district)", "always", "--without", "XXIII.2 Enforcement")
    expect(supported_twice, "delegated(district)", "?district_vote_fit", "--without", "I.8.7 Postal facilities")

    # Mutual support without a terminal grant does not create a power.
    loop = alter("review", ("yes necessary_for(records, payroll)", "yes necessary_for(records, training)"),
                 ("yes proper_for(records, facilities)", "yes proper_for(records, training)"))
    expect(loop, "delegated(training)", "never")
    expect("review", "federal_priority(budget,local)", "never", "--without", "XVI Income from any source")
    expect("review", "enacted(budget)", "always", "--without", "XVI Income from any source")
    gap = alter("review", ("vary appropriation_period(facilities, 24) = two_years", ""),
                ("vary appropriation_period(facilities, 25) = not two_years", ""))
    if "awaiting period_recorded(facilities)" not in law("ask", gap, "army_limit(facilities)"):
        raise AssertionError("unspecified army funding term silently allowed")
    for subject in ["commerce", "credit", "postal", "militia", "army", "navy"]:
        expect("powers", subject + "_power(patent)", "never")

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
    expect("legislation", "expired(pay,11)", "never")
    expect("legislation", "expired(pay,12)", "always")
    # A later presentment on the same calendar. The House vote on pay
    # cannot supply a missing return on transport.
    other = alter("legislation", ("type Bill = pay", "type Bill = pay, transport"),
                  ("yes originated(pay, House)", """yes originated(pay, House)
yes originated(transport, Senate)
yes passed_bill(transport, House, 0)
yes passed_bill(transport, Senate, 0)
yes presented(transport, 1)
yes returned_with_objections(transport, Riley, Senate, 12)
yes reconsidered_in_order(transport)
yes affirmative(transport, Senate, 6)
yes counted(transport, Senate, 6)"""))
    expect(other, "expired(transport,12)", "never")
    expect(other, "expired(transport,13)", "always")
    expect(other, "veto(transport)", "always")
    expect(other, "enacted(transport)", "vote.passed(transport, House) awaiting vote.reported(transport, House)")
    signed = alter("legislation", ("vary returned_with_objections(pay, Riley, House, 12) = timely_return", "yes signed(pay, Riley, 12)"),
                   ("vary returned_with_objections(pay, Riley, House, 13) = not timely_return", ""))
    expect(signed, "enacted(pay)", "always")
    incomplete = alter("legislation", ("yes counted(pay, House, 9)", ""))
    if "awaiting vote.reported(pay, House)" not in law("ask", incomplete, "vote.passed(pay,House)"):
        raise AssertionError("partial tally silently decided the vote")
    # Verify the actual library binding too. Flattening a book loses its contracts.
    partial = tmp / "partial.parts"
    partial.write_text(f"include {HERE.parents[1]}/lawbooks/us-constitution/legislation.parts\nrecord partial.law\n")
    (tmp / "partial.law").write_text((HERE / "bill.law").read_text().replace("yes counted(pay,House,9)", ""))
    if "contract failed at vote.coherent(pay, House)" not in law("verify", partial, status=2):
        raise AssertionError("optional return permitted a partial tally")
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
    offices = ["presidency", "impeachment", "dispute", "handover", "removal"]
    for book in offices:
        report = law("verify", book)
        if "verified one_choice " not in report or "verified separation " not in report:
            raise AssertionError((book, report))
    for book in ["electoral", "assembly", "amendment", "legislation", "prohibition", "review", "offices", "supremacy"]:
        law("verify", book)
    law("concepts", "amendment", HERE / "legislation.parts", HERE / "dispute.parts")
    examples()
    with TemporaryDirectory() as directory:
        changes(Path(directory))
    print("Constitution · indexed questions, contracts, paired readings, timelines and evidence changes passed")


if __name__ == "__main__":
    main()
