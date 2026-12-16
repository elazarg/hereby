# One rule library, different legal tests

One book can now ask two questions about the same people, companies or events without mixing the evidence for the two tests. An inspector shows how the answers follow, including why a particular assignment failed.

## Start with one changed link

The heading shows the question with the actual participants filled in. Hover or focus a name to see the declaration. Open **Compare evidence across readings** and choose a second reading to see only the input facts that differ, including explicit negative observations. The panel lists changes whether or not they affect the selected answer.

In [groups.book](groups.book), A has a voting majority in B. In the second reading, B exercises dominant influence over C. Keep A and C selected and change the conclusion from `subsidiary undertaking` to `subsidiary company`. Follow the two `controls` calls. One permits the path through B. The other has no second link under its narrower input rule.

The [Companies Act 2006, section 1159](https://www.legislation.gov.uk/ukpga/2006/46/section/1159) and [section 1162](https://www.legislation.gov.uk/ukpga/2006/46/section/1162) motivate this distinction. This example uses only the majority-vote and actual dominant-influence grounds indicated in the rule labels, on a population of companies. It exercises transitivity independently under each test. Rights attribution, the remaining grounds, schedules and further questions about group structure stay outside the model. An absent result is relative to these modeled grounds.

The author supplies two local definitions. The library supplies both recursive closures.

```text
  import "Companies — chain of control" using "parent" as "holding company" using "child" as "subsidiary" named "company" providing "company.direct control"
  import "Companies — chain of control" using "parent" as "holding company" using "child" as "subsidiary" named "undertaking" providing "undertaking.direct control"
```

## Now change the authority

[Display](display.book) follows the delegated projection route in [17 USC §109(c)–(d)](https://www.law.cornell.edu/uscode/text/17/109). The distinction between ownership of copyright and ownership of an object also appears in [§202](https://www.law.cornell.edu/uscode/text/17/202). A proposal identifies one exhibitor, copy and review time. Two grant histories use the very same proposal identifier.

```text
  import "History — effect until ended" named "copy owner"
  import "History — effect until ended" named "copyright owner"
```

In the restricted-possession cases, removing the copyright owner's grant leaves the copy owner's authorization intact but blocks this route. In the ordinary case the second grant is unnecessary. Try the latter case with two simultaneous images. The numerical test fails while the first grant remains effective. The example assumes a positive number of images, complete event records through review and end events taking priority at ties. A grant is already identified as coming from the relevant owner and applying to this display. The book does not determine title, interpret a license, cover direct display or evaluate independent grounds for lawful use.

The tests also shorten one history's certification. A positive independent route survives. A missing grant beyond certification gives an uncovered result with the specific guard `copyright owner.covered`. Another history's complete record cannot discharge it. Coverage for absence remains conservative across alternative routes.

## When to use a named instance

[Soufflé components](https://souffle-lang.github.io/components) use a fresh name per instance when expanding reusable rules. Here the reader instantiates an already checked interface by transforming typed declarations and calls. The [implementation](../../Law/Interfaces.lean) qualifies findings, rule heads, recursive calls, counts, labels, coverage, action verbs and fulfillment. A call retains its actual arguments. A value that happens to have the same spelling as a predicate stays a value.

| Difference | Representation |
|---|---|
| Same test, many people or dates | An argument of the relation |
| Same test and evidence, another name for a participant | A role substitution with `using` |
| Same inference policy with independent facts or providers | Two `named` imports |
| Same act governed by two legal sources | Derive a shared action with two grounds if both sources concern the identical act |
| Different legal effects of the same evidence | Separate local rules that read the common facts |

A qualified verb is a distinct action. Two instances with different verbs cannot contradict or fulfill each other automatically. A common action needs an explicit common definition. Names are public and resolved exactly. Duplicate declarations and ambiguous forms are rejected. A namespace is not a permission boundary. The existing single registered-calculation stage remains in place. Its [adapter](../../Law/Book/Compile.lean) maps scoped inputs and outputs around the original contract.

## Inspect any small book

Run from the repository root. The first command builds a multi-book HTML file. The second builds a custom selection, accepting either a book or a ruleset followed by evidence.

```sh
bash experiments/instances/build.sh /tmp/inspect.html
lake env lean --run experiments/instances/Reader.lean /tmp/custom.html \
  examples/mandate.book examples/shares.ruleset examples/shares.evidence
```

The example selection also includes the existing [treaty consent](../../trials/23/treaties/consent.book), [New Zealand consumer remedy](../../trials/23/oceania/repair.book) and [Hebrew gift](../../examples/il/gift/README.md) models. Their original scopes apply. The inspector requires no handwritten entries for any of the five books. The syntax switch changes the grammar. Authored identifiers retain their spelling.

* Use `#1/2/48/0` for the chain through B and `#1/2/39/0` for the narrower test. The four positions select the book, reading, ground question and English (0) or Hebrew (1) syntax. Indices are specific to the generated edition.
* Try `#2/2/41/0` and follow the possession test. The link to the effective copyright grant shows a covered absence. Compare `#2/2/33/0` beyond the time inspected.
* In `#5/2/67/1` change the reading to the first one. Check which participant fills the family and conduct roles.

[Explanation.initial](../../Law/Explanation.lean) replays candidate assignments over the settled first-stage relations. It uses the same guard evaluator and earliest views. It checks each successful match against the original label, bindings and conclusion, with multiplicity, and rejects any mismatch. The outputs of registered calculations are available to consumers as terminal results. A failed condition is specific to that assignment. Recursive links can revisit a tuple, so following links is a way to inspect support, not an independent proof of induction. The original evaluator establishes finite support.

The inspector distinguishes an explicit negative, an omitted fact in a complete relation, a row removed by a view, a derived absence and a missing coverage key. It enumerates the initial stage only, before any register or decision across readings. Later stages require their own trace. A complete export includes the source, evidence and failed assignments, so use small non-sensitive examples. The order favors successful assignments, then fewer failed tests. This ordering has no legal effect.

## Reproduce the checks

```sh
lake build Law.AuditReport Law.Explanation
lake env lean --run experiments/instances/Check.lean
shopt -s globstar
lake env lean --run experiments/instances/Survey.lean trials/23/*/*.book examples/**/*.book
```

[Check](Check.lean) tests all 64 combinations of two independent grounds on three directed edges, including cycles. It exercises scoping in both languages, actor and role substitutions, direct counts, fulfillment, negative use, projected evidence, earliest selection, and the existing share calculation. The separate [survey](Survey.lean) compared 376,993 assignments in 642 readings across 89 books. It recovered all 3,191 rule matches. The other 64 results came from a registered calculation. These numbers measure agreement with the evaluator on a finite corpus. They cannot validate the underlying interpretations.
