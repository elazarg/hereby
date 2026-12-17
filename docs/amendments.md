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

Use `distinguish` for one tuple. It requires a common admissible record. When the domains are disjoint, `review` reports the domain change. No outcomes can be compared in that case.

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
| `grounds` | Changed direct applications with their own before, after and disagreement trees. |

Each tree is a Boolean or a typed parameter with `no` and `yes` branches. A review compares finite rosters under the supplied assumptions. Check the client's requirements separately with `verify` and the available decisions with `plan` or `reports`. A clause may satisfy its own contract and still leave the client without a permitted action.

See [Review.lean](../Law/Review.lean) for the comparison, [Output.lean](../Law/Output.lean) for the interchange format and [the kernel guide](kernel.md) for the proof boundary and enumeration limits.
