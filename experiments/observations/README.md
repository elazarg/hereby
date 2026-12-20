# What can a library safely forget?

A library publishes a summary. A client wants to answer certain questions using only that summary. Can two admitted records look identical to the client and still require different answers?

Run from the repository root. The first command tests whether two reports determine every delivery destination. The second asks the same question given only the need for a courier.

```sh
run=experiments/observations/run.sh
"$run" books/dispatch.law deliver --from northern eastern
"$run" books/dispatch.law deliver --from needed
```

The [dispatch book](../../books/dispatch.law) admits exactly one caller. If neither North nor East calls, West must have called. Without that assumption the first promise fails. In the second test, every caller gives the same report and the checker shows two different destinations.

The [bulletin example](bulletin.md) asks what survives an insufficient summary, verifies a decoder and then checks whether the publisher can produce its new report. It uses the standard CLI with 84 open cells.

## Which tables are visible?

```text
run.sh BOOK QUESTION ... --from REPORT ... [--grounds]
```

- Use a default-notation book or a `.parts` assembly. Name whole **output relations** on both sides. Use `--from -` to see whether the questions have constant answers.
- The observer receives every row of each report, including its arguments and whether it holds. Any other input, relation or provider answer can vary unseen unless the book itself constrains it.
- Each promised question includes every tuple of that relation. Add `--grounds` to require agreement on every direct clause application as well, including label, head and witness bindings. Report grounds remain hidden.
- Exit 0 means the summary suffices. Exit 2 shows a replayed counterexample. Exit 1 signals a problem such as an invalid question, an empty domain or a resource limit.

The request cannot add evidence or assumptions. Use the same book and record scope for every candidate interface. Settled facts and the enabled provisions stay fixed, and shared findings refer to the same choice throughout one record. The second record chooses its own settings. The book's internal `across` queries retain their original scope.

## Did the finder return it?

The [receipt fixture](receipts.parts) imports the [lost-property example](../../examples/parts/lost.parts). It adds one question and varies whether Reuven received the watch by another route.

```sh
book=experiments/observations/receipts.parts
"$run" "$book" any_owner_received --from owner_received
"$run" "$book" finder_returned_to --from owner_received
"$run" "$book" any_owner_received finder_returned_to --from owner_received finder_returned_to
"$run" "$book" owner_received --from owner_received --grounds
"$run" "$book" owner_received --from returned_to
```

| Question | Result |
| --- | --- |
| Did any owner receive each item? | Preserved. The table names all recipients. |
| Did the finder hand it to this owner? | Lost. Shimon gets the key in both records. Either Levi or Reuven hands it over. Only Reuven found the key. |
| Can the enlarged summary answer both questions? | Preserved. It distinguishes the two handovers. |
| Does the receipt table preserve its own grounds? | Lost. The same clause holds with different senders as witnesses. |
| Can handovers recover the receipt table? | Lost. The watch can reach its owner by another route. |

The counterexample lists the common positive report rows, the true open parameters in each record and the changed answer. It also shows which supplied input facts changed. The first separating pair need not be the smallest.

## Meaning and checks

[Projection.factors_iff](../../Law/Projection.lean) proves the criterion. Some function of the summary answers the questions on the admitted records exactly when equal summaries always give equal answers. A particular implementation of that function deserves its own [contract check](../../docs/types.md). This test covers the selected questions in one model. Additional questions, future events or a changed domain may require more information.

[Reference.lean](../../LawSearch/Reference.lean) enumerates admitted settings of the parameters reaching the requested ports or the assumptions. The counts are for this focused roster. It keeps one representative per summary and compares each subsequent answer with that representative. The joint limit is 16 varying parameters. Admission and scoped queries have their own build limits. [Observations.lean](../../LawSearch/Observations.lean) reruns proposed pairs on the original linked model. Its theorem `Task.replay_sound` shows that accepting a pair rules out every decoder on the selected ports. The success path through enumeration and grouping is tested.

```sh
experiments/observations/run.sh --check
```

[Check.lean](Check.lean) compares the reference search with a direct test of all record pairs on all 4,096 combinations of a domain, report and Boolean answer over two findings. It also checks scope changes, hidden provider answers, grounded witnesses, replay rejection and the examples above.

The standard CLI accepts the same requests as `law preserve`. For a wider book, the [SAT and diagram backends](../scale/README.md) use the same task and pair replay. They search without counting records or summaries. [`Search.checked_pair`](../../LawSearch/ArithmeticAIG.lean) proves that a checked SAT refutation establishes sufficiency for the supplied observation task.

```sh
.lake/build/bin/law --backend sat preserve cases/il-lost/owners.parts finder_returned_to --from owner_received
```

Related tools ask different questions. [`forget`](../../docs/definitions.md#can-a-record-discard-a-role) projects specified input columns and keeps the other facts and provider answers visible. [Decision preservation](../preservation/README.md) concerns permissible actions and policies. Here only the declared output tables are visible, and each question has a single answer per record.
