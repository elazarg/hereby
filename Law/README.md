# Inside the rule language

For the current bilingual interface, import `Law.Hebrew`. It includes the English reader, evaluator and both printers. [Book.lean](../Book.lean) is the command-line client. To build just its dependencies, run `lake build Law.Hebrew` from the repository root.

## Portable books

Import `Law.BookRun` to use the checker and evaluator without any locale or jurisdiction. `Law.Book.loadWith catalog text` reads the core format and returns a `Certified catalog` on success. The proof of recovery and injectivity fixes the catalog. You can pass an empty list for a standalone book or add your own interfaces without editing the project. See the [executable client](../trials/19/Portable.lean).

The [standard catalog](Library.lean) contains reusable contracts and optional policies. [Edition](Edition.lean) installs language adapters and regional declarations for the CLI. A vocabulary can give an action distinct forms for a duty and a completed act. Each imported form binds participant roles, takes the shared topic and maps to one action. Two different actions cannot claim the same sentence in one language. Use the explicit spelling for dated actions or other matters. These are controlled forms with a limited lexicon. They do not implement general inflection.

[Orders](Library/Orders.lean) takes a record of names for its roles, domains and predicates. The [Hebrew adapter](Locale/HE.lean) supplies names only. [Regional definitions](Library/IL.lean) identify institutions. A statute lists which ones count for its own purposes. Importing a literal identity requires the corresponding individual in the case domain.

## Follow a decision

Start with [the market rules](../trials/12/market.ruleset) and [two readings](../trials/12/market.evidence). The reservation transfers because each reading supports a ground. No particular ground survives both readings, so the deposit remains intact.

| Step | Implementation | What to look for |
|---|---|---|
| Read | [Hebrew](Hebrew.lean), [Projection](Projection.lean) | `Surface.read` detects the language. The English reader validates short or expanded calls. Quoted identifiers survive translation. |
| Bind | [Clauses](Clauses.lean), [Relations](Relations.lean) | `Call.bind` applies explicit substitutions. `Clause.lower` checks that the author names exactly the witnesses omitted from the result. |
| Check | [BookCore](BookCore.lean), [Layers](Layers.lean), [Anchors](Anchors.lean) | `Source.check` constructs a checked plan. Definitions can refer to earlier results. A helper only supplies a witness if every route supplies that role. |
| Assemble evidence | [Alternatives](Alternatives.lean), [Fields](Fields.lean), [Columns](Columns.lean) | Fixed facts are shared. Named readings or field choices provide alternatives. Missing findings can be treated as false only under an explicit completeness declaration. |
| Evaluate | [BookRun](BookRun.lean), [Relations](Relations.lean) | `Certified.run` keeps each matching clause and its bindings. A single result can have several supporting matches. |
| Check a register | [Handoff](Handoff.lean), [Window](Window.lean), [Register](Register.lean) | The optional register separates observed events, certified absence and unsettled questions. See the [watch example](../trials/12/quay.ruleset). |
| Compare and settle | [Across](Across.lean), [Balance](Balance.lean) | A reading casts at most one vote per tuple. A deduction is taken once per listed trigger. |
| Present | [Hebrew](Hebrew.lean), [BookRun](BookRun.lean) | `Surface.print` produces a re-readable document. `Surface.explain` renders the decision trace for a person. Only the document has a checked inverse. |

## Compatibility

[Audit](Audit.lean) adds two independent queries to a certified book. `Certified.conflicts` groups direct oppositions by reading and typed action. `Planning.search` checks a product of hypothetical performance fields. [Compatibility](Compatibility.lean) certifies the finite explanations without depending on any legal vocabulary. See the [query contract and examples](../trials/21/RESULTS.md). Build `Law.AuditReport` for the complete CLI.

The [occurrence](Library/Occurrences.lean) and [priority](Library/Priority.lean) interfaces use ordinary rules. They preserve identity and select maximal candidates respectively. Neither assumes what counts as a legal conflict.

## Actions and articles

[Actions](Actions.lean) encode status and the presence of a target and time in a relational key. Arguments are actor, optional target, matter and optional time in that order. Names like `[may] appeal` are internal to the interpreter. Use the structured action spelling in findings, clauses and evidence. [Clauses](Clauses.lean) resolves the action arguments and lowers prior performance to an event test plus a time comparison.

