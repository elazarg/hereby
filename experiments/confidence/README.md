# How likely is the outcome?

Run from the root with `bash experiments/confidence/check.sh`. The script builds the existing library, checks the Lean proofs and replays every number below. The kernel does not import the experiment and gives no record a weight.

A book says what could be the case. `Model.enumerate` lists the admissible records and answers chosen results in each of them. Here a person adds judgments from outside the book, each with a source. An answer states what holds under **every** weighting of the records that those judgments allow.

**Which laws make Bayesian reasoning simpler?** The [mathematical results](mathematics.md) characterize when learning a fact can only help, when separate marginal rates suffice, and why a comparison with half can be determined even when the posterior is unknown. These proofs apply to predicates without requiring executable books.

**Which question should come first?** The [research note](research.md) compares the cost of asking for different shares and shows why the order matters when one answer might leave a second question.

```lean
let t ← Table.read m ["released","knew"] [finding "released", finding "knew", cell "liable"]
let released ← t.event (finding "released")
let knew ← t.event (finding "knew")
let liable ← t.event (cell "liable")
let everywhere : Event t := fun _ => true
let ledger ← Judgment.share "release three in five" "Ledger entry" t released everywhere .eq 3 5
let clerk ← Judgment.share "knowledge three in five" "Clerk's assessment" t knew everywhere .eq 3 5
let half : Threshold := ⟨.gt,1,2⟩
let bounds ← range t [ledger, clerk] liable everywhere               -- 1/5 to 3/5
let answer ← half.ask t [ledger, clerk] liable everywhere            -- open
let next ← half.elicit t [ledger, clerk] liable everywhere knew released
return (bounds, answer, next.map (·.cutoff))                         -- cutoff > 5/6
```

Pass the table itself to the question. Its events, judgments, exact weights, actions and reports carry the table in their types. Adding a new event may change which records merge. Read the events together and rebuild the judgments on that table, even if the pattern count stayed the same.

Declare which named findings describe facts. A standalone `Model` has no reading catalogue, so `Table.read` relies on that declaration. When the book has a catalogue, pass the assembly to `Table.byReading`. It holds all catalogued choices fixed within each table, including issues of applicability. It rejects any of those selectors in the factual declaration.

## What a judge says, and what follows

In [Release](release.law) a keeper is liable for releasing a parcel while knowing the claimant was not its owner.

```text
define liable()
  under "Release with knowledge" if released() and knew()
```

| What the judge says | Share for the claim | More likely than not |
| --- | ---: | --- |
| Release 3/5 and knowledge 3/5 | 1/5 to 3/5 | Open |
| Each at least 9/10 | 4/5 to 1 | Yes, and both judgments are needed |
| 3/5 each, and knowledge given release at least 9/10 | 27/50 to 3/5 | Yes, and the separate assessment of knowledge is spare |
| 3/5 each, and knowledge given release at most 4/5 | 1/5 to 12/25 | No |
| Knowledge 3/5, and release 3/5 whether or not he knew | 9/25 | No |
| Knowledge 3/5, and release between 1/2 and 7/10 whether or not he knew | 3/10 to 21/50 | No |
| The claim is the likeliest of the four accounts | 1/4 to 1 | Open |
| The claim is as likely as everything else together | at least 1/2 | Open, since a tie is allowed |
| Release at most 3/5 and liability at least 7/10 | none | These two cannot both stand. A third judgment is not blamed. |

**One further question decides the first row.** With 3/5 each, the claim passes exactly when knowledge among releases exceeds 5/6. The caller nominates a share, here knowledge among releases. [`Threshold.elicit`](Weights/Elicit.lean) finds the direction and cutoff. The returned proof checks both implications for every weighting allowed by the original question. At exactly 5/6 the claim fails. If the caller offers the overall knowledge assessment instead, `Threshold.counterexample` finds two weightings with the same answer and opposite decisions. A return of `none` from either search is inconclusive.

Learning something can widen an answer. Release is exactly 3/5. Among the records where he knew it is 1/3 to 1. Where he did not it is 0 to 1.

### Choosing among sources

Give each source a question and a cost in common units. In the first row above the audit costs 3 and decides the case. The cheaper marginal cannot. With `import Weights.Menu` and the same bindings as above, try the following in place of the final `return`.

