# How likely is the outcome?

Run from the root with `bash experiments/confidence/check.sh`. The script builds the existing library, checks the Lean proofs and replays every number below. The kernel does not import the experiment and gives no record a weight.

A book says what could be the case. `Model.enumerate` lists the admissible records and answers chosen results in each of them. Here a person adds judgments from outside the book, each with a source. An answer states what holds under **every** weighting of the records that those judgments allow.

```lean
let t ← Table.read m [finding "released", finding "knew", cell "liable"]
let released ← t.event (finding "released")                           -- likewise knew and liable
let everywhere : Event := fun _ => true
let ledger ← Judgment.share "release three in five" "Ledger entry" t.n released everywhere .eq 3 5
let clerk ← Judgment.share "knowledge three in five" "Clerk's assessment" t.n knew everywhere .eq 3 5
range t.n [ledger, clerk] liable everywhere                           -- 1/5 and 3/5
(Threshold.mk .gt 1 2).ask t.n [ledger, clerk] liable everywhere      -- open
```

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

**One further question decides the first row.** With 3/5 each, the claim passes exactly when knowledge among releases exceeds 5/6. The judge can be asked that in place of a table.

Learning something can widen an answer. Release is exactly 3/5. Among the records where he knew it is 1/3 to 1. Where he did not it is 0 to 1.

### A judgment about a case that cannot arise

“Among releases he knew in at least 3/5” and “among releases he did not know in at least 1/2” contradict each other. A plain check accepts both by giving release no weight, and the claim then looks refuted. The layered check names the two judgments.

A finding in the alternative is different. “There was no release. Had there been one, he knew in at least 9/10” is two layers. Asked about knowledge supposing a release, the answer is 9/10 to 1, and the first finding is reported as set aside.

## Being unrelated needs a number and a source

“Whether he knew makes no difference to the release” is no linear statement on its own. Once the share is stated it is one judgment for each answer about knowledge, and the claim is exactly 9/25.

`Table.weigh` takes the same table as separate weights. The ledger gives release 3 to 2. The clerk gives knowledge 3 to 2. A third source says the two may be multiplied, here that the clerk never saw the ledger. The result is 9/25 again. It refuses the following.

| Refused | Why |
| --- | --- |
| A finding with no weight, or a weight with no source | Every number needs an origin. |
| Two weights and no source for treating them as unrelated | Multiplying is itself a judgment. |
| A provision switch or an unrecorded answer among the unknowns | Only a named finding of fact takes a weight. State a judgment about the rest. |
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

The tide table says the gate is clear one day in three. Each scout's record shows one wrong note in five. The convoy leaves when a clear gate has at least 3/4.

| What is on file | Share for a clear gate | At least 3/4 |
| --- | ---: | --- |
| Nothing | 1/3 | No |
| Ira says clear | 2/3 | No |
| Ira and Mo say clear, each from their own watch | 8/9 | Yes |
| Ira says clear and Mo copies Ira | 2/3 | No |
| Ira says clear, Mo says blocked | 1/3 | No |

The fourth row changes one line of the book to `vary slipped(Mo) = slipIra`. One slip then stands behind both notes. **The dependence is written where the rules are.** A weight for `slipMo` is then refused, since no event depends on it. “Ira says clear and Mo says blocked” is no record at all.

Ira's record alone says nothing about the gate. With no prior the share after the note is 0 to 1. A prior of 1/5 to 1/2 gives 1/2 to 4/5. The note is enough exactly from a prior of 3/7.

## A question of law takes no weight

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
| Left open | 9/25 to 3/5 | Open |

The provision switch is one more unknown with no judgment about it. `Table.weigh` refuses to give it odds. The table shows that the outcome turns on the law alone. A clause application is an event of its own. The knowledge ground applies in 9/25 under either reading.

## An answer nobody recorded

In [Pilot](pilot.law) passage needs deep water and a pilot on duty. The roster is not on file, so the book declares `input pilot() open`.

| Judgments | Share for `available` | More likely than not |
| --- | ---: | --- |
| Deep two days in three | 0 to 2/3 | Open |
| A pilot is also on duty at least nine days in ten | 17/30 to 2/3 | Yes |
| A pilot is also on duty at least nine deep days in ten | 3/5 to 2/3 | Yes |

The missing answer is one unknown, shared by both rules that read it. So `available` or `blocked` is exactly 2/3, and the two never hold together. No extra judgment is needed for that. An answer outside a book's coverage behaves the same way. `review(Thu)` in [mandate](../../books/mandate.law) is 0 to 1 until someone speaks to it.

## The kernel's own questions are shares

With no judgment, every weighting is allowed. `--all` then asks whether the share is 1 under every weighting, and `--some` whether it can exceed 0. The check compares 28 such answers with `Model.ask` on the [permit book](../../books/inquiry.law).

```text
define safe(d:District, a:Decision)
  under "After the extract" if across every record matching (district(), extract(d)) (correct(a))
```

This asks whether `correct(a)` has share 1 among the records with the same two replies. The check confirms it for every pattern, register and decision, 32 in all. A threshold below 1 is the same question with judgments added.

## How large can it get?

The search has one unknown for each distinct pattern of answers to the events a question names. Records that answer those events alike are merged.

In [Crowd](crowd.law) ten scouts leave notes and the convoy asks what most of them say. There are 11 findings and 2,048 records. The two events, a clear gate and a clear majority, have 4 patterns.

| What is stated | Clear, given that most say so |
| --- | ---: |
| Clear one day in three. Most are right about a clear gate at least nine times in ten, and wrong about a blocked gate at most once in ten. | 9/11 to 1 |
| Clear one day in three, each scout wrong one note in five, all from separate watches | 4722688/4784889, about 0.987 |

A question that names many events still grows. Four elements of one claim give 16 patterns. Four elements at 4/5 each guarantee the claim only 1/5. Half is guaranteed from 3/4, 5/6 and 7/8 each for two, three and four elements.

## What Lean proves

| Theorem | Statement in brief |
| --- | --- |
| `Certificate.sound`, `Question.always?`, `never?`, `incoherent?`, `open?` | An answer is returned only with a certificate or a pair of weightings that the checker accepted. The search that proposes them is not trusted. |
| `Question.settled_stays`, `Question.refuted_stays` | A further judgment cannot reverse a settled answer. It can only make the list incoherent. |
| `live_together`, `Question.settled_live`, `Question.refuted_live` | Conditions that can each carry weight can all carry it at once. Requiring that leaves a settled answer that allows equality unchanged. |
| `enumerate_ok` | When `Model.enumerate` answers, its rows are the admitted settings of its parameters, in order. |
| `Table.complete`, `Table.sound` | Every assignment the assumptions admit is a row, and every row is one. The events are answered as `Model.run` answers them there. |
| `Question.merged`, `Table.faithful` | A question is always met on the merged patterns exactly when it is always met under every weighting of the individual records. The same holds for never. |
| `Question.realized` | A weighting shown for an open answer or an attained bound is the summed weight of a weighting of the records that is allowed, and passes, exactly as it does. |

The proofs live in [Weights](Weights). They use `Model.focus_correct` and `Decision.filter_mem_settings` from the kernel and add nothing to it.

Tested without proof are the search itself on 600 generated problems, the order of the layers, the arithmetic of `Table.weigh`, and the translation of each judgment into linear forms. `Table.weigh` is compared with the judgment route on Release and with a direct count on Crowd.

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

The kernel lists at most 16 unknowns. One table is one enumeration, and judgments speak only of events read together in it. Events are yes or no. The search was measured in the first generation at about a minute for 256 unknowns.
