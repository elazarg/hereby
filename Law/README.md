# Inside the rule language

For the current bilingual interface, import `Law.Hebrew`. It includes the English reader, evaluator and both printers. [Book.lean](../Book.lean) is the command-line client. To build just its dependencies, run `lake build Law.Hebrew` from the repository root.

## Follow a decision

Start with [the market rules](../trials/12/market.ruleset) and [two readings](../trials/12/market.evidence). The reservation transfers because each reading supports a ground. No particular ground survives both readings, so the deposit remains intact.

| Step | Implementation | What to look for |
|---|---|---|
| Read | [Hebrew](Hebrew.lean), [Projection](Projection.lean) | `Surface.read` detects the language. The English reader validates short or expanded calls. Quoted identifiers survive translation. |
| Bind | [Clauses](Clauses.lean), [Relations](Relations.lean) | `Call.bind` applies explicit substitutions. `Clause.lower` checks that the author names exactly the witnesses omitted from the result. |
| Check | [Book](Book.lean), [Layers](Layers.lean), [Anchors](Anchors.lean) | `Source.check` constructs a checked plan. Definitions can refer to earlier results. A helper only supplies a witness if every route supplies that role. |
| Assemble evidence | [Alternatives](Alternatives.lean), [Fields](Fields.lean), [Columns](Columns.lean) | Fixed facts are shared. Named readings or field choices provide alternatives. Missing findings can be treated as false only under an explicit completeness declaration. |
| Evaluate | [BookRun](BookRun.lean), [Relations](Relations.lean) | `Checked.run` keeps each matching clause and its bindings. A single result can have several supporting matches. |
| Check a register | [Handoff](Handoff.lean), [Window](Window.lean), [Register](Register.lean) | The optional register separates observed events, certified absence and unsettled questions. See the [watch example](../trials/12/quay.ruleset). |
| Compare and settle | [Across](Across.lean), [Balance](Balance.lean) | A reading casts at most one vote per tuple. A deduction is taken once per listed trigger. |
| Present | [Hebrew](Hebrew.lean), [BookRun](BookRun.lean) | `Surface.print` produces a re-readable document. `Surface.explain` renders the decision trace for a person. Only the document has a checked inverse. |

## Shared findings

Put imports at the start of `Findings`, before local declarations. For example, the English rendering of the [Gift Law](../examples/il/gift/gift.ruleset#L14) contains

```text
Findings
  import "ישראל — היועץ המשפטי לממשלה" using "דורש" as "אדם"
```

The [Israeli interface](Library/IL.lean) declares two fixed findings about a person. The import binds that person to the local claimant. A different law can bind the same person role to a reviewer. Each local role must belong to the domain declared by the interface. Omit the substitution when the names already agree.

[Resolution](Interfaces.lean) rejects unknown interfaces, incompatible roles and repeated bindings. [Book](Book.lean) rejects collisions between imported and local finding names. The document retains the import in both print forms. Expanded calls show the local arguments. The checked inverse assumes the same [catalog](Library.lean) on reading and printing.

To add an interface, declare its roles and exported findings in a library module, register it in the catalog and rebuild `Law.Hebrew`. Only explicitly imported findings enter scope. Imports currently share signatures. They supply no evidence or executable rules. The office example assumes a single relevant time and capacity per case. Questions about changing officeholders or authority for a particular matter would require extra arguments.

## Extending the language

For a change in wording, start with the phrase table and report vocabulary in [Hebrew.lean](Hebrew.lean). For a new condition, check parsing, role binding, witness origins and evaluation together. Add a case that distinguishes the change from an existing rule, and test the printed forms with [Surface.lean](../trials/13/Surface.lean).

The original [Law.lean](../Law.lean) entry point, `lake exe law` and `lake test` cover the first prototype. Later modules also support [earlier experiments](../cli/README.md). See [how to preserve a replay](../history/README.md) before editing shared files.
