# Source cases

Twenty-two real normative texts, each chosen because it is the plainest instance of something a rule language must get right. The expected answers are read off the cited text, never off the engine. The differential suite in `checks/` asks whether the new engine agrees with the old one on the old books. These cases test the stated interpretations of the supplied excerpts. The [formalization guide](../docs/formalization.md) explains how to test a new encoding. The [book review](../docs/book-review.md) records counterexamples and open choices.

```sh
python3 -B cases/check.py                 # build, then run everything
python3 -B cases/check.py --strict        # also reject empty cases, known gaps and pending checks
python3 -B cases/check.py uk-nullity --verbose
python3 -B cases/test_runner.py           # after building, test the runner itself
python3 -B cases/replay.py                # after building, compare the reader with saved programs (Node)
```

There are 839 executable checks and no pending expectations. Several scenarios state an illustrative interpretation or exercise the limits of the text. Unknown case names fail in either mode. Strict mode also compares the selection with [the reviewed inventory](baseline.txt). When intentionally changing coverage, run the following from the repository root and inspect the diff. A count alone cannot catch a different assertion replacing an old one.

```sh
(export LC_ALL=C; cd cases && grep -cH '^?' */*.cases | tr : ' ' > baseline.txt)
git diff cases/baseline.txt
```

Each source name below links to a review of its evidence, the distinction tested and a question left outside the model.

