# Law

**An experimental language for writing and testing legal rules in Lean 4.**

Write a rule, supply the findings it depends on, and see which conclusions follow. If the evidence admits several accounts, the same rule can run on each one. A decision can then depend on what holds in some, all, or a majority of the accounts. The output names the clauses and witnesses behind each result.

[חוק המתנה בעברית](examples/il/gift/README.md) · [Writing guide](trials/12/GUIDE.md) · [Language limits and next design](docs/NEXT.md) · [Design notes](docs/DESIGN.md) · [Trial notebook](docs/TRIALS.md) · [Prior research](docs/FRAMEWORKS.md)

## What rules can it express?

[Which parcels need another courier?](experiments/engine/README.md) Find a route through a network, compare qualified couriers, and check receipts against deadlines. A ferry closes in one account. A receipt arrives at the wrong station in another. [Read the whole book](experiments/engine/relay.book).

[Which findings actually matter?](experiments/impact/README.md) Ada can enter with a pass or an invitation. Remove either and the same decision has a different explanation. Remove both and the decision changes. Ask a focused question when another visitor's record is incomplete.

[When can a rule use a partial answer?](experiments/calculations/README.md) Follow a crew decision from individual readings to launch, stand-down or a request for checks. Trace a computed balance to its receipts. [Replay an event](experiments/steps/README.md) in a game or a registry with the same interpreter.

[What can a partial count settle?](experiments/quantification/README.md) Two pilots are ready and a third is unchecked. Compare a minimum of two with exactly two. Then ask whether every possible assignment has one keeper on watch. The [semantic audit](docs/semantics/limits.md) tracks twelve questions and the remaining limits.

[When should a report settle a question?](experiments/reports/README.md) A scout says a gate is clear. The water is too shallow. Compare two policies on the same evidence and trace each answer to its sources.

[How many votes make a majority?](experiments/quantities/README.md) Compare a candidate’s actual tally with the total for that poll. Use the same operations for a two-thirds test and a game where two rules can unlock the same energy cell.

```text
  "elected outright" for "poll", "candidate"
    under "More than half of all votes" for some "votes"
      if "received" and 2 × "votes" exceeds total "votes" over "candidate" in "received"
```

[What does the rule know?](experiments/depth/README.md) Explore 73 books and ten experiments that separate supplied judgments from executable reasoning. See why a promise and a performance can belong to different bargains, and how a shared identifier changes the answer.

[Explore games and fiction](experiments/play/README.md) through seven archived rule systems and two follow-ups. Compare an offer of jam with a [promise to deliver it](experiments/promises/README.md). Then [play Lantern Paths](experiments/turns/README.md), a two-player game whose rules generate all 289 reachable positions.

```sh
python3 -B experiments/play/build.py /tmp/play.html
python3 -B experiments/turns/build.py /tmp/lantern.html
```

[Which order did one delivery settle?](experiments/identity/README.md) Explore separate statement, order and receipt IDs, then apply the same key and evidence checks to grants of authority. Ask about a roster with `./lawbook query experiments/identity/grants.book 'any "active grant" over "candidate" holding "holder" = "Mae"'`.

What does “not yet performed” mean when the record ends yesterday? The [dated evidence experiment](experiments/evidence/README.md) starts with a written undertaking in Hebrew and reuses the same test for dispatch of an acceptance in international sales. Its inspector lets you change one fact and follow the consequences through a rule.

[Trial 23](trials/23/RESULTS.md) froze the language and tested [73 source questions](trials/23/CATALOG.md) across domestic law, treaties, four religious traditions, chess, Go, HTTP and fiction. In cross-review, a wage model incorrectly treated a referral back to the employer as a transfer of responsibility. Jewish inheritance and Go exposed a shared limit on following relationships through an unknown number of links.

The [live follow-up](experiments/induction/README.md) traces descent and control through any number of links on a finite record. In the [inheritance example](examples/inheritance.book), the same rules compare children, grandchildren and a great-grandchild. The book also tells the reader when to check a contradictory pedigree or continue beyond its scope.

[Applicability conditions](experiments/applicability/README.md) make assumptions such as the size of an electorate executable. Ask about a specific conclusion with `query`. The [election book](examples/applicability/election.book) handles a three-member college and flags a six-member college in the same reading for review.

```sh
./lawbook query examples/applicability/election.book '"null by law" for "small"'
./lawbook run examples/inheritance.book
./lawbook run trials/23/fiction-classics/luggnagg.book
bash trials/23/check.sh /tmp/law-23  # Build the offline case explorer and replay the frozen trial
```

## Can all the rules be followed?

Jo must give notice by post or email. Two policies forbid those channels separately. No pair of rules directly contradicts the other. Together they leave Jo with no compliant plan.

