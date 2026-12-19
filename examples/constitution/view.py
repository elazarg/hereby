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
    "handover": ("Who could sign each bill?",
        "Alex starts as President with Blair as Vice President. Alex signs the postal bill on day 1. "
        "Any change of authority takes effect at the start of day 2, before the mint bill is signed. "
        "A signature is an event. The lawbook decides whether it counts.",
        ["inability", "deputy_signed"], [
        ("A.XXV.1", "president_now(deputy)", "Does Blair hold the presidency on day 2?"),
        ("A.XXV.3", "acting_now(deputy)", "Is Blair Acting President instead?"),
        ("I.7.2", "approved_by(mail,Alex)", "Did Alex validly approve the postal bill on day 1?"),
        ("I.7.2", "authorized(Blair,2)", "Can Blair exercise presidential powers on day 2?"),
        ("I.7.2", "approved_by(mint,Blair)", "Did Blair validly approve the mint bill?"),
        ("I.7.2", "approved_by(mint,Alex)", "Did Alex validly approve it?"),
        ("I.7.2", "enacted(mint)", "Did the mint bill become law by the close of day 2?"),
        ("VI.2", "federal_priority(mint,currency)", "Does it prevail over the conflicting State currency rule?"),
        ("VI.2", "federal_priority(mail,postal)", "Does the postal bill still prevail over the State postal rule?")]),
    "removal": ("Can an abstention change whose signature counts?",
        "President Alex signs the postal bill on day 1. The House impeaches Alex before the mint bill is signed on day 2. "
        "Four Senators vote to convict and two vote against. A seventh may be present without voting. "
        "On this reading, conviction immediately puts Vice President Blair in office as President.",
        ["presides", "six", "deputy_signed"], [
        ("I.3.6", "concurrence()", "Do four votes reach two thirds of those present?"),
        ("I.3.6", "convicted(bribery)", "Was Alex convicted?"),
        ("II.4", "removal_due(top)", "Must Alex be removed?"),
        ("A.XXV.1", "president_now(deputy)", "Has Blair succeeded to the presidency?"),
        ("I.7.2", "authorized(Blair,2)", "Can Blair exercise presidential powers on day 2?"),
        ("I.7.2", "enacted(mint)", "Did the mint bill become law?"),
        ("VI.2", "federal_priority(mint,currency)", "Does it prevail over the State currency rule?"),
        ("VI.2", "federal_priority(mail,postal)", "Does the earlier postal bill still prevail?")]),
    "supremacy": ("Which State provisions give way?",
        "A federal funding bill is signed on day 1. On day 2, the State replaces a conflicting statute. "
        "The new text and the State constitution are separate candidates. A search certificate covers "
        "the list of sources. It leaves the conflict with each source to be decided.",
        ["valid", "certified"], [
        ("VI.2", "ref.indexed(contrary,spending)", "Is a conflicting provision identified on the register?"),
        ("VI.2", "displaced(funding,previous)", "Does the superseded version give way on day 2?"),
        ("VI.2", "displaced(funding,current)", "Does the replacement give way?"),
        ("VI.2", "displaced(funding,charter)", "Does the State constitutional provision give way?"),
        ("VI.2", "displaces_any(funding)", "Does the bill prevail over any State provision?")]),
    "review": ("Can this signed bill prevail?",
        "The House and Senate passed an income tax, an implementing records provision and an army appropriation. "
        "The President signed. A State rule conflicts. The records provision is necessary for the tax. "
        "It is proper for the appropriation. Must both tests point to the same end?",
        ["house_first", "same_end"], [
        ("I.7.2", "enacted(budget)", "Was the bill enacted under presentment?"),
        ("I.7.1", "origination_bar(budget)", "Is there an origination defect?"),
        ("I.9.4", "apportionment_bar(payroll)", "Does the missing apportionment bar the income tax?"),
        ("I.8.18", "incidental_power(records)", "Does the records provision have incidental authority?"),
        ("I.8.12", "army_power(facilities)", "Does the appropriation have an army power ground?"),
        ("I.8.12", "army_limit(facilities)", "Does it breach the duration limit?"),
        ("VI.2", "federal_priority(budget,local)", "Does the bill prevail under whole-bill review?")]),
    "legislation": ("From bill to binding law",
        "Both houses pass a bill changing congressional pay. The President returns it on day 12 or 13. "
        "Days 3 and 10 are Sundays. A conflicting state rule is stipulated. Speech abridgment is an outside judgment.",
        ["timely_return", "last_vote"], [
        ("I.7.2", "veto(pay)", "Was the return timely?"),
        ("I.7.2", "enacted(pay)", "Did the bill become law under the procedure?"),
        ("A.XXVII", "pay_delay(pay)", "Is the pay change still delayed?"),
        ("A.I", "speech_violation(pay)", "Does the speech restriction apply?"),
        ("VI.2", "federal_priority(pay,local)", "Does the federal measure prevail in this dispute?")]),
    "powers": ("The scope of a grant",
        "Independent proposals test six boundaries. Each result concerns a specified enumerated power. "
        "Other grounds and independent prohibitions are separate questions.", ["nationwide", "expires"], [
        ("I.8.2", "credit_power(loan)", "Does the loan fall within the borrowing power?"),
        ("I.8.3", "commerce_power(trade)", "Does the trade rule have a commerce ground?"),
        ("I.8.4", "uniform_law_power(bankruptcy)", "Does the bankruptcy rule meet the uniform-law test?"),
        ("I.8.8", "creative_power(patent)", "Can the inventor receive this exclusive right?"),
        ("I.8.16", "militia_power(command)", "May Congress govern this part of the militia?"),
        ("I.8.17", "enclave_power(fort)", "Is the purchase sufficient for exclusive legislation?")]),
    "limits": ("Emergencies and exceptions",
        "An invasion affects federal suspension and State war powers in different ways. "
        "Separately, consider a State border levy and what happens to its proceeds.", ["attack", "inspection"], [
        ("I.9.2", "suspension_bar(pause)", "Is suspension barred?"),
        ("I.10.3", "state_consent_bar(mobilize)", "Is the State barred from engaging in war without consent?"),
        ("I.10.2", "state_duty_bar(border)", "Is the State prohibited from imposing this levy?"),
        ("I.10.2", "proceeds_violation(border)", "Does the distribution of the proceeds violate the rule?")]),
    "enforcement": ("Which amendment supports the remedy?",
        "One proposal seeks to enforce both XIII and XIV. A second concerns the District. A voting bill invokes four protections. "
        "Appropriateness is assessed separately under each guarantee.", ["reconstruction_fit", "tax_ballot_fit"], [
        ("A.XIII.2", "enforcement_power(relief,abolition)", "Does the relief have authority under XIII?"),
        ("A.XIV.5", "enforcement_power(relief,reconstruction)", "Does XIV support it independently?"),
        ("A.XIV.5", "delegated(relief)", "Does the relief have any grant?"),
        ("A.XXIII.2", "delegated(district)", "Is the District proposal supported?"),
        ("A.XV.2", "enforcement_power(ballot,racial_ballot)", "Does XV support the voting bill?"),
        ("A.XIX", "enforcement_power(ballot,equal_ballot)", "Does XIX support it?"),
        ("A.XXIV.2", "enforcement_power(ballot,tax_ballot)", "Does XXIV support it?"),
        ("A.XXVI.2", "enforcement_power(ballot,adult_ballot)", "Does XXVI support it?"),
        ("A.XXVI.2", "delegated(ballot)", "Does the voting bill have any grant?")]),
    "congress": ("Voters and members",
        "In Maine, vary Lee’s qualifications as a voter separately from the tests for holding office. "
        "Reed is an inhabitant of Maine at election. The two candidates are near different thresholds.",
        ["home", "twenty_five", "seven", "elector", "thirty"], [
        ("I.2.1", "house_elector(Lee,Maine)", "Does Lee meet the state voter standard for the House?"),
        ("A.XVII", "senate_elector(Lee,Maine)", "And for the Senate?"),
        ("I.2.2", "house_qualifications(Lee,Maine)", "Does Lee meet the House qualifications for Maine?"),
        ("I.2.2", "house_qualifications(Lee,Vermont)", "And for Vermont?"),
        ("I.3.3", "senate_qualifications(Reed,Maine)", "Does Reed meet the Senate qualifications for Maine?")]),
    "chambers": ("Who counts as present?",
        "Ten seats, four in favor, one against. Two more members can attend without voting. "
        "One member requests a recorded vote. Consider the same roll for the expulsion threshold.",
        ["quorum"], [
        ("I.5.1", "business_quorum(House)", "Can the House conduct ordinary business?"),
        ("I.5.2", "expulsion_threshold(House)", "Does the tally suffice for expulsion?"),
        ("I.5.3", "journal_required(House)", "Does the request reach one fifth of those present?"),
        ("I.5.4", "adjournment_bar(House)", "Is the planned break barred without Senate consent?"),
        ("II.3", "presidential_adjournment()", "May the President set the time?"),
        ("I.7.3", "present_resolution()", "Does the separate resolution require presentment?")]),
    "impeachment": ("Does conviction change the President?",
        "The House adopted one bribery article. Four Senators concur and two oppose. "
        "A seventh Senator may attend without voting. The trial concerns the President who took office at noon.",
        ["thirteenth", "presides"], [
        ("I.2.5", "impeached(bribery)", "Is there a House article against an incumbent?"),
        ("I.3.6", "concurrence()", "Do four votes meet the attendance threshold?"),
        ("I.3.6", "convicted(bribery)", "Does this trial produce a conviction?"),
        ("I.3.7", "excessive_judgment()", "Would the listed sanctions exceed the permitted judgment?"),
        ("II.4", "removal_due(Adams)", "Must Adams be removed?"),
        ("A.XXV.1", "president_now(Johnson)", "Does Johnson succeed to the office?")]),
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
    "offices": ("Appointment and disability",
        "A member of Congress seeks an office. A statute vests this appointment in a court if it is an inferior office. "
        "The member previously swore a constitutional oath. Congress has voted on relief from any disability.",
        ["junior", "uprising"], [
        ("II.2.2", "appointment_route(court)", "Is appointment by the court available?"),
        ("I.6.2", "appointment_bar()", "Is the elected term a bar?"),
        ("A.XIV.3", "disability_removed()", "Do both chambers reach two thirds for relief?"),
        ("A.XIV.3", "office_disability()", "Is there an outstanding disability?"),
        ("II.2.2", "appointment_clears(court)", "Does the court appointment clear the two personal bars?"),
        ("II.2.3", "commission_current()", "Is the separate recess commission still within its term?")]),
    "service": ("The same raise in two offices",
        "Compare compensation changes for a President and a federal judge during continuous service. "
        "The other questions concern independent official acts.",
        ["change", "affirmation"], [
        ("II.1.7", "pay_violation(executive)", "Does the presidential compensation violate the rule?"),
        ("III.1", "pay_violation(judiciary)", "And the judge’s compensation?"),
        ("II.1.8", "entry_violation()", "Was the undertaking missing on entry?"),
        ("II.2.1", "commands(militia)", "Does the President command the State militia?"),
        ("II.2.1", "clemency()", "Does the presidential clemency power apply?"),
        ("III.3.2", "treason_penalty_bar()", "Does the proposed forfeiture go too far?")]),
    "civil": ("A citizen sues a State",
        "A federal question is stipulated. Ohio is the defendant. The claimant was born in the United States. "
        "Apply the listed text alone. Independent civil guarantees are tested without first deciding access to a court.",
        ["citizen", "away"], [
        ("A.XIV.1", "state_citizen(Maine)", "Does the claimant qualify as a Maine citizen?"),
        ("III.2.1", "judicial_head()", "Is there a listed judicial power ground?"),
        ("A.XI", "eleventh_bar()", "Does the literal Amendment XI exclusion apply?"),
        ("III.2.2", "original_jurisdiction()", "Does this State-party test point to original jurisdiction?"),
        ("A.XIV.1", "state_violation()", "Does the State deprivation fail the due process test?"),
        ("A.VII", "civil_jury()", "Does the amount bring the common-law claim within the jury guarantee?"),
        ("A.III", "quartering_violation()", "Does separate quartering without owner consent violate the rule?"),
        ("A.XIII.1", "thirteenth_violation()", "Is the separate involuntary servitude prohibited under this reading?")]),
    "process": ("A federal prosecution",
        "A militia case in peacetime. There was no grand jury indictment. A warrant was issued, the search was assessed as reasonable, and a jury tried the case. Vary the evidence independently.",
        ["active", "local", "lawyer"], [
        ("A.IV", "warrant_defect()", "Was the warrant defective?"),
        ("A.IV", "intrusion_violation(home)", "Is a separate unreasonable home search established?"),
        ("A.V", "grand_violation()", "Was a required grand jury step omitted?"),
        ("III.2.3", "trial_defect()", "Does the jury trial fail Article III?"),
        ("A.VI", "sixth_defect()", "Is a Sixth Amendment protection missing?"),
        ("A.VIII", "penalty_violation()", "Does the fine violate the Eighth Amendment?")]),
    "treason": ("Two witnesses to what?",
        "Ada testifies to the first overt act. Bea testifies to one of two acts. The record supplies adherence "
        "to enemies and excludes levying war. These are necessary tests for a conviction.", ["aid"], [
        ("III.3.1", "conduct()", "Is the conduct threshold met?"),
        ("III.3.1", "corroborated(first)", "Do two witnesses identify the first act?"),
        ("III.3.1", "proof()", "Is either form of proof present?"),
        ("III.3.1", "clears_treason_tests()", "Are both conditions met?")]),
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
    "states": ("Which State asked?",
        "A person charged in Maine fled to Ohio. A separate application for federal protection comes from Ohio’s executive.",
        ["request"], [
        ("IV.1", "recognition(judgment,Ohio)", "Does the Maine judgment trigger a recognition duty in Ohio?"),
        ("IV.2.2", "delivery(Maine,Ohio)", "Must Ohio deliver the accused to Maine?"),
        ("IV.4", "protection(Ohio)", "Does the federal duty of protection arise?"),
        ("IV.3.2", "property_power(territory)", "Is there a regulatory power over this federal territory?")]),
    "union": ("Forming a union",
        "Two separate situations. Eight conventions have ratified at founding. In a later hypothetical junction, "
        "Congress and one of the two affected legislatures have consented.", [], [
        ("VII", "established_between(DE,PA)", "Is the Constitution established between Delaware and Pennsylvania?"),
        ("VII", "established_between(DE,VA)", "And between Delaware and the nonratifying Virginia?"),
        ("IV.3.1", "consents_complete()", "Have all required parties consented to the junction?"),
        ("IV.3.1", "admission_clears_test()", "Did an admission take place with those consents?")]),
    "amendment": ("Changing the Constitution",
        "Four states. A proposal would take equal Senate suffrage from Delaware. Two legislatures have ratified. "
        "A convention vote in the third state cannot replace the required legislative ratification.",
        ["last_vote", "third_assent"], [
        ("V", "must_call()", "Is Congress required to call a convention?"),
        ("V", "proposed()", "Is there a proposal through either route?"),
        ("V", "entrenched(Z)", "Does the equal suffrage proviso block the change?"),
        ("V", "valid(Z,20300102)", "Is the amendment valid by the second day?")]),
    "electoral": ("Six electors and two lists",
        "Each office has a 3–2–1 return. The House can choose from three people and the Senate "
        "from two. Check the individual papers, then the reported figures. A procedural objection "
        "does not itself change the count in this model.",
        ["died"], [
        ("II.1.4", "uniform_day()", "Did Congress prescribe one voting day nationwide?"),
        ("II.1.4", "timely_ballot(One,for_vice)", "Was elector One’s vice-presidential ballot cast on the assigned day?"),
        ("A.XII", "distinct_papers(One)", "Did One use separate papers?"),
        ("A.XII", "home_test(One)", "Does at least one choice live outside One’s jurisdiction?"),
        ("A.XII", "ballot_checks(One)", "Do both ballots pass all the modeled procedural tests?"),
        ("A.XII", "certified(for_vice)", "Does the attested vice-presidential tally reconcile?"),
        ("A.XX.4", "may_provide(House,Cy)", "May Congress provide for Cy’s death in the House choice?"),
        ("A.XX.4", "may_provide(Senate,Cy)", "What about the Senate choice?"),
        ("A.XX.4", "death_case(House,Cy)", "Did Cy die while the House choice was pending?")]),
    "assembly": ("When must Congress meet?",
        "Follow the change of calendar into 1934. A hypothetical statute appoints January 4. "
        "The record can contain two openings, one, or neither. Test the annual minimum separately "
        "from the opening hour. The competing readings concern the constitutional hour alone.",
        ["move", "early", "precise"], [
        ("I.4.2", "original_day(19321205)", "Was December 5 the ordinary day in 1932?"),
        ("A.XX.5", "sections_in_force(19331014)", "Was the new schedule in effect on October 14, 1933?"),
        ("A.XX.5", "sections_in_force(19331015)", "Was it in effect the next day?"),
        ("A.XX.2", "ordinary_due(19340103)", "Does the January 3 default govern?"),
        ("A.XX.2", "due_day(19340104)", "Must Congress meet on January 4?"),
        ("A.XX.2", "annual_minimum(1934)", "Did Congress meet at least once in 1934?"),
        ("A.XX.2", "proper_start(19340103,720)", "Did the regular meeting open properly on January 3?"),
        ("A.XX.2", "proper_start(19340104,719)", "Does the 11:59 opening on January 4 satisfy this reading?")]),
    "prohibition": ("A rule repeals a rule",
        "The stipulated historical dates place ratification, commencement and repeal at three distinct points.", [], [
        ("A.XVIII.3", "valid(XVIII,19190116)", "Was XVIII ratified by 16 January 1919?"),
        ("A.XVIII.1", "prohibition(19200116)", "Is the prohibition in effect on the first anniversary?"),
        ("A.XVIII.1", "prohibition(19200117)", "And on the following day?"),
        ("A.XXI.1", "repealed(XVIII,19331205)", "Has XXI repealed XVIII by 5 December 1933?"),
        ("A.XVIII.2", "enforcement_available(state,19331205)", "Can the State still rely on XVIII for authority?"),
        ("A.XXI.2", "shipment_bar(19331205)", "Is the stipulated shipment contrary to destination law barred under XXI?"),
        ("A.XXI.1", "prohibition(19331205)", "Does the federal prohibition still apply then?")]),
}

