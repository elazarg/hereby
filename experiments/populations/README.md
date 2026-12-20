# How many more people would expose a difference?

Two rules can agree on the smallest **and** the largest roster you try, yet disagree in between. Choose two questions in a book, supply a menu of possible additions and check every subset. The search finds the fewest additions that expose a difference. It also checks whether the separating record was already possible on the old roster.

## Trustees with seats on different panels

Three trustees sit on both the East and West panels. No trustee may sign both plans. Each plan needs a strict majority. [The original book](../../examples/decision/trustees.parts) counts just that plan's panel. The [alternative](trust.parts) uses the same [majority library](../../library/decision/majority.lib) but counts everybody with a seat on either panel. Can both plans pass?

Run from the repository root.

```sh
lake build law
d=experiments/populations
"$d/run.sh" "$d/trust.parts" 'double_authorization()' 'pooled_double()' \
  "$d/Dee.law" "$d/Eli.law" "$d/Fay.law"
```

Dee and Eli join East only. Fay joins both panels. A trustee can sign East, sign West or abstain. A signature outside a trustee's panel has no force under the original rule. The check covers all eight subsets of the three additions.

| Additions | Signatures needed on the two panels | Trustees | Disagreements per roster |
| --- | --- | ---: | ---: |
| None | 2 + 2 | 3 | 0 / 27 |
| Dee or Eli | 3 + 2 | 4 | 0 / 81 |
| Fay | 3 + 3 | 4 | 0 / 81 |
| Dee and Eli | 3 + 2 | 5 | **3 / 243** |
| Fay and either of the others | 3 + 3 | 5 | 0 / 243 |
| All three | 4 + 3 | 6 | 0 / 729 |

With Dee and Eli, have both newcomers and one original trustee sign East. The two other trustees sign West. Each panel approves its plan. A single common electorate cannot approve both, since two strict majorities share a signer. Add Fay and the two separate majorities would need seven distinct signers among six trustees. Agreement returns.

Change the question to **West alone**. One East-only addition now suffices. If exactly two original trustees sign West and Dee abstains or signs East, West passes by two out of three and fails by two out of four. There are 12 such settings among 81.

```sh
"$d/run.sh" "$d/trust.parts" 'vote.passed(West)' 'pool.passed(West)' "$d/Dee.law"
```

## Did the domain change or did old answers change?

In [dispatch](../../books/dispatch.law) exactly one depot has called. If neither North nor East called, a courier can infer that West did. Add a fourth depot. Compare that inference with the actual destination, then ask whether the original directory covers the possible callers.

```sh
"$d/run.sh" "$d/dispatch.parts" 'deliver(West)' 'inferred_west()' "$d/Harbour.law"
"$d/run.sh" "$d/dispatch.parts" 'needed()' 'always_listed()' "$d/Harbour.law"
```

| Comparison | Disagreements on retained cases | Disagreements on new cases |
| --- | ---: | ---: |
| Called West versus inferred West | 0 / 3 | 1 / 1 |
| Someone needs a courier versus every possible caller is listed | 3 / 3 | 1 / 1 |

The first comparison fails only when Harbour calls. Projecting that setting onto the old depots leaves no call at all. The original book rejects it. [The second question](inferred.law) uses `across every record`. The directory is now incomplete even on a day when West actually called. Fixing the facts before evaluating that question could erase the difference.

## Run another challenge

```text
experiments/populations/run.sh BOOK 'left(...)' 'right(...)' ADDITION... [--share NAME]... [--json]
```

- Supply a `.law` or `.parts` book in the standard notation. Give two declared Boolean output tuples on the original roster. Bind two implementations to the same evidence in one assembly when comparing readings.
- Each addition is a small record fragment like [Dee.law](Dee.law). Declare one new member with `type Trustee = Dee`. Supply only evidence concerning that member. An occurrence has to be in a role of the expanded type. Identical spelling in a different type is insufficient.
- Every addition must work by itself. A menu may extend several types. Where two additions meet, the ordinary input policies still apply. If an intersection requires an explicit observation that neither fragment can supply alone, this experiment cannot represent that menu.
- A repeated finding name means a single shared choice. Use `--share courier` to acknowledge deliberately reusing `courier` across a fragment boundary. Repetitions within the base book or inside one fragment already share their name in Law.
- A completed report exits 0, including when a difference is found. An invalid addition, impossible domain, missing mandatory cell or exhausted budget stops the entire search with an error. The script invokes Lean and needs the repository toolchain.

## What is counted

[Run.lean](Run.lean) extends domains after the book and libraries have been assembled. Definitions, assumptions, original evidence and enabled provisions stay fixed. It grounds and links each new book for both targets together. A manifest's contract suite is a separate question. The experiment compares answers here, leaving changed grounds and policies for separate checks.

For each subset, take the union of the original and enlarged comparisons' focused parameters, including admission. Identical parameters have the same value, including named findings, pending input cells and provider keys with their subjects. Evaluate both programs on that assignment. A **retained** setting passes both admission tests. A **new** setting passes only the enlarged one. A **lost** original setting has no admitted extension at all. Count it just once even if several choices for new parameters were rejected.

These are counts on the indicated parameters. Dormant evidence outside both comparisons contributes no extra copies. One original setting can have several extensions. A retained case need not have retained its original answers. If disagreement already existed, the minimum is zero. Minimality concerns the number of additions within the supplied menu. No general conclusion follows about all possible books or even every roster of the same size.

`--json` includes all trials ordered by number of additions. Each nonempty disagreement group supplies one witness checked again on the linked model, with answers in command order. `before` is null when the original book rejects the case. `positiveInputs` lists true input cells in **one completion** of that witness. Unread findings and pending cells default to false. Those default choices are not entailed facts. `lostExample` gives an original setting with no extension.

The search enumerates subsets and assignments. Each axis has the reference limit of 16 Boolean choices. The two costs multiply. The [tests](check.py) compare the search with a direct calculation over signature profiles, check the courier result with `law preserve` and exercise changed scope, disjoint domains, shared findings and invalid additions.

```sh
python3 -B experiments/populations/check.py
```
