# Which facts may a choice depend on?

Run the experiment from the repository root.

```sh
bash experiments/conditional/check.sh
```

The script builds the live dependencies, compiles two experimental modules in a temporary directory and runs the comparisons. No book or production module changes.

Start with the [market test](Check.lean). Hold payment and lateness fixed as in [trial 12](../../trials/12/market.evidence). Let `p` say Ria had a pass. Let `d` and `s` say that the notice names delay and shortfall. A ground applies under

```text
(¬p ∧ d) ∨ (p ∧ s)
```

Substitute both values of `p` and require both results. This leaves a condition on the notice. Lean proves it equivalent to `d ∧ s`. The two clauses remain individually switchable. Disabling either one breaks the guarantee even when the notice names both grounds. The deposit deduction requires the same ground in both readings, so neither deduction applies.

## What the kernel does

[Kernel.lean](Kernel.lean) works on finite, grounded expressions. A parameter has a single value throughout a world. A clause has a label which can enable or disable all its occurrences. Negation, conjunction, disjunction and all five count comparisons operate on the resulting conditions. A count takes one term per identified roster member. The caller supplies the roster, its completeness and the distinction between members and proofs.

* `eval_subst` proves that evaluating a substituted expression agrees with first evaluating its replacements and then evaluating the original expression. This also covers shared parameters, nested counts and disabled clauses.
* `eval_every` and `eval_someWorld` prove the universal and existential readings of the remaining condition. Both require a nonempty family. A completed roster inside a clause may be empty.
* `resolve` asks the provider for every leaf of the requested expression before evaluation. A provider can return a literal, a condition on shared parameters, or an error. Even a true alternative cannot hide a missing mandatory observation. The caller selects the expression to resolve.

[Choice.lean](Choice.lean) compiles the following test to the same expression language. The choice of reports can itself remain a parameter.

```text
worlds is nonempty
and for every world w
    some action a works in every world t giving the same report as w
```

The theorem `eval_policy` assumes that the comparison of reports really is equality under a view. It identifies success with having a common action per realized signal. The experiment uses a single choice and a fixed menu. The reporter cannot change the world by sending a message.

## Three questions about disclosure

1. **Does a given report suffice?** Give each action the list of scenarios where it fails. The checker in [Law.Compatibility](../../Law/Compatibility.lean) finds an inclusion-minimal set of scenarios that blocks every action. For a nonempty menu, `separates_iff` proves that a report suffices exactly when it separates at least two scenarios in every such set. A singleton obstruction means one scenario has no acceptable action.
2. **Is there a coarsest sufficient report?** In the A/B/C case, each scenario forbids just the action of the same name. Each pair has a common action. The triple has none. Either “is this A?” or “is this B?” suffices. `Triple.no_common_coarsening` proves that no report coarser than both suffices.
3. **How many labels are needed if the reporter may freely design the message?** For each action, take the signals where it works in every world giving that signal. The theorem `labels_iff_cover` says that k labels suffice exactly when k of these sets cover the signal space. Each message decodes to one action. Conversely, the reporter can send the index of a covering action. With full observation this is set cover on worlds. The triple needs two labels. Selecting from a restricted list of available reports is a separate problem.

## What the comparisons establish

[Check.lean](Check.lean) translates each small example by hand and runs the live Lean APIs on the other side. The proofs concern the expression operations and the finite choice problem. The translations are tested by execution.

| Case | Comparison |
|---|---|
| [Market](../../trials/12/market.ruleset) | All four notices against per-reading coverage, transfer and each ground-specific deduction. The clause switches are additional kernel checks. |
| [Mandate](../../examples/mandate.book) | Add two review routes in memory. On Wednesday one route holds per reading. On Thursday the live engine reports a missing coverage key. Allowing the two provider answers to vary independently reproduces the open verdict. The key itself is checked on the live side. |
| [Filing](../filing/office.book) | Exactly one release, two decision days, three arrival dates, two deadlines and four budgets. Compare signal equality, 384 bundle outcomes and 48 guarantees with the live planner and strategy checker. |
| A/B/C | Compare all four choices of the two reports with the strategy checker and verify the triple obstruction with the compatibility checker. |
| [Crew](../quantification/crew.book) and [watch](../quantification/watch.book) | Compare 150 thresholds over five crew readings and both shift rules. Two distinct cells sharing the same bit can never total one. Complementary cells always total one. Independent cells admit all three counts. |
| [Office](../impact/office.book) | The selected A is settled. Ordinary evaluation also checks B and fails. A mandatory B lookup fails even inside a decisive disjunction or count. An explicit unknown remains open. |
| [Review and staffing](https://github.com/elazarg/normative-metatheory/blob/main/research/implementation.md) | With two employees and one possibly mistaken entry, independent correction requires access to the original determination. Executing a constitutive entry requires only the entry. This is a direct model of the research example. |

The mandate has a second, deliberately stronger contract. If the provider promises complementary answers even on Thursday, one route always applies. Selecting the route requires seeing which answer holds. The choice of completions is part of the model. A mixed verdict by itself cannot say which certificate is missing.

This experiment has no general book compiler, recursive clauses, register scheduler, policy over multiple turns or symbolic solver. Elimination expands finite alternatives and preserves an expression over the remaining inputs. The implementation leaves expressions unsimplified and makes no performance claim.
