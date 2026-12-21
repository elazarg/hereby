# Shared concepts

The [legal standard library](legal/README.md) collects definitions that different legal systems can share. Its bilingual example compares two standards of notice using one definition of duty performance.

A shared definition fixes a computation. The importing book specifies what its parameters mean locally. For instance, a strict majority is a comparison of counts. Whether abstainers count toward the electorate is a further question.

| Concept | What it fixes | What each book supplies |
| --- | --- | --- |
| [decision.majority@1](decision/majority.lib) | More than half the eligible voters favour the proposal | Voters, proposals, eligibility and affirmative votes |
| [decision.half@1](decision/half.lib) | At least half of a nonempty electorate favour the proposal | The same four bindings |
| [decision.two-thirds@1](decision/two-thirds.lib) | At least two thirds of a positive denominator, with one coherent tally per body | The bodies, affirmative totals and legally relevant denominators. The client checks quorum. |
| [decision.optional-two-thirds@1](decision/optional-two-thirds.lib) | The same calculation. A return can be absent, in which case the threshold question awaits a tally. | Supply both counts or neither. The client checks whether a vote was required. |
| [duty.performance@1](performance.lib) | An applicable duty is met exactly when the conduct conforms. An inapplicable duty has neither status. | Subject, obligation and conduct at a common review point |
| [duty.compatibility@1](../examples/duties/README.md) | Which acts meet all applicable duties, which duty excludes each candidate and whether a common act exists | One decision, duty identities, a shared roster of acts, applicability and what counts for each duty |
| [allocation.exact@1](quantity/README.md) | Exact shares within ranks, ceilings, and detection of positive shares missing from the roster | A single fund, ceilings, priority and candidate awards with compatible monetary units |
| [calendar.window@1](time/window.lib) | Two [civil period](../examples/calendar/README.md) comparisons with an included or excluded endpoint | A start and observation roster, a cutoff roster on the same axis and a calendar mapping starts to endpoints |
| [law.search@1](environment/README.md) | A qualifying version or a match beyond an incomplete register | The scope of each reference, its substantive test, coverage and external determinations |
| [law.counterpart@1](correspondence/README.md) | Whether a corresponding record in another book satisfies a question | Pair identities, tests, coverage of the roster and related answers about missing records |
| [form.writing@1](../examples/issues/writing/README.md) | Distinguish a written expression from a document containing it. Match the form to its requirement. | Applicability, content, medium, document recognition and which expression belongs to which record |
| [requirements.all@1](relations/requirements.lib) | All members of a nonempty required set acted on the same matter | The required roster and evidence for one mode of participation |
| [delivery.directed@1](relations/delivery.lib) | Dispatch and receipt by the addressee of the same item in the same event | Event identities, parties, items and evidence of dispatch, direction and receipt |
| [conduct.directed@1](relations/conduct.lib) | An act for the subject with a matching actor and recipient, exactly at or by a time | The permitted pairs for each subject, dated acts and the choice of cutoff |
| [conduct.attribution@1](relations/attribution.lib) | Occurrence, personal action and credit through a matching act | Which acts qualify, their distinguishing details and whom each counts for |
| [possession.snapshot@1](relations/possession.lib) | Holding with entitlement and holding as owner with title, at one identified observation | The holder, item and time for each review, and separate evidence of all four conditions |
| [time.transition@1](time/transition.lib) | Before or on/after a unique cutoff, with a separate identification test | One observation and transition per subject on the same numeric scale |
| [order.strict@1](order.lib) | Strict ascending order on a numeric scale | The scale, the timestamps and the choice of events |
| [order.neighbours@1](time/neighbours.lib) | First, last, strictly preceding and strictly following selected points | A numeric roster and a selection predicate, including any calendar or qualifying-event rules |
| [evidence.admitted@1](evidence.lib) | Support, opposition and disagreement among admitted sources | Sources, issues, admissibility and positions on each issue |
| [example.unopposed@1](../examples/parts/unopposed.lib) | A finding requires unopposed support | The evidence for and against a claim |
| [example.any-support@1](../examples/parts/any-support.lib) | Any support suffices for a finding | The same evidence interface |

The last two are illustrative policies. The author of a book selects one. They share a [contract](../examples/parts/finding.contract) and have distinct identities because they decide contested cases differently.