```sh
./lawbook conflicts examples/compatibility/notice.book  # 0 direct clashes
./lawbook plans examples/compatibility/notice.book      # 0 of 4 plans, exit 1
```

The [finite checker](trials/21/RESULTS.md) returns a compliant plan or an inclusion-minimal incompatible group within the declared choices. The [archive example](examples/compatibility/archive.book) shows how exceptions and priorities can leave a permission and a prohibition in force together.

[Trial 22](trials/22/RESULTS.md) tests the same checker on iCalendar. An exporter can obey the standard or satisfy a client demanding both end properties. It cannot do both.

## Can someone choose a compliant plan?

Jo must file for Cy and Di. One of them has released the claim, and filing for that person is forbidden. There is a compliant plan in each possible situation. Jo needs to know which release arrived to choose the right plan.

The [filing experiment](experiments/filing/README.md) uses the ordinary book planner and a [Lean strategy library](Law/Strategy.lean). One credit pays for a filing or a report. Two credits suffice if the report arrives by the deadline. The library checks whether a single policy works across backgrounds that look the same to Jo.

In the [two-person follow-up](experiments/handoff/README.md), the registrar knows which claim was released. Does the registrar know whether Jo knows? Can they agree on a plan that works even if a message is lost? [Library-defined operators](docs/semantics/operators.md) let the two actors see different facts and make successive choices.

## Read a rule as an executable text

In this [fictional association](examples/panel.book), the panel can impose a reimbursement obligation once it has jurisdiction and the claimant has served notice.

```text
  creditor must notify debtor
    under notice rule
      if claim filed
    fulfilled as "notice given"
    under personal service
      if creditor notified debtor
  power to impose obligation  [debtor, creditor, item]
    under association rules
      if panel has jurisdiction
      and notice given
```

Run `./lawbook run examples/panel.book`. Only the third reading establishes a reimbursement duty. Two [shared rules](Law/Library/Orders.lean) check the matching order and its effect. [Trial 19](trials/19/RESULTS.md) reuses both with different conditions for the power.

