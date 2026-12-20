# Reviewing an amendment

An author proposes that a tie should suffice. The school motion now passes. The bridge already passed, but its ground changes. The same edit in a trust can leave a registrar unable to act.

```sh
lake build
law=.lake/build/bin/law
d=examples/decision
"$law" review "$d/council.parts" "$d/council-half.parts" vote.passed
"$law" review "$d/pair.parts" "$d/pair-half.parts" disposition --json
```

The [combined report](../examples/decision/REPORT.md) checks two clients and shows what an official can still do. Its [replay guide](../examples/decision/impact/README.md) distinguishes claims a reader can check offline from those that require running Law again.

The [worked example](../examples/decision/README.md) also changes the electorate and the wording independently. The [reader](../views/README.md#replay-an-amendment) lets you try the records in both languages.

## What is being compared?

1. **Outputs.** Name one defined relation. Its category, ordered role names, sorts, carriers and units must match. Two uses of the same library identity must have the same formal definition and contract. A changed roster can add or remove tuples. Only common tuples have two answers.
2. **Records.** A pending input is shared by tuple, a provider answer by key and subject. Their ordered roles, sorts, carriers, units and categories must agree. Named findings follow the [correspondence rule](#when-a-finding-moves) below. A dimension used on only one side varies freely on the other. Provisions are enabled in both books. Check these conventions before drawing conclusions. Identical names in independent records can be accidental.
3. **Answers.** Each side has its own assumptions. An answer differs where both admit the record and exactly one accepts the tuple. For each changed answer the engine completes a path through the disagreement tree and runs both programs again. Settling evidence in the source would change what an `across` expression can ask.
4. **Grounds.** A direct application is identified by clause label, head tuple and named witnesses. Common applications must have compatible witness sorts. A missing application contributes no support. A label change can therefore change the grounds while every answer stays fixed. An unchanged direct ground can rely on different premises. Review the intermediate relation to follow those changes.

Use `distinguish` for one tuple. It checks the same output signature, evidence and library identities, then requires the tuple on both rosters and a common admissible record. For instance, two results called `due(1)` cannot be compared if one position measures euros and the other measures days.

**Inspect the evidence on both sides.** Run `law types BEFORE` and `law types AFTER`. Trace the target with `law trace BOOK RELATION` and inspect the assumptions. Check the roles, units, subjects, finding names and witness bindings that a comparison treats as shared. The checker now rejects the [days and euros example](review.md#shared-names-can-hide-incompatible-evidence), even for an output with no arguments. Two compatible fields may still describe different events. Qualify independent names or supply an explicit conversion before comparing.

When the domains are disjoint, there are no outcomes to compare. `distinguish` reports that there is no common admissible world. A complete `review` also computes each side's own answers and can [exceed its limit](review.md#unrelated-work-can-exhaust-the-budget) even then. Use `domains` to compare admission alone, or inspect `possible` on each book separately.

### When a finding moves

Suppose both applications require Alice and Bob to sign. One record confirms Bob's signature and calls Alice's `?report`. The other confirms Alice's and calls Bob's `?report`. The Boolean formula is the same. By default a comparison stops and lists both observations. The reviewer can now ask two different questions.

```sh
work=$(mktemp -d)
signatures() {
  printf '%s\n' 'type Person = Alice, Bob' 'input signed(who:Person)' \
    "yes signed($1)" "vary signed($2) = report" \
    'define approved()' '  under Both if every p:Person (signed(p))'
}
signatures Bob Alice > "$work/before.law"
signatures Alice Bob > "$work/after.law"
"$law" review "$work/before.law" "$work/after.law" approved --share report
"$law" review "$work/before.law" "$work/after.law" approved --separate report
```

- `--share report` makes a substantive assumption. Both names refer to one fact. Here the verdicts agree for either value.
- `--separate report` leaves the second answer free. It renames the finding to `?after.report` throughout the second record, including complements, assumptions and alternatives. Here a witness sets one report to true and the other to false. This makes no probability assumption.

Repeat a choice for each disputed name. Both `distinguish` and `snapshot review` accept the same options. Choices for unused names, collisions with existing names and conflicting choices fail. A finding reached on both sides implicitly matches when its full set of signed aliases agrees, in any order. Changing even one declared alias requires a choice. Sharing cannot override incompatible types on a common field. A finding reached on only one side needs no choice. Laws with different units, different scales or a more complex correspondence need an explicit adapter.

The value after `--share` or `--separate` is always a name, even if it looks like an option. For a finding literally named `--json`, end the comparison with `--share --json` for text or `--share --json --json` for structured output. This works for `review`, `domains` and `distinguish`.

The [timing example](../examples/calendar/records/README.md) uses a relation between whole records. One assessment can match two filing dates. Moving one date to a different assessment can hide a change in the decision while preserving both coverage sets and the total number of pairs. Compare the actual matches before relying on an agreement claim.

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

## Comparing admission alone

Use `domains` when the question is which records the two books admit or which tuples each book can name. For the preceding example, run the following in the same shell.

```sh
"$law" domains "$work/full.law" "$work/limited.law" ok
"$law" snapshot domains "$work/full.law" "$work/limited.law" ok > "$work/domain.json"
node checks/snapshot.cjs "$work/domain.json" --propose > "$work/domain-alignment.json"
cat "$work/domain-alignment.json"
```

Inspect the two revisions and the proposed correspondence. After accepting that mapping, run `node checks/snapshot.cjs "$work/domain.json" "$work/domain-alignment.json"`. It finds one shared record, one lost record and one shared tuple, `ok()`. The finding `x` appears only on the new side of this alignment because only the new assumption depends on it. A complete review uses `x` on both sides.

Both books still pass whole-book validation, including missing references, units and illegal cycles. The engine links the admission test without any outcome roots. A clause about 17 uncertain observations can exceed the reference limit on `review` even when the domain difference depends on one bit. The [regression](../checks/test-domains.cjs) includes such a clause inside `across`. Admission itself still has a 16-parameter joint bound. A contradiction on either side is an error.

`domains --json` carries `coverage: "admission"`, the relation, the two domains, their intersection and differences, `alignment` and three lists of tuples, `removed`, `added` and `commonTuples`. Each nonempty difference includes settings and both replayed admission decisions, `beforeAdmitted` and `afterAdmitted`. An empty difference has a null witness. There is no `results` field. Two books with opposite verdicts can have the same admission report. Use `review` for verdicts or grounds.

A saved `domains` query also includes `roster` on each side, an ordered list of carriers, one per role. The nullary case has no roles and one tuple. The [checker](../checks/snapshot.cjs) reconstructs the product, verifies the lists and replays admission. It checks only the parameters read by the assumptions. A domain alignment cannot approve a complete review.

## Reading a review in another program

| Field in `review --json` | Interpretation |
| --- | --- |
| `alignment` | Reachable parameters for the whole requested relation, split into `shared`, `beforeOnly` and `afterOnly`. A fixed or irrelevant finding can disappear before this step. `findings` gives the signed aliases on both sides, the effective names and whether an explicit choice was made. |
| `beforeDomain`, `afterDomain`, `domain` | Each admissibility test and their intersection. |
| `lost`, `gained` | Records admitted only before, or only after. |
| `removed`, `added` | Tuple names absent from the new or original roster. |
| `results` | One row per common tuple. Read `before` and `after` on their respective domains. The `disagreement` tree is false outside the intersection. |
| `witness` | Settings for this tuple and replayed outcomes, or `null` if no common record separates the answers. |
| `grounds` | Changed direct applications with their own before, after and disagreement trees and replayed witness. |

Each tree is a Boolean or a typed parameter with `no` and `yes` branches. A review compares finite rosters under the supplied assumptions. Check the client's requirements separately with `verify` and the available decisions with `plan` or `reports`. A clause may satisfy its own contract and still leave the client without a permitted action.

See [Review.lean](../Law/Review.lean) for the comparison, [Output.lean](../Law/Output.lean) for the interchange format and [the kernel guide](kernel.md) for the proof boundary and enumeration limits.

## Saving and replaying a result

Use `snapshot` to retain a complete query for another reader. It accepts `ask`, `why`, `domains` and `review` with their usual query options. The example below uses the repository root and a temporary directory.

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

This gives one changed answer and three changed direct applications. A verdict-only consumer misses two of those applications at the bridge. A proposed correspondence carries no authority of its own. Supplying it is an explicit acceptance of identity by name. Each revision is a SHA-256 digest of a JSON array serialized with JavaScript `JSON.stringify`. Both versions start with the canonical source, interface and ordered library descriptions. Version 2 appends the typed declarations and the program, in that order. A `domains` request also appends the roster and marks the operation in the alignment. It pins those inputs, without certifying the judgment that the mapping is appropriate.

### Snapshot formats

Questions retain `law.snapshot/1`. Reviews and domain comparisons use `law.snapshot/2`. The [v1](../checks/fixtures/v1) and [v2](../checks/fixtures/v2) examples describe the same two revisions and yield the same answer and ground changes. Retain each with its own approved alignment. Rebuild a review from its assembly to obtain the stronger checks.

A v2 comparison saves each side's port declarations, witness types and original finding names. The program uses the effective names while the source keeps the originals. The proposal records finding choices and binds the programs and declarations as well as the source, interface and library descriptions. The [independent identity check](../checks/correspondence.cjs) compares these declarations, including the signed uses in the program. It cannot reconstruct library implementations, prove that the supplied declarations follow from the files or decide that two observations refer to the same event. Historical v1 replay checks the earlier role and program guarantees only.

The envelope carries `format`, `operation` and `status`. Success adds exactly `books` in command order and `result`. The checker rejects a success with a diagnostic or failure attached. Keep annotations outside the snapshot. A parameter entry names one input. A branch adds `yes` and `no`, while a witness setting adds `value`. Mixing these shapes is an error even when the resulting truth table would be unchanged. Each book has the canonical assembled `source` including evidence and assumptions, its `interface` including inferred units, `libraries` with bound concept identities and a focused version 1 `program`. Keep the snapshot private when the record is private. Flattening preserves executable meaning. Retain the original files separately for editorial attribution, translations, contract review and version lineage.

- An answer uses the [full question fields](books.md) including the projected domain, free parameters and options. A `why` also includes all direct applications before quantification.
- A `domains` report uses the [admission fields](#comparing-admission-alone) above.
- A complete `review` uses the fields above. Each changed ground has its own `witness` with the truth of the application. This can change when the enclosing tuple has a null witness.
- In a complete review `lostWitness` and `gainedWitness` are null exactly when their difference is empty. Each example records the settings, an object mapping every tuple on the admitting side to its Boolean outcome and null on the excluded side. A false value and exclusion have different meanings. The same fields are available as additive changes in ordinary `review --json`.
- A handled failure exits 1 and carries the reason in `status`, a structured `failure` and a human-readable `diagnostic`. No `result` is present. See [failure reports](#failure-reports). An open cell or uncovered subject can occur inside a successful result.

The [independent checker](../checks/snapshot.cjs) uses the [reader interpreter](../views/circuit.js) without invoking Lean. It checks program versions, register references, operator arities, integer weights, tuple roles, ground identities, witness bindings, option lists and decision branches before replay. It enumerates at most 16 bits in total for one saved question, counting both free and quantified inputs. For a review it follows the program backwards to identify the inputs of the two admission tests, then the inputs of each common tuple and its grounds on both sides. Each such group must fit the 16-bit bound. A report cannot hide a dependency by leaving it out of a decision tree.

The checker counts completions on the full aligned input roster, including independent inputs on other tuples. It writes counts beyond the safe JavaScript integer range as decimal strings in its summary. These are assignment counts for checking agreement. They do not measure likelihood. It checks admissibility, projections, every outcome and ground difference, and replays each witness. Disjoint domains and disjoint rosters get separate reports. The checker assumes the saved program came from the given source. It checks the report against that program and cannot authenticate a jointly replaced program and result. Use trusted local files. Incompatible changes to these meanings require a new format version. [Tests](../checks/test-snapshot.cjs) exercise both correct and corrupted examples.

The replay limit applies to the joint inputs of a tuple and its grounds in both editions. Two reduced answers can be identical while their applications read many distinct inputs. In that case ordinary review can succeed and snapshot export can report a limit. The [frozen v1 fixtures](../checks/fixtures/v1) preserve output from revision `75d2763` for a shared receipt finding, a changed clause name and a newly required receipt. Run `node checks/test-snapshot.cjs` to exercise both the historical files and live exports. Keep the historical files unchanged when updating the writer.

### Failure reports

`snapshot` and `verify --json` share a top-level `failure` object on exit 1. The snapshot also repeats the reason in `status`. Verification uses `status: "error"`. A property counterexample belongs to a completed verification, exits 2 and has its own per-property `failure`.

`reason` and `stage` identify the failure. `context` lists subjects from the outside in, for example the revision and tuple. Some failures have no subject. Read these fields directly. Translations and changes to the diagnostic have no effect on them.

| Reason | Meaning |
| --- | --- |
| `invalid` | Invalid arguments, unavailable input, malformed source, incompatible declarations or another validation failure |
| `inconsistent` | No record satisfies the assumptions |
| `limit` | `resource` exceeded its inclusive `bound`. `requested` gives the size that triggered the check. Sizes at or above 2⁵³ use decimal strings for exact interchange |
| `timeout` | The solver reported a timeout, with the configured allowance in `seconds` |
| `incomplete` | The solver supplied no conclusive response or omitted required evidence |
| `rejected` | A proposed witness, certificate or claimed coverage failed validation or replay |

For a 17-parameter scoped calculation a reader can receive the following failure even when the outer answer would use fewer bits.

```json
{"stage":"across","reason":"limit","context":["ok()"],"resource":"parameters","requested":17,"bound":16}
```

A [compact JSON limit](scale.md#exporting-a-result) also applies to successful payloads. A size failure may report a lower bound when a larger exact count is unnecessary.

Process failures, malformed global options before command selection and unreadable output can leave no report. Treat those as unfinished requests. The existence of an admitted record, the truth of a claim and the presence of missing evidence are separate questions.
