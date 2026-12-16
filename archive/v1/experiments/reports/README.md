# When should a report settle a question?

In [Passage](passage.book) Ira files a note saying the East gate is clear. The depth reading is two meters. Three are needed. Open reading 4 and compare the following questions.

| Question | Answer | Reason |
|---|---|---|
| `affirmation` | Supported | Ira is posted at East and note N1 is still on file. |
| `passage.conflicting evidence` | Supported | An admitted report supports passage and the measurement opposes it. |
| `available` and `unavailable` | Both outside scope | This policy requires unopposed evidence. |
| `priority.rejected` | Supported | The second policy uses reports only when a measurement is missing. |

In reading 5 Ira withdraws N1. Both policies now rule out passage. In reading 6 another scout tries to withdraw Ira's note. The conflict remains. In readings 7 and 8 the conclusion stays the same as one of two independent grounds disappears.

## Who decides what?

**The evaluator** knows how a value entered the record. A shared entry, a fact listed for one reading and a hypothetical field assignment have different origins. An omission counts as false only under declared completeness. An earliest selection can hide a recorded positive. The [inspection API](../../Law/Evidence.lean) preserves these distinctions, the contract behind a calculation and the grounds or missing coverage for a rule. The language has no privileged word for observation. `depth observed` is an input whose interpretation the book supplies.

**The [library](../../Law/Library/Evidence.lean)** offers two independent imports.

- `Evidence — attributed reports` relates a filing ID to one author and one question. Two authors may file different notes. A note can affirm, deny, do both or do neither. Only a filed, admitted and unwithdrawn note supplies a position. A sign without a filing contributes nothing. An explicit No for `affirms` supplies no denial. A withdrawal must match the ID and author.
- `Evidence — unopposed` accepts any pair of opposing relations. Exactly one side must have support for a decision. Silence and conflict leave both decisions uncovered, and conflict has its own positive test. The [availability contract](../../Law/Library/Promises.lean) uses the same definition over four roles. Clients can use either import alone.

**The book** decides who is admitted, which facts support each side, and what follows. Passage supplies the two policies to separate instances of the same import. The only difference in the report clauses is the measurement condition.

```text
  "passage.affirmation" for "gate"
    under "Clearance reported" if "affirmation"
    under "Clearance observed" if "deep enough"
  "priority.affirmation" for "gate"
    under "Trust measured clearance" if "deep enough"
    under "Fallback to reported clearance" if "affirmation" and not "measured"
```

The fictional [registry](registry.book) admits the assigned clerk and recognizes a retraction received by the review date. Silence means wait, disagreement calls for investigation, and only an unopposed refusal creates a duty to return an application. The review date controls retractions. Filings are supplied as a snapshot. Neither example authenticates a source, infers what it believes or verifies a reading against the world.

## Replay

From the repository root, try these questions individually. An incomplete answer in any reading gives exit status 2.

```sh
./lawbook inspect experiments/reports/passage.book '"available" for "East"'
./lawbook inspect experiments/reports/passage.book '"priority.rejected" for "East"'
./lawbook inspect experiments/reports/registry.book '"withdrawn" for "R2", "Jo"'
./lawbook inspect experiments/reports/choices.book '"sealed" for "chosen"'
```

Build the reader and run the comparison.

```sh
lake build Law.AuditReport Law.Explanation
lake env lean --run experiments/instances/Reader.lean reports.html \
  experiments/reports/passage.book experiments/reports/registry.book \
  experiments/reports/choices.book examples/shares.ruleset examples/shares.evidence
lake env lean --run experiments/reports/Check.lean
```

**Evidence for this reading** follows all successful ground applications. It merges repeated premises, visits cycles once and stops at absence, calculations and aggregates. Follow a result to see individual applications and contributing rows. This view can include redundant grounds. **Where the rule gets its evidence** includes every declared branch. In [Choices](choices.book), compare the three boxes in reading 1. A hypothetical choice, an explicit negative and a complete table's omission all permit opening.

[The comparison](Check.lean) enumerates two filings with four independent bits each (affirm, deny, author withdraws, other scout withdraws) and three measurement states (missing, shallow, sufficient). It checks the exact surviving witnesses and both decisions against independently computed expectations in all 768 readings. Giving measurements priority settles 224 previously disputed cases. For either measured depth, 112 of the 256 filing patterns contain a surviving opposing report. Without a measurement, both policies always agree.
