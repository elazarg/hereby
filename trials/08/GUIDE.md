# Run the review lab

From the repository root, use the pinned Lean toolchain with Lake, Bash and Python 3.

```sh
python3 -B trials/08/explorer.py > review.html
```

Open the file locally. It uses the [Lean export](../07/Export.lean), [checked tables](table.txt) and [a Python verifier](explorer.py) to produce the [offline exercise](explorer.template.html). Select **Boundary 3** on the initial example. Compare the marked case against the ten original tests. Try the other examples, then the estate and grant panels. The answers for fictional rules come from a supplied reference interpretation.

## Challenge a proposed translation

```sh
./cli/run probe trials/08/notice.rules
./cli/run probe trials/08/notice.rules YNY
./cli/run probe trials/08/notice.rules YNN
./cli/run probe trials/08/notice.rules 'YN?'
```

The [command](../../cli/Probe.lean) runs an editable [notice draft](notice.rules) on the 24 representative cases. Answer in the order shown. Y means the withdrawal succeeds. N means it fails. A question mark leaves the case open. With the initial file, YNY reveals a disagreement, YNN confirms agreement subject to the stated assumptions, and YN? leaves the third case unresolved. A draft that fails monotonicity on the samples produces a pair witnessing the failure. The input vocabulary is the notice exercise's. An arbitrary new source must independently justify the [coverage assumptions](RESULTS.md).

## Review testimony

```sh
d=trials/07
./cli/run evidence "$d"/grant.{rules,record,statements} 2 2
./cli/run evidence "$d"/estate.{rules,record,statements} 2 2
./cli/run history-law "$d"/estate.{rules,record} "$d/new-order.archive" 4 4
./cli/run history-law "$d"/estate.{rules,record} "$d/new-order.archive" 4 6
./cli/run history-law "$d"/estate.{rules,record} "$d/new-order.archive" 6 6
./cli/run history-law "$d"/estate.{rules,record} "$d/verified.archive" 4 6
./cli/run history-law "$d"/estate.{rules,record} "$d/correction-ontario.archive" 7 6
```

The last arguments are the effective day and the cutoff for filings. If the former is later, you are asking about a future day on the specified record. Statements without an explicit end continue until a retraction takes effect. `Limit` lines come after the retractions, refer to statement IDs and include the last day. The [first command](../../cli/Evidence.lean) accepts up to eight statements in total. The [archive command](../../cli/Archive.lean) accepts longer histories, with at most eight active statements in each query. Both share the earlier limit of eight disputed facts per record.

The [statement reader](../../Law/Statements.lean) admits four policies. Try replacing the first line of a copy of [the grant file](../07/grant.statements) with any one of these lines.

```text
Require all statements
Keep maximal sets of whole statements
Keep maximal sets of individual findings
Require statements by "Office" then keep maximal sets
```

Every signed judgment refers to a declared open label in the [base record](../07/grant.record). The [rule](../07/grant.rules) sees the resulting assignment. A named source binds only through its active statements. Even for split findings the conflict list refers to the original whole statements. With no compatible reconstruction there is no decision.

For the source comparison use [the independent checklist](../07/CHECKLIST.md) and [the first run](../07/First.lean). Compare the full [later order](../07/new-order.archive), [verification](../07/verified.archive) and [correction](../07/correction-ontario.archive) histories. [The twin record](../07/twin.record) and [dated variant](../07/twin.archive) isolate the order about a different person.

## Replay

Run `bash check.sh`. It verifies the frozen manifests, rebuilds the examples, recomputes the simulated interviews, checks the control and revision outputs, and regenerates the explorer data. It reuses the archived reader responses. It never asks a new agent to produce the same judgments.
