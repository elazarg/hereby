# What should a legal term mean to the compiler?

A name can stand for an input, a definition, an imported rule, a role, a value or a source label. Quoting delimits the name. The checker uses its declaration and the position in which it occurs. It never infers a duty by reading the words inside a predicate name.

For each concept, ask **what change in the facts, the law or the question should make a difference?** Record two examples that distinguish the answers. Keep the arguments that identify that difference until the last rule that needs them. Then decide who supplies the answer.

## A test for hidden identity

Run `./lawbook run experiments/composition/awareness.book`. The [two readings](awareness.book) isolate an issue in the [penal example](../../examples/il/penal/penal.ruleset) near §20. This is a test of a proposed interpretation, not a determination of the legal standard.

One actor performs one act with two required circumstances P and Q. The actor is directly aware of Q and suspects P. Only the object of the avoided inquiry changes.

| Inquiry avoided about | Both summaries hold | Attributed awareness of P | All required circumstances covered |
|---|---|---|---|
| P | Yes | Yes | Yes |
| Q | Yes | No | No |

Both paths use the same facts. The first projects away the detail before joining. The second joins on person, act and detail, then checks for outstanding required details. The [trace](awareness.txt) retains the witnesses even when downstream rules cannot see them. Swapping a label for an evocative sentence cannot recover the lost link.

The original book assumes one assessment per case. Its author must settle whether the circumstances match before providing the aggregate findings. That can be a valid interface when a court already supplies that determination. It cannot answer a question about how the court got there. The experiment uses explicitly complete lists. With zero required details, the universal check succeeds for a performed act. An unknown list must not be supplied as an empty complete one.

## Where meaning belongs

| Test | Home | Example |
|---|---|---|
| Does it change how any expression binds, computes or can be checked? | Language | Shared variables, scope of negation, alternatives, comparison and units |
| Does the same inference hold when parties, jurisdiction and vocabulary change? | Reusable library | [Occurrence identity](../../Law/Library/Occurrences.lean), intervals, exercise of [power](../../Law/Library/Orders.lean) |
| Can a different legal system or effective date change the answer? | Explicitly selected jurisdiction and edition | Citizenship history, institutional identity, currency and indexed amounts |
| Can a different provision give the same concept a different effect? | Statute or local definition | Which date tests citizenship, what counts as awareness for this purpose, which cap applies |
| Does a record, witness or decision maker have to settle it? | Evidence or an attributed determination | What the person suspected, which fact the court found, whether a risk was unreasonable |
| Would a change of wording alone leave all the above unchanged? | Surface vocabulary | Inflection, synonyms and readable phrases bound to the same declaration |

These are decisions about individual operations. Citizenship can involve an external record, a reusable interval check, a jurisdictional status rule and a local choice of date. It need not have one global definition. Equally, two rules with similar wording may demand different operations. A reason for a decision, the cause of an event and the source of legal authority should have independent relations.

## Review a formalization

1. **State the question.** A decision about whether an act was authorized, a duty arose, a duty was fulfilled or an order took effect needs a different output. Use [action syntax](../../Law/Actions.lean) when the parties and status are known. Record an unresolved bearer explicitly when an impersonal duty leaves it open.
2. **Choose the smallest evidence boundary that supports that question.** A monetary amount above a ceiling can be a supplied determination or a comparison of two values. If changing the ceiling should recompute the outcome, retain the amount, unit, date and applicable schedule. Mark outside determinations and their sources.
3. **Try the current language first.** Distinct sufficient grounds already use multiple clauses. A phrase containing “or” needs decomposition when alternatives have different evidence, provenance or later consequences. A finding that a witness only established a disjunction must not be split into two asserted facts.
4. **Separate legal effect from evidence.** Attributed awareness should not become evidence of actual knowledge for a different provision. Revocation should use an identified instrument, an effective date and a scoped consequence. A source citation should identify an edition and provision independently of the call that invokes a rule.
5. **Make the distinctions visible.** Generate the reader from checked declarations and bindings. Show which parts were supplied, imported, calculated or derived, which arguments were shared or hidden, and which question remains external. A tooltip can expose a missing argument but cannot reconstruct it.

For a regression test, vary just one identity, date, unit, authority or ground while holding the others fixed. Also rename vocabulary while preserving bindings and check that the result is unchanged up to that renaming. Count which distinctions survive, alongside the number of sections or clauses exercised.
