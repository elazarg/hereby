# Which findings matter?

At the [gate](gate.book), Ada has a pass and an invitation. Either suffices. Bo has an invitation but is barred. Both visitors are verified. Exactly one keeper must be on duty.

| Edit | What happens |
|---|---|
| Withdraw Ada's pass | Ada is still admitted. Only the invitation supports admission. |
| Withdraw the invitation too | Admission fails. Neither withdrawal alone changes the verdict. |
| Withdraw Bo's bar | Bo is now admitted. A test of absence succeeds. |
| Withdraw the keeper | The edited source violates its cardinality constraint. |
| Withdraw Ada's verification | The open table has no answer for Ada. Evaluation fails. |
| Withdraw Bo's verification and ask about Ada | The complete reading fails. A focused check can still establish Ada's admission. |

A proof tree for a successful rule cannot by itself answer these questions. For instance, Bo's bar is precisely what prevented a successful proof. A previously filtered receipt can also become the earliest one after another receipt disappears.

## Run the comparisons

```sh
./lawbook impact --pairs experiments/impact/gate.book '"admit" for "Ada"'
./lawbook impact experiments/impact/gate.book '"admit" for "Bo"'
./lawbook impact --focus experiments/impact/gate.book '"admit" for "Ada"'
./lawbook focus experiments/impact/office.book '"valid" for "A"'
./lawbook impact experiments/calculations/flight.book '"launch" for "Kite"'
./lawbook impact experiments/quantification/watch.book 'every reading supports exactly 1 "on watch" over "roster"'
```

* `impact` checks the original question first. It then withdraws each explicit Yes or No once and asks the same question through the same stage. Normal question syntax, separate evidence files and register cutoffs work. Use `--he` before the command for Hebrew output.
* `--pairs` adds every two-entry withdrawal. The report highlights a joint change only when each singleton successfully preserved the verdict. Rejected edits and failed evaluations remain separate. For a family question the outer verdict determines joint change. Otherwise the comparison uses the ordered vector of verdicts.
* `focus` and `impact --focus [--pairs]` accept a ground initial-stage result. In [office](office.book), A has one holder and a recorded No for filing. The ordinary query also checks B and encounters a missing lookup. Focus answers A. Focus on B still fails. The command labels the narrower scope.
* As with `query`, the exit status describes the original answer. An unresolved or pending baseline exits 2. Invalid input or a failed baseline exits 3. Failures of hypothetical edits are results of the study.

## What stays fixed

[Impact.withdraw](../../Law/Impact.lean) removes signed entries at their exact source locations, recovers and compiles the edited source with the same catalog, then uses the normal evaluator. Shared entries change every reading. An entry in a named reading changes only that record. Domains, rules, selection policies, completeness declarations and field constraints stay fixed. A generated field assignment cannot be withdrawn cell by cell. No derived tuple is directly editable.

The original question may change from yes to unresolved when evidence for a settlement disappears. Removing an explicit No from a complete table can have no effect. An open missing cell can fail a lookup. A stable verdict can still have different direct witnesses. Equal direct grounds do not guarantee identical derivations further upstream.

For custom edits use `Impact.experiment` with an observation on a certified book and an explicit list of withdrawal sets. `Impact.study` enumerates subsets through a specified size. `Study.joint_proper` proves that every nonempty proper subedit of a reported joint change, in source order, has a successful trial preserving the chosen observation. This theorem concerns the trial table. It makes no claim about causes outside the model.

## Scope of a focused check

[Focus](../../Law/Focus.lean) walks the compiler's dependency order backwards from the target and its required coverage keys. For every matching head it keeps all witness assignments, both positive and negative calls, and every cell of a grouped aggregate. It reads the original record so an earliest view can still compare all times. Induction, selected relations with result keys and calculations run as complete units with their dependencies. A missing input can therefore still block a focused answer inside such a unit. Static certification checks the entire book.

The ordinary interpreter evaluates all retained tests, even after another premise fails. An unrelated result-key failure can be skipped. A conflicting key elsewhere in a required table still invalidates the focused question. Use `run` to check all stages and settlement. The [binding enumerator](../../Law/Relations/Bindings.lean) restricts the product before generating witnesses. In a layer selected by tuple, the assignment limit applies to the requested heads times the number of witness combinations. The limit still applies to the full product for an atomic dependency. The `restrict_heads` theorem proves the restricted list is identical to the exhaustive list filtered on the requested results, given the checked role and arity conditions.

[`Certified.focus_eq_query`](../../Law/Focus.lean) proves equality of all answers when both queries succeed on a certified book without computed outputs. This includes the ordered grounds and the exact missing coverage keys. A missed dependency in a partial table now causes an explicit refusal. The [proof guide](../engine/README.md#when-can-a-focused-answer-be-trusted) separates this guarantee from questions about planner completeness and calculations.

## Evidence and reproduction

```sh
lake build Law.AuditReport Law.Explanation
lake env lean --run experiments/impact/Check.lean
lake env lean --run experiments/instances/Reader.lean --impact /tmp/impact.html \
  experiments/impact/gate.book experiments/calculations/flight.book \
  experiments/calculations/ledger.book examples/subsidiaries.book
```

The optional static panel checks single withdrawals and pairs of shared and local findings for the displayed reading. It shows every singleton and verified joint changes. Where a singleton fails during evaluation, a separate focused answer may still be available. The browser only navigates results produced by Lean. The cost of pair enumeration grows quadratically with the number of entries.

| Fragment | What to inspect |
|---|---|
| `#1/1/1/0` | Ada's two independent grounds and the one decisive pair |
| `#1/1/2/0` | Bo's negative blocker |
| `#2/1/14/0` | Loss of settlement when one of two high readings disappears |
| `#3/2/25/0` | Either missing receipt reduces the balance below five |
| `#4/3/36/0` | Four minimal ways to break the two paths from A to D |

[Checks](Check.lean) compare 12,288 focused answers against complete evaluation on all 512 directed three-vertex graphs, including loops. Five books add 345 answers with named calculations, coverage, recursion and generated readings. Comparisons include ordered hits, bindings and missing keys. The control example checks all 15 nonempty withdrawals against a separate two-path test. These checks give empirical agreement on successful evaluations. General equivalence remains unproved.