```lean
let offers : List (Offer t) := [
  ⟨"overall knowledge", "Clerk", 1, knew, everywhere⟩,
  ⟨"knowledge on release", "Audit", 3, knew, released⟩,
  ⟨"ignorance on release", "Interviews", 5, (fun r => !knew r), released⟩]
let result ← half.review t [ledger, clerk] liable everywhere offers
let .surveyed _ survey := result | throw "already settled"
let .cheapest s _ := survey.advice | throw "no certified minimum"
return (s.offer.source, s.offer.cost, s.cut.cutoff)  -- Audit, 3, > 5/6
```

Each row in `survey.entries` keeps the offer together with its assessment. The [menu check](Weights/Menu.lean) excludes a repetition of the target or its complement, a share that can be undefined, or one with a checked counterexample. If a cheaper offer remains unresolved, `.incomplete (some s)` preserves the verified comparison without claiming the minimum. With no winner, `.impossible` rules out every listed offer and `.incomplete none` leaves the search open. Settled cases return `.settled` without asking. Clashing judgments and impossible observations are errors.

### A judgment about a case that cannot arise

“Among releases he knew in at least 3/5” and “among releases he did not know in at least 1/2” contradict each other. A plain check accepts both by giving release no weight, and the claim then looks refuted. The layered check names the two judgments.

**Observing and supposing are different operations.** Take “There was no release. Had there been one, he knew in at least 9/10.” The two findings occupy different layers.

| Call | What happens |
| --- | --- |
| `range t js knew released` or `half.ask t js knew released` | Error. No weighting gives the observation positive weight. |
| `range t js knew released .suppose` | 9/10 to 1. The `aside` field names “no release”. |
| `half.ask t js knew released .suppose` | Always, with the same disclosure. |

By default the judgments stay fixed. If some weightings give the observation positive weight, only those count. If none do, an update is undefined. A supposition may set aside whole earlier layers until the condition can carry weight. Neither operation invents a record excluded by the book or excuses a clash. The clash report removes redundant judgments by label.

For example, start with knowledge certain and ask whether knowledge given release exceeds half. It does. Add “he never knew on release”. Now release has zero weight. An ordinary observation is refused. A supposition gives the opposite answer and names the earlier finding it removed.

## Being unrelated needs a number and a source

“Whether he knew makes no difference to the release” is no linear statement on its own. Once the share is stated it is one judgment for each answer about knowledge, and the claim is exactly 9/25.

`Table.weigh` takes the same table as separate weights. The ledger gives release 3 to 2. The clerk gives knowledge 3 to 2. The example explicitly assumes that release and knowledge are independent. Separate sources alone would not establish this. The result is 9/25 again. It refuses the following.

| Refused | Why |
| --- | --- |
| A finding with no weight, or a weight with no source | Every number needs an origin. |
| Two weights and no source for treating them as unrelated | Multiplying is itself a judgment. |
| A variable provision switch | Choose a legal setting before constructing the table. |
| An unrecorded or outside answer among the unknowns | Only a declared finding of fact takes odds. A sourced judgment can still bound an event involving an unknown. |
| A book whose assumptions exclude some combinations | The stated shares would no longer hold among the admitted records. |

In [dispatch](../../books/dispatch.law) exactly one depot called. Separate weights for the three calls are refused. Judgments still answer. If North called half the time, West called in 0 to 1/2.

## A second note counts only as far as it is separate

In [Passage](passage.law) nobody has measured the gate. Each scout leaves a note. A note is wrong when its scout slipped.

```text
vary slipped(Ira) = slipIra
vary slipped(Mo) = slipMo

define says(s:Scout)
  under "True note" if clear() and not slipped(s)
  under "False note" if not clear() and slipped(s)
```

The tide table says the gate is clear one day in three. The convoy leaves at a share of at least 3/4. What does “four notes in five are right” mean? The checks hold the gate prior fixed and vary what the scouts' records establish.

| Assumptions | Ira says clear | Both say clear |
| --- | ---: | ---: |
| Each scout errs on 1/5 of days overall, dependence open | 5/8 to 1 | 0 to 1 |
| Each errs on 1/5 of clear days and 1/5 of blocked days, dependence open | 2/3 | 3/5 to 1 |
| Same rates, independent readings given the gate | 2/3 | 8/9 |
| Same rates, Mo copies Ira | 2/3 | 2/3 |