The `articles` command prints the per-reading block with one condition per line. [Articles](Hebrew.lean) removes quotation marks only when the same boundaries can be recovered. The printer checks the inverse on the entire document. `expand` shows the bindings and `shorten` restores compact clauses. See the [worked example and limitations](../trials/16/RESULTS.md).

## Shared findings

Put imports at the start of `Findings`, before local declarations. For example, the English rendering of the [Gift Law](../examples/il/gift/gift.ruleset#L14) contains

```text
Findings
  import "ישראל — היועץ המשפטי לממשלה" using "דורש" as "אדם"
```

The [Israeli interface](Library/IL.lean) declares two fixed findings about a person. The import binds that person to the local claimant. A different law can bind the same person role to a reviewer. Each local role must belong to the domain declared by the interface. Omit the substitution when the names already agree.

[Resolution](Interfaces.lean) rejects unknown interfaces, incompatible roles and repeated bindings. [BookCore](BookCore.lean) rejects collisions between imported and local finding names. The document retains the import in both print forms. Expanded calls show the local arguments. The checked inverse assumes the same [edition](Edition.lean) on reading and printing.

To add an interface, declare its roles and exported findings in a library module, register it in the catalog and rebuild `Law.Hebrew`. Only explicitly imported findings enter scope. An interface can also supply per-reading rules. Evidence stays with the case. The office example assumes a single relevant time and capacity per case. Questions about changing officeholders or authority for a particular matter would require extra arguments.

## Executable imports

The [history module](Library/History.lean) stores ordinary clauses in `Interface.rules`. The loader validates them against their own declarations, binds role names and checks the composed program. The short and expanded documents retain the import. The trace includes the imported clauses that fired.

A client can supply an ordinary rule, a fulfillment result or another module’s derived definition for an unconstrained varying input. The [filing example](../examples/filing.book) uses

```text
  import "History — effect until ended" using "statement" as "record" using "filing" as "stop" providing "ends"
```

Here `ends` must be a result with the ordered roles `statement` and `filing`. The evidence cannot supply it directly. List multiple names separated by commas. The compiler inserts the imported clauses immediately after the last provider. Write consumers after that point. Imports without providers run before local definitions. Dependencies must be acyclic. Imported results and labels share the document namespace, so a second instance using the same result names is currently rejected.

For a negative history status, use the library's `inactive` result. See [trial 14](../trials/14/RESULTS.md) for the difference between incomplete evidence and an established ending.

## Calculations between clauses

The [share example](../examples/shares.ruleset) uses the same import and provider syntax. The [library catalog](Library.lean) pairs a contract with a Lean evaluator for calculations that need to carry quantities forward. A document can use one such calculation alongside ordinary imports.

1. The compiler checks the clauses through the last provider with the computed signatures out of scope. This prevents circular eligibility tests.
2. At runtime each reading supplies a record and a lookup for prior results. The [share evaluator](Library/Shares.lean) reads the complete opening roster, issued quantities and instruction table. It queries eligibility by instruction ID. It returns hits for executed and overdrawn instructions and closing holdings.
3. [BookRun](BookRun.lean) makes those tuples available to the remaining clauses. The compiler excludes computed signatures when checking incoming evidence. The local rules can use settlement results without allowing a caller to write them directly.

The evaluator is trusted Lean code. Adding a new calculation requires matching its output names and argument order to the declared signatures. The [trial report](../trials/15/RESULTS.md) separates the conservation proof from the integration tests.

## Extending the language

For a change in wording, start with the phrase table and report vocabulary in [Hebrew.lean](Hebrew.lean). For a new condition, check parsing, role binding, witness origins and evaluation together. Add a case that distinguishes the change from an existing rule, and test the printed forms with [Surface.lean](../trials/13/Surface.lean).

The original [Law.lean](../Law.lean) entry point, `lake exe law` and `lake test` cover the first prototype. Later modules also support [earlier experiments](../cli/README.md). See [how to preserve a replay](../history/README.md) before editing shared files.

## Experimental support semantics

[Support](Support.lean) checks finite derivations with explicit grounds. Its [testimony bridge](Support/Testimony.lean) compares competing procedures on the same reports. See the [worked comparison](../experiments/support/README.md) for replay and scope.
