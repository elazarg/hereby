# Which decisions survive a change?

A clerk sees a mark on a form. Under one reading the mark confirms that Di's claim has been released. Under another it confirms that the claim is still due. Exactly one of Cy and Di has a claim left. The clerk must file for that person.

| Response to the form | Release reading | Outstanding reading |
|---|---|---|
| No mark | File for Di | File for Cy |
| Mark | File for Cy | File for Di |

Both readings permit the same actions at every underlying record. Every decision solvable with one report is solvable with the other, even if we restrict the possible situations or the offered actions. **No single policy works under both readings.** The clerk must know how to decode the mark.

This experiment uses ordinary lawbooks and the existing planner. It lives outside the language and its CLI. Run these examples from the repository root.

```sh
d=experiments/preservation
p="$d/run.sh"
"$p" amend "$d/release.parts" "$d/due.parts" feasible mark --policy "$d/clerk.json"
"$p" readings "$d/open.parts" feasible mark
"$p" readings "$d/open.parts" feasible visible
```

The [fictional form](form.law) extends the existing [filing book](../../books/filing.law). With the original `visible` report, a common response works again. The [catalogue](form.json) attributes the two hypothetical interpretations.

## Four comparisons

1. **Outcomes.** Are the accepted action tuples the same at each aligned record?
2. **Reuse.** Does a supplied policy still work? Does every successful old policy work? An old response can now be unsafe, or a new signal can lack any entry. A blocked old problem has no successful policy to check.
3. **Common policy.** If the decision maker cannot see the edition or reading, can one response per signal work across them? Pooling the rows retains the connection between each report and the actions allowed in that case.
4. **Feasibility.** For every subset of situations and every menu of actions, can the destination solve the decision whenever the source can? Each side may choose its own policy. Check both directions separately.

The first three use the full table and menu. A **file** in the fourth test is a selection of situations. A menu is a selection of tuples of the named action relation. Restricting a file or menu filters the evaluated table. It leaves the scope of `across`, the original assumptions and the law's internal treatment of menus unchanged.

## How many situations does a failure need?

```sh
slips=experiments/realization/slips.law
"$p" replace "$slips" safe hint -
"$p" replace "$slips" safe hint - --noise x y z
```

The old report is the name of an open desk. The replacement is silence. Both runs start with six admissible records. The difference is which restrictions of the file we allow.

- By default a situation includes the slip itself. Two records suffice. Keep just the closure of B with a slip for C and the closure of C with a slip for B. Offer desks B and C.
- With `--noise x y z` a situation is a closure. Keeping it retains **both** slips that could be issued. Any two closures can produce a common slip. Only the triple separates the reports, with all three desks on offer.

The noise names are findings that may change the reply. They must leave the acceptable actions fixed within each situation on each side. This grouping controls the comparison. The actor still sees precisely the specified reports.

[Size.lean](Size.lean) independently proves the [smallest separating menu theorem](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/research/reservations.md#how-many-acts-does-a-separation-need) for a fixed permission relation. For each bound $k$, a loss on at most $k$ situations with any menu exists iff a loss with at most $k$ actions on any file exists. Thus the least finite sizes coincide. Reports may overlap. The surrounding spaces may be infinite.

## When permission also changes

```sh
"$p" amend "$d/dispatch/before.parts" "$d/dispatch/after.parts" send signal --noise ab ac ad bc bd cd
```

In [dispatch](dispatch/rules.law) four districts share six teams, one per pair of districts. Each call can carry any local team's call sign. The amendment expands the territory of every team and suppresses the call sign. Every district gains eligible teams. The dispatcher loses the ability to choose one safely.

**The smallest separating file has four districts and the smallest separating menu has six teams.** Only the full combination loses feasibility in this direction.

- With all districts possible, a call sign such as AB can come from A or B. Only team AB originally served both. The original policy therefore needs all six teams. Under the amendment each team still misses one district.
- For two possible districts the original policy needs the team joining them. The amended policy can always use that team. For any three districts one of the three required teams now covers all three. A single district only gained options.

The file bound still holds when permissions change. The converse can fail even if the amendment only expands permissions.

## Using other books

```text
amend BEFORE AFTER ACTION [REPORT ...] [--policy FILE.json] [--noise FINDING ...]
replace BOOK ACTION FROM TO [--noise FINDING ...]
readings BOOK ACTION [REPORT ...]
```

- Use `.law` files or `.parts` manifests. `amend` requires matching typed action and report signatures and rosters. It aligns parameters by identity, varying one-sided parameters freely as in [amendment review](../../docs/amendments.md). It refuses a changed admissible domain and prints a witness. Check that equal parameter names really denote the same thing.
- Each report is an output relation. Its signal is the set of true tuples, with `[]` a possible reply. The optional [policy](clerk.json) lists exactly one action per original realized signal. The checker validates it against the old book before testing reuse.
- For `replace`, each of FROM and TO is a comma-separated list of report relations or `-` for silence. Only feasibility is compared across different signal vocabularies.
- `readings` uses all interpretation issues attached to one assembly. It shows each profile's plan and the common plan across admissible profiles. It filters the open book's answers. To compare separately settled implementations use `amend`. See [reading selection and settlement](../../docs/readings.md).

## Proof and test boundary

[Criterion.lean](Criterion.lean) proves the search reduction for arbitrary changes of permission and information. Keep a group behind one failed destination signal. Offer every action that the destination rejects somewhere in that group. A loss exists exactly when some such test succeeds at the source. The file bound follows by keeping one rejecting situation per offered action. The converse for fixed permissions uses one action per deletion from a minimal file.

[Preservation.lean](Preservation.lean) uses [Choice.prepare and Problem.plan](../../Law/Choice.lean). It looks for a smallest file, finds a shortest menu for the first such file and replays the result with the planner. For an amendment this gives no guarantee of a globally shortest menu across different files. A blocked row in a full plan is a separate diagnostic. The output shows at most eight rows of a successful plan.

The runner allows 16 joint Boolean parameters. It separately budgets 65,536 candidate subfiles per direction, counting repeats across signals, and 65,536 menu candidates for a witness. It checks each size layer before allocation and reports an inconclusive comparison if a budget runs out. Reading comparisons allow 65,536 profile and prepared-row pairs. The experiment covers one decision with fixed replies. Adaptive inquiries, changes of state and policy costs are outside it.

```sh
experiments/preservation/run.sh --check
```

The proofs establish the abstract criteria. Parsing, alignment, search and minimum selection are tested by [Check.lean](Check.lean). An independent oracle tries every response function on each file and menu for all 20,736 pairs of two-situation tables with two replies and two actions. A separate check covers all 1,024 district and team selections in dispatch.
