# Shared legal concepts

Two jurisdictions can use the same test for performance of a duty and disagree on what counts as performance. Hereby's legal library gives the shared test an identity. Each book names the facts, relationships and local rules that supply its arguments.

This is a catalogue of versioned definitions in the [standard library](../README.md). Import the linked definitions directly. There is no second copy of their rules and no reserved legal vocabulary in the evaluator.

| Definition | Shared meaning | Still a local question |
| --- | --- | --- |
| [duty.performance@1](../performance.lib) | A duty is met when applicable and satisfied, unmet when applicable and unsatisfied. Neither status applies otherwise. | Who owes what to whom, when to assess it and which acts suffice |
| [conduct.attribution@1](../relations/attribution.lib) | A party gets credit only through an actual act with the same actor, matter and detail. The performer remains available. | What makes conduct count for someone and whether to use that credit for any particular duty |
| [duty.compatibility@1](../compatibility.lib) | One candidate act satisfies all applicable duties | Which acts are available and whether several steps count as one act |
| [evidence.admitted@1](../evidence.lib) | An admitted source supports or opposes a proposition, possibly both across sources | Admission, evidentiary weight and the inference from testimony to fact |
| [form.writing@1](writing.lib) | The relevant expression is in writing. A written document must also contain that same expression. | Which form is required, the content and attribution of an expression, and what qualifies as writing or a document |
| [possession.snapshot@1](../relations/possession.lib) | Separate tests for entitled holding and ownership with holding as owner | What establishes possession, entitlement or ownership |
| [law.search@1](../environment/search.lib) | Search versions within a specified legal environment | Which sources count, coverage, interpretation and the effect of a match |

The [filing and return examples](../../examples/relations/README.md#who-acted-and-whose-duty-was-met)
use both attribution and performance. Only the filing book uses the
attributed act to assess the duty. The return example asks about an
appointment separately and preserves the existing test of personal return.

The [writing example](../../examples/issues/writing/README.md) applies one definition to a gift, a waiver and a land transaction. A record can contain both a written promise and an oral waiver. A separate rule tests delivery of an instrument conferring an entitlement.

## A Hebrew import

In the [notice example](notice.parts) there is one notice per file and one review point. The local name of the instance is `חובה`. The client supplies a file type, a finding that notice is required and a test for conforming conduct.

```text
use ../performance.lib as חובה expect duty.performance@1
bind חובה.Subject תיק
bind חובה.required נדרש
bind חובה.conforms נשלח
```

The [bilingual dictionary](notice.terms) renders `חובה.met` as “חובת ההודעה מולאה” in context. The suffix `met` is still the library's output name. Today's alias names an instance. It does not rename individual outputs in formal expressions.

Compare the [second book](receipt.parts). Its only change is `bind חובה.conforms התקבל`. Both books use the same [record](notice.law). No receipt is recorded and the receipt register is declared closed. Dispatch for file א is unsettled. For file ב a notice was sent voluntarily.

| Question | Dispatch suffices | Receipt required |
| --- | --- | --- |
| Was the duty met for א? | Exactly when `?sent` | Never on this record |
| What does the Hebrew rule require? | נשלחה הודעה בעניין ‹התיק› | התקבלה הודעה בעניין ‹התיק› |
| Was the duty met or unmet for ב? | Neither | Neither |

Run from the repository root after `lake build law`.

```sh
law=.lake/build/bin/law
a=library/legal/notice.parts
b=library/legal/receipt.parts
"$law" concepts "$a" "$b" cases/il-lost/assessment.parts cases/us-hearsay/assessment.parts
"$law" publish "$a" he @
"$law" publish "$b" he @
"$law" review "$a" "$b" חובה.met
```

All four clients instantiate the same definition. The [finder](../../cases/il-lost/assessment.parts) adds a person key and evaluates each item. The [court](../../cases/us-hearsay/assessment.parts) evaluates each statement. There is no implied correspondence between an item and a statement. The two notice books, by contrast, share files and admissible records. Review can exhibit file א with `?sent=true` as a witness.

## When to reuse an identity

- **Translation** changes the displayed words or local names. Retain the identity, roles and definition. Inspect the full bindings even if the prose elides a role.
- **Specialization** binds a parameter to a local rule. Retain the imported identity and record the binding. Model additional parties, matters and review times explicitly when they can vary.
- **Different test** changes what follows from the same bound facts. Give that rule a distinct identity or revision. Keep any shared subtests as imports.
- **Comparison** states which people, events, units, times and evidence policies correspond. Compare the admissible domains as well as the result. When the correspondence is partial, report the unmatched cases.

`concepts` checks shared definitions and displays bindings. A library contract tests a client's finite assembly. Neither establishes that a modeller has chosen the right interpretation of a foreign term. A good contribution includes two independent uses, a case separating nearby meanings and a statement of which judgments the definition leaves open.