settings = {
    "joint": "Elector One puts both choices on white paper",
    "late": "One’s blue paper is dated a day late",
    "ben_local": "Ben lives in the same jurisdiction as One",
    "split": "Congress prescribes a different day for the District",
    "died": "Cy dies after the counts while both contests remain open",
    "move": "The act appointing January 4 governs the 1934 meeting",
    "early": "Congress meets on January 4 at 11:59",
    "noon": "Congress meets on January 3 at noon",
    "precise": "The constitutional noon requirement follows the replacement day",
    "valid": "The bill otherwise accords with the Constitution",
    "code_conflict": "The replacement statute conflicts with the bill",
    "charter_conflict": "The State constitution conflicts with it",
    "certified": "The register is certified complete for this search",
    "additional": "If uncertified, assume another conflict outside the register",
    "leaves_office": "Alex resigns at the start of day 2",
    "inability": "Alex declares inability on day 2 if still in office",
    "deputy_signed": "Blair signs the mint bill instead of Alex",
    "abolition_fit": "Appropriate for abolition of slavery",
    "reconstruction_fit": "Appropriate for Fourteenth Amendment guarantees",
    "racial_ballot_fit": "Appropriate for equal voting regardless of race",
    "equal_ballot_fit": "Appropriate for equal voting regardless of sex",
    "district_vote_fit": "Appropriate for presidential electors for the District",
    "tax_ballot_fit": "Appropriate for federal voting free of tax conditions",
    "adult_ballot_fit": "Appropriate for the voting protection from age eighteen",
    "matching": "Maine demands return instead of Vermont",
    "request": "Ohio’s legislature also requests protection",
    "unavailable": "Ohio’s legislature cannot convene",
    "invaded": "Ohio also faces invasion",
    "needed": "The proposed territorial rule is needful",
    "change": "Presidential compensation increases",
    "decrease": "The judge’s compensation decreases instead of increasing",
    "affirmation": "The President affirmed before taking up duties",
    "called": "The State militia was called into federal service",
    "removal_case": "Clemency is sought in a case of impeachment",
    "inheritance": "Forfeiture for treason continues after death",
    "junior": "The proposed office is an inferior office",
    "uprising": "The candidate engaged in insurrection after taking the oath",
    "raise_pay": "The office’s pay increased during the elected term",
    "ended": "The Senate’s next session has ended",
    "citizen": "The claimant was subject to US jurisdiction at birth",
    "away": "The claimant resides in Maine instead of Ohio",
    "heard": "Ohio afforded due process for the deprivation of property",
    "above": "The claim is worth 21 dollars instead of 20",
    "conflict": "The prescribed quartering occurs in wartime",
    "conviction": "The penal servitude rests on a conviction for the crime",
    "particular": "The warrant describes what may be seized with particularity",
    "active": "The militia is in actual service",
    "danger": "There is public danger",
    "local": "The crime and trial are in the same State",
    "lawyer": "The accused received assistance of counsel",
    "excessive": "The imposed fine is excessive",
    "six": "Only the six voting Senators are present",
    "presides": "The Chief Justice presides",
    "penalty": "The impeachment judgment includes a fine",
    "quorum": "Seven instead of five attend the House vote",
    "strict": "Count abstentions toward the expulsion denominator",
    "fourth": "The House plans a fourth day of adjournment without consent",
    "disagreement": "The houses disagree about the time of adjournment",
    "break_vote": "The resolution concerns adjournment",
    "house_first": "The revenue bill originated in the House",
    "same_end": "The records provision is also proper for collecting the tax",
    "two_years": "The appropriation lasts 24 months instead of 25",
    "credit": "The loan uses national credit",
    "interstate": "The trade is interstate",
    "nationwide": "The bankruptcy law is uniform throughout the country",
    "expires": "The patent expires after a limited term",
    "federal_service": "The militia has entered federal service",
    "site_consent": "The State legislature consents to the fort purchase",
    "attack": "The State is under invasion",
    "safety": "Public safety requires suspension",
    "imminent": "The danger admits no delay",
    "border_consent": "Congress consents to the border levy",
    "inspection": "Inspection strictly requires the levy",
    "remitted": "The net proceeds go to the federal Treasury",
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