The [relation examples](../examples/relations/README.md) exercise participation, delivery, possession and time on open and closed records. The [role key generator](authoring/README.md) helps draft explicit evidence joins and tests of shared identity. It runs before the book is checked. Its output uses ordinary Law declarations, assumptions and clauses.

## Inspect a use

Run `lake build` in the repository root. Then try the [council and trustee examples](../examples/decision/README.md).

```sh
law=.lake/build/bin/law
d=examples/decision
"$law" concepts "$d/council.parts" "$d/trustees.parts"
"$law" trace "$d/council.parts" vote.passed
"$law" distinguish "$d/council.parts" "$d/participants.parts" 'vote.passed(park)'
"$law" verify "$d/council.parts"
```

Both books call the definition `vote.passed`. The council binds the voter to a member and computes eligibility with a rule. The trust binds the voter to a trustee and reads eligibility from a panel assignment. The council alternatives disagree about the park exactly when Bo abstains.

| Question | Check |
| --- | --- |
| Are two clients using the same definition? | `concepts A B` lists each identity, bindings, outputs and properties. Reusing an identity with different formal source fails. |
| Does the rule meet its own promises here? | `verify BOOK` runs all attached library and manifest contracts over this book's finite admissible records. |
| Are the results suitable for the client? | `verify BOOK CONTRACT` tests an independent requirement of the whole assembly. |
| Where do two policies change an outcome? | `distinguish A B 'target(...)'` compares that question across the two books. |
| Which records, results or reasons change? | [`review A B relation`](../docs/amendments.md) compares every tuple of the output. |

A contract can hold under both policies while their answers differ. Conversely, a correctly computed majority for every panel can still [authorize competing plans](../examples/decision/exclusive.contract). Verification uses the supplied evidence, assumptions and rosters. It gives no guarantee for arbitrary future rosters.

## Write a definition

A small descriptor references ordinary rule, contract and vocabulary files. All paths are relative to the declaring file.

```text
concept decision.majority@1
sorts Voter Proposal
rules majority.law
contract majority.contract
terms majority.terms
```

The identity and rules are required. Omit `sorts` for a definition with no type parameters. A contract and terms are optional. The [rules](decision/majority.law) explicitly declare every predicate they read. The body can use local definitions, recursion, witnesses, coverage, aggregates and questions across records. The rule library and its contract cannot supply evidence or impose assumptions.

A formal sort is a parameter. A domain defined with `type` inside the library belongs to that instance. A unit, point or kind annotation on a formal sort requires the client to supply that meaning. Units, categories and constant values retain their spelling across the boundary.

A library can distinguish a `Member` from a `Candidate` and still ask whether they are the same person. In `nominates(member,candidate) and member = candidate`, the call checks the two formal positions and equality compares their identities in the client. This works whether both sorts bind to `Person` or each binds to its own role over `Person`. Reversing the call in either the rule or its contract fails even if the client uses `Person` twice. Two unrelated domains with matching lists of names do not supply a common identity.

Arithmetic follows the same distinction. Two formal sorts can supply amounts to the same sum if their client units agree. Each call still requires the formal sort declared for that position.

Each `input` is a predicate parameter. Anonymous fields require the ordered types to match. Named fields also require the declared role names. A category on a parameter requires the same category from its provider. The default input can bind to either an input or a definition. An explicit `closed` or `open` in the template requires that particular input policy. A contract may refer to these parameters directly. A signature declared separately in the contract requires an exact match.

## Bind it in a manifest

```text
book council.law
interpretation entitled.law
record ballots.law
use ../../library/decision/majority.lib as vote expect decision.majority@1
bind vote.Voter Member
bind vote.Proposal Motion
bind vote.eligible electorate
bind vote.favours aye
terms council.terms
terms electorate.terms
```

Each parameter needs one explicit binding, even when the spellings coincide. A binding can name a client declaration or the output of another instance. In the [survival example](../examples/parts/survival.parts), `bind proof.supported evidence.supported` passes a result of the evidence library into the chosen proof standard. Manifest order does not select a provider.

The alias belongs to the importing book. It qualifies local domains, outputs and labels. Reusing a template twice under different aliases gives independent labels, so `--without 'vote.Strict majority'` disables that instance alone. Clients can mention qualified names in rules, queries and contracts. A matching `supply` can connect an existing named input to an imported definition. All rules ultimately enter the same type checker, grounding and dependency schedule. Binding a parameter cannot make an invalid cycle executable.

