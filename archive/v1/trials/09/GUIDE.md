# Try the handoff

Run these commands from the project root with Bash, Python 3 and the pinned Lean toolchain. For a quick first look, open the supplied offline explorer, or generate the same page locally.

```sh
python3 -B trials/09/explorer.py > handoff.html
```

## Three short experiments

1. **Open “Same balance, different day owed”.** Both files show four days for Hana and five for Mo. Press **Pay HA**. The left file now shows three for Hana while the right still shows four. Switch to payroll. The right file reports an outstanding duty for HC and protection for the mistaken payment HA. Switching readers replays your current actions from the original files. Open the underlying files to see the supplied findings.
2. **Choose “Two payments to tell the files apart”.** Use the four-day test. Try **Find a difference** and run the suggested sequence. Neither single transfer suffices. Undo and switch back to both balances. One transfer now suffices.
3. **Choose the three-action queue.** Try two steps, then inspect. The final reports match but only one attempt succeeds. Select the reader with a receipt only. The files now share a state. There is no observable distinction left. The paper-copy pair can share a state in either interface.

The explorer contains synthetic private files so you can check each step. Its short summaries expand to complete reports under the rules. A breadth-first search on pairs of states finds the shortest distinguishing sequence from the current position. Every refusal is an attempted interaction. A uniform receipt simply confirms arrival.

## Replay without the private files

The [threshold table](four.table) is self-contained. Only the table and its own state number are needed to answer subsequent simulated actions.

```sh
d=trials/09
./cli/run groups use "$d/four.table" 10 "pay HA"
./cli/run groups use "$d/four.table" 6 "pay HA"
```

Both start with yes. The first finishes at state 14 with no. The second reaches state 2 with yes. The [balance table](leave.table) instead uses 24 and 14 for these starting files. State numbers are local. Keep a trusted, exact edition of each table with its codes. The parser checks structure and recovery. It cannot authenticate the source.

Use `./cli/run groups use` for any of the trial's tables. It explicitly labels report data. The original `./cli/run office use` is retained to reproduce the [display ambiguity](RESULTS.md) with [table A](a.table) and [table B](b.table).

## Write a reader

A [rules file](units.rules) binds employee and portion. Two clauses describe which days remain. The [record](units.record) gives domains and named variable findings. Each complete assignment is a different private file. Constraints exclude inconsistent assignments. A missing finding requires an explicit completion policy.

The [office](units.office) names the visible results, then lists actions. Each clause examines the old file, updates its listed slots together, and replies. Here is one complete clause.

```text
On "pay HA"
  when "pay HA" is no
  when unsupported "refused request" for "Hana", "A"
  set "pay HA" to yes
  reply "recorded"
```

If no clause matches, the attempt is visibly refused and the file stays fixed. More than one matching clause anywhere, a nonexistent slot, or a write that would violate a file constraint makes the office invalid. `unsupported` here means no matching conclusion on that complete file. This use presupposes the decision file is complete.

A [view](both.view) replaces all displayed results. Actions and replies stay fixed. Each line counts distinct members of a named role, with every other role bound once in declaration order. Counting the same role twice across different lines is fine if the queries differ.

```text
Count distinct "portion" in "days left" with "employee" set to "Hana"
At least 4 distinct "portion" in "days left" with "employee" set to "Hana"
```

The question belongs to the reader, so changing it requires no edit to the rules.

```sh
d=trials/09
./cli/run groups check "$d"/units.{rules,record,office} "$d/four.view"
./cli/run groups audit "$d"/units.{rules,record,office} "$d/four.view"
./cli/run groups export "$d"/units.{rules,record,office} "$d/four.view" > my.table
cmp my.table "$d/four.table"
./cli/run groups route "$d"/units.{rules,record,office} "$d"/{both,four}.view
```

Audit shows all private assignments and their codes. Do not distribute the audit as a public result. The last command computes [this conversion](both-to-four.txt) using only one context for both views. Reverse the last two arguments to see a refusal to convert. One four-day code can stand for files with different balances.

## Vary just the information returned

```sh
d=trials/09
./cli/run groups export "$d"/units.{rules,record} "$d/ack.office" "$d/four.view" > receipt.table
grep -c '^State ' receipt.table
./cli/run office audit trials/07/grant.{rules,record} "$d/file.office"
./cli/run office audit trials/07/grant.{rules,record} "$d/file.office" resident
./cli/run office audit trials/07/grant.{rules,record} "$d/amend.office" resident
```

Expect five states with [uniform acknowledgements](ack.office). The three grant audits ask whether the report alone, then the report and residence bit, suffice. With only filing, the bit repairs the loss. Add an action to recognize residence and the same key becomes inadequate. A positive audit means that the selected facts can identify the certified state. It need not be possible to update those facts alone.

## Reproduce the research

```sh
bash check.sh
```

The script verifies the manifests, replays the development controls, compares the first score and revisions with saved outputs, and tests all explorer tables with independent partition refinement. It uses local files only. The handoff model enumerates at most eight Boolean slots and a fixed finite action menu. Read the [results and limits](RESULTS.md) before extending it.
