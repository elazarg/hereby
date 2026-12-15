# Trial 06 · When does silence count?

[Plan](PROTOCOL.md) · [Draw](draw.txt) · [Source checklist](CHECKLIST.md) · [First score](FIRST_SCORE.md) · [Try it](GUIDE.md)

[Later independent review](../06b/RESULTS.md) found two failures when extending the initial examples to more than one request. The separate repair checks the information crossing each stage.

A letter went to exactly one of Ada and Ben. The holder can tell us who got it. If the holder refuses, the reviewer may check the register. If no reply arrives, the reviewer may refer the file to a panel. These are invented rules.

| Reply | Who might have received it? | May consult the register? | May refer? |
|---|---|---|---|
| Ada | Ada | No | No |
| Ben | Ben | No | No |
| Refusal | Ada or Ben | Yes | No |
| No reply | Ada or Ben | No | Yes |

After either of the last two replies, the reviewer has exactly the same evidence and the same unused step. Any function supplied with just those inputs must give the same permission in both cases. It will be wrong at least once.

This is a reason to give a procedure some memory. **How much memory does it need?**

## Three competing answers

1. **A fixed set of questions.** In [trial 05](../05/RESULTS.md) a truthful membership answer settled the desk case in one step. With no access at all there is no guarantee. With a [register after refusal](registry.steps), the reviewer can guarantee an answer in two steps. The first step can be essential even when it tells the reviewer nothing.
2. **The facts established so far.** Reuse the earlier witness file. Exactly two of A, B and C observed the signing. If A was absent, we can infer that C was present. Should this permit consulting the disputed intent record? Compare a requirement for proof of C's presence with a requirement for C's own affirmative reply. When C declines and A says no, inference permits the lookup. The direct requirement blocks it. These access rules are hypothetical.
3. **The events the procedure still tests.** In the [referral example](referral.steps) the reviewer can guarantee a result or a permitted referral within two steps. No number of steps guarantees knowing the recipient. A no-reply event is supplied in this example. Its timing becomes the central problem in the legal tests.

The [Lean planner](../../Law/Procedure.lean) compares adaptive strategies against every possible reply. A membership answer is truthful, each named non-answer can occur in every remaining record, and each step can be used once. Lean checks that a reported cost is minimal and that failure at the search bound rules out a strategy at every budget. It also proves that a non-answer preserves every record. [Development tests](Control.lean) replayed 185 histories, including continuations after a reviewer could stop. [The saved run](development.txt) includes invalid edits and impossible replies.

### How much of a history matters?

After scoring, I tried erasing everything except the remaining records, unused steps and flags for events queried by a remaining condition. Each flag says whether a particular step returned a particular reply.

| Experiment | Histories | States with flags | Without flags | Does dropping the flags change permission? |
|---|---:|---:|---:|---|
| No access | 1 | 1 | 1 | No |
| Register on refusal | 6 | 6 | 6 | No |
| Refusal or silence | 7 | 7 | 6 | Yes |
| Witnesses, inference | 27 | 16 | 16 | No |
| Witnesses, direct reply | 144 | 40 | 36 | Yes |

[The proof](../../Law/Memory.lean) shows that the shorter representation preserves the menu, closure options and success at every budget for this grammar. The remaining conditions can only lose references to old events as steps are spent. Appending the same new reply therefore preserves agreement. This makes the representation sufficient. There may be smaller ones. A human auditing the procedure may still need the original transcript.

The two initial witness files also differ in the availability of C. [A second check](Memory.lean) holds all sources fixed and changes just one condition in [the direct policy](direct.steps). It changes the worst-case cost from impossible to three. After C declines and A says no, the cost changes from impossible to one. [Saved measurements](memory.txt).

## Transfer to two laws

Both initial translations were **partial**. The US provision was selected deliberately. The UK section came from a hash draw among five passages after the initial language and controls were frozen. These are same-author probes. No lawyer or independent reader has evaluated the translations.

**US.** Under the [December 2025 Federal Rules of Civil Procedure, Rule 36(a)(3) and (b)](https://www.uscourts.gov/sites/default/files/document/federal-rules-of-civil-procedure.pdf#page=79), absence of a qualifying response within the applicable period can establish an admission. Its effect is scoped to the action. The check concerns default, with a timely denial or objection as contrasting cases. See the [scope assumptions](CHECKLIST.md).

The first failure was striking. The older [relational draft](admission.rules) found a timely answer. The [procedure](admission.steps) accepted an independent assertion that the period expired without one. The same file now supported an answer and an exit labeled default. Each part was behaving exactly as specified. The connection between them was missing. The [first run](first.txt) preserves this counterexample.

**UK.** The [Freedom of Information Act 2000 as enacted, section 9](https://www.legislation.gov.uk/ukpga/2000/36/enacted#section-9) gives a qualifying fees notice significance for the obligation under section 1(1). The three-month payment period begins with the day the notice is given. I model the qualification while waiting as capable of changing on payment. That is an interpretation used for this experiment. A payment can remove this obstacle while other grounds for an obligation are absent. The original [fee draft](fees.rules) recognized timely payment but gave it no such consequence.

## The repair

Keep the two rules below in a library for time and evidence. They use existing relational rules to find a qualifying response or matching payment. A second stage passes a derived fact to ordinary rules about its effects. There is no slot for independently asserting the derived default.

```text
For each "request" from "service" through "cutoff"
  look for "qualifying response" dated by "reply" for that same record
  if absent at expiry
  derive "admitted by default" for "action", "matter", "respondent"
```

```text
For each "fees notice given" from "notice" through "last day"
  look for "timely payment" dated by "payment" for that same record
  if absent so far
  derive "unpaid in period" for "authority", "request"
```

The difference appears even with exactly the same observation, an accurate and complete register with no relevant entry yet.

| Observation | At expiry | So far |
|---|---|---|
| Still time left, complete through today | Wait | Apply now |
| Still time left, today missing | Wait | Unresolved |
| Period ended, last day missing | Unresolved | Unresolved |
| Period ended, complete throughout | Apply | Apply |
| Matching entry seen in time, unrelated gap | Block absence | Block absence |

The supplier must specify how far the register is complete for the relevant kind of event. A successful search needs a witness. A failed search needs coverage. [Lean proves](../../Law/Window.lean) the precise equivalence for a nonempty interval. No entry is possible in any extension consistent with an accurate register and a certified prefix exactly when the interval is empty of observed entries and its end is covered. If the end is uncovered, adding an entry there gives a counterexample. This assumes arbitrary extra events are possible after the covered prefix. Dependencies that make them impossible could justify a stronger conclusion.

[The revision](Revision.lean) compares the test with exhaustive completions in 640 small cases and checks the join on the two instruments. A response in case A leaves the same matter in B unanswered. When the default does apply, opposite records about delivery can still agree about its procedural effect. When there is a gap the interpreter withholds downstream results. It distinguishes that from a successful calculation yielding none. [Revision output](revision.txt).

## What I would keep

Give each legal question a subject, a scope and a kind of evidence. Give a procedure its own steps and the events it tests. Require a rule relying on silence to specify which matching event, which period, which coverage and what follows. This is a better reason to add a small reusable operation than to put every procedural concept into the central grammar.

The revision has real limits. Calendar calculations, validity of the inputs and court judgments remain external. The fee regulation powers, effects of a particular amended admission, and most surrounding rules remain outside. The US revision handles the default path only. The window operation and the strategy planner are separate experiments. The joint problem of choosing whether to ask for an entry, to demand better coverage, or to wait has yet to be tested. The held-out material has now been used for design and cannot count as a fresh test of that repair.
