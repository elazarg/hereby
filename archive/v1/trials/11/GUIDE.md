# Run the market experiment

From the project root, with the pinned Lean toolchain, Python 3 and Bash, run the following.

```sh
python3 -B trials/11/explorer.py > market.html
./cli/run register trials/11/market.framework
./cli/run register trials/11/majority.framework
```

Open `market.html` locally. There are no remote scripts, build services or network calls in the page.

- **Swap payments.** Before selecting B, predict who gets the stall. The totals and individual frequencies stay the same. Look at the pairing of grounds within a reading. Remove the account that has neither ground and compare the deposit.
- **Count readings.** Compare All and Majority, which give the same three accounts different rules. Add one more account, then compare that with repeating the first under a new name. Uncheck one of the Delay readings and watch the tie disappear.
- **Case cards.** Try 1, 2 and 7. Both grounds hold. Change only the scope or existence of the actual notice. Open the findings and complete draft below the result. All fourteen cards are available.

A checkbox edits the family of admissible readings for this exercise. A clerk cannot discard evidence without authority under the fictional rule. The full draft displayed on the page describes the original file. Every nonempty selection is evaluated in Lean before the HTML is written. Unchecking every row displays an unresolved state in the page. The command-line evaluator rejects a document with no reading.

## Read the clauses

A [full file](market.framework) has two programs, an optional fixed schedule, common evidence and named readings. Each result declaration introduces a table. Rules may test earlier result tables after all their producing clauses have run. This includes negative tests. Cycles and forward references are rejected. [The compiler](../../Law/Layers.lean) uses the regular [relational evaluator](../../Law/Relations.lean) on each layer. Multiple proofs remain in the trace. Testing the same result twice has no cumulative effect.

The first few lines name the inputs that may vary. Everything else, including the actual notice, is fixed here. `Complete` marks a finding as fully enumerated, so an omitted tuple is false. A queried tuple with neither a value nor a completeness declaration is an error. An [exactly-one declaration](../../Law/Columns.lean) checks every combination of the other roles in order. The market requires a single payment, incumbent and waiting-list leader per stall.

The [second program](../../Law/Across.lean) receives the common domains and dates plus the named summaries. It cannot directly read the first program’s findings. The rule text specifies the relation, whether to test every reading or at least one, and the new name. A strict majority of the listed readings is an additional choice for explicit accounts. It counts listed names one time each, even if two have identical facts. It is unavailable for automatically generated field combinations. Supplying the names and the decision to count them is an author responsibility.

The [schedule](../../Law/Balance.lean) pays attention to exact final tuples. A duplicate trigger, unknown argument or overdraft is an error. The return is a number in the stated unit. The program has no general payment action, payee lookup, due date calculation or priority between competing debts.

## Change one line

```sh
d=trials/11
tmpdir="$(mktemp -d)"
sed 's/Keep "named and incurred" in every reading/Keep "named and incurred" in at least one reading/' \
  "$d/market.framework" > "$tmpdir/possible.framework"
./cli/run register check "$tmpdir/possible.framework"
./cli/run register "$tmpdir/possible.framework"
```

Both versions pass checking. On the original, the charge for each allegation is zero. On the altered file both deductions apply, although neither allegation is established on both accounts. This changes the refund from three to zero. For these explicit files `check` runs the closed computation and prints back its exact canonical source. Edited input must use the same order and spacing. The checked inverse recovers the syntax, including its author’s choices. It offers no guarantee of fidelity to the informal rule.

## Use the same final rules after a register

```sh
sed '/Across readings under/,$d' trials/10/quay.framework > "$tmpdir/watch.framework"
cat trials/11/roll.rules >> "$tmpdir/watch.framework"
./cli/run register check "$tmpdir/watch.framework"
./cli/run register "$tmpdir/watch.framework" 9 9
./cli/run register "$tmpdir/watch.framework" 9 8
```

The complete watch pays K. The last command deliberately fails because coverage ends too early. Checking a dated register verifies the document without selecting a cutoff. The register still uses the [trial 10 evaluator](../../Law/Framework.lean). Its post-register results can be imported by the same declaration used for the market. The [watch file](roll.rules) expresses all three branches while restricting the negative branch to the claimant.

## Verification

```sh
bash check.sh --history
bash check.sh --live
```

The default `bash check.sh` performs both. The [replay helper](../../history/replay.py) restores each edition in its own temporary directory. Edition 09 runs the reviewed suite. Edition 10 runs the frozen watch translation. Edition 11 repeats the first market outputs and score. Edition 11b reconstructs the implementation before the majority operator and reproduces the extra-card failure. Configuration for 11b is inherited from the edition 11 manifest. Historical replays do not use Git worktrees.

To save old bytes before editing a shared source, pass the relative paths to every edition that still uses them. For example, before editing the evaluator run the following from the project root.

```sh
python3 -B history/replay.py all --preserve Law/Relations.lean Law/Across.lean
```

The [main comparison](compare.py) independently calculates fees, grounds and dispositions in Python, checks the author’s key, and compares all published tuples including multiplicities. The [majority comparison](majority.py) checks the changed rule separately. See [the results](RESULTS.md) for what was known at each stage.
