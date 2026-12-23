# From rules to readable law

A reader should be able to read an ordinary provision, point at “the finder”
and find out exactly which person is meant. They should also be able to ask
whether someone else could do the same thing with the same effect. The
printed sentence and the answer must come from the same formalization.

The target is **automatic composition with a reviewed vocabulary**. The
lawyer supplies the distinctions that matter. A translator supplies words
and their uses. The system builds the provisions, including new combinations
neither person wrote. Open in the book's own language. Offer translations,
a more explicit reading and the cited source separately.

[One rule, several languages](reading-design.md) describes a planner
that the example reader and the register can share. It follows the sender of an
item through two books, explains which choices belong in the vocabulary
and sets out the checks for adopting a new construction.

Keep language-specific choices in a vocabulary that travels with the book.
The same rules should run if we remove every translation, including the
one in the book's original language.

## A target for a whole provision

Take the [fictional driving rule](../examples/reading/drive.law). Here is the
part that matters for reading, omitting the example record.

```text
type Person = Ari, Bo
type Vehicle = Bus
input owns(owner:Person, vehicle:Vehicle) open
input registered(vehicle:Vehicle) open
input exempt(vehicle:Vehicle) open

define may_drive(p:Person, v:Vehicle)
  under "Use" if owns(p,v) and (registered(v) or exempt(v))
category may_drive = Permission
```

Open **#drive** with compact wording. The reader generates these sentences
from the same rule, [checked phrases](../views/drive) and
[word forms](../views/drive.forms.json).

> A person may drive a vehicle they own if it is registered or exempt
> from registration.

> אדם רשאי לנהוג ברכב שבבעלותו אם הרכב רשום או פטור מרישום.

“They own” attaches the ownership test to the
vehicle. “It” picks up the same vehicle in English. Repeating הרכב in
Hebrew keeps the two alternatives clear. Ownership is required in both.
Use **Explain** on “שבבעלותו” to see both roles, or on “אדם” to follow the
person into the phrase. Disable shortening to see the separate tests.

Someone has to tell the vocabulary that `exempt` means exempt **from
registration**. Its type only tells us it applies to a vehicle. If the
book has to distinguish exemptions from different requirements, add the
requirement to the model and test it in the rule.

Compare **#drive/wider**. The [other edition](../examples/reading/wider.law)
removes just the grouping parentheses around the disjunction. Run

```sh
.lake/build/bin/law distinguish examples/reading/drive.law examples/reading/wider.law 'may_drive(Ari,Bus)'
```

The answers disagree exactly when the bus is exempt and Ari does not own
it. Give that case to someone reading the sentence. A wrong answer can
expose a misleading attachment even when the software accounts for every
word. This is also a way to design reading tests while building the grammar.

## What to annotate

Consider this occurrence from the [lost property example](../cases/il-lost/premises.law).

```text
input delivery_request(requester:Person,item:Item,addressee:Person) closed
…
delivery_request(occupier,i,finder)
```

One possible reading is “The occupier requested that the finder hand over
the lost item.” In Hebrew, “בעל הרשות דרש מן המוצא למסור את האבידה.”
Both bind the requester to the occupier and the addressee to the finder.
Whether the finder complied is a separate question.

| Decision | Where it belongs |
| --- | --- |
| Which person asked which other person, about which item | Named fields in the law and actual arguments at this occurrence |
| Whether the requester must control the premises | The rule joining this occurrence to other conditions |
| Whether another law uses the same definition of a request | An explicit library binding or a comparison with stated assumptions |
| Which sense of “request” this relation expresses | An optional vocabulary entry attached to the declaration in this edition |
| Whether to use “requested that …” or “דרש מן … למסור …” | A construction in the chosen language with places for the three fields |
| When to say “the finder”, repeat a name or use a pronoun | The sentence planner, given the bindings already introduced and the language |
| How to show the link back to the request | The reader, using the occurrence and field identities |

