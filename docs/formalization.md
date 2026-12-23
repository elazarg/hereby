# Does the book mean what the reader thinks it means?

Start with **two records the reader expects to distinguish**, and one change that should leave the answer alone. Write the question, the expected result and the relevant passage before writing the rules. Run the examples against the assembled book. A name can suggest a connection between facts that no rule actually makes.

## Which answers can hold together?

When the owner gets the key back, did the finder return it? Was there a
duty? Did the finder meet it? Ask the [same book](../examples/parts/lost.parts)
all four questions together.

```sh
law=.lake/build/bin/law
"$law" contrast examples/parts/lost.parts \
  'owner_received(מפתח,שמעון)' 'finder_returned_to(מפתח,שמעון)' \
  'finder_duty(ראובן,מפתח)' 'finder.met(ראובן,מפתח)'
```

| Owner received | Finder returned | Duty applied | Finder met duty | One example |
| --- | --- | --- | --- | --- |
| Yes | No | Yes | No | Levi returned it. The low-value exception failed. |
| Yes | Yes | Yes | Yes | Reuven returned it. The exception failed. |
| Yes | No | No | No | Levi returned it. The exception held. |
| Yes | Yes | No | No | Reuven returned it. The exception held. |

This [reading](../cases/il-lost/REVIEW.md#who-got-it-back-and-who-returned-it)
tests the finder's own performance. The record fixes the finder and owner
and provides no police report about this key. Whether a third party can
discharge someone else's duty is a further question. The last two rows
would disappear if the example assumed the duty applied. The library also
answers **no** to `finder.unmet` in both rows.

The [attribution example](../examples/relations/README.md#who-acted-and-whose-duty-was-met)
adds a hypothetical appointment. It separates an event from its credit
to another party. A further rule decides whether that credit satisfies a
duty. Each distinction survives use as a premise in another rule.

Try three more comparisons.

```sh
"$law" contrast examples/typed/status.law 'involuntary_loss(Ring)' 'in_scope(Ring)' 'lost_property(Ring)'
"$law" contrast books/registry.law 'recorded(Ada,rent,first)' 'violation(Ada,rent,first)' 'release(rent,first)' 'live(rent,second)'
"$law" contrast books/mandate.law 'effective(Thu)' 'inactive(Thu)'
```

* The depot can lose control of an item outside its rules. A classification
  needs both the factual loss and applicability. Try removing the scope
  premise, then moving it into a coverage guard. Compare the rows in each
  version before deciding which question the client needs.
* The register can record a prohibited filing that takes effect. Removing
  the prohibition should change the answer about violation. Use
  `--without "Filing rule"` to check what happens to the release.
* The provider certifies neither Thursday answer. All four pairs are
  possible. On Wednesday one finding settles both questions and only the
  opposite pairs occur. Two independent `ask` results of “depends” would
  conceal that difference.

### Where to record a distinction

| What has to change? | Where it belongs |
| --- | --- |
| A caller can ask about a different person, date or occasion | An argument or an explicit key, shared across the relevant tests |
| Two answers can differ or come from different authorities | Separate questions and definitions. Include cases that separate them. |
| A client must reject the wrong kind of supplied answer | An interface requirement such as [a category](types.md#same-arguments-different-questions) |
| A conclusion must follow from another one | An independently checked contract over admitted records |
| Several books agree on the computation and its prerequisites | A [versioned concept](../library/legal/README.md) with local bindings |
| Only the sentence changes, such as using a noun instead of a verb | [Vocabulary and grammar](naturalization.md#what-to-annotate) in that language |

Agreement on this record alone cannot establish identity of meaning.
Try changing a default, reopening evidence or varying a provision.
A role in the institution can be created by a rule and used as a premise
later. Neither its position in the clause nor its part of speech specifies
what the institution does with it.

### Reading a contrast

`contrast BOOK QUESTION QUESTION ... [--vary LABEL] [--without LABEL] [--json]`
enumerates the distinct vectors of answers achievable on **one** admissible
record. Each column is a concrete output tuple, in argument order. A
missing combination is impossible under this assembly, its evidence and
the selected provision settings.
For a raw input, define a result that simply tests it, as `recorded`
does for `signed` in the register. Two interpretations can be separate
columns of one model. For a comparison across books use the
[reading catalogue](readings.md) or [amendment review](amendments.md).
The example for each vector is one complete choice of the relevant free
parameters. Other choices can give the same answers. For a repeated column
both entries must agree. An unconditional row can have an empty example.

The [reader](../views/README.md) shows each selected question once and
uses the current reading. For example, the sentencing page starts on the
completed-offence reading. Choose **Both readings** to compare that
table with a CLI query leaving the interpretation open. The reader can
shorten an example by omitting choices irrelevant to the whole row.

The JSON arrays `questions` and `parameters` name the columns of
`examples[].answers` and `examples[].values`, respectively. Preserve each
parameter's kind, including unresolved inputs and provider answers, and
the `vary` and `without` options. Replay by evaluating the original book
at those settings. Replacing a varying finding with a fact can change the
meaning of a rule over alternatives. Use `across` inside the book for
such questions. The combined support, including assumptions, must fit the
[reference enumeration limit](scale.md).

[Contrast.replay and Contrast.complete](../Law/Contrast.lean) establish
that after successful joint enumeration the selected examples reproduce
their columns on the linked model and include every attainable vector
with the other parameters fixed. This guarantee begins after linking.
The [command tests](../checks/test-cli.py) check the printed examples and
the full set of vectors against separate conditional answers on small books.

### When agreement leaves a question open

Consider a fictional register. Is Ada listed for the north parcel? Does
she own it? The answers always agree in each of the three books below.
Now ask whether she owns it in **every admissible alternative obtained
by varying just the finding behind that entry**. Keep every other finding
fixed. This question does not simulate a correction to the register.

| How the book explains agreement | When Ada is listed, does title hold across those alternatives? | Why? |
| --- | --- | --- |
| [One finding](../examples/relations/title/alias.law) supplies both cells | No | Changing the finding also changes ownership. |
| [An accurate register](../examples/relations/title/accurate.law) must agree with a separate finding of title | Yes | With title fixed, a contradictory entry is inadmissible. |
| [An operative rule](../examples/relations/title/constitutive.law) gives the entry legal effect | No | Removing the entry removes the rule's premise. Withdrawing the rule can also separate listing from title. |

```sh
law=.lake/build/bin/law
d=examples/relations/title
for book in alias accurate constitutive; do
  "$law" contrast "$d/$book.law" 'listed(Ada,north)' 'entitled(Ada,north)' 'robust(Ada,north)'
done
"$law" contrast "$d/constitutive.law" 'listed(Ada,north)' 'entitled(Ada,north)' --without 'Entry is title'
```

The first two columns alone cannot choose a formalization. Ask which
observation could be mistaken, which findings can vary separately and
which consequence could disappear if a provision were withdrawn. In a
game the same distinction arises between the score and its display.

## Choose the roles before choosing the wording

In a lawbook, read the neighboring provisions too. Ask which ones can change the authority of an actor, refer back to the same object or identify a different occurrence. A developer case with one example of each can hide every one of those dependencies.

1. **Record the event.** Identify its participants, object and occasion. If a later provision can distinguish two events with the same participants, give the occurrence its own identity or a sufficient key. Separate an attempted act from its effect.
2. **Use the same witness.** Bind an actor and time once where the law requires a single act. In the [signature rule](../examples/challenges/dispatch.law), a signature at tick 0 and custody at tick 1 cannot together authorize release. The signer must hold the key when signing.
3. **Derive shorter answers.** The signature log retains the parcel, actor and time. A provision concerned only with the effect can call `released(parcel)`. Keep the first relation available for other questions. Use [context](definitions.md#what-can-stay-implicit) for repeated keys and the vocabulary for shorter wording.
4. **Check isolation and intended interaction.** Put two parcels and two signers in the same record. Changing a signature on rice should leave the tea alone. Changing a shared determination of authority should reach every act in its time interval. Test a missing link and a misidentified person too.

The [custody log](../examples/challenges/signatures.law) records two attempts by Bo to transfer a key. He may acquire it between the two attempts. The [checks](../examples/challenges/check.py) use `forget` to find separate counterexamples to dropping the parcel, signer or time from a signature. Changing the rule to check custody only at tick zero still gives each release a signature. It fails the [stronger property](../examples/challenges/dispatch.contract) that the signer had authority at the time of signing.

For a draft with one row per case, the [role key generator](../library/authoring/README.md) can turn an explicit choice of roles into evidence tables and joins. Compare independent and shared keys, then move a positive observation to a different key. If the answer survives, check for another sufficient ground before deciding that the role was redundant. The [returns example](../examples/relations/README.md#returning-borrowed-equipment) retains the actor and recipient as a pair even when each can occur in several routes.

### Name the positions that can be exchanged

A reader looking at `returned(Person,Loan,Person,Day)` has to guess
who gave the item back. The [returns register](../examples/relations/returns/desk.law)
declares `returned(actor:Person,loan:Loan,recipient:Person,at:Day)`.
The call is still positional. Move the same person from actor to recipient
and check the legal result. Use distinct [role types](types.md#objects-and-positions)
when the book should reject an exchange during type checking.

In the [voting register](../cases/uk-subsidiary/tallies.law), the same
two fields appear on the input and on its replacement definition.
Supplying a definition must preserve the declared field names as well as
the ordered types. Keep each library's own port contract in mind before
adding a name to a published interface. The [input review](../lawbooks/README.md#can-a-reader-tell-the-participants-apart)
finds repeated sorts with missing field names and lists the corresponding
calls without inferring a sender from a verb.

When publishing, [tie the wording to that signature](../views/README.md#name-the-participants).
The wording for a field called `actor` can then follow the actor into a
different position in a later edition, once the new signature is reviewed.
Keep a case where the recipient acted instead. A grammatical sentence can
still report the wrong action.

## Keep the relation until the rule says how to aggregate it

Before drafting the sentence, write down the questions a later clause or
reader must be able to ask. Give each independently selectable participant,
event or time a role. Keep it in the result through the last join that
needs its identity. Use a local witness when the caller needs only existence.
An explanation can name that witness, but a caller of the shorter relation
does not acquire a binding for it.

Try splitting two acts between different people and between different
occasions for one person. Compare the result with a record where both acts
belong together. If a uniqueness assumption excludes the split, record
which key it constrains and test the assumption itself. Do not infer
uniqueness from a singular noun. See [the inspection challenge](../examples/challenges/scope.law).

The scope of `some` matters even when both tests use the same name.
Compare these two questions about the [inspection grant](../examples/challenges/scope.law).

```text
some p:Examiner (visited(x,p)) and some p:Examiner (signed(x,p))
some p:Examiner (visited(x,p) and signed(x,p))
```

A visit by Ada and a signature by Bo suffice for the first. Requiring
at most one visitor and at most one signer still permits this record.
An upper bound of one on the union of visitors and signers rules it
out. Use such a bound only if the source warrants excluding every split
record. If a split record is possible but should fail the grant test, use
the second question. The [witness review](../lawbooks/README.md#which-values-must-agree)
can trace a common bound or point out incompatible numeric conditions.
The [replay](../checks/test-witness-scope.mjs) compares these questions
with named helper rules on all sixteen possible records.

When the same person appears twice in a call, follow each position
into the called definition. For example, in `notified(x,x)` there is
one variable at the call and potentially two quite different jobs in the
definition. The [binding index](../lawbooks/README.md#where-does-a-variable-go)
also finds declared fields with no occurrences in a rule's conditions.
Check whether these express a deliberately uniform interface. A field in
a question can still matter to an outside provider. A role mentioned
only in vocabulary cannot vary independently in a record.

A singular noun like “the owner” need not identify a unique person. In the [lost-property example](../cases/il-lost/REVIEW.md), keep the relation between items and people in both directions. Test two owners of one item and one person with rights in two items. Also try two grounds for the same person's rights. Counting grounds would overstate the number of owners.

Ask who received the item and whose presumed abandonment is supported before deciding what either fact means for the whole item. Suppose one owner receives it and the other is presumed to have given it up. **Every owner satisfies one of the two tests** holds. **One test holds for every owner** fails. Name both questions and state what the book does with each. Specify what happens if the set is empty. With missing evidence, check which person and item the answer still depends on.

Try `law forget examples/parts/lost.parts finder.met title.person`. The reported pair agrees on which items have a title holder. It disagrees on whether the finder fulfilled the duty for the wallet. The answers about each finder and item are useful downstream once the [rules for deriving them](../cases/il-lost/parties.law) are explicit.

Try the [wallet interview](https://formal-law.github.io/hereby/#lost?interview=challenge) before reading the candidate definitions. After a match, decide one more case. If no candidate fits, save the answers and describe the missing distinction in the note. If several candidates agree, change the case menu. In this example adding a third owner separates a faulty tally from a panel vote. In [the trustee experiment](../experiments/populations/README.md) adding one more person can even *hide* an existing difference.

### Whose conduct answers the question?

If “the item was returned” is the only fact, a [return by a third party](../cases/il-lost/REVIEW.md#who-got-it-back-and-who-returned-it) looks just like a return by the finder. Keep `returned_to(sender,item,recipient)` visible. Bind the sender to the finder to test the finder's own conduct. Quantify over senders to test receipt. Whether a third party can discharge someone else's duty calls for its own legal rule. Hold the item and recipient fixed and change the sender. Receipt should stay constant while the answer about the finder’s act changes.

A description like “at the occupier’s request” can hide an identity test. Record who asked whom for what. In [§3](../cases/il-lost/premises.law), the requester must control the place where the item was found. Use that same person as the recipient in the resulting duty. Try `law forget examples/parts/lost.parts must_hand_to_occupier delivery_request.requester`. Without the requester, a demand by the owner looks identical to one by the occupier. Even two qualifying occupiers can differ in who asked and who received the item.

## When does a promise need its own identity?

If the donor promises the same scholarship to the same recipient twice,
the parties and item together cannot identify which promise the recipient
relied on. The same problem arises with repeated filings, notices and votes.
Give the occurrence an identifier when a later question needs to point to
that particular occurrence.

The [Gift Law example](../cases/il-gift/REVIEW.md) uses two kinds of
objects. In this English gloss, `p` identifies an undertaking by the
specified parties, `g` the item and `w` a document.

```text
requires_document(p,g) if promised_for_future(p,g)
documented(p) for w:Document if written(w) and records(w,p)
meets_form(p,g) if requires_document(p,g) and documented(p)
```

These are first-order relations. An undertaking can require a document
before anyone supplies one. A single document must pass both tests. The
same document can record two promises or contain a waiver concerning
just one. Whether the text records a particular promise is a finding in
this example. The rules never evaluate a quoted sentence as a predicate.

Try the [three records](../examples/contexts/documents.law). The recipient
relied on the first promise. Only the letter is written. There is no
waiver or independent ground under §5(c).

| What the record contains | A ground for withdrawing at least one promise |
| --- | --- |
| The letter records the first promise | No, the recipient relied on it |
| The letter records the second promise | Yes, the recipient relied only on the first |
| The audio attachment records the second promise | No, the writing test fails |

```sh
book=examples/contexts/documents.parts
.lake/build/bin/law forget "$book" רשאי_לחזור מעגן.ה
.lake/build/bin/law forget "$book" רשאי_לחזור מעגן.ס
```

Dropping the promise field makes the first two records look alike.
Dropping the document field merges the last two. Both changes lose
the answer even to the item-level question. That is a reason to keep
both fields in the book, even where the reader can say “that undertaking”.

### Does a written file make every statement in it written?

The example above treats each record as a unit with one mode of expression.
For a file containing a written promise and a voice message, keep a separate
identity for each expression. Attach form and content to the same expression.
Attach delivery to the document. Ask which *kind* of form a provision
requires independently of the existence of any particular document.

The [writing example](../examples/issues/writing/README.md) tests this
distinction against a waiver. The [file contract](../examples/issues/writing/file.contract)
checks when it is safe to keep just the two file-level answers. A second
question asks whether a single document meets two statutes' requirements.
A pair of yes answers to the separate questions loses that information.

## Expand the words shared by alternatives

In [Gift Law §5(c)](../cases/il-gift/SOURCE.md), “כלפי הנותן או כלפי בן־משפחתו” shares a description of the conduct. Read the phrase twice, once with each target.

The [small test book](../cases/il-gift/rules.law) isolates the **or**. The act `m` and the promise `p` have separate identities. The record keeper fixes one donor and one recipient and supplies the two target assessments directly.

```text
meets_form(p,g) and disgraceful(p,m)
  and (toward_donor(m) or toward_family_member(m))
  and justifies_withdrawal(p,m)
```

This checks that the conduct, target assessment and justification concern the same act. It **cannot** check who acted, who was affected or whose family that person belongs to. The [tests](../cases/il-gift/gift.cases) vary the assessments independently and keep evidence of two acts apart.

The [reader's gift example](https://formal-law.github.io/hereby/#gift) uses the [expanded book](../examples/contexts/gifts.parts). Its `within` declaration adds the donor and recipient to the promise and assessments. Its [target definitions](../examples/contexts/conduct.law) check the participants. With `d` the donor and `r` the recipient, the conduct ground amounts to

```text
meets_form(d,r,p,g) and disgraceful(d,r,p,m)
  and acted(r,m)
  and (directed(m,d) or some k:Person (directed(m,k) and family(k,d)))
  and justifies_withdrawal(d,r,p,m)
```

In the [record](../examples/contexts/ring.law) Ari promised Noa a scholarship twice. The assessment justifies withdrawal from the first promise. Noa acted toward Dan. The first question below identifies Dan as the relative. The second changes only the alleged actor to Bo.

```sh
book=examples/contexts/gifts.parts
.lake/build/bin/law why "$book" 'כלפי_בן_משפחה(Ari,Noa,ראשון)'
.lake/build/bin/law why "$book" 'כלפי_בן_משפחה(Ari,Bo,ראשון)'
```

The choice of key matters even here. All actors linked to `m` share all its targets. If Noa addressed Bo and Bo addressed Dan at the same meeting, use separate act IDs or record `directed(actor,meeting,target)`. With only the meeting as the join key, the rule would also attribute Bo's target to Noa. Shorten the wording only in the [projection](../views/README.md#reading-styles).

## When an institution has only one name

A fixed participant can be a named value. A participant chosen from the record can be a role of that same type. In the [lost-property example](../cases/il-lost/REVIEW.md#which-police-notice), the law names `@IsraelPolice`. The record can instead show that Levi notified the municipality. The difference would disappear if the recipient existed only in the name of a predicate.

Declare [the roster](../cases/il-lost/institutions.law) once in the assembly. A separate provision can use the same typed value and call [the same relation](../cases/il-lost/notices.law) for a demand. See [sale.parts](../cases/il-lost/sale.parts). The identity is shared within that assembly. Matching names in independently built books do not establish an identity between them. If statutes refer to different bodies, branches or officials, distinguish them in the roster and model any power to act for another separately.

Keep the subject of a notice distinct from its participants. Reporting a finding and giving advance notice of a proposed sale concern the same finder, item and institution. They can still differ. If repeated notices of one kind must be compared, include an event identifier or another sufficient key.

## Follow one notice

In the [lost-property excerpt](../cases/il-lost/SOURCE.md), consider a finder who took a watch, did not return it and did notify the police. The exception does not apply. Change only the assessment of promptness.

| Question | Prompt | Late | Undecided |
| --- | --- | --- | --- |
| Does the §2(a) duty apply? | Yes | Yes | Yes |
| Has the finder performed that duty? | Yes | No | Depends on promptness |
| Does §2(b) permit delivery to the police? | Yes | Yes | Yes |
| Does §2(b) require delivery? | If demanded | If demanded | If demanded |

These are expectations for the [selected reading](../cases/il-lost/rules.law). The first two questions once shared a single phrase in a dictionary. The only test was the exception. No change to the evidence about notice could have affected that answer.

The [assembly](../examples/parts/lost.parts) now asks three distinct questions.

1. **Applicability.** `finder_duty(f,i)` checks who found and took the item and tests the exception. A person can owe something they have yet to do.
2. **Content.** `qualifying_act(f,i)` tests `returned_to_owner(f,i) or (finder_reported(f,i,@IsraelPolice) and timely_notice(f,i,@IsraelPolice))`. The **same** notice triggers the delivery rules. A return needs no notice. A judgment of promptness cannot create a notice.
3. **Performance.** The [shared definition](../library/performance.law) checks both applicability and conduct for the same subject. When the exception applies, even a voluntary return leaves both `finder.met(f,i)` and `finder.unmet(f,i)` false.

The watch record varies the report recipient, promptness and demand independently. For the key, vary who returned it and whether the exception applies. For the wallet, vary joint title and each reading separately. Try the [guided example](https://formal-law.github.io/hereby/#lost?case=1), or run these after `lake build law`.

```sh
law=.lake/build/bin/law
book=examples/parts/lost.parts
"$law" trace "$book" finder.met
"$law" ask "$book" 'finder.met(לוי,שעון)'   # ?timely ∧ ?toPolice
"$law" ask "$book" 'must_hand_to_authority(לוי,שעון,IsraelPolice)'  # ?demanded ∧ ?toPolice
"$law" ask "$book" 'owner_received(מפתח,שמעון)'  # always
"$law" ask "$book" 'returned_to(לוי,מפתח,שמעון)' # ¬?returned
"$law" ask "$book" 'finder.met(ראובן,מפתח)'             # ¬?abandoned ∧ ?returned
"$law" ask "$book" 'finder.met(לוי,ארנק)'             # ¬?joint ∨ (¬?onePresumption ∧ ?oneReturn)
"$law" verify "$book"
"$law" ask "$book" 'sale_notice_condition(לוי,שעון)'  # ¬?demanded
"$law" forget "$book" must_hand_to_authority reported.recipient
"$law" verify "$book" cases/il-lost/finder.contract
```

**At review** is a deliberate limit. A negative performance answer says nothing by itself about expiry, excuse, violation, sanction or the discharge of another duty. Each taking has one original finder and can involve several owners. The timing assessment concerns the first report to the selected institution by that person. There is no invented number of hours. Sections 2(b) and 3 cover triggers and the effect of receipt. Following the duties through changes of finder would need parties and events over time.

**Before acting**, a different question is whether a single move can satisfy two demands. The [handover exercise](../examples/duties/README.md#one-watch-and-two-demands) states the extra timing and action assumptions explicitly. The [guide to the examples](semantics.md) lists what each book decides and which nearby questions still need further rules.

## Give each distinction a home

| Author's question | How to test it |
| --- | --- |
| What identifies one occurrence? | Try a second hearing, item, party, jurisdiction or time. Change one fact there. The first case should usually stay fixed. Carry the key through the rules with [context](definitions.md#what-can-stay-implicit) or add the missing role explicitly. |
| Can two questions about that occurrence have different answers? | Change one exception while holding the facts fixed. Check the result that must change and the one that must stay put. If a caller must always use a particular context, [declare it](definitions.md#can-another-rule-ask-the-wrong-question) and try a call with the wrong one. |
| Is a fact being recorded twice? | Try asserting only the dated event. Derive occurrence with a witness. If a date really can be unknown, represent possible dates or make the time-dependent result await evidence. Never rely on a sample record repeating a switch. |
| Is this the event, a report about it, or a finding that establishes it? | Hold the event fixed and change admission or the standard of proof. Test conflict and silence separately. The [survival example](../examples/parts/survival.parts) keeps actual order, proof and the legal result distinct. |
| Is an exception a negative result or an end to this book's authority? | Negate the result. If the book should still be silent, use a coverage guard. A missing observation in scope belongs to an open input. An incomplete mandatory record should fail validation. |
| Can the reader choose between acts? | For “A or B” test neither, each alone and both. For “A and B” test both partial responses. Separate actual conduct from the options available before acting. Use [planning](books.md) when one choice must work across several records. |
| What happens if a ground is struck? | Check the answer and the remaining grounds, including exceptions and fallback rules. Withdrawing the sole definition of compliant conduct leaves no recognized conduct. Removing a duty instead removes both performance statuses. State which amendment is intended. |
| Can the answer fall outside a finite type? | Try zero, a tie and a result missing from the roster. Require witnesses for measurements, check the unit, and test uniqueness or conservation independently. See [allocation](../cases/de-appropriation/allocation.contract). |
| Which questions are intentionally unresolved? | Record the assessment boundary and alternative readings. Check the space of admissible records independently so an assumption cannot remove a counterexample unnoticed. |

In [Rule 105](../cases/us-hearsay/SOURCE.md), the response requires **both** a restriction and an instruction. The [same library](../examples/contexts/hearings.parts) assesses that conjunction separately for each hearing and statement. A request in one hearing cannot trigger a duty in another. A response concerning testimony cannot satisfy a duty concerning the warning. The inputs judge whether each act had the proper scope. The example covers the purpose branch only.

## Review the words independently

In the reader, enable **Explain** and select the connective itself. In lost property, “or if” and “או אם” open the disjunction, including the promptness requirement on just the second branch. Select the notice to see its direct users. Follow the performance rule into the shared definitions. These links show possible calls in the rules. Use `why` for the grounds that actually apply to a tuple.

A phrase can stay atomic when the book receives a single judgment and every intended question is insensitive to its internal alternatives. In [land charges](../cases/uk-land-charges/rules.law), “money or money’s worth” is one supplied classification. The model cannot tell which form of consideration was given. Split it if a new question needs that distinction. A successful bilingual round trip preserves whatever the author encoded, including any mistaken boundary.

## Try an incorrect binding

The importer rejects a fact wired to a port that requires an obligation. Two different obligations about the same finder and item can still have exactly the same type once the destination is fixed. [The tests](../Tests/Composition.lean) deliberately connect the duty to deliver on demand to the conduct for §2(a). The library contract still passes. The [client contract](../cases/il-lost/finder.contract) fails because the finder can return the item with no police demand. This test uses the original inputs and public outcomes independently of the intermediate definitions.

For a new book, keep the passage and the chosen interpretation together, add separating examples to the [case suite](../cases/README.md), and write a client property where several clauses must agree. State which changes should break the property. Verification ranges over the admitted records and finite rosters of this assembly. The choice of questions and fidelity to the source remain review work.

### Challenge a completeness claim

For each consequential closed table, record who keeps it, the people or events covered, the period, the key for a row and why an unlisted entry means false. A roll listing every ballot can justify that inference. A file containing only notices someone chose to submit may leave other notices unknown.

1. Use [`audit`](books.md#inspecting-the-record) to locate unlisted rows that feed the conclusion or the assumptions.
2. Compare absence, explicit confirmation and an open answer. Try `reopen` on related rows together. In the gift example, neither omission changes the answer alone. Together they allow a timely rejection.
3. Record the changed domain, answer or ground and keep the distinguishing case. If the result stays fixed, state the question and the range tested. A different client might still need the lost distinction.

See the [input inventory](book-review.md#reproduce-the-input-inventory) and [worked examples](book-review.md#evidence-boundaries).

### Challenge a missing denominator

For a field intended to be reported, try two admissible completions of the same partial record. If they yield opposite answers, check what remains when the field is omitted. Assert both the key that would settle the question and the result it supplies. Repeat for each interpretation that uses a different denominator. An omission in a table declared complete has a different meaning, so choose the fields to test from the evidence policy.

The [repair vote](../examples/challenges/repairs.law) is four to one. With six present it reaches two thirds. With seven present it falls short. The members-present reading needs the roll for both quorum and the fraction. The members-voting reading needs it only for quorum. [Selecting one unknown turnout](../examples/challenges/roll.parts) excludes a simultaneous failure of both tests in this case. Leaving two independent provider answers open permits that combination. Ask whether the missing information is a shared fact or two separate judgments.

### Can the reader identify the ground?

Try a record for each consideration alone, both together and neither.
If the decision can rest on their combined weight even when neither would
suffice alone, replacing the assessment with a disjunction changes the rule.
Keep the assessment explicit and model its evidence separately if needed.

When either ground suffices, [the award challenge](../examples/challenges/grounds.law)
shows two ways to say so. One clause with an `or` and two labelled clauses
give the same decision. Only the second reports the successful alternatives
as separate clause labels. Even then, observing the decision alone may leave
the ground unknown. The [input review](../lawbooks/README.md#reviewing-distinctions-inside-inputs)
locates names worth investigating and the rules that use them.

### Individual uniqueness and joint identity

Suppose one examiner visits and one signs. Those two upper bounds still
allow Ada to visit and Bo to sign. A bound on the number of examiners
who *visit or sign* covers both acts together. It excludes that record.
This changes which records are admitted. Use it only when the domain
justifies that restriction. To allow separate work but deny a grant on
that basis, keep both people in the record and join on a single examiner
in the qualifying rule.

The [structural review](../lawbooks/README.md#which-values-must-agree)
identifies some places to ask this question. The [executable comparison](../checks/test-witness-scope.mjs)
checks the grant rule with no bounds, two independent bounds and one
joint bound. In the three versions, 16, 9 and 7 records are admitted.
The two policies disagree in 2, 2 and 0 of them respectively.
