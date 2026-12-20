# Readings of a passage

A passage can be identified independently of its translations, the clauses used to implement it and the particular questions it raises. A **reading** is a proposed answer to one of those questions. Several readings can be available at once. A **profile** picks one reading of each issue being compared.

The [review experiment](../experiments/judgments/README.md) searches for the shortest interview that distinguishes profiles. It can also test whether separate majority answers to several questions fit any single profile.

The manifest carries these identities and attributions. The laws still use ordinary inputs, rules and assumptions. Removing a catalogue from a valid manifest leaves its executable book unchanged. The compact source printer and reversible prose describe that book. Keep the manifest and catalogues to preserve the editorial information.

## Compare answers at the same facts

Run from the repository root after `lake build`.

```sh
law=.lake/build/bin/law
s=examples/properties/sentencing.parts
"$law" readings "$s"
"$law" readings "$s" --on 'floor_reversal(attempt)'
"$law" readings "$s" --on 'ceiling_reversal(attempt)' --json
```

The [sentencing catalogue](../examples/properties/sentencing.readings.json) describes two hypotheses about the same excerpt. Under the supplied hypothetical bounds the first reading produces a lower-bound reversal and the second does not. Neither produces an upper-bound reversal. [The comparison itself](../examples/properties/bounds.law) is an ordinary set of rules. Adding the catalogue makes it possible to request a comparison without knowing the name or polarity of the switch.

For each setting of the other inputs, the command reports the following conditions.

| Field | Meaning at that setting |
| --- | --- |
| `outcomes` | Each profile's admissibility and its positive answer on admitted records |
| `domain` | At least one profile is admitted |
| `every` | At least one is admitted and all admitted profiles say yes |
| `some` | At least one admitted profile says yes |
| `disagreement` | Two admitted profiles give opposite answers |
| `witness` | One replayed example of a disagreement, with the shared settings and both profiles |

Outside the projected domain the answer conditions are false. Check `domain` before drawing a conclusion from a negative result. Distinct profiles can be admitted in disjoint circumstances. In that case they never give opposite answers at the same facts.

By default the comparison varies all attached `interpretation` issues. Use `--issue ID` once or repeatedly to vary exactly those issues. An issue of kind `applicability` can therefore stay fixed while comparing interpretations, or vary explicitly. Ordinary findings, pending inputs, provider answers and unselected issues share the same assignment on both sides. Only parameters relevant to the target or admissibility need to appear in the output. The query is bounded to 65,536 combinations of profiles and remaining Boolean assignments.

## Selecting a reading and settling the question

```sh
p=examples/parts
"$law" readings "$p/readings.parts" --on 'exempt(driver)'
"$law" readings "$p/readings.parts" --on 'protected(driver)'
"$law" readings "$p/broad.parts" "$p/drivers.parts" --on 'protected(driver)'
```

In the [overtime book](../cases/me-overtime/rules.law), selection changes the answer to `exempt(driver)`. The separate rule for `protected` asks whether exemption holds under every reading in scope. Both selections in the open book give the driver protection under that test. Rebuilding with a settled reading changes the scope of the rule itself. The last command compares two such editions and finds a disagreement.

The [catalogue](../examples/parts/overtime.readings.json) attributes positions to the parties using the [supplied opinion excerpts](../cases/me-overtime/SOURCE.md). The model's test of protection is an explicit choice by the formalizer. A court's preference, the weight of an authority and any effective dates are descriptive unless the book gives them an effect.

## Attaching a catalogue

Use one JSON file per issue. The path is relative to the manifest. See the [catalogue for the two proof standards](../examples/parts/survival.readings.json) for a complete example.

- `passage` carries a stable `id`, `citation`, `jurisdiction`, `source` and `excerpt`. Distinguish materially different versions in the identity. A passage can recur across issues with the same description.
- The issue has its own `id`, `kind`, `question` and two or more `choices`. Each choice has a local `id`, a `title`, attribution in `byWhom`, a `status`, a `reason` and a supporting `reference`. Optional `effective` text can give the period claimed by the source. Optional `grounds` list the exact implementing clause labels.
- Authors are responsible for the attribution, interpretation and completeness of the list. An unseen interpretation is outside the comparison. Repeated copies do not create votes.

Use one of three bindings.

| Manifest line | Meaning |
| --- | --- |
| `readings overtime.readings.json by distribution_separate() dairy drivers` | The input cell selects the first ID on yes and the second on no. A complemented finding works too. Write the cell without spaces. |
| `readings meanings.json by selected` | The unary input has one row per choice ID. The book must contain an explicit `assume count m:Meaning (selected(m)) = 1` with the corresponding domain. |
| `readings survival.readings.json as unopposed` | This edition implements one fixed reading. Give at least one implementing ground for it. |

A selector cell needs a settled value or one named finding. A finding controlling another input cannot also serve as a selector. Reference the selected input from as many rules as needed. To exclude combinations across questions, write an ordinary assumption on those inputs. For example, `assume not selected(@high) or covered()` allows the high reading only under coverage. The catalogue never adds constraints.

## Comparing separate implementations

```sh
"$law" readings examples/parts/survival.parts examples/parts/alternative.parts \
    --on 'survived(wife,husband)'
```

The editions use different libraries to define when evidence establishes the order of death. They disagree exactly when the letter is admitted. The actual order of death can vary independently.

The [comparison](../Law/Interpretation.lean) requires the same ordered catalogues, selector cells and mapping from choices to truth values, even for a settled selector, distinct profiles, and unchanged definitions outside the declared differences. It removes only the selected input values and the clauses explicitly attributed to fixed implementations before checking the common source structure. The remaining signatures, evidence, rules and assumptions must match. Keep shared declarations in the same order. Use [amendment review](amendments.md) to compare less closely related books.

The list of profiles ranges over the supplied implementations. The tool does not synthesize cross-products of missing editions. In a single book the product of selectors is checked against the book's own assumptions. The [reader](../views/README.md#compare-readings) offers pairwise checks with the remaining inputs held equal. The CLI also supports joint comparisons across several issues.
