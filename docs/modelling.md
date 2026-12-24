# How to model a law

For somebody who has the enacted text and has not seen this project. The
language is described in [Writing a book](books.md) and
[types](types.md). This page is about what to write in it. Each rule is
here because a model once broke it, and most of those models had passed
all their tests. [README.md](../experiments/planner/model/README.md) has the history.

The aim is a book that answers as the statute does, about any situation
the statute speaks of. Ask of each rule **which situation would make it
give a wrong answer**.

## Before you write a rule

1. **List who and what the section talks about**: each person, thing,
   act, document, contract, amount and day. Each is a field of the relations that
   mention it. Never hang the facts on one “case”. With one case, the rules
   cannot tell what a garage owes from what an insurer owes.
2. **List every sentence of the law.** Beside it write the rule that will
   carry it, or why you leave it out. An exception, a proviso and a “for
   this purpose” are sentences too.
3. **Mark each question that the text leaves to somebody**: “reasonable”,
   “special reasons”, “may order”. That is an input or a stated power.
   Do not decide it.

## Facts

* **One fact per input.** An “and” or an “or” inside a name hides a
  condition that the law may use separately. An input may be a long
  question only if one person really answers all of it at once.
* **Do not take a conclusion of this law as an input.** If the law says what
  makes something so, define it.
* Decide for each input what a missing row means, as described
  [below](#missing-facts).
* `assume` states what the book takes for granted, such as one buyer
  per sale. It excludes records, so use it seldom and give the reason in
  a comment. Never use it to avoid a hard case.

## Missing facts

Whoever fills in the record will forget something. In
[a test](../experiments/planner/model/commercial-agency/README.md) one forgotten fact turned half of the answers
into a plain and wrong “no”. For each input, ask what the
answer should be if nobody mentions it.

| If nobody mentions it | Write |
| --- | --- |
| It did not happen, and the record is meant to list every one: payments, notices | `input paid(…) closed` |
| Nobody knows, and the answer should wait: was the cancellation lawful? | `input lawful(…) open` |
| The record is incomplete, and that is an error: does the supplier sell these goods? | `input sells(…)` |

* **Do not ask for what the rules can work out.** Whole years between two days can
  be counted from the numbers. A list of anniversaries is one more thing to forget.
* **State an excuse so that silence keeps the rule.** “Liable unless they could not
  have prevented it” takes the fact `could_not_prevent(…) closed`. If the input is
  `could_prevent(…)`, forgetting it excuses everybody. The same goes for limits
  on a liability: name the case in which the limit is reached.
* If the record must supply calendar rows, define a question that tells which
  row is missing, and cover every row that a rule reads.
* A sum over no rows is 0. If no profit was recorded, the
  compensation is unknown, not nothing.

Examples here use the English keywords. With `lexicons/he.txt` the same words are Hebrew:

| English | `input` | `closed` | `open` | `assume` | `define` | `under` | `for` | `if` | `some` | `every` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Hebrew | נתון | סגור | פתוח | הנחה | הגדרה | לפי | עבור | אם | קיים | כל |

A keyword cannot name a fact. In Hebrew this includes common words such as חל, סוג and מספר.

## Two of everything

Try each rule on two people, two things, two contracts, two events.

```text
define may_act(k:Person)
  under "5(a)" for i:Thing if keeps(k,i) and in_danger(i)
define may_charge(k:Person, i:Thing)
  under "5(b)" if keeps(k,i) and may_act(k)
```

A danger to one suitcase lets the keeper charge for another, because
`may_act` forgot which thing. Give it the field `i:Thing`.

If the law says “another person” or “a third party”, nothing in the engine
makes two names two people. Write `not p = q`.

## Time

* An **event** happens on a day. The day is a field of the input.
* A **state** begins with an event and may end with another. Ask about it
  as of a day, and look only at events up to that day.
* A **question** is asked about a day. Nothing that happens later may change
  the answer.

```text
define must_return(p:Person, i:Thing, t:Day)
  under "2(a)" for f:Day if found(p,i,f) and f <= t
      and not some d:Day (returned(p,i,d) and f <= d and d <= t)
```

(In a book that is one line.) Without `f <= t` the duty exists before the find.
Without the second line it never ends. Without `f <= d`, a return before this
find ends it.

For every duty ask what ends it. For every event ask whether it still
counts if it came before the thing it answers, or too late. **Try the same
events in another order.**

Four orders of events have caught good models:

* **An act that had no effect.** A notice was too short and ended nothing, and a proper one
  followed. A rule that takes “the first notice” is then stuck with the wrong one.
* **An act with a part missing.** A notice names no day. Does it count, and until when?
* **A term agreed later.** An end date agreed in 2022 says nothing about 2021, so the
  agreement needs a day too.
* **A payment before the final sum.** The debt was paid, and then a court set a
  higher one.

The engine compares numbers and has no calendar. Write a day as 20260131.
Adding 10000 gives the same day a year later, and no other arithmetic on
such numbers is safe. For days and months, let the record give each day its
number in a spreadsheet, once, and derive the rest: the number of days between
two days is a difference, and months follow from the date itself. A row such as
`after(length, from, to)` for each pair of days is many rows, and each is easy to forget.
Write these rules once and copy them unchanged into each law that needs them.
Decide what happens on the last day, and say so.

## Rules

* **One account of each state.** If two rules need to know who has the
  thing, they ask one definition.
* Build states from what happened, and leave to other rules what was lawful.
* **An exception belongs to what it limits.** Check every conclusion that
  the exception should defeat, including those drawn elsewhere.
* A duty, a permission, a power and a right are different conclusions. If
  a permission rests on a duty, ask what else should end with it.
* An amount is part of the conclusion: owed by whom, to whom, for what, how
  much. Leave a calculation to the engine if the law states it.
* “At least”, “up to”, “before” and “within” each decide what happens at
  the limit. Try the limit and one step to each side.
* Give each ground its own clause, labelled with its section.
* If the text supports two readings, choose one, and write the other in a
  comment with a situation in which they differ.

## Size

The engine counts combinations over whole types, so days, persons and amounts multiply.
A law with days and sums reaches [the limits](scale.md#before-grounding) with about ten days in a record. Run `law estimate`
early. It names the largest clauses. What has helped:

* Give a definition only the fields it needs.
* Replace a variable of the clause (`for d:Day`) by `some d:Day (…)` around the part that uses it.
* Give a part with several “some” of days a definition of its own.
* Take a day's number as a sum, `sum n:Number (number(d,n))`, instead of another variable.
* Split a test into records of one or two situations each.

[What the language cannot do](limits.md) lists other surprises.

## Check your own work

Run `law check` on the book with a small record. Then, for every rule, run
`law why` on a situation where it holds, and on the nearest one where it does
not: another person, another thing, a day earlier, the exception. Then take one
fact out of a complete record at a time. Each answer that changes to a plain “no”
should be one that you would defend. Where the answer should wait,
a contract can say so for any question `Q`: `across some record (Q) and across some record (not (Q))`. Then go
through the text once more, sentence by sentence, with the rules beside it.

## When is it good enough?

A model is **reasonably faithful as far as language models can tell** if

1. every sentence of the law has a rule or a stated reason why not;
2. cases that somebody wrote from the text alone, before the rules
   existed, come out as expected, or the difference is explained;
3. two readers in a row, who know nothing of earlier findings, compare the rules with
   the text and find no clear fault that ordinary facts could bring about.
   Each point is run on the engine before it counts. One of the two is a model from another company;
4. what is left open, assumed or known to be wrong is listed with the model.

This is a claim about what was looked for. It is not a legal opinion, and a
person has not checked it.
