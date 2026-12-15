# Trial notebook

[Project overview](../README.md) · [Run the experiments](#run-it) · [Findings](#findings) · [Scope of the examples](#reading-the-examples-responsibly) · [Background](#background)

**Can we state how a rule works while leaving the judgments it depends on open to challenge?**

[Trial 23](../trials/23/RESULTS.md) freezes the checker and compares 73 questions across legal systems, religious texts, games, technical standards and fiction. [Browse the source index](../trials/23/CATALOG.md). Run `bash trials/23/check.sh /tmp/law-23` for the separate frozen replay. The [live follow-up](../experiments/induction/README.md) tests positive induction against both failures and checks input identities. The [applicability checks](../experiments/applicability/README.md) compare the original and revised handling of out-of-scope records.

[Trial 22](../trials/22/RESULTS.md) evaluates 256 calendar property selections under a technical standard and optional client requirements.

[Trial 21](../trials/21/RESULTS.md) separates direct conflicts from jointly impossible requirements and checks minimal explanations.

[Trial 20](../trials/20/RESULTS.md) tests the same modules on costs in England and Wales. The general rule can point in the opposite direction from the order.

[Trial 19](../trials/19/RESULTS.md) checks a portable catalog and reuses two order rules in an association and an Israeli statute.

[Trial 18](../trials/18/RESULTS.md) applies the revised language to the Israeli duty to rescue. Fifteen cases separate the duty, statutory recognition of aid and fulfillment.

[Trial 17](../trials/17/RESULTS.md) applies the unchanged article language to §§1–3 of Israel’s Return of Lost Property Law. One police demand changes permission into a duty in the watch example.

[Trial 16](../trials/16/RESULTS.md) introduces editable articles and checks intention, permission, performance and the direction of conduct in a focused Hebrew model of §5.

[Trial 15](../trials/15/RESULTS.md) tests partial ownership across time. The first run matched all 80 sealed synthetic histories. The proof concerns conservation and the tests also check who received each quantity.

[Trial 14](../trials/14/RESULTS.md) compares one imported history module with a forward simulation and applies it to a fictional mandate, Washington filing rules and German agency rules. It is a live regression suite.

[Trial 13](../trials/13/RESULTS.md) uses [all eight sections of Israel’s Gift Law](../examples/il/gift/README.md) to test the Hebrew presentation. Changing a public-interest finding changes who may demand performance of a duty under a gift. The transfer itself stays fixed. [Inspect the Hebrew rules](../examples/il/gift/gift.ruleset).

[Trial 12](../trials/12/RESULTS.md) asks what has to stay the same when the evidence admits several accounts. Ada and Ben each heard one clip in the first account. In the second, they swap clips. Can the station name a listener who can vouch for the same clip in every account?

```text
In each reading
  "can vouch" for "show", "clip", "listener"
    under "Vouch" for some "editor"
      if "on the show" and "heard" and "edited" and "editor" differs from "listener"
  "backed" for "show", "clip"
    under "Backing" for some "listener" if "can vouch"

Across readings
  "schedule" for "show"
    under "Schedule" for some "clip", "listener" if every reading supports "can vouch"
```

No pair works. Change the last clause to `under "Schedule" for some "clip" if every reading supports "backed"` and either clip works. The listener can now vary. [Run the example](../trials/12/GUIDE.md) or [inspect the full rules](../trials/12/radio.ruleset).

Each result declares its roles once. A clause names the witnesses it leaves out. The same form works within an account, after a register check and across accounts. Use `./lawbook expand` to show every argument at every use. [Lean checks](../Law/Projection.lean) that either printed form determines the structured source. This is the current starting point for finite rules over accounts. Earlier experiments on actions, archives and questions have their own interfaces.

[Trial 11](../trials/11/RESULTS.md) asks how two clauses can use the same disputed facts differently. Ria was late and paid one crown. Without a pass, she was late without excuse. With a pass, she owed two crowns and underpaid. A notice citing both allegations transfers her market stall to Tev. Ria still gets her whole deposit back.

```text
Keep "covered" in every reading as "transfer"
Keep "named and incurred" in every reading as "established allegation"
```

The first test concerns the reservation. The second keeps the particular allegation visible. [Try swapping the payments](../trials/11/GUIDE.md) or inspect the [full document](../trials/11/market.framework). A second author changed “every” to “more than half” for deductions. [Lean proves](../Law/Replication.lean) why no combination of the old summaries could solve the new pair of cases with the same local outputs. [The revised clause](../trials/11/majority.framework) counts each listed reading once.

[Trial 10](../trials/10/RESULTS.md) asks whether a claim holds on every reading of a damaged log. In one reading, flare a earns the stipend. In the other, flare b earns it. Every reading supports paying the same keeper, even though no individual flare wins in both.

```text
Across readings under "Roll"
  test "stipend" for "K"
  if all "Pay"
  if some but not all "Hold"
  if none "Refuse"
```

[Run the watch experiment](../trials/10/GUIDE.md). [The deadline tests](../trials/12/Boundary.lean) show why a hidden role must have a source. The first translation matched all 15 readings but could express none of the nine final decisions. The clause above was added after scoring.

[Trial 09](../trials/09/RESULTS.md) asks what one office must pass to the next. Hana has four days left and one agreed payment outstanding. Does paying for day A bring her below four? Two files with the same totals give opposite answers. In one, the agreement concerned A. In the other it concerned C.

```text
At least 4 distinct "portion" in "days left" with "employee" set to "Hana"
```

[Try the two files](../trials/09/GUIDE.md). For the fixed actions in this experiment, a reader who sees which payment attempts are refused needs 16 states to answer that one question over time. A reader who gets the same receipt for every attempt needs five. [Lean checks](../Law/Continuations.lean) when two files can safely share a state for all future interactions.

[Trial 08](../trials/08/RESULTS.md) asks which concrete examples can expose a mistranslation. Consider these two clauses.

- Tal must receive the notice no later than every letter receipt and strictly before at least one.
- Tal must receive the notice strictly before every letter receipt.

Ten cases passed. A smaller set of three found the error. Deliver the notice at time 3 and the letter at times 3 and 4. The first clause accepts. The second rejects. [Try the review lab](../trials/08/GUIDE.md) or inspect the [coverage proof](../Law/Endpoints.lean) and its assumptions.

[Trial 07](../trials/07/RESULTS.md) uses an independently chosen Ontario estate provision. Every requested outcome agreed with the reference. A fresh review still found two mistakes. In one, a clerk who was wrong on day 4 appeared right when the court made an order on day 6. The language now distinguishes a statement's subject period from the filing cutoff.

Two independent reviewers also broke the information exchange between rules in trial 06. [The counterexamples and repair](../trials/06b/RESULTS.md) show why even a key that identifies every existing request can be unsafe for another rule.

## How we got here

[Trial 06](../trials/06/RESULTS.md) asks when silence counts. In one scenario a holder refuses to say who received a letter. In another the same holder simply fails to reply. Both leave the same possible recipients. Can the reviewer take a different next step?

```text
Ask "register" whether "Ben" is in "delivery"
  after "holder" returns "refused"
Allow closure as "refer to the panel"
  after "holder" returns "no reply"
```

[Try this procedure](../trials/06/GUIDE.md) and two legal examples. The first translation of a US rule accepted a timely response and a conflicting claim of silence together. The revision checks how far a register is complete before acting on a missing entry. The same operation has a different timing in a UK fees provision.

[Trial 05](../trials/05/RESULTS.md) asks how much evidence a reviewer needs. A file can leave a fact unsettled even after the reviewer knows both the answer and its legal basis. The experiment separates the possible records, the questions one may ask, and the result of interest.

```text
Field "delivery" fills "recipient" in "delivered to" fixing "letter"
  choose one of "Ada", "Ben"
```

[Run the question planner](../trials/05/GUIDE.md) with a GDPR disclosure list, a California will, or the earlier agency and desk examples. Lean checks the smallest worst-case question budget for the supplied evidence model. An offline exercise lets you take another path.

[Trial 04](../trials/04/RESULTS.md) tests roles, uncertain identity and repeated events on German and Israeli contract provisions. Consider a declaration received by exactly one of two people. Do we know that someone receives a benefit? Can we say who? Does the answer change if the recipient is also the sender?

The [relational language](../Law/Relations/Syntax.lean) keeps the people in the rule visible. This fragment comes from [a fictional desk](../trials/04/desk.rules).

```text
Under "Desk 1"
  require "sent by" for "notice", "sender"
  require "delivered to" for "notice", "recipient"
  require "has an account" for "recipient"
  "notice" is no later than "closing"
  conclude "delivery credited" for "notice", "sender", "recipient"
```

[Try an edit](../trials/04/GUIDE.md) or generate the offline prediction exercise. That trial exposed a limit of checking. Swapping a role in one clause was detectable. A consistent mistranslation survived and changed both outcomes in a pair of contrasting records.

[Trial 03](../trials/03/RESULTS.md) lets you edit named clauses, supply a disputed record and compare the reasons for an answer. [The guide](../trials/03/GUIDE.md) includes a complete example and a way to generate an offline explorer.

The earlier experiment exposed a trap. Splitting a rule in two made its common supporting citation disappear. The conclusion and both minimal sets of sufficient findings survived. In the agency test we missed an entire relation. Knowing everything the principal actually granted still left open what the principal had led a particular third party to believe.

Here is a short example printed by [the second design](../experiments/Schemas.lean).

```text
CISG 17. For each offer, it ends at the first event meeting all the conditions below.
  The communication concerns this offer.
  The communication is a rejection.
  The communication reaches the offeror.
```

The input fixes the classifications of the communications. The program matches the offer and recipient and identifies the first qualifying event. Evidence can be contested by changing its classification and running both readings. Order stays visible in the computation. The language cannot settle whether a particular ambiguous message counts as a rejection. See [the source and scope](../trials/01/CHECKLIST.md).

This repository is a language lab. It contains competing small designs and twenty-three trials. There is no settled grammar, legal database, case-specific advice or audited translation of a body of law.

## Run it

Lean 4.36.0 with Lake, Python 3 and Bash. No Mathlib, new package or external service is needed to run the trials.

```sh
./lawbook run trials/12/radio.{ruleset,evidence}
./lawbook expand trials/12/radio.{ruleset,evidence}
python3 -B trials/12/explorer.py > radio.html
./cli/run register trials/11/market.framework
python3 -B trials/11/explorer.py > market.html
./cli/run register trials/10/quay.framework 9 9
python3 -B trials/10/explorer.py > watches.html
./cli/run groups use trials/09/four.table 10 "pay HA"
./cli/run groups use trials/09/four.table 6 "pay HA"
python3 -B trials/09/explorer.py > handoff.html
./cli/run probe trials/08/notice.rules
./cli/run history-law trials/07/estate.{rules,record} trials/07/new-order.archive 4 6
python3 -B trials/08/explorer.py > review.html
bash check.sh
```

Start with `radio.html` for trial 12, `market.html` for trial 11 or `watches.html` for trial 10. Open `handoff.html` locally to [compare files and change readers](../trials/09/GUIDE.md). Open `review.html` for trial 08. The [guide](../trials/08/GUIDE.md) covers questions for readers, competing statements and dated corrections.

### Prior interfaces

```sh
d=trials/06
./cli/run process review trials/04/desk.rules trials/05/desk.fields "$d/referral.steps" holder refused
./cli/run register "$d/default.rules" "$d/empty.fields" "$d/default.window" 30 29
python3 "$d/explorer.py" > law-06.html
```

Open `law-06.html` locally. The [procedure](../Law/Procedure.lean) checks access and worst-case budgets. The [register](../Law/Register.lean) checks absence in a specified interval. The [guide](../trials/06/GUIDE.md) explains their different inputs and limits.

```sh
d=trials/05
./cli/run fields review "$d/gdpr.rules" "$d/gdpr.fields"
./cli/run decide --sorts trace "$d/revised.rules" "$d/will.fields"
python3 "$d/explorer.py" > law-05.html
```

Open `law-05.html` locally. For a terminal interview run `./cli/run decide --sorts ask trials/05/revised.rules trials/05/will.fields member grounds`. [Fields](../Law/Fields.lean) supplies possible records, [Questions](../Law/Questions.lean) computes the cost of resolving a goal, and [Review](../Law/Review.lean) adds shared evidence and fallback grounds. The first version assumed independence and missed when a fallback should be excluded. The revision is scored separately.

```sh
d=trials/04
./cli/run relate review "$d/desk.rules" "$d/desk.record"
./cli/run relate trace "$d/bgb.rules" "$d/bgb.record"
./cli/run audit review "$d/revised.rules" "$d/il.record"
python3 "$d/explorer.py" > law-04.html
```

The [role and evidence guide](../trials/04/GUIDE.md) covers declarations, constraints and traces. The frozen rule reader is `relate`. The separate `audit` program supports [earliest-event views](../Law/Earliest.lean) and compares the impact of role changes. [The new reviewer](../Law/Alternatives.lean) checks a pair of possible records whenever it reports the minimum number of findings that must change together.

The conditional language from the previous trial remains available.

```sh
d=trials/03
./cli/run lab review "$d/recollection.law" "$d/recollection.case"
./cli/run lab compare "$d/recollection.law" "$d/amended.law" "$d/recollection.case"
./cli/run why "$d/recollection.law" "$d/all.case"
python3 "$d/explorer.py" > explore.html
```

The [named draft reader](../Law/Draft.lean) feeds the earlier conditional evaluator. [Review](../Law/Inquiry.lean) shows which findings can change an answer. [Reasons](../Law/Reasons.lean) finds sufficient sets of disputed findings. The [delegation experiment](../Law/Delegation.lean) has a separate trace runner. See [the guide](../trials/03/GUIDE.md) for commands, inputs and limitations.

The original CLI is still available with `lake build`, `lake exe law`, `lake exe law print` and `lake exe law read trials/01/development.law`. Its [demonstration rules](../trials/01/development.law) use the expanded format. [Development.lean](../Law/Development.lean) shows the adapters. `lake test` exercises the original development set.

**`bash check.sh` replays trials 1–22.** Use `--history` for the archived runs or `--live` for the working library. The [guide](../trials/13/RESULTS.md#שחזור) describes preservation before edits. It verifies the manifests, reproduces the draws, compares saved scores and runs the separate revisions and explorer export checks. Git and a network connection are unnecessary for replay with the pinned toolchain installed.

## Findings

| Question | Evidence |
|---|---|
| What survived a change of author and domain? | In [trial 23](../trials/23/RESULTS.md), role names concealed an accidental identity. Two different domains exposed the same obstacle to following links beyond a stated depth. |
| Can the same interpreter read Hebrew and English? | [Trial 13](../trials/13/RESULTS.md) recovered the same source and trace from 28 printed pages. The Gift Law cases exposed a separate error in the transition rule. |
| What changes when a clause keeps one fewer role? | [Trial 12](../trials/12/RESULTS.md) changes two decisions in five cases without changing a single local ground. |
| Does counting witnesses tell us how many readings support a claim? | [Trial 11](../trials/11/RESULTS.md) finds that repeating a witness changes no votes. Repeating an account under a new name can reverse a majority. |
| Must one witness work in every reconstruction? | [Trial 10](../trials/10/RESULTS.md) keeps the tested tuple fixed while permitting different witnesses in each alternative. Missing coverage blocks the decision. |
| How many days are left when several clauses support the same unit? | [Trial 09](../trials/09/RESULTS.md) found six supporting matches for three distinct days for Hana. A grouped query counts each remaining day once. |
| Does a unique match validate a translation? | Every possible three-answer sequence in [trial 08](../trials/08/RESULTS.md) identified one draft. Two source rules were absent from the family. A reserved case exposed both. |
| Can both speakers be telling a story that defeats a grant and still support granting it? | [Trial 07](../trials/07/RESULTS.md) creates a granting record only when the reviewer can split their accounts into independent findings. |
| How much procedure must a reviewer remember? | In [trial 06](../trials/06/RESULTS.md), 144 witness histories reduced to 40 search states by keeping just the past events that remaining conditions could test. Discarding all of them changed access. |
| Can a correct answer cite the wrong grounds? | [Trial 05](../trials/05/RESULTS.md) got all 64 outcomes right in the witness comparison and reported an extra ground in six. The distinction affected which questions a reviewer had to ask. |
| Is there a result for someone in every record? | [Trial 04](../trials/04/RESULTS.md) separates that question from whether the same person qualifies in every record. In the notice example no single disputed flag could be changed alone. |
| Does an answer depend on disputed consultation? | A fictional steward issues a voucher without consultation. The issue takes effect and the procedure is breached. A subsequent redemption succeeds once. Varying the consultation finding changes the prohibition while leaving effectiveness stable. |
| Do we need a universal state machine? | An event model handles repeated attempts. A standing right applies even with an empty history. An ordinary Lean relation expresses that directly. |
| What kind of time is involved? | Filing within a number of counted days and finding the first qualifying message are different operations. The first grammar lost order within a day. |
| Can the reader recover the exact program? | Yes for admitted conditional books, and for every nonempty body in a fixed vocabulary of the second experiment. Neither theorem establishes readability, correspondence with a source or fidelity of a supplied adapter. |
| Can a result stay fixed while its citation changes? | In [trial 03](../trials/03/RESULTS.md), the split draft changed the cited qualification rule on all eight sample rows. A fictional amendment changed support on four. The agency trial exposed the limits of modeling authority as a transferable opportunity. |
| Can a plausible design fail twice? | Yes. In [trial 01](../trials/01/RESULTS.md), conditional clauses gave partial translations of both draws. In [trial 02](../trials/02/RESULTS.md), the revised forms handled a universal right and missed the structure of its restrictions. Recombining earlier work gave a better result. |

The starting recommendation is to keep **explicit judgments, typed subjects and effects, and reusable operations on records**. Try several surface languages over those pieces. [Research directions](DESIGN.md) explain the competing bets and what would change that recommendation.

## The three original competitors

- [Direct Lean specifications](../Law/Development.lean) use functions as a baseline. They are expressive and easy to extend. A general function has no supplied inverse in English.
- [Conditional rules](../Law/Rules.lean) retain source labels and all supported consequences. The operations include conjunction, disjunction, negation, finite quantification, strict majority, chronological and resource tests. [The reader](../Law/English.lean) checks the exact printed book, including order, duplicates and association. A rule can test a balance. It cannot spend from it.
- [Event interpreters](../Law/History.lean) update attendance, the one-use opportunity to amend a pleading and a voucher ledger. They are host-language programs. They preserve attempts, even failures. Proofs cover total voucher accounting over arbitrary traces, persistence of a spent and closed voucher, and persistence of an exhausted opportunity. They do not constitute a general compiler proof.

[Tests.lean](../Tests.lean) compares 65 attendance cases, 325 pairs of filing attempts, 4,665 short voucher histories and 832 generated conditional clauses, with additional controls for malformed English, conflicting effects, missing findings and changing interpretations. The [second design](../experiments/Schemas.lean) separates standing attribution from first matching events. [Its client](../trials/01/Second.lean) proves agreement with the direct interpretations on all inputs for the two first draws. These proofs concern the particular translations after revision. They are not fresh test results.

## Reading the examples responsibly

- The [US Constitution, Article I §5 cl. 1](https://www.archives.gov/founding-docs/constitution-transcript) exercise takes the roster and presence as stipulated. It checks the strict majority boundary and the smaller nonempty group's express adjournment route. It makes no inference about other powers from silence.
- The [December 2024 FRCP 15(a)(1)(A) exercise](https://www.uscourts.gov/sites/default/files/2025-02/federal-rules-of-civil-procedure-dec-1-2024_0.pdf#page=43) assumes one served pleading, no responsive pleading required, and already counted days. It excludes competing deadlines, other amendment routes, calendar law and disputes over whether the opportunity has been used.
- The cooperative is invented. A funded issue with a fresh identifier is effective even if required consultation was skipped. An unsuccessful attempt does not create a voucher. The event log records a breach for an effective unconsulted issue. The conditional model separately states a prohibition, even when the attempt cannot succeed.
- [CISG 17 and UDHR 20(1)](../trials/01/CHECKLIST.md) and [ECHR 5(1)](../trials/02/CHECKLIST.md) were selected after their respective design freezes. The draws were deterministic from local hashes. Corpus selection, familiarity, interpretation and evaluation by the same author limit the evidence. Each passage is now development material.

[The third trial](../trials/03/CHECKLIST.md) fixes one record and proceeding for a US evidence exception, then studies one question about agency in the UNIDROIT Principles. The written confirmation edit and the sample procedural default are fictional.

[Trial 04](../trials/04/CHECKLIST.md) draws on German BGB §167 and the enacted Hebrew text of Israeli Contracts Law §10. The earliest receipt of a repeated communication is an explicit interpretation for the experiment. Both acceptance routes remain separate.

[Trial 05](../trials/05/CHECKLIST.md) uses GDPR Article 19 as a deliberate target and California Probate Code §6110(c) as the drawn witness provision. It leaves legal classifications and judgments about evidence to an external supplier. The question budgets use synthetic unit costs.

[Trial 06](../trials/06/CHECKLIST.md) uses US Rule 36 and section 9 of the UK Freedom of Information Act 2000 as enacted. Calendar limits, record coverage and judgments of legal sufficiency are supplied. The access policies for the desk and witnesses are invented.

[Trial 07](../trials/07/CHECKLIST.md) uses Ontario's Declarations of Death Act. The grounds and authority of the docket are supplied. [Trial 08](../trials/08/PROTOCOL.md) uses fictional sources. Its independent author and reviewers were separate agents of the same model. No conclusions about human performance follow.

[Trial 09](../trials/09/CHECKLIST.md) uses the 20 December 2023 edition of New Zealand’s Holidays Act. Its [reading](../trials/09/READING.md) fixes the opening stock, request outcomes, payout amounts and error admissions for a small population. The exercise does not determine real leave entitlements.

[Trial 10](../trials/10/PROTOCOL.md) is a targeted fictional challenge written by a separate agent. Neither local hashes nor deterministic draws certify impartial selection. The author of a draw could vary whitespace before saving a hash to change which source was selected.

[Trial 12](../trials/12/PROTOCOL.md) freezes the language before a new agent-authored case. The [first score](../trials/12/FIRST_SCORE.md) covers both versions of the rule. Further [review and repairs](../trials/12/RESULTS.md) are development results.

[Trial 11](../trials/11/PROTOCOL.md) separates an original fictional rule, a first translation completed before the answer key was opened, and a [later transfer challenge](../trials/11/TRANSFER.md) from a different agent. The majority amendment exposed a new limit. Successful execution after the amendment was added is a development result.

The published fixtures are synthetic. No outside expert has validated them. Do not infer approval, legality or a real entitlement from the absence of a modeled objection.

## Background

[Survey of Lean law projects](SURVEY.md) · [Formal frameworks for law](FRAMEWORKS.md) · [Connections to V, LAS, VegasCore and Vegas](CONNECTIONS.md). The earlier pension [review experiment](../experiments/Review.lean) has separate upstream dependencies documented in the connections note. It is outside this project's default build.