The optional `expect` checks the declared identity when loading a file. Change the version when changing the formal definition or its promises. Within an assembly and across the books passed to `concepts`, the checker compares the formal parameters, parsed rules and contracts of identical IDs before substitution. It ignores paths, comments and wording. Even a renamed clause can change a repeal question, so it counts as a change here. This check is local to the compared files. There is no global registry, authenticity check or proof of equivalence of differently written rules. Keep the sources under version control.

### Match different field names and orders

Use named fields whenever direction matters. For older libraries, `law concepts`
points out any two anonymous fields that have the same type in the client.
For example, `law concepts examples/relations/returns/desk.parts` shows

```text
check positions in performed → returned (Person) · 1 Actor → actor, 3 Recipient → recipient
```

These are positions in the actual provider, counting any leading context.
If they read `1 Actor → recipient, 3 Recipient → actor`, the types would
still match. The [desk contract](../examples/relations/returns/desk.contract)
checks specific handovers against the local record.

The [filing book](../examples/relations/attribution/filing.parts) lists
the file first. The library lists the actor first. The local author can
specify exactly how the two signatures correspond.

```text
bind credit.act filed fields matter:file actor:filer detail:attempt
bind credit.counts_for represents fields party:applicant matter:file actor:filer detail:attempt
```

Write each pair as `formal:local` in **the provider's order**. This
turns the call `act(a,m,d)` into `filed(m,a,d)`. Check the result with
`source`. The mapping is also visible in `concepts` and
`structure BOOK --origins`. Omitting `fields` retains the original check
on position, sort and any declared name.

Both signatures must be fully named for a mapping. Use every field once.
Categories, modes and sorts still have to agree. A map affects every
occurrence of that input in the rules and contract, including guards and
aggregates. Context keys are added separately at the front. Supply the
wording in the importing book as for a contextual use. If a field must
be fixed, dropped or computed, define that transformation as a local rule.

The [direction test](../examples/relations/attribution/open.contract)
checks a promise the type checker cannot make. Applicant and filer may
both be people, so even a complete, well-typed correspondence can give
the wrong person credit. Make at least one case distinguish those roles.

## Carry the context through a shared definition

The [two hearings](../examples/contexts/hearings.parts) use the same duty assessment as [lost property](../examples/parts/lost.parts). In a hearing, each obligation concerns one statement. Each assessment must also stay in its own hearing.

```text
use ../../library/performance.lib as court expect duty.performance@1 within hearing:Hearing
bind court.Subject Statement
bind court.required instruct
bind court.conforms proper_response
```

Append `within role:Type ...` after the optional identity. By default the key prefixes all input ports, outputs and properties of this instance, including calls made directly by its contract. Supply matching named roles on the client predicates. The template identity stays the same. Use `concepts` to see the bindings and output signatures and `verify` to check each context. A use without `within` keeps its original signatures.

For a mix of shared and varying inputs, list formal ports after `sharing` or `varying`. The [handover client](../examples/duties/handover.parts) uses `within item:Item varying required`. It binds `required` to `due(item,duty)` and `conforms` to `delivers(duty,act)`. The same instance could say `sharing conforms`. The two spellings make different choices about future ports. An [optional list of entry points](../docs/definitions.md#can-another-rule-ask-the-wrong-question) can restrict which contextual answers other parts use.

Two formal inputs can use one provider. They must agree on whether the key is present. The checker still compares the provider against each port. Identical contract signatures arising from that binding count once. A duplicate declaration in the original contract remains an error.

When a key adds roles, supply the full phrases in the importing book's vocabulary. The compiler skips the original template vocabulary for that use because the old argument slots have moved. The hearing example also supplies [short forms](../views/brief-hearings) licensed by the heading.

## Read and translate

```sh
"$law" publish "$d/council.parts" he @ > council.he
"$law" --prose he "@$d/council.parts" source council.he
```

The first `@` selects the dictionaries from this manifest and its libraries. The second command specifies which manifest holds the dictionaries for reading the page. The library table uses formal names. The compiler translates its keys and type references with the same bindings as the rules. The client can supply the wording of local inputs. Only publication needs the dictionaries.

An edition still needs unambiguous phrases and a single sort per local role spelling in its vocabulary. Two imports with indistinguishable wording can be evaluated together. To publish them, supply an explicit combined vocabulary with distinct phrases in place of `@`. The published source is a flattened book. Retain the manifest and descriptors for identity and verification after editing.