**Overall accuracy leaves even the first decision open.** With that accuracy, one positive note suffices exactly when Ira reports clear on at most **1/10 of blocked days**. The experiment discovers this cutoff from the conditional share proposed by the caller.

```lean
let overall ← Judgment.share "wrong one day in five" "Log" t slip everywhere .eq 1 5
let blocked : Event t := fun r => !clear r
let sail : Threshold := ⟨.ge,3,4⟩
let result ← sail.elicit t [tide, overall] clear ira ira blocked
return result.map (·.cutoff)  -- some ⟨.le,1,10⟩
```

Here `ira` means “Ira says clear”. The first pair `clear ira` poses the decision. The second pair `ira blocked` names the candidate share. In the second row of the table, `Judgment.regardless` fixes the error rate separately in each state. With those rates and no prior the share after the note is 0 to 1. A prior of 1/5 to 1/2 gives 1/2 to 4/5. A positive note suffices from a prior of 3/7.

For two notes with state-specific error rates and unknown dependence, the checker finds that both scouts can say clear on exactly 2/15 of blocked days and still give different decisions. The share for clear after both notes is 3/4 in one allowed weighting and 9/13 in the other. The [research note](research.md#when-even-an-exact-answer-fails) explains how the paired search works.

**Start with the blocked days.** For an open issue from `.surveyed issue survey`, `issue.screen both blocked` finds two tests. If both scouts say clear on at most 1/10 of blocked days, leave. Above 2/15, stay. In between, ask whether the rate on clear days reaches six times the rate on blocked days. The [stopping rule](research.md#which-study-to-request-first) also covers strict ties and a study that reports only a range.

With independent readings, opposite notes return the share to 1/3. For the copy case the check changes one line to `vary slipped(Mo) = slipIra`. One slip stands behind both notes. The table refuses a weight for `slipMo`, and opposed notes are impossible.

[Partial copying](copying.law) makes the choice to copy independent of the gate and both private errors. The [derivation](https://github.com/formal-law/normative-metatheory/blob/main/research/belief.md#when-do-two-reports-count-twice) places the last permissible copying probability at 1/2. The check evaluates both endpoints, the tie and a point on each side.

| Chance Mo copies | 0 | 1/4 | 1/2 | 3/4 | 1 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Clear given both positive | 8/9 | 17/21 | 3/4 | 19/27 | 2/3 |
| Depart | Yes | Yes | Yes | No | No |

## Hold the interpretation fixed across records

[Strict](strict.law) adds a disputed ground under which release alone suffices.

```sh
law=.lake/build/bin/law
"$law" ask experiments/confidence/strict.law 'liable()' --vary 'Strict release'
```

The answer is `(if ?knew then ?released else (?released ∧ §Strict release))`. Take knowledge at 3/5 and release at 3/5 whether or not he knew.

| Reading of the statute | Share for the claim | More likely than not |
| --- | ---: | --- |
| Knowledge required | 9/25 | No |
| Release alone suffices | 3/5 | Yes |

The two readings disagree. Neither admits a share of 1/2. Adding a third judgment that exactly half are liable produces a clash under **each** reading. A clause application is an event of its own. The knowledge ground applies in 9/25 either way.

The [exchange grant](exchange.parts) shows why this matters even when every judgment concerns a fact. North hosts half the exchanges. The handbook gives the grant to “the partner campus”. Under the host interpretation North receives half the grants. Under the visitor interpretation it also receives half. If a different interpretation could be chosen for each record, one could always choose the one that rewards North, or always the one that excludes it. Pooling would produce the spurious range 0 to 1.

```lean
let a ← Law.Compose.load "experiments/confidence/exchange.parts"
let tables := Table.byReading a ["host"] [finding "host", cell "eligible", cell "guaranteed"]
```

`Table.byReading` evaluates the original book and partitions the admitted records by the [catalogue](exchange.readings.json) before calculating shares. The selector leaves the list of free parameters. A profile with no admissible record has no table. Restate the judgments on each table, especially when their meaning depends on the reading. A rule inside the book can still ask about every interpretation. North is never guaranteed the grant in that sense.

The [checks](Check.lean) also use the [Maine overtime assembly](../../examples/parts/readings.parts). Treating its selector as a finding of fact is refused. The driver's exemption is reported separately under each reading.

## An answer nobody recorded

In [Pilot](pilot.law) passage needs deep water and a pilot on duty. The roster is not on file, so the book declares `input pilot() open`.

| Judgments | Share for `available` | More likely than not |
| --- | ---: | --- |
| Deep two days in three | 0 to 2/3 | Open |
| A pilot is also on duty at least nine days in ten | 17/30 to 2/3 | Yes |
| A pilot is also on duty at least nine deep days in ten | 3/5 to 2/3 | Yes |

The missing answer is one unknown, shared by both rules that read it. So `available` or `blocked` is exactly 2/3, and the two never hold together. No extra judgment is needed for that. An answer outside a book's coverage behaves the same way. `review(Thu)` in [mandate](../../books/mandate.law) is 0 to 1 until someone speaks to it.

## The kernel's own questions are shares

With no judgment, every weighting is allowed. When they name all open findings in a table with no other free parameters, `--all` asks whether the share is 1 under every weighting, and `--some` whether it can exceed 0. The check compares 28 such answers with `Model.ask` on the [permit book](../../books/inquiry.law).

```text
define safe(d:District, a:Decision)
  under "After the extract" if across every record matching (district(), extract(d)) (correct(a))
```

This asks whether `correct(a)` has share 1 among the records with the same two replies. The check confirms it for every pattern, register and decision, 32 in all. A threshold below 1 is the same question with judgments added.

The two readings are proved for the linear forms (`certain_iff`, `possible_iff`). That the kernel's answers agree with them is tested on these 60 questions and not proved.

## How much has to be asked?

The kernel's `plan` and `inquire` look for an act that is right in every record with the same replies. `Weights.plan` and `Weights.inquire` take a standard of proof in place of “every”. An act meets the standard after some replies when it is right in the stated share of the records with those replies, under every weighting the judgments allow.

In the permit book a clerk grants or refuses. The district, the Eastern extract and the Western extract can each be requested. Only the extract of the applicant's own district counts.

```lean
let acts : List (Act t) := [("grant", ← t.event grant), ("refuse", ← t.event refuse)]
let menu : List (Report t) := [("east", [← t.event (cell "east")]), ("west", [west]), ("district", [district])]
let census ← Judgment.regardless "nine applicants in ten live in the East" "Census" t district [east, west] 9 10
inquire ⟨.ge, 9, 10⟩ t census acts menu      -- one request, the Eastern extract
```

| Standard | Judgments | Requests needed | The clerk starts with |
| --- | --- | ---: | --- |
| Certain | None | 2 | The district |
| Certain | Nine applicants in ten live in the East, whatever the extracts say | 2 | The district |
| At least 9/10 | The same | 1 | The Eastern extract |
| More likely than not | The same | 1 | The Eastern extract |
| More likely than not | Also, at least eight Eastern entries in ten are clear | 0 | A grant |
| At least 9/10 | Both | 1 | The Eastern extract |

With no judgment and a standard of 1 the plan and the shortest inquiry are the kernel's own. The check compares them on all eight sets of reports, 27 observations in all. The planner and replay checker reject duplicate report names and duplicate act names. Before returning a tree, `inquire` replays it on every pattern with positive weight under some allowed weighting. For example, if every resident lives in the East, the tree can omit the Western branch.

**A share does not say who bears the errors.** The one-request rule reads the Eastern extract and never asks the address. It is right for 9/10 to 1 of applicants and for every Eastern resident. For Western residents the judgments allow anything from 0 to 1.

### A reply can unsettle a finding

In Release the ledger puts a release at 3/5 and the clerk puts knowledge at 3/5. “Find a release” meets more likely than not with nothing asked. Ask what the keeper knew, and neither finding meets it after either reply.

| On file | Nothing asked | After either reply |
| --- | --- | --- |
| Release 3/5 and knowledge 3/5 | Find a release | Neither finding |
| Knowledge 3/5, and release 3/5 whether or not he knew | Find a release | Find a release |

The ledger spoke of all the records. It says little about those where he knew, and nothing else on file relates the two. The second row states that relation. So `inquire` stops at the first point where some act meets the standard, and here it requests nothing.

Whether the reply is relevant is a judgment someone has to state. [Rule 401](https://www.law.cornell.edu/rules/fre/rule_401) asks whether evidence makes a fact “more or less probable than it would be without the evidence”. The first row gives no answer to that, and a party with the burden would lose a finding to a question nobody has assessed.

### Each case, or the practice as a whole

In Passage, “follow Ira's note” is right four days in five. When the note says clear it is right two days in three, below the convoy's 3/4. When it says blocked it is right eight days in nine.

| Statement | Status |
| --- | --- |
| A rule that meets the standard after every reply meets it overall. | Proved, `policy_total` |
| Under one weighting, a rule that exceeds the standard overall exceeds it after some reply. | Proved, `policy_some` |
| Under one weighting, choosing after the reply is right at least as often as any act fixed in advance. | Proved, `reply_helps` |
| A rule can meet the standard overall and miss it after one reply. | Passage |
| Under several weightings it can miss after every reply. | Release above |

`plan` and `inquire` ask the first and strongest of these, each case on what is known in it. A trial puts the standard of proof there. A target for the practice as a whole, such as so many wrongful refusals for each wrongful grant, is a different question, and one does not fix the other ([DeKay](https://doi.org/10.1111/j.1747-4469.1996.tb00013.x)).

The standard itself comes from outside. [Kaplan](https://doi.org/10.2307/1227491) derives it from the costs of the two errors. If a wrongful grant costs ten times a wrongful refusal, grant above 10/11. The third row is [Good's](https://doi.org/10.1093/bjps/17.4.319) result that free evidence cannot hurt, for stakes of right and wrong. It needs one weighting. With a set of them [dilation](https://doi.org/10.1214/aos/1176349254) defeats it ([Bradley and Steele](https://doi.org/10.1086/684184)), and ignoring a reply can be the better course ([Grünwald and Halpern](https://arxiv.org/abs/cs/0510080)). Asking for the least share under every weighting is one of several decision rules for sets of weightings that [Troffaes](https://arxiv.org/abs/1807.03705) compares.

## How large can it get?

The search has one unknown for each distinct pattern of answers to the events a question names. Records that answer those events alike are merged.

In [Crowd](crowd.law) ten scouts leave notes and the convoy asks what most of them say. There are 11 findings and 2,048 records. The two events, a clear gate and a clear majority, have 4 patterns.

| What is stated | Clear, given that most say so |
| --- | ---: |
| Clear one day in three. Most are right about a clear gate at least nine times in ten, and wrong about a blocked gate at most once in ten. | 9/11 to 1 |
| Clear one day in three, each scout wrong one note in five in each gate state, independent errors given the gate | 4722688/4784889, about 0.987 |

A question that names many events still grows. Four elements of one claim give 16 patterns. Four elements at 4/5 each guarantee the claim only 1/5. Half is guaranteed from 3/4, 5/6 and 7/8 each for two, three and four elements.

## What Lean proves

| Theorem | Statement in brief |
| --- | --- |
| `Updating.helpful_iff`, `apart_iff` | With unrestricted dependence, favorable evidence for every prior is equivalent to logical necessity or sufficiency. If each context admits both finding values and the finding is independent of its remaining context, the test is monotonicity. |
| `Marginals.binary_iff`, `unconditional_iff`, `conditional_iff` | On the full Boolean cube the separate rates identify a nonconstant binary outcome only for a literal. For a contingent observation permitting both outcomes, the only universal interior threshold test compares two literals at half. See [assumptions and proofs](mathematics.md). |
| `Certificate.sound`, `Question.always?`, `never?`, `incoherent?`, `open?` | Always and never each require a checked certificate and an admitted weighting. Open needs checked weightings on both sides. Incoherence needs a certificate that no weighting is admitted. |
| `Question.settled_stays`, `Question.refuted_stays` | With a fixed observation, adding linear constraints preserves a settled implication. Feasibility may be lost. This theorem does not cover changing layers in `.suppose`. |
| `Separator.correct` | The candidate question is defined for every weighting admitted by the original problem and gives the same decision there, including ties. |
| `Counterexample.noRule` | The two weightings agree on the proposed numerator and positive denominator and disagree on the decision. No rule using only those counts can decide it in every admitted weighting. |
| `Selection.usable`, `Survey.advice` | A selected offer works. A certified minimum costs no more than any eligible single offer in the supplied menu that works on every admitted weighting. |
| `Screen.correct` | Both tests are defined. Passing the sufficient test implies the decision, and passing the decision implies the necessary test. |
| `Scouts.rectangle`, `need_clear`, `need_blocked`, `clear_alone` | In the separate count model every feasible pair of joint counts is attainable. The need for a second answer is characterized for both strict and inclusive standards. |
| `live_together`, `Question.settled_live`, `Question.refuted_live` | Conditions that can each carry weight can all carry it at once. Requiring that leaves a settled answer that allows equality unchanged. |
| `enumerate_ok` | When `Model.enumerate` answers, its rows are the admitted settings of its parameters, in order. |
| `Table.complete`, `Table.sound` | After a successful `Table.read`, every assignment the assumptions admit is a row, and every row is one. The events are answered as `Model.run` answers them there. The extra partition by catalogue in `byReading` is tested. |
| `Table.declared`, `Table.no_provision` | Every free named finding belongs to the supplied factual list. No free parameter is a provision switch. The author remains responsible for classifying standalone findings. |
| `Question.merged`, `Table.faithful` | A question is always met on the merged patterns exactly when it is always met under every weighting of the individual records. The same holds for never. |
| `Question.realized` | A weighting shown for an open answer or an attained bound is the summed weight of a weighting of the records that is allowed, and passes, exactly as it does. |
| `Judgment.share_says`, `share_iff` | The linear statements of a share judgment hold under a weighting exactly when the weight of the event inside the observation stands to the weight of the observation as stated. |
| `certain_iff`, `possible_iff` | With no judgment, a share of 1 under every weighting says that the event holds in every record of the observation. A share above 0 under some weighting says that it holds in some record. |
| `policy_total`, `policy_some`, `reply_helps` | The three proved rows of the table on cases and practices. |

The proofs live in [Weights](Weights). They use `Model.focus_correct` and `Decision.filter_mem_settings` from the kernel and add nothing to it.

The replay compares 392 menus against direct overlap counts and checks all 28 possible pairs of joint counts in a 45-day scout log under both standards. These comparisons test the implementation and the connection between the book and the count model. Tested without proof are the search itself on 600 generated problems, the order of the layers, the arithmetic of `Table.weigh`, and the forms of a comparison and of “whatever the others say”. `Table.weigh` is compared with the judgment route on Release and with a direct count on Crowd.

`plan` and `inquire` are tested against the kernel on the permit book, and each tree is replayed. That an inquiry is the shortest rests on trying every shorter one and is not proved.

## What moved from the first generation

| First generation | Here |
| --- | --- |
| Certificate checker, search, conditions and judgments | Moved with small changes. Thresholds use the kernel's `Comparison`. |
| A table of weights beside the book, with declared parents | The book's shared findings carry the dependence. `Table.weigh` covers the fully stated case. |
| Dividing a reading with unsettled results | Not needed. Unrecorded and uncovered answers are unknowns of the kernel. |
| Weighted tallies and a majority of readings | Dropped with the listed readings. |

The [archived experiment](../../archive/v1/experiments/confidence/README.md) keeps the earlier checks. Its [research note](../../archive/v1/docs/semantics/weights.md) reviews the older mathematics, the three places a standard of proof can sit and what courts have said against numbers.

## Limits

Judgments are Lean values. The book language has no syntax for them, and a trial with readers should come before any. Nothing here shows that a judge would be helped.

In the record planner an act is right or wrong and a request costs one. Stakes, costs of reports and requests that change the record are left out. The separate assessment menu uses author-supplied costs for asking about shares. Its guarantee covers a single assessment. A general planner for sequences of priced assessments remains open.

The kernel enumerates at most 16 Boolean unknowns. One table is one enumeration, and judgments speak only of events read together in it. Events are yes or no. The search was measured in the first generation at about a minute for 256 unknowns.