For a comparison by meaning, see [what the answers establish](../docs/semantics.md#what-each-example-establishes). The [joint compliance examples](../examples/duties/README.md) combine duties from the existing books under explicit assumptions about the choice of act.

## What each source is here for

| Case | Source | The aspect it alone covers |
| --- | --- | --- |
| [`il-gift`](il-gift/REVIEW.md) | Gift Law 1968 (Israel), in Hebrew | Another language end to end, with a round trip. A presumption. A residual clause that makes the Law silent where another law governs. |
| [`il-agency`](il-agency/REVIEW.md) | Agency Law 1965 (Israel) | Powers: authority, ratification, termination. A third party's election as someone else's variable, and what the principal can secure whatever that choice is. |
| [`il-contracts`](il-contracts/REVIEW.md) | Contracts (General Part) Law 1973 (Israel) | A tie bars one withdrawal but allows another. Giving notice and receiving it are different events. |
| [`il-knesset`](il-knesset/REVIEW.md) | Basic Law: The Knesset (Israel) | A change at one of three readings can defeat an entrenched majority even while an ordinary majority survives. |
| [`il-lost`](il-lost/REVIEW.md) | Lost Property Law 1973 (Israel) | Shared owners, personal performance, the occupier and one police demand used by two provisions. |
| [`eu-flight`](eu-flight/REVIEW.md) | Regulation (EC) 261/2004 arts 5 to 7; *Sturgeon* | Brackets and boundary words ("at least", "less than", "not exceed"). A required fact that is missing. A court's reading as a clause that can be switched. |
| [`cisg-formation`](cisg-formation/REVIEW.md) | CISG arts 15 to 23 | Order of events where dispatch and receipt of one message matter to different rules. Ties. A period that rolls over holidays. |
| [`uk-subsidiary`](uk-subsidiary/REVIEW.md) | Companies Act 2006 s. 1159 | Recursion written in the statute, once positively and once under "no members except". |
| [`uk-nullity`](uk-nullity/REVIEW.md) | Matrimonial Causes Act 1973 ss. 11 to 13, 16 | Void against voidable. An order that changes the status only from its own date. Several grounds with different bars. |
| [`uk-land-charges`](uk-land-charges/REVIEW.md) | Land Charges Act 1972 s. 4(5), (6) | An effect relative to a person: void against one purchaser, outside the specified grounds of voidness for another. |
| [`survivorship`](survivorship/REVIEW.md) | Law of Property Act 1925 s. 184; Mass. G.L. c. 190B s. 2-702 | Deeming where the fact cannot be known. Two laws on one question, and exactly where they part. |
| [`us-contingent-election`](us-contingent-election/REVIEW.md) | U.S. Const. amend. XII, with the votes of 1825 and 1837 | Majorities and quorums over three different wholes. An exact half. The highest three. Real tallies. |
| [`us-amendment`](us-amendment/REVIEW.md) | U.S. Const. art. V, amends. XVIII, XXI | Rules about rules: repeal, delayed commencement, a lapse clause, an entrenched subject. |
| [`us-recusal`](us-recusal/REVIEW.md) | 28 U.S.C. § 455 | A duty that turns on what the duty-bearer knows. A waiver allowed for one ground and not another. Cure by a later act. |
| [`us-hearsay`](us-hearsay/REVIEW.md) | Federal Rules of Evidence 801(c), 802, 105 | Hearsay depends on purpose. A duty triggered by a request about a particular statement requires two acts. |
| [`us-preemption`](us-preemption/REVIEW.md) | *Wyeth v. Levine*; *PLIVA v. Mensing* | Two sources of duty and one actor. Whether compliance is possible by the actor's own act, whatever others do. |
| [`us-tidewater`](us-tidewater/REVIEW.md) | *National Mutual Insurance v. Tidewater* | Votes of a named panel. A majority for the result with no majority for any reason. |
| [`me-overtime`](me-overtime/REVIEW.md) | *O'Connor v. Oakhurst Dairy*; 26 M.R.S.A. § 664(3)(F) | Two parses with different exemptions. A canon tests whether an activity is exempt on every available reading. |
| [`colregs`](colregs/REVIEW.md) | Collision Regulations, Rules 7, 13 to 18 | Duties owed by one party to another. "Notwithstanding". Doubt resolved by rule. A duty to hold that becomes a permission and then a duty to act. |
| [`http-preconditions`](http-preconditions/REVIEW.md) | RFC 9110 § 13.2.2 | A fixed order of evaluation in which an earlier field makes a later one irrelevant. One outcome unless the prior-success exception leaves it unsettled. |
| [`chess-castling`](chess-castling/REVIEW.md) | FIDE Laws 3.8.2, 9.2 | A right lost for good against a right suspended. When two states that look alike are not the same. |
| [`de-appropriation`](de-appropriation/REVIEW.md) | BGB § 366 | A cascade of criteria, each applied only among equals on the earlier ones, ending in proportion. |

Aspects that recur everywhere are tested once on purpose and otherwise ride along. A disputed fact that turns the answer into a condition appears in every case. Alternative grounds and the listing of the ground that decides are checked in `uk-nullity`, exceptions to exceptions in `il-gift` and `eu-flight`, correlated unknowns in `cisg-formation` and `chess-castling`.

## When a row is missing

The [sale receipt](il-contracts/REVIEW.md) and [New York vote](us-contingent-election/REVIEW.md) compare a complete record with a disputed entry and with several disputed entries together. Run both with `python3 -B cases/check.py --strict il-contracts us-contingent-election`. The cases use a separate `vary` name for each gap so `? admissible` can check every combination. A rejected combination supplies no answer.

To repeat the [omission audit](../docs/books.md#inspecting-the-record) in Bash, start with the shared facts of the House cases. This hypothetical roll has no New York selection. The original book ignores the three new questions. Across the eight assignments to those questions, `reopen` reports the two double selections as lost and compares the result and its grounds on the other six.

```bash
house_without_new_york() {
  cat cases/us-contingent-election/rules.law
  sed '/^==/,$d' cases/us-contingent-election/house.cases
}
.lake/build/bin/law audit <(house_without_new_york) president
.lake/build/bin/law reopen <(house_without_new_york) 'president(Adams)' 'ballot(NY, Adams)' 'ballot(NY, Jackson)' 'absent(NY)'
```

## Changes to records

- For [gifts](il-gift/REVIEW.md), give each promise an ID. Replace `הובטח(ד)` and `בכתב(ד)` with `הובטח(ה,ד)`, `בכתב(ס)` and `מעגן(ס,ה)` for the actual document. Reliance and the two §5(c) grounds refer to the promise. Record the written waiver with `בכתב(ס)` and `כולל_ויתור(ס,ה)`. Ask `מקיימת_דרישת_כתב(ה,ד)` about the form of a particular promise and `רשאי_לחזור_בו(ה,ד)` for its withdrawal grounds. The item-level question `רשאי_לחזור(ד)` accepts any qualifying promise.
- For earlier gift records, replace the old combined `התנהגות_מחפירה(דבר)` finding with the incident, the assessment of disgraceful conduct, the relevant target or targets and the justification for this withdrawal. The old Boolean alone cannot tell you which target to enter. See the [two examples](il-gift/gift.cases).
- For [written acceptance](cisg-formation/REVIEW.md), include the dispatch date when recording receipt. A missing date made a revocation appear early.
- For [debt allocation](de-appropriation/REVIEW.md), use `book allocation.parts` in a scenario, then `extend Amount` and `extend Payment`. The template provides zero in each domain. `division.tied` replaces `peer`. The [worked assembly](de-appropriation/split.parts) includes a record and an attached contract.
- For [company ownership](uk-subsidiary/REVIEW.md), certify each complete register with `complete_roll`. Use [tallies.parts](uk-subsidiary/tallies.parts) for measured votes and the primary book for a supplied majority.
- For a [Senate tally](us-contingent-election/REVIEW.md), include present nonvoters if the votes alone fall short of quorum. The majority denominator includes everyone.
- For the [joint account](survivorship/REVIEW.md), supply consistent findings about the order of deaths. The model still allows mutual deemed predecease.
- For [collision rules](colregs/REVIEW.md), supply earlier overtaking and subsequent clearance where relevant.

## Period assessments and dates

The [nullity](uk-nullity/nullity.cases) and [amendment](us-amendment/amendment.cases) examples each have two ways to answer a timing question. Earlier versions accepted both at once. A positive assessment could override contrary dates, and missing evidence could count as lateness.

| Evidence available | Nullity | Amendment |
| --- | --- | --- |
| A supplied assessment | `rules.law` takes `within_three_years()` | [assessed.parts](us-amendment/assessed.parts) or [general-assessed.parts](us-amendment/general-assessed.parts) takes `within_seven_years(Article)` |
| Dates for the comparison | [dated.parts](uk-nullity/dated.parts) | [dated.parts](us-amendment/dated.parts) or [general-dated.parts](us-amendment/general-dated.parts) |
| Dates of individual votes | | [ratifications.parts](us-amendment/ratifications.parts) derives the threshold date too |

To migrate an assessment record, state a negative finding explicitly with `no`. Omission leaves it pending. For a dated record, select the corresponding manifest with `book dated.parts` in a scenario, or use `law source cases/uk-nullity/dated.parts` to produce a flat book before appending evidence. Remove assertions of the assessment itself. Each dated assembly supplies that definition and rejects a second answer as input.

The new direct grounds for `in_time` and `timely` refer to the assessment. Ask `why` about `within_three_years()` or `within_seven_years(XVIII)` in a dated assembly to see the date witnesses. An incomplete comparison awaits `period_dated`. A separate ground such as leave can still settle the outcome. The three- and seven-year tests include the anniversary from a [finite Gregorian calendar](../examples/calendar/README.md). The separate one-year waiting period starts at ratification and includes its anniversary. Each amendment manifest binds the same library a second time where needed. A bare amendment rules file requires an assessment of `first.through(start, observation)` as well. Missing rows are pending. In both amendment books, supply at most one mode. When the threshold date is disputed, use a shared finding to select one date per record. Two simultaneously asserted dates in the chosen mode leave validity outside the coverage of the calculation.

## Left out

- The 73 cases of trial 23 in `archive/v1`. They already run in the differential suite. By their own tags most are single lookups with an exception or a date.
- *Summers v. Tice* (two hunters, one shot, burden on each to exculpate himself). Wanted for a burden of proof over correlated unknowns. No permitted source served the opinion, so no text is included and no case was written.
- Bankruptcy priorities, inheritance shares, tax schedules. The payment case already exercises exact proportional allocation.
- Nomic, Go's ko, en passant, the Three Laws. Real texts already cover self-amendment, history and priority.
- Criminal defences and data protection. Long, and no aspect of their own.

## What the cases found

**Performance.** [Lost property](il-lost/assessment.parts) and [limited admission](us-hearsay/assessment.parts) bind the same library to different rules. Run the manifests for the combined questions. Each book defines applicability and qualifying conduct separately. For the lost-property rules without the performance library, use [core.parts](il-lost/core.parts). The [finder contract](il-lost/finder.contract) checks the connection directly from evidence, including records where nothing about the return is known.

**Repeal and recursion.** The two general repeal checks in [the amendment case](us-amendment/amendment.cases) are permanent regressions. In [general.law](us-amendment/general.law), the operative status of XVIII depends on XXI. The condition `a = @XVIII` rules out the reverse dependency. Scheduling each article at each moment separately also allows [state-dependent powers](../books/title.law).

**Correlated findings.** The [survivorship](survivorship/survivorship.cases) and [voting](us-tidewater/tidewater.cases) cases use assumptions. Each states independently which combinations of findings must remain possible. The checks cover mutual exclusion, exactly one vote, inconsistent evidence, and quantification over the admitted records.

**Alternatives inside a rule.** [Preemption](us-preemption/rules.law) asks for a single action across responses. [Overtime](me-overtime/rules.law) requires exemption on every admissible reading. The [flight interpretation](eu-flight/burden.law) tries a deliberately strong standard for establishing the exception. Its two scenarios distinguish a disputed occurrence from one fixed by the admissibility assumption. The original cases still take the finding directly.

**Priority between grounds.** The [collision case](colregs/collision.cases) checks the named application of Rule 13(a). When it is disabled, Rule 18 can apply even with the overtaking fact still present. Both answers and the identity of the restored ground are checked.

**Numbers and records.** The [payment assembly](de-appropriation/split.parts) tests an exact proportional allocation and a remainder that reaches a lower rank. The [account assembly](survivorship/split.parts) checks the same calculation against the independent half-or-whole rule. The examples assume due balances, no designation and integral shares. The [allocation contract](de-appropriation/allocation.contract) checks uniqueness and conservation. A deliberately sparse amount roster loses both shares of a payment and must fail conservation. The [telegram case](cisg-formation/formation.cases) extends a calendar and rejects one too short to contain the end of a period. The [search case](uk-land-charges/search.law) models one purchase, with completion during the stated day and closed days excluded. The [dated ratification record](us-amendment/legislatures.law) adds the other 47 states and tests the count on either side of the threshold.

**Limits of the evidence and text.** A missing assessment of reasonable time leaves the contract result awaiting an answer. In the [hypothetical ties](us-contingent-election/tie.cases) two names straddle third place for the House or second place for the Senate. Each coverage guard leaves the disputed names undecided. It supplies no procedure for picking between them. The [recusal inquiry](us-recusal/inquiry.law) assumes no prior knowledge and a specified set of discoverable interests. It checks which actions work on all records giving the same answers, both inside the book and through the planner. The source does not prescribe this observation model.

**Remaining friction.** A relation still ranges over a declared finite domain. Use `value` to compute a number without listing its possible results. Calendar conventions and rounding are explicit modeling choices. The labels that `applies` and `--without` refer to are unique to a clause. An enactment spanning multiple clauses may need multiple switches.

## Format

Each case is a directory.

- `SOURCE.md` holds the provisions verbatim, with citation, URL and retrieval date. `us-contingent-election/DATA.md` holds the historical figures.
- `rules.law` is the encoding. Each clause label starts with the provision it comes from.
- `*.cases` files hold scenarios.

A scenario starts at `== title`. The lines that follow are facts in the book's own notation, added to `rules.law`. Facts above the first title are shared by every scenario in the file.

A contract check names both the expected result and an independently reviewed [inventory](#what-a-verification-must-check). Use `? verify amount.contract = ok` to require all properties to pass. Use `? verify allocation.contract --expect sparse.json = fails conserved()` to require exactly that failure. List several expected failures with `;`, in either order, as in the [House ballot](us-contingent-election/house.cases).

| Line | Meaning |
| --- | --- |
| `? ask r(a) [--all f or --some f] [--without label] [--vary label] = always` | The answer is exactly `always`, or `never`. |
| `? admissible = not (f and g)` | Check every complete record against this expected domain. Place this before the first `ask` or `why` in a scenario with restricted records. |
| `? ask r(a) = f and not g` | The answer is this condition on the scenario's findings. The runner reads the returned decision tree at every admissible assignment. Closing the source evidence first could change the alternatives seen inside the rule. A varied clause is written `[label]`. |
| `? ask r(a) = pending cell(a)` | The result equals precisely that missing open input. Use `not pending cell(a)` for its complement. |
| `? ask r(a) = awaiting key(a)` | The result equals the outside answer for `r(a)` under this coverage key. Use `awaiting key(a) for s(a)` when the outside answer concerns another subject. Both forms allow a leading `not`. |
| `? ask r(a) = error text` | The book is rejected with this text. |
| `? value sum i:Item, a:Amount (paid(i,a)) = 500` | The quantity has one fixed value in all admissible records. |
| `? why r(a) = label [x=v]!; label` | Exactly these grounds can apply on admitted records. `!` marks one that applies on every admitted record. |
| `? plan actions [report ...] = policy` | One action is acceptable in every world that looks the same through the reports. `none` otherwise. |
| `? reports matches knows interest = knows or interest` | For every subset of the offered reports, check the returned disclosure condition and the corresponding `plan` result. |
| `? inquire actions [report ...] = 2` | The minimum worst-case number of reports requested by a policy. Use `none` if no policy suffices. |
| `? distinguish other.law r(a) = f and g` | Among the records admitted by both books, their answers differ exactly under this condition. Use `agree` or `differ` to require only agreement or the existence of a difference. |
| `? roundtrip = same` | Transcribing to the default vocabulary and back changes nothing, and both give the same answers. |
| `book file.law`, `book file.parts`, `lexicon path` | Change the source or vocabulary for the current and subsequent scenarios. A manifest is assembled before adding scenario facts. |
| `! ...` | A check the engine is known to fail. The runner reports the day it passes. |
| `~ ...` | An expectation that cannot be written yet. Counted, never run. |

A question option takes a value, even when that value begins with two hyphens. For example, `? why survives() --without --json = First` disables a clause literally named `--json`. The runner supplies its own output options.

The runner reads [`ask --full-json` and `why --json`](../docs/books.md#asking-questions) for each successful `ask` and `why`. It checks the target and options, checks both trees against the list of free parameters, and compares the projected domain with the case's own expectation. **By default every visible combination must be admitted.** If a scenario excludes records, declare the restriction with `? admissible` before the first `? ask` or `? why`, even for `always`, `never`, `pending` or `awaiting`. The runner checks that declaration against `possible` and a separate `check` of each completed record. For example, the [flight case](eu-flight/flight.cases) varies the occurrence of a storm and then assumes it occurred.

```text
vary occurred(F) = storm
assume occurred(@F)
? admissible = storm
? ask extraordinary(F) = always
```

For `why` the runner also checks each reported ground on each admitted setting. An active ground must have its provision enabled and its conclusion true. A true conclusion requires a ground or a true provider answer for that same tuple. For example, a provider can supply `effective(Thu)` in [Mandate](../books/mandate.law). A positive `review(Thu)` must still have a review ground. A complete answer alone cannot establish whether every available ground and every unused input was reported. Use [program replay](../docs/amendments.md#saving-and-replaying-a-result) for that check.

With either `--all` or `--some`, a visible combination is admitted if at least one completion of the hidden findings satisfies the declaration. For [Dispatch](../books/dispatch.law), hiding west leaves three combinations of north and east. Both may be false and both cannot be true. The runner compares the condition only on admitted combinations. An excluded branch can have any Boolean value, but even there neither tree may read a hidden finding. A formula is compared by its truth table, so equivalent forms pass.

For `distinguish`, the runner checks both the comparison domains and the domains of the two separate answers against independent `possible` calls. It checks the records gained, lost and shared on every assignment. Disagreement must be false outside the intersection. Inside the intersection the runner checks both books with `ask` and compares the results with the expectation. Every completion of a witness must be a genuine disagreement. Its displayed outcomes must replay in the original books. Tabulation in this runner uses up to ten parameters. A constant answer over an unrestricted domain can be checked without enumerating unrelated findings.

[The runner tests](test_runner.py) put different assumptions in the two books. They also change the returned JSON in memory to check that a lost exclusion, an undeclared input, an incorrect comparison, a missing or reversed witness and an incorrect disclosure condition each fail the test.

## What a verification must check

The [flight contract](eu-flight/amount.contract) requires coverage, uniqueness and justification. The four scenarios test different records against the same [reviewed inventory](eu-flight/amount.contract.json). Deleting the uniqueness requirement could otherwise let the remaining checks pass.

- `? verify FILE = …` reads `FILE.json` beside the contract. The file holds the `obligations` array accepted by [`law verify --expect`](../docs/types.md#keep-a-reviewed-list-of-obligations). Each file here describes one explicit contract.
- `? verify FILE --expect INVENTORY = …` selects a different file relative to the case directory. The [payment cases](de-appropriation/payment.cases) share one contract but need five inventories because their amount rosters differ.
- Both ordinary and strict runs require the inventory. The verifier compares it before searching. The runner compares the returned obligations against it again. It also checks the fresh book path, contract, method, property results, counts, exact failures and replay flags.

To propose an inventory after a deliberate change, name the path used by the case. The [proposal command](inventory.py) prints only the candidate. It works when the file does not yet exist. Every executable request using this path must produce the same inventory, including known gaps marked with `!`. Each request needs at least one property result. A counterexample is a completed calculation and can supply an inventory. Declaration-only contracts remain available in the CLI.

```sh
lake build law
candidate=$(mktemp)
python3 -B cases/inventory.py cases/eu-flight/amount.contract.json > "$candidate"
diff -u cases/eu-flight/amount.contract.json "$candidate"
```

Review the requested properties, declarations, observed inputs, roles, units and rosters against the book before accepting a change. Keep the reviewed file under version control. Ordinary runs never create or replace it.

A property can become weaker without changing any of those fields. The [runner tests](test_runner.py) credit two amounts to rent. They add up to the full payment. Even though conservation holds, `single_credit(rent)` must fail. Changing the permitted count from one to two passes the inventory check and breaks that expectation.
