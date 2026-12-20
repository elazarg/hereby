# Reproducing the amendment report

The [report](../REPORT.md) follows one shared voting rule into two clients. Then it varies the records the trust admits, the list the registrar sees and the responses the registrar may choose. The [walkthrough](../README.md) gives the individual questions.

## Run or review

From the repository root, use Node 22 and a built `law` executable. The commands below leave the evidence in a new temporary directory. The file contains the original assemblies, the reviewed obligation inventories and all 72 requests with their exit codes and results. It includes the source text and the complete sample records.

```sh
lake build law
d=examples/decision
work=$(mktemp -d)
node "$d/impact/report.cjs" --save "$work/evidence.json" > "$work/report.md"
diff -u "$d/REPORT.md" "$work/report.md"
node "$d/impact/report.cjs" --replay "$work/evidence.json"
node "$d/impact/report.cjs" --recheck "$work/evidence.json"
```

With no arguments the command runs the current assemblies and prints Markdown. `--save` refuses to overwrite a file. An unsuccessful check exits with an error before printing a report.

A second reader needs the evidence file and a trusted copy of this checkout at the same revision. Use **`--replay` for an offline reading**. It needs only Node, the reader code and [the separate approval](accepted.json). It uses neither Law nor the working copies of the books. **`--recheck`** also runs the fixed requests again with the local executable against the saved files in a new temporary directory. Both must reproduce the same report.

| Claim | What offline replay checks | What still depends on Law |
| --- | --- | --- |
| A verdict or direct ground changed | The [snapshot reader](../../../checks/snapshot.cjs) evaluates both programs with the approved correspondence. It checks the decision trees and examples for all six comparisons. | Parsing, elaboration, grounding and compilation. |
| The restriction made the safeguard pass | A separate `domains` snapshot checks admission. The lost settings must be precisely the blocked records. The retained `verify` replies must match the inventories. Every approval list is checked for multiple plans, including the reported failure. | The verifier checks the actual contract bodies. An inventory alone cannot detect a changed threshold. |
| The registrar can choose safely | Single-tuple `ask` snapshots supply the lists and actions. The reader checks the menu against the retained `explore` roster, matches editions, joins on the six findings and requires identical admission. It intersects actions for each list and checks the returned `inquire` branches. | `plan` and `inquire` run again only with `--recheck` or live capture. |
| The registrar can recover all options | The [policy check](policy.cjs) compares the entire action sets within each group. A differing pair defeats recovery. A group with empty intersection defeats choice, even if every pair has an action in common. | `preserve` runs again only with `--recheck` or live capture. |

The report is a fixed example. Its [captions](render.cjs) and [scope](scope.cjs) are editorial. Counts, changed grounds, examples, permitted entries and policies come from the results. The trust comparisons use the same six findings with the same meanings. The council comparison needs none of them. The reader has the [ordinary replay bound](../../../docs/amendments.md#saving-and-replaying-a-result) of 16 joint parameters. There is no claim about unlisted clients, other evidence or other interpretations.

## What a reviewer accepts

Review the selected clients, relations, actions and observation channels in [scope.cjs](scope.cjs) first. Check the two library contracts and the [extra safeguard](../exclusive.contract) against the [council](council.json), [trust](trust.json), [notice](notice.json) and [exclusivity](exclusive.json) inventories. Each `verify` request uses `--expect`. An explicit safeguard check runs separately from the attached checks.

The [approval](accepted.json) binds the source files and the ordered requests and replies by SHA-256. It records the two revision identities and the approved typed correspondence for each comparison. It identifies the reviewed run. It cannot authenticate an author or establish that the selected rules describe the intended law. An innocuous change in output order can require fresh review.

For an intentional change, `node examples/decision/impact/report.cjs --propose` prints a candidate approval to standard output. Inspect the actual amendments, requests, examples and alignments before accepting a new run. Keep a new approval separate from any evidence a reader receives. No mode updates the committed inventories, approval or Markdown.

Run `node examples/decision/impact/test.cjs` for the regression. A second run requires Cy to sign a plan. The safeguard still passes and all surviving entries and grounds still agree. This time the restriction has removed 13 records, including seven in which the registrar could act. Even with fresh digests the report refuses to say that exactly the blocked cases disappeared.

A separate shelter example distinguishes an exact warning that leaves no usable entrance from an entrance that is always safe. The tests also cover a three-record obstruction and damaged evidence, including changes that must fail even when a test recalculates a candidate digest.