The [checker](Law/BookCore.lean) takes a catalog of libraries. The [standard library](Law/Library.lean) works independently of the [language adapters](Law/Locale/) and [regional declarations](Law/Library/IL.lean). See [how to supply a catalog](Law/README.md#portable-books).

[Who pays costs?](trials/20/RESULTS.md) tests these modules on a held-out rule from England and Wales. Open the [English articles](examples/ew/costs/costs.ruleset) or run `python3 -B trials/20/check.py /tmp/costs` and open `/tmp/costs/costs.html`.

## Hebrew examples

[Read §§1–40טו of the Israeli Penal Law](examples/il/penal/README.md) as executable Hebrew. Build the interactive reader with `python3 -B examples/il/penal/build.py /tmp/penal.html`. Compare the cases **צורך** and **חובה לעמוד בסכנה** to see one changed finding propagate through three sections.

Start with [§5 of Israel’s Gift Law in controlled Hebrew](examples/il/gift/withdrawal.ruleset#L24-L61). This excerpt is executable as part of that file.

```text
  בעניין "ההתחייבות"
  הנותן רשאי לחזור בו
    לפי סעיף 5(ב)  [המקבל]
      אם ההתחייבות בכתב עדיין עומדת בעינה
      אלא אם המקבל שינה את מצבו בהסתמך על ההתחייבות
      אלא אם הנותן ויתר בכתב על רשות החזרה
```

The giver's intention, permission to withdraw and actual withdrawal can differ. [Trial 16](trials/16/RESULTS.md) shows how to edit a decision, inspect every binding and compare four readings. The [source enactment](https://fs.knesset.gov.il/6/law/6_lsr_210199.pdf) supplies the legal text. The example adds explicit assumptions and a diagnostic question.

```sh
d=examples/il/gift
./lawbook run "$d/withdrawal.ruleset" "$d/withdrawal.evidence"
./lawbook articles "$d/gift.ruleset" "$d/violin.evidence"
python3 -B trials/16/reader.py > /tmp/gift.html
```

[The found watch](trials/17/RESULTS.md) records the first transfer test. The revised [Hebrew clauses](examples/il/lost/lost.ruleset#L60-L82) give one duty two independent ways to fulfill it.

[Calling for help](trials/18/RESULTS.md) applies the revised language to Israel’s duty to rescue. Read the [Hebrew rules](examples/il/rescue/rescue.ruleset#L26) or run `python3 -B trials/18/show.py /tmp/rescue` and open `/tmp/rescue/rescue.html`.

## Try it

You need Bash and [Lean with Lake](https://lean-lang.org/install/). The project pins [Lean 4.37.1](lean-toolchain). The first run builds a native executable. Use `lake build` to build it separately and `lake test` to run the live checks. No Mathlib dependency is required.

```sh
git clone https://github.com/elazarg/law.git
cd law
./lawbook run trials/12/market.ruleset trials/12/market.evidence
```

The example is a [fictional market regulation](trials/11/CHECKLIST.md). Ria paid one crown and arrived late. A notice names two grounds for transferring her stall to Tev. The clerk is unsure whether Ria had a pass.

| Reading of the record | Fee due | Ground established |
|---|---:|---|
| Ria had no pass | 1 crown | Delay |
| Ria had a pass excusing the delay | 2 crowns | Underpayment |

**Tev gets the stall. The full three-crown deposit is returned.** Every reading supports a ground for transfer. A deduction requires the *same* ground to hold in every reading. Neither does.

## How the rule says that

These are excerpts from the [rules](trials/12/market.ruleset). The [evidence](trials/12/market.evidence) lives in a separate file.

```text
In each reading
  "covered" for "reservation"
    under "8.4 At least one" for some "ground" if "named and incurred"

Across readings
  "effective" for "reservation"
    under "8.4 Takes effect" if every reading supports "covered"

  "retain" for "reservation", "ground"
    under "8.5 Retain" if "effective" and every reading supports "named and incurred"
```

A heading lists the roles a result keeps. In `"covered"`, the words `for some "ground"` let each reading supply its own reason. In `"retain"`, the ground stays in the heading, so the clerk must test one particular ground across all readings.

**Try an amendment.** In a copy of the rules, replace the line beginning `under "8.4 Takes effect"` with this one.

```text
    under "8.4 Takes effect" for some "ground" if every reading supports "named and incurred"
```

Run the copy against the same evidence. Now Ria keeps the stall. The refund stays at three crowns.

## Inspect a rule

```sh
./lawbook check trials/12/market.ruleset trials/12/market.evidence
book="$(mktemp)"
./lawbook expand trials/12/market.ruleset trials/12/market.evidence > "$book"
./lawbook run "$book"
```

The short form uses declared role names. The expanded form prints the arguments at every use, which makes changes to a declaration easier to review. Both forms are executable. Each printed document is parsed again and compared with the source. Given those successful checks, [Lean proves](Law/Projection.lean) that identical text determines the same structured source, even across display modes. The check can fail for an individual document.

## חוק המתנה · A complete Israeli statute in Hebrew

[חוק המתנה, התשכ״ח–1968](examples/il/gift/README.md) · [כללי החוק](examples/il/gift/gift.ruleset) · [הנוסח הרשמי בכנסת](https://fs.knesset.gov.il/6/law/6_lsr_210199.pdf)

נועה הבטיחה לעידו פסנתר. היא ויתרה בכתב על רשות החזרה, והוא כבר שינה את מצבו בהסתמך על הבטחתה. האם הרעה ניכרת במצבה הכלכלי יכולה בכל זאת להצדיק חזרה?

```sh
d=examples/il/gift
./lawbook run "$d/gift.ruleset" "$d/promise.evidence"
./lawbook run "$d/gift.ruleset" "$d/intervals.evidence"
python3 -B trials/13/explorer.py > gift.html
```

Open `gift.html` for two interactive cases in Hebrew. The model covers all eight sections of Israel’s Gift Law as enacted. The [Hebrew guide](examples/il/gift/README.md) maps every section to its rules and identifies the judgments supplied by the reader.

Section 3 illustrates where a judgment belongs. The [rule](examples/il/gift/gift.ruleset#L90-L96) joins the day the recipient learned of the gift to the day they notified the giver of rejection. It checks their order and asks whether **that interval** was reasonable for **that gift**. The [six readings](examples/il/gift/intervals.evidence) use complete lists, so an omitted judgment counts as false. The dates are labels mapped to day numbers. Same-day events tie. The interval is represented by its two endpoints and no fixed deadline is assumed.

Section 4 illustrates how laws share concepts. The [Gift Law import](examples/il/gift/gift.ruleset#L15) binds the person in a [shared Israeli interface](Law/Library/IL.lean) to the claimant. The case supplies who holds or represents the office. The [local rule](examples/il/gift/gift.ruleset#L140-L142) decides when that person may demand performance. See [how imports work](Law/README.md#shared-findings).

The Hebrew and English displays use the same evaluator. To change the output language, put `--he` or `--en` before the command. Quoted names keep their original spelling. [Trial 13](trials/13/RESULTS.md) checks both displays and explains where the model stops.

Section 5 uses a [shared family relationship](Law/Library/Social.lean). The [rule](examples/il/gift/gift.ruleset#L156-L162) binds the same person to the relationship, the conduct and the judgment that it warrants withdrawal. Try the [five readings](examples/il/gift/family.evidence) to see why the identity matters.

## Ownership and time

Run `./lawbook run examples/transfer.book` to compare six readings of a fictional sale. The [rule](examples/transfer.book) imports ownership and a transfer proposal. It makes acquisition conditional on the seller owning that asset at the time of the offer and on timely payment.

```text
"payment" is within 2 periods from "offer"
```

For an offer at 10 this accepts times 10 through 12 inclusive. Both events need timestamps on a common scale. The rule yields an acquisition event. Determining who still owns the asset later would require a history of subsequent events. See [how the concepts are divided](docs/DESIGN.md#shared-relationships).

## Partial ownership and competing transfers

Ada holds four of six units in an orchard. She offers three to Cy and two to Bo at the same time. Can either transfer go through?

```sh
./lawbook run examples/shares.ruleset examples/shares.evidence
```

The [rules](examples/shares.ruleset) import a fictional policy that rejects the whole batch if the seller lacks enough units. In one reading both transfers fail. In the other, only the gift to Cy is authorized. It succeeds, and Cy can resell a unit at the next instant. Downstream rules ask who remains a co-owner across both readings.

Lean proves the [settlement function](Law/Library/Shares.lean) conserves units per batch. [Trial 15](trials/15/RESULTS.md) compared every holding and transfer outcome with a separate token simulator on 80 sealed synthetic histories.

## When does an effect survive?

Run `./lawbook run examples/mandate.book`. A mandate is granted Monday and revoked Tuesday. The readings disagree about reinstatement on Wednesday. On Thursday the record runs out, so the rules establish neither authority nor inactivity.

The [history library](Law/Library/History.lean) supplies executable rules. A client can decide which events count as endings, as in the [Washington filing](examples/filing.book) and [German agency](examples/authority.book) examples. Read the [survey and limits](trials/14/RESULTS.md) or [write a provider](Law/README.md#executable-imports).

## Scope and experiments

The current language handles finite domains, named findings, ordered rule definitions, dated register checks and deductions from a single fund. An open register question can leave a decision unresolved. The author supplies the judgments and possible readings. Lean can check consequences of that model, but cannot establish that the author interpreted a statute correctly or included every relevant reading. The examples are research exercises and provide no legal advice.

- [Try the radio amendment](trials/12/GUIDE.md) for an interactive example of how a one-line change affects five cases.
- [Review the trial notebook](docs/TRIALS.md#findings), including failed translations, held-out cases and subsequent repairs. Earlier experiments on procedures, testimony and resources use separate interfaces.
- [Compare alternative semantics](docs/semantics/README.md) and [see where concepts change meaning](docs/semantics/gaps.md) between the book language, libraries and experimental evaluators.
- [Inspect rule applications across legal systems](experiments/instances/README.md) and follow individual premises to see why a conclusion was reached or what failed. Build the browser with `bash experiments/instances/build.sh /tmp/inspect.html`.
- [Compare structured rules with case findings](experiments/structure/README.md) for monetary ceilings, citizenship history and a duty to send a report. The interactive Hebrew comparison shows actual bindings and direct conflicts.
- [Review language compositionality](experiments/composition/README.md) across 89 books, including the effects of extracting helpers, counting groups and carrying coverage into a final decision.
- [Explore the implementation](Law/BookCore.lean) from [clause syntax](Law/Book/Syntax.lean) and [compilation](Law/Book/Compile.lean) through [evaluation](Law/BookRun.lean) and [printing](Law/Projection.lean).
- Read the [survey of Lean law projects](docs/SURVEY.md) and [research on formal frameworks for law](docs/FRAMEWORKS.md).

## Repository guide

| Where | Start here |
|---|---|
| [Law](Law/README.md) | Follow a rule from the bilingual parser to a decision and its explanation. |
| [examples](examples/) | Run the [Hebrew Gift Law example](examples/il/gift/README.md) or inspect the early sample files. |
| [trials](trials/) | Find each experiment’s protocol, cases, code and results in the [trial notebook](docs/TRIALS.md). |
| [experiments](experiments/README.md) | Find focused tests and research on how to extend the language. |
| [checks](checks/README.md) | Run live regressions by topic and trial number. |
| [docs](docs/) | Read the [design rationale](docs/DESIGN.md), [project survey](docs/SURVEY.md) and [research background](docs/FRAMEWORKS.md). |
| [cli](cli/README.md) | Run older formats with `./cli/run register`, `./cli/run lab` and related commands. |
| [history](history/README.md) | Rebuild an earlier edition or preserve its inputs before editing. |

## Reproduce the results

Run from the project root with Python 3 and standard GNU command-line tools available.

```sh
lake test                  # Trials 1–22 and experiments, also available as bash check.sh --live
bash experiments/check.sh  # Applicability, coverage, provenance, strategies and induction
python3 -B experiments/induction/regression.py corpus  # Trial 23 cases on the live edition
bash check.sh --history    # Rebuild and replay the archived editions
```

Run `bash check.sh` for both. The [replay guide](history/README.md) explains how to preserve a frozen experiment before changing shared code.
