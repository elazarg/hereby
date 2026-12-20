# Reviewing an amendment

An author proposes that a tie should suffice. The school motion now passes. The bridge already passed, but its ground changes. The same edit in a trust can leave a registrar unable to act.

```sh
lake build
law=.lake/build/bin/law
d=examples/decision
"$law" review "$d/council.parts" "$d/council-half.parts" vote.passed
"$law" review "$d/pair.parts" "$d/pair-half.parts" disposition --json
```

The [worked example](../examples/decision/README.md) also changes the electorate and the wording independently. The [reader](../views/README.md#replay-an-amendment) lets you try the records in both languages.

## What is being compared?

1. **Outputs.** Name one defined relation. Its category, ordered role names, sorts, carriers and units must match. Two uses of the same library identity must have the same formal definition and contract. A changed roster can add or remove tuples. Only common tuples have two answers.
2. **Records.** A finding is shared by name. A pending input is shared by tuple, a provider answer by key and subject. A dimension used on only one side varies freely on the other. Provisions are enabled in both books. Check these conventions before drawing conclusions. Identical names in independent records can be accidental.
3. **Answers.** Each side has its own assumptions. An answer differs where both admit the record and exactly one accepts the tuple. For each changed answer the engine completes a path through the disagreement tree and runs both programs again. Settling evidence in the source would change what an `across` expression can ask.
4. **Grounds.** A direct application is identified by clause label, head tuple and named witnesses. A missing application contributes no support. A label change can therefore change the grounds while every answer stays fixed. An unchanged direct ground can rely on different premises. Review the intermediate relation to follow those changes.

Use `distinguish` for one tuple. It checks the same output signature and library identities, then requires the tuple on both rosters and a common admissible record. For instance, two results called `due(1)` cannot be compared if one position measures euros and the other measures days.

**Inspect the evidence on both sides.** Run `law types BEFORE` and `law types AFTER`. Trace the target with `law trace BOOK RELATION` and inspect the assumptions. Check the roles, units, subjects, finding names and witness bindings that a comparison treats as shared. A zero-argument result can hide a difference between [days and euros in a pending input](review.md#shared-names-can-hide-incompatible-evidence). Even a successful replay can preserve the mistaken correspondence. Qualify independent names or supply an explicit conversion before comparing.

When the domains are disjoint, there are no outcomes to compare. `distinguish` reports that there is no common admissible world. A complete `review` also computes each side's own answers and can [exceed its limit](review.md#unrelated-work-can-exhaust-the-budget) even then. Inspect `possible` on each book to see the two restrictions separately.

## How agreement can hide a change

Try this in a temporary directory using the same `law` variable.

```sh
work=$(mktemp -d)
cat > "$work/full.law" <<'BOOK'
input p()
vary p() = x
define ok()
  under Original if p()
BOOK
{ cat "$work/full.law"; echo 'assume p()'; } > "$work/limited.law"
"$law" review "$work/full.law" "$work/limited.law" ok
"$law" ask "$work/limited.law" 'ok()' --full-json
```

The amendment loses exactly `¬?x`. On the remaining records both versions say yes. The new answer can be stored as `true` because the accompanying domain requires `?x`. Ignoring that domain would make the new version appear to accept a record it excludes.

## Reading a review in another program

| Field in `review --json` | Interpretation |
| --- | --- |
| `alignment` | Reachable parameters for the whole requested relation, split into `shared`, `beforeOnly` and `afterOnly`. A fixed or irrelevant finding can disappear before this step. |
| `beforeDomain`, `afterDomain`, `domain` | Each admissibility test and their intersection. |
| `lost`, `gained` | Records admitted only before, or only after. |
| `removed`, `added` | Tuple names absent from the new or original roster. |
| `results` | One row per common tuple. Read `before` and `after` on their respective domains. The `disagreement` tree is false outside the intersection. |
| `witness` | Settings for this tuple and replayed outcomes, or `null` if no common record separates the answers. |
| `grounds` | Changed direct applications with their own before, after and disagreement trees and replayed witness. |

Each tree is a Boolean or a typed parameter with `no` and `yes` branches. A review compares finite rosters under the supplied assumptions. Check the client's requirements separately with `verify` and the available decisions with `plan` or `reports`. A clause may satisfy its own contract and still leave the client without a permitted action.

See [Review.lean](../Law/Review.lean) for the comparison, [Output.lean](../Law/Output.lean) for the interchange format and [the kernel guide](kernel.md) for the proof boundary and enumeration limits.

## Saving and replaying a result

Use `snapshot` to retain a complete query for another reader. It accepts `ask`, `why` and `review` with their usual query options. The example below uses the repository root and a temporary directory.

```sh
law=.lake/build/bin/law
work=$(mktemp -d)
"$law" snapshot why books/mandate.law 'review(Thu)' > "$work/question.json"
node checks/snapshot.cjs "$work/question.json"
"$law" snapshot review examples/decision/council.parts examples/decision/council-half.parts vote.passed > "$work/report.json"
node checks/snapshot.cjs "$work/report.json" --propose > "$work/alignment.json"
cat "$work/alignment.json"
```

Review the correspondence before accepting it. The proposal lists the relation, ordered revisions and shared and one-sided identities. The council comparison has no unsettled facts. In a disputed case, check that each shared key still means the same thing, and each one-sided parameter really is unconstrained on the other side. Inspect the role bindings, labels and common roster values too. When meanings differ, qualify names or write two explicit adapters and regenerate the comparison. Retain the reviewed file separately. Once accepted, replay with

```sh
node checks/snapshot.cjs "$work/report.json" "$work/alignment.json"
```

This gives one changed answer and three changed direct applications. A verdict-only consumer misses two of those applications at the bridge. A proposed correspondence carries no authority of its own. Supplying it is an explicit acceptance of identity by name. Each revision is a SHA-256 digest of the JSON array of canonical source, interface and ordered library descriptions, serialized with JavaScript `JSON.stringify`. It pins those inputs, without certifying the judgment that the mapping is appropriate.

### Format law.snapshot/1

The envelope carries `format`, `operation` and `status`. Success includes `books` in command order and `result`. Each book has the canonical assembled `source` including evidence and assumptions, its `interface` including inferred units, `libraries` with bound concept identities and a focused version 1 `program`. Keep the snapshot private when the record is private. Flattening preserves executable meaning. Retain the original files separately for editorial attribution, translations, contract review and version lineage.

- An answer uses the [full question fields](books.md) including the projected domain, free parameters and options. A `why` also includes all direct applications before quantification.
- A comparison uses the fields above. Each changed ground has its own `witness` with the truth of the application. This can change when the enclosing tuple has a null witness.
- `lostWitness` and `gainedWitness` are null exactly when their difference is empty. Each example records the settings, an object mapping every tuple on the admitting side to its Boolean outcome and null on the excluded side. A false value and exclusion have different meanings. The same fields are available as additive changes in ordinary `review --json`.
- A handled query failure has a diagnostic, a nonzero exit and status `invalid`, `inconsistent` or `limit`. The latter two identify the current no-world and enumeration diagnostics. Process failure or unreadable output supplies no answer. An open cell or uncovered subject appears inside a successful result.

The [independent checker](../checks/snapshot.cjs) uses the [reader interpreter](../views/circuit.js) without invoking Lean. It checks program versions, register references, operator arities, integer weights, tuple roles, ground identities, witness bindings, option lists and decision branches before replay. It enumerates at most 16 bits in total for one saved question, counting both free and quantified inputs. For a review it follows the program backwards to identify the inputs of the two admission tests, then the inputs of each common tuple and its grounds on both sides. Each such group must fit the 16-bit bound. A report cannot hide a dependency by leaving it out of a decision tree.

The checker counts completions on the full aligned input roster, including independent inputs on other tuples. It writes counts beyond the safe JavaScript integer range as decimal strings in its summary. These are assignment counts for checking agreement. They do not measure likelihood. It checks admissibility, projections, every outcome and ground difference, and replays each witness. Disjoint domains and disjoint rosters get separate reports. The checker assumes the saved program came from the given source. It checks the report against that program and cannot authenticate a jointly replaced program and result. Use trusted local files. Incompatible changes to these meanings require a new format version. [Tests](../checks/test-snapshot.cjs) exercise both correct and corrupted examples.

The replay limit applies to the joint inputs of a tuple and its grounds in both editions. Two reduced answers can be identical while their applications read many distinct inputs. In that case ordinary review can succeed and snapshot export can report a limit. The [frozen v1 fixtures](../checks/fixtures/v1) preserve output from revision `75d2763` for a shared receipt finding, a changed clause name and a newly required receipt. Run `node checks/test-snapshot.cjs` to exercise both the historical files and live exports. Keep the historical files unchanged when updating the writer.