**Name the participants in the rule.** If the
input were just `request(case)`, adding “the occupier” to the wording
would give the reader an individual the model cannot vary. Try the
[two-record test](formalization.md#choose-the-roles-before-choosing-the-wording)
before improving the sentence. Equally, a word like “or” in the name of
one assessment gives the model one answer. Two independently testable
alternatives need two expressions in the rule.

**Give the vocabulary only the choices the rule leaves open.** Types alone
cannot tell us whether `Person × Person` means kinship, representation
or a debt. Even a known event can be told in the active or passive voice.
The grammatical subject can differ from the actor. A good entry identifies
a sense and maps the relevant fields once. It carries no clause ordering,
scope, deadlines, exceptions or missing facts. A word such as “must” needs
a corresponding normative meaning in the model.

For example, the [depot](types.md#same-arguments-different-questions)
rules can apply to an item that was never lost. `in_scope(i)` and
`lost_property(i)` take the same argument and have different definitions.
A noun entry can license “the item is lost property”. The scope claim can
read “the rules apply to the item” or “the item is subject to the rules”.
Choosing between those sentences changes neither answer. A publisher
can leave an unfamiliar name quoted until a reviewer supplies a reading.

## What works today

- [Controlled publication](../views/README.md#name-the-participants) uses a
  shared grammar and language columns. An optional signature on a vocabulary
  row checks field names, order and sorts. `$(sender)` can supply a phrase
  and control [agreement](../views/typed). A [library](../library/order.terms)
  can bring its own row through a local renaming. Existing positional
  vocabulary still works. Evaluating a law needs none of these files.
- [Publication and recovery](../Law/Prose.lean) read the printed controlled
  page, including its declarations, and compare it with the book. This
  catches a lost condition. A printer and its inverse can also share a
  mistake. In the [kinship test](../Tests/Publication.lean), interchanging
  two `Person` fields and updating every call preserves the answers. The
  old positional vocabulary reverses parent and child and still reads back.
  A checked key catches the stale declaration. A reviewer must still check
  that the words assign parenthood to the intended field. The example
  collection now checks for this protection on every full predicate
  row that has repeated types, including direct negatives.
- The [example reader](../views/README.md#what-the-reader-can-shorten)
  can lay out a checked page as a provision, shorten some references and
  express some counts as majorities. These display changes keep links to
  the page. The recovery check covers the controlled text underneath.
- [Open fragments](../views/interface.md#read-a-fragment-without-a-case)
  can be read before there is a complete assembly or a roster of facts.
  The separate register reader under development constructs sentences
  from these trees. Its Hebrew adapter already tries relative clauses,
  lists, tables and inflected verbs. It expands the proposed layout back
  into a logical structure and checks it before displaying it. The check
  covers the layout. Parsing free Hebrew and checking types across missing
  parts of the book remain outside its scope.

## Where the effort pays off

One rehearsal used the latest included edition of each of 1,088 books in
the Israeli register. For each successfully planned definition, count each
call in its coverage and grounds once, excluding headings and assumptions.
Of 328,467 calls, 319,924 used identifier wording. For **301,976** of these
the predicate name and ordered sort names occurred in just one book, even
searching all declarations. Of the 229,174 local declarations reached by
identifier calls, 186,608 were called just once in these projections.
In 18,126 identifier calls the input had at least one unnamed position
whose type occurred more than once. These are candidates for
[participant review](../lawbooks/README.md#can-a-reader-tell-the-participants-apart).

These numbers measure opportunities for exact reuse by spelling. An
identifier can already be readable. Two differently named events might
use the same verb. Even a perfect spelling match can hide incompatible
definitions. The useful investment is a small collection of constructions
that accept new vocabulary, plus explicit links to shared concepts. Review
ambiguous roles before spending time on rare word forms.

A second pass over the same editions gave technical prefixes an explicit
scope in six books. If two names would collide, the reader can retain a
distinguishing section, as in חברה (סעיף 1) and חברה (סעיף 104). A formal
name remains available in the inspector. This shortened 29,314 declaration
names and qualified 884 more. Of the 328,467 calls, 291,073 still used a raw identifier and 31,533
used an abbreviated or qualified name. The remaining 5,861 used other
constructions. A shorter identifier still tells us very little about who
did what to whom. Count those two improvements separately.

### Ten random laws

How much of the [Gift Law example](https://formal-law.github.io/hereby/#gift)
transfers to an unprepared book? The register produced a checked layout
for all **974 definitions** in a random sample. Only **six** had a sentence
for the conclusion. The other 968 named it in quotation marks. A reader
could often follow the tests yet still have to look up what follows from
them.

The register reads open fragments. The example reader uses a different
path with a checked vocabulary and additional forms. For each book,
`structure` reproduced the published tree. Trying `inspect` directly
stopped at undeclared domains. Supplying small test rosters then exposed
missing predicate wording in all ten. This measures what reached the
register. The new constructions in the examples still need a transfer test
with the necessary lexical information.

The default text matched the shared Hebrew vocabulary alone in every
definition. Removing that vocabulary too changed 304 definitions. Of
3,036 predicate occurrences in conditions, 2,922 (96.2%) used the
identifier for wording. The other 114 included 111 classifications, two
negations and one verb. In the Citizenship book that verb produced
“אדם ב׳ חתם על ההצהרה” (person B signed the declaration). The sentence
identifies both the signer and the document using the shared vocabulary.
These counts describe how words were chosen. A name can be understandable
and a grammatical sentence can still be misleading.

| Book | Definitions | Identifier calls / all calls | One question raised by the reading |
| --- | ---: | ---: | --- |
| Families of fallen soldiers | 106 | 305 / 306 | §32א. Whose written instruction matters, the survivor's or the deceased's? |
| Deportation of family members | 9 | 24 / 24 | §2. Does the upper limit belong inside the citizen branch? |
| Work grant | 79 | 155 / 156 | §§18א–18לח. Can a range open its 38 references on demand? |
| Maintenance payments | 32 | 61 / 61 | §3. Which amount comes from the judgment and which from the regulations? |
| Provident funds | 191 | 630 / 635 | §51. Is the fraction in the name used in a calculation? |
| Citizenship | 95 | 406 / 441 | §4ב. Must the adopter and the person with the required status be the same person? |
| Administrative offences | 69 | 190 / 192 | §§2, 8. Does אדם ותיק mean a person and a file, or a veteran? |
| Cement Ordinance | 46 | 144 / 146 | §9. Does the owner face a fine or receive a payment? |
| Animal protection | 88 | 304 / 315 | §§9–10. Does a refusal concern the same animal, requester and event? |
| Police Ordinance | 259 | 703 / 760 | §21. Is the conclusion about a power, an exercise of it or its preservation? |

**Where the distinction lives.** In the maintenance example the two
branches compute a minimum. Swapping the amounts leaves every answer
unchanged, so testing the arithmetic cannot recover their legal roles.
In the adoption example the same person has to meet two conditions.
Moving the status to someone else changes the answer. The separate
finding about both adopters' consent has only the child as an argument.
There is no way to recover two signers from that finding. And the cement
example tests tonnage explicitly but leaves the direction of a monetary
consequence to the reader of a label.

None of the 1,919 inputs named its argument positions. In 219 inputs
the same type appeared at least twice. Start by naming confusable fields
and saying what the conclusion asserts. For existential phrasing, try
quantities early. Of 114 local variables in the sample, 71 were ages or
numbers. Each definition had a single ground. This draw gave no evidence
about the multi-ground captions in the [writing example](https://formal-law.github.io/hereby/#writing).

**Could the newer wording help?** We ran the first structural check in
[`assertionChain`](../views/introductions.mjs) separately on the same
trees. It is shared by two ways of introducing a participant or an event
in the example reader. Of 92 definitions with a local binding, 35 bound
variables only inside a condition. Another 46 failed the check on the
sequence of assertions, including 37 with comparisons. Just **11** passed
this first check. They still need lexical and reference checks. This
limit applies to those two constructions. The register already has its
own way to phrase some numerical tests.

**What a shorter sentence might assume.** In a separate probe of
Citizenship §13, the register's awkward “age has a value of at least
18” preserved a real distinction. We kept the two definitions for adult
and minor and supplied one person and two numbers, 17 and 18. We varied
the marriage finding both ways and each age finding independently over
yes, no and missing. All 36 answers came from `ask`.

| Age findings for an unmarried person | Adult | Minor |
| --- | --- | --- |
| Only 17 affirmed, 18 denied | No | Yes |
| Only 18 affirmed, 17 denied | Yes | No |
| Both affirmed | Yes | Yes |
| Both denied | No | No |
| Neither supplied | Awaiting age 18 | Awaiting age 17 |

The fragment places no uniqueness constraint on age. If the intended
input is one age at a particular time, make that contract explicit.
If the values are competing reports, preserve who reported each and
what has been established. A fluent singular noun cannot settle this.

**What list structure carries.** Flip one conjunction or disjunction
in the syntax tree and render again. In 129 of 2,615 edits, across 93
definitions in all ten books, the displayed list changed but the words
stayed identical. The comparison used the visible condition text in
Chromium with spaces normalized and list numbering and indentation
removed. All 384 swaps of distinct variables in same-type argument
positions and all 393 changes between strict and inclusive limits changed
the text. A change in wording alone says nothing about the answer.

Copying these 129 pairs into a plain text field in Chromium 159 lost
the distinction every time. Within each pair the pasted conditions
matched exactly, even with line breaks preserved. The nested list items
differed in both the clipboard's HTML and the browser's accessibility
tree. What a screen reader actually announces still needs testing.

In one replay (`il2223847`, §2) a branch required citizen status, at least seven
years and at most fifteen. In an experimental copy the last test became
an alternative to the first two. On a citizen record meeting the common
conditions, both versions accepted 15. At 16, `distinguish` returned
false before and true after, with the same admissible inputs. The upper
limit had moved up one list level. Test plain text and speech separately.
A linear reading needs to mark where each group ends.

**Reproduce the draw.** The register used journal `a2d6973`, host
`ae1dab0`, reader `ffbf7c6` and Hereby `2466c2a`. Rank the 1,088 book IDs
by the ascending SHA-256 digest of the seed text and ID, encoded as UTF-8
with a zero byte between fields. Use seed `e47166715528773fa8b02af8bf6cdc25`.
Take the first ten IDs and the last included edition of each. For close
reading append a zero byte and the exact definition name to the same
input, rank within each book and take the first three.

For each of these 30 definitions, read the Hebrew first, then check the
code and the linked transcription. Construct two small records to
exercise a distinction. Keep the definition and its dependencies, supply
the same finite rosters on both sides, set every input cell explicitly
and compare the parsed clauses with the original trees. The 60 reference
queries separated all 30 constructed pairs. The cases were chosen for
that purpose. Human comprehension and the accuracy of the legal
interpretations remain open. Keep these examples for regression tests
and use a fresh draw to evaluate changes prompted by them.

### A trial with one construction

We tried one construction in two languages, as in “The sender handed the
item to the recipient” and “המוסר מסר את החפץ לידי המקבל”. We supplied
the two mappings by hand and generated ordinary checked vocabulary rows.

| Declaration | Actor | Object | Recipient |
| --- | --- | --- | --- |
| [`delivered(sender, receiver, item)`](../examples/parts/responses.law) | sender | item | receiver |
| [`handover(item, sender, recipient)`](../cases/il-lost/parties.law) | sender | item | recipient |

Both books kept the same occurrences and links in both languages across
all eight styles. Trying the second vocabulary row on the
[custody example](../examples/challenges/keys.law) failed. Its `handover`
has a time instead of an item. More subtly, the same three fields could
describe a **proposed** handover. The author must still choose which
event is meant. The trial establishes a use for explicit field mappings.
It leaves the format of a reusable construction open.

## The next stages

These stages apply to existing Hereby books regardless of how future
books are written. The [drafting experiment](../experiments/drafting/README.md)
tests whether an author can choose constructions directly. Its decision
criteria and reasons for rejecting mandatory parts of speech are recorded
there. The experiment can end without changing this plan.

An initial comparison recovered the same nine Hebrew grounds from an
existing book and from a controlled draft. In a separate test a swapped
sender and recipient survived round trips through both the experimental
grammar and the existing controlled publisher. A separating case caught
it. Keep the checked vocabulary and test a reversal
of each pair of confusable roles. The trial gives us a reason to share
constructions between reading and editing. Whether an author makes fewer
mistakes with this notation remains open.

### 1. Agree on what each sentence has to preserve

Start with an event, a finding about a claim and a counted condition.
Run the same examples through controlled publication and the fragment
reader in Hebrew and English. Use the existing rule tree and occurrence
paths. Resolve each argument to a binder or typed value. Carry the
conclusion, category, coverage, alternative grounds, citations and source
of each declaration. Record which references still lack a definition.

Give both readers the same description of a provision before choosing
words or laying out a page. A printed word may span several
nodes, as in “majority”. A role may have no words of its own in a shortened
sentence. Store the links in both directions. Keep the assembly's library
identity and source positions alongside the rule when available.

For example, [`matching (district())`](../books/inquiry.law) asks the
same question in the current and alternative records. The controlled
page names the report once. Its [reader](../Law/Prose.lean) restores a
pair. The register reader can name both sides. Give each side an identity
even when a single phrase covers both. In the [grants example](../examples/properties/charter.law)
the two questions are `passed(p)` and `passed(q)`. Collapsing these would
lose the distinction between two applicants.

**Implemented.** The [occurrence index](../lawbooks/reading.mjs) supplies
these identities to both readers. The [projection check](../views/wording.mjs)
matches the controlled annotation of each argument with its binding. After
layout it restores a definition if a required occurrence disappears.
[Comparison tests](../checks/test-reading.mjs) include a claim, an event,
counts and the paired reports above. This checks the structural links.
It cannot tell whether a translator used the right word.

The two readers should agree on those identities for every common example,
including after renaming a library, permuting two fields and reusing a
variable name in disjoint scopes. Keep the check level visible. A parsed
fragment can support inspection while a checked assembly can support an
answer.

#### Disambiguating every word

The long-term goal is to let a reader point to **any word in context**
and tell which meaning the formalization uses. Today's links can identify
the test behind a phrase while leaving several of its words unexplained.

One candidate is a reference to a particular sense in a versioned
dictionary. A lemma alone would leave “charge” ambiguous between a fee
and an accusation. A multiword expression may share a sense, and a
single written word may combine a preposition, article and noun. For a
connective, show its scope. For “that conduct”, show which event it picks
up. Keep the link to the original wording where an alignment is known.

A definition in the law has its own scope and edition. It remains open
whether that definition is sufficient on its own or whether the reader
should also be able to see the ordinary sense it adopts or displaces.
Test both approaches on an ordinary word given a special meaning in just
one section. Keep unresolved senses visible. Choosing a dictionary entry
does not settle a disputed legal interpretation.

### 2. Share constructions and give books a small vocabulary

**First use.** The driving example adds two noun entries and one relative
form in each language. English licenses two adjectives under a shared
“is”. The subject in “they own” is the first argument of English “owns”
and the last argument of Hebrew “בבעלות”. The binder comes from the rule.
The [borrowing test](../checks/fixtures/reading) supplies a different
vocabulary for an event and an obligation with both field orders reversed.
It uses the same constructions. Neither book supplies a complete sentence.

Try three reusable forms first. A classification puts an individual in
a class. A relation connects two participants. An event supplies an actor,
an object and complements. In a language adapter, the event can specify
a verb, a subject field and prepositions for the other fields. The adapter
can use the same entry for a main clause, a negative and a relative clause.
Keep an explicit phrase for an idiom the grammar cannot yet build.

A book should be able to select an existing sense, supply a local term or
override an inherited reading for a particular edition. Record the choice
and its origin. A [versioned legal concept](../library/legal) can carry
defaults. Using the same word in two jurisdictions makes no claim of legal
equivalence. A new language supplies its own constructions directly from
the same roles. It need never translate through English.

An authoring tool could prefill the declaration and suggest a sense from
names and nearby uses. Show the proposal in several real calls and in a
case with two participants exchanged. Accepting it should save the small
reusable choice, leaving sentence composition automatic.

Test on a new book by adding only lexical data. Count the entries, special
cases and minutes needed. Keep a proposed annotation only when it prevents
a documented mistake or saves repeated work on unseen material.

### 3. Compose the whole provision

**First use.** A [sentence plan](../views/provision.mjs) puts a restriction
on the object of a two-participant permission or duty. The remaining tests
share a subject. Reconstruct both gaps of the relative and the subject of
each test, then compare the result with the original ground. Only then
choose the [forms for the language](../views/realization.mjs). A disjunction
outside the ownership condition fails this test. The two alternatives stay
separate. The [tests](../checks/test-provisions.mjs) also try changing
the controller, category, subject, connective and label. This is a check
on the construction. The displayed sentence is not parsed back.

Plan the conclusion and the conditions together. A definition, a duty,
a permission and a finding about another claim need different openings.
Keep the scope of “unless”, “only if”, negation, alternatives, counts and
dates explicit. Use numbered lists for alternatives with separate grounds
and tables for repeated tests with different amounts.

A binder can introduce a participant in a relative clause. Moving an
ordinary conjunct into the position of an antecedent can change the law.
Require a structural expansion for each permitted rewrite. A statement
that evidence establishes a claim must preserve the distinction between
[mentioning and testing it](../views/README.md#mention-a-claim).

**One examiner or two.** The [inspection book](../examples/reading/inspection.law)
generates two conditions over the same four findings.

> An examiner who visited the site signed the report for the site.
>
> All of the following hold —
>
> * An examiner visited the site.
> * An examiner signed the report for the site.

The first requires a common participant. In the second, the same person
may do both things, but a visit by Ada and a signature by Bo suffice.
Both local variables are spelled `p`. The [planner](../views/subjects.mjs)
restores the subject to each predicate's declared field and the binder to
its own scope. It accepts a leading witness or one or two local existential
conditions. A change of scope or a competing subject leaves the explicit
wording available. This also distinguishes a return by the finder from
receipt by an owner in the [lost property example](../cases/il-lost/parties.law).

```sh
law contrast examples/reading/inspection.law 'grant(port)' 'rebate(port)'
```

Three answer pairs occur. Only the rebate can be due on its own. The
[independent encoding](../examples/challenges/scope.law) names the
intermediate steps and puts the signer in a different field. The
[replay](../checks/test-witness-scope.mjs) checks every setting against
that encoding. Whether readers infer the intended dependency remains a
separate test.

**Introducing an event with a verb.** In [§5(c)](https://formal-law.github.io/hereby/#gift?rule=רשאי_לחזור_בו)
the condition is roughly

```text
∃e. written(promise) ∧ disgraceful(recipient, e, …)
    ∧ (toward_donor(e, …) ∨ toward_family(e, …)) ∧ justifies(e, promise, …)
```

The writing test is independent of the incident. The first call that
uses the incident supplies the actor. The [planner](../views/introductions.mjs)
can introduce that incident in the verb and attach both directions to
it. The final test still needs a way to refer to the incident.

> המקבל התנהג בצורה מחפירה כלפי הנותן או כלפי בן משפחתו של הנותן, והתנהגות זו הצדיקה חזרה מההתחייבות.

The [vocabulary](../views/gift.forms.json) supplies the change from
“conduct was disgraceful” to “behaved disgracefully”. The rule supplies
the actor, the disjunction, its two alternatives and the later use of
the event. The recipient must have behaved disgracefully in the very
incident that justifies withdrawal. A conjunction of separate existence
claims could give a different answer. The [archery test](../checks/test-introductions.mjs)
exhibits the difference with two shots. Only one was legal, and only the
other was aimed at the circle. The player can satisfy the two tests
separately, but cannot score under the rule requiring one shot.

**Other witnesses.** The [filing vocabulary](../views/filing.forms.json)
supplies “a filing attempt” and “that attempt”. A positive clause can
introduce the attempt where it first fills an argument, even after a
preposition. Both the act and its attribution still have to refer to
that attempt. The same construction gives “הרשומה כוללת אמירה וכן
אמירה זו מבטאת בכתב…” in the [writing example](https://formal-law.github.io/hereby/#writing?rule=form.records).
Hebrew drops את before the indefinite object. Missing forms, competing
introductions or an unsupported scope leave the binding explicit.
Sharing a sort never requires different values.

**A condition as a caption.** In the [combined example](https://formal-law.github.io/hereby/#writing)
each ground restricts the provision, classifies a transaction and assigns
a form. In effect, `requires(k,x,v)` follows from `k=K ∧ C(x) ∧ v=V`.
The [reader](../views/classification.mjs) can put K in the caption and
state the requirement for members of C. The result under Gift Law §5(a)
is “התחייבות לתת מתנה בעתיד טעונה מסמך בכתב.” The waiver in §5(b)
is a different grammatical subject. Its name comes from the vocabulary
for that case. No rule asks the donor to waive a right.

The same construction assigns different prizes under the headings for
two rounds of a game. The eligibility of a construction depends on the
roles and the entire set of grounds. No wording comes from the sample
winner or from matching words in a quoted source. A source citation is
an independent editorial link. Two grounds can cite the same paragraph
even when neither contains a condition on a provision.

An indefinite noun must introduce the role used by later definite
references. The [lost-property vocabulary](../views/lost.forms.json)
pairs “a sender” with “the sender”. Its optional `subjectHead` permits
“a person handed the item to the recipient” when the verb takes that
person directly as its subject. If a later clause still calls them “the
sender”, the longer form introduces a sender. These are lexical choices
to review in each language. The renderer checks the binding and keeps
the underlying field available for inspection.

The [date construction](../views/phrasing.js) can put a single existential
inside a positive event as “at some time”. It requires a time point, a
single occurrence and a trailing time phrase in the chosen language.
Its field can come first in the predicate. Changing the event to an
assessment or using the time again disables that contraction. Inspect
[the ratification example](https://formal-law.github.io/hereby/#agency?rule=ratified)
to see the time and the clause that binds it.

In “A before B”, which occurrence of B is meant? If a pump failed on
days 1 and 3 and was serviced on day 2, service preceded *some* failure.
It did not precede the first failure. The short time comparison requires
an explicit assumption of at most one reference time per key. Its
comparison word links to that assumption. Without it, both times
remain in the text. The event test supplies existence in this clause.
Using a definite noun for a total function still requires exactly one.

### 4. Shorten only where a reader can follow

**Give the reference a target.** If the rule tests only the gift, the
printer cannot tell which promise the recipient relied on. Two promises
about the same gift can have different terms. The [document example](formalization.md#when-does-a-promise-need-its-own-identity)
gives each promise a role. The checked wording can then inherit the
item from the heading while retaining the promise and the person who
acted. The visible noun still denotes the same role when other fields
of the call are omitted.

**Keep the noun.** For a noun with a reviewed indefinite form and
`demonstrative: true`, the [planner](../views/identity.mjs) can point
back to the same role in the preceding positive call or, for one simple
guard, in the heading. The [language](../views/realization.mjs) supplies
“that undertaking”, “התחייבות זו” or “צו זה”. In Hebrew the first letter
of “התחייבות זו” belongs to the noun. A following contraction step must
keep that letter in “בהתחייבות זו”.

The planner needs named fields, a visible mention at each end, and a
unique candidate. Another role on the same underlying domain blocks
the change even if it has a different role type. Local binders, complex
negation and disjunction keep their existing wording. No record or
legal predicate name enters this decision. A literal competing noun
can veto the change. The author still has to review the vocabulary for
competing descriptions and inflections the reader cannot recognize.
The [notice and order tests](../checks/test-references.mjs) cover these
boundaries in all eight printer styles. Bare pronouns have a separate,
more restrictive license.

**First use.** Selecting a role can take the reader to a phrase carrying
its implicit occurrence. In the driving example, English can resume the
vehicle with “it”, while Hebrew repeats the noun. Other word orders, new
competitors and morphological agreement still need individual review.

**A name supplied by the rule.** In [lost property](../cases/il-lost/rules.law)
one ground restricts the authority to the police and tests whether the
finder notified that authority. Both occurrences can say “the police”.
The [binding check](../views/identity.mjs) establishes this from the
required equality. Picking the only authority that happens to be named
in a sample record would be unsound. The question about a different
authority still has to be expressible.

Track the live referents in each branch. An earlier mention can license
“it” when only one plausible antecedent remains. If two items compete,
repeat the distinguishing noun phrase. A single variable in a clause
does not imply a unique owner in the world. Introducing “the owner” from
a relation may require existence and uniqueness for this item and time.

Inflect after choosing the construction and the referring expressions.
Use the grammatical features of the noun actually printed. Morphological
tools can suggest forms for review. They cannot choose a legal sense,
tense or actor. Keep a complete path back from an omitted argument to its
antecedent and the unshortened text.

The [German handover trial](../experiments/drafting/README.md#the-same-person-in-a-different-case)
also needs a request from the field where the phrase occurs. A reference
to the same owner can be *diesem Eigentümer* after one choice of verb
and *diesen Eigentümer* after another.

**Test with a third language.** Run `node checks/test-provisions.mjs --show`
after `lake build law`. The [German adapter](../checks/fixtures/reading/german.mjs)
uses the same sentence plan as English and Hebrew. It produces, for example,

> Eine Person darf ein Fahrzeug führen, das ihr gehört, wenn es zugelassen
> oder von der Zulassung befreit ist.

The vehicle is the subject of *gehört*. The person appears as *ihr*
in the dative. The adapter checks competitors in the requested case,
since *er* and *es* would both become *ihm*. The borrowing example also
moves two pieces around a book in *hat das Buch ausgeliehen* to the end
of a relative in *das er ausgeliehen hat*. The [words](../checks/fixtures/reading/de.forms.json)
come from a small vocabulary shared across these two examples.
Only the controlled grammar has a German column in the publisher. The
adapter is a reading test. It provides neither a German interface nor
general morphology.

### 5. Test what people understand

The [reading sheets](../examples/reading/README.md) are ready for this
step in English and Hebrew. Each combines an identity question, an
exception and a presumption. The example selector looks for pairs where
one change matters. This catches weak tests such as a question about
signatures where every case already has a signature. Both the longer
and shorter readings keep the position of each list relative to the
binder. Mentions inside a claim about evidence stay together when a
long conjunction becomes a list.

Keep the editable controlled version on its existing recovery check.
Check a richer layout before printing and keep its annotations beside the
text. Require exact links for every stated or inherited role and logical
operator. An unavailable construction should leave an explicit reading.
A stale vocabulary contract should stop a controlled publication with a
diagnostic.

Then give independent readers unseen provisions without highlighting.
Ask them to decide paired cases that differ in one feature. Exchange
the requester and addressee, change one of two witnesses, move a date
onto the boundary, or keep the finding while changing the fact. Check
the expected distinction against the formal book. Compare the explicit
and natural versions for wrong answers, uncertainty and ease of reading.
Repeat with speakers of a third language before fixing a permanent
interchange format. The automated tests above leave this question open.

A fluent sentence that regularly produces the wrong answer blocks that
construction. A correct sentence that still sounds like code needs more
linguistic work. Both outcomes teach more than a count of replaced names.
