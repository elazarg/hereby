# One rule, several languages

**Design with a working trial.** The [shared planner](../experiments/planner/README.md)
carries out the steps below in English, Hebrew and German. Start with
[what the trial found](#what-the-trial-found), or see [examples and
comparisons](https://formal-law.github.io/hereby/sentences/).

Write the rule once. Name the participants in the
rule, choose the intended sense of each unfamiliar predicate once, and
let each language compose the provision. The reader should be able to
follow even an omitted subject back to its place in the rule.

The first target is a new book that reads well **without a new rendering
function or a hand-written version of any provision**. A new concept can
still cost a definition, a few words in each language and a test.

The proposal joins the example reader and the legislative register at
the [sentence planner](#one-planner-for-two-readers). Keep rule syntax
and evaluation unchanged. The [reading guide](naturalization.md) covers
what works today. The [rollout](#delivery-and-decision-points) explains
how to test the new design on unfamiliar books.

## Where the missing information belongs

Reuven found a key. Shimon, its owner, got it back. Did Reuven return
it, or did Levi hand it to Shimon? “The owner received the key” leaves
that question open. “The finder returned it” settles it.

Try this [pair of cases](../examples/parts/lost-record.law) after building
Hereby with `lake build law`.

```sh
.lake/build/bin/law contrast examples/parts/lost.parts \
  'owner_received(מפתח,שמעון)' 'finder_returned_to(מפתח,שמעון)'
```

The answers are **yes, no** when Levi hands it over and **yes, yes**
when Reuven does. A useful reading test is to give someone the generated
provision and the two cases without showing these answers.

The [rule](../cases/il-lost/parties.law) retains the sender.

```text
input handover(item:Item,sender:Person,recipient:Person) open
category handover = Event

define returned_to(sender:Person,i:Item,recipient:Person)
  under "Handover to this owner" if handover(i,sender,recipient) and owner(i,recipient)
```

The sender fills the **second** position of `handover`. The recipient
fills the third position of `handover` and the second position of `owner`.
A later rule, `finder_returned_to`, checks who the finder was. Calling
the sender “the finder” here would lead readers to assume a condition
this definition never tests.

| Decision | Who makes it | Reason |
| --- | --- | --- |
| Which handovers count and whose conduct matters? | The book author, in executable rules | A change can alter the answer or its grounds. |
| What does the local declaration describe and which field fills each role? | The author, by using an existing definition or binding a sense to the declaration | Two people and an item could equally describe a request for delivery. |
| Which participants and tests can share a phrase? | The common planner, using the actual bindings and scope | Two uses of `recipient` can refer to one person even in different argument positions. |
| Which subject, word order, case and inflections express it? | A language adapter and its vocabulary | “The sender handed over the ring” and “the ring was handed over” choose different subjects. |
| Which section number, source, translation and reading are being shown? | The publication and reader | A citation alone cannot justify removing a condition that tests which section applies. |

A useful test for any proposed annotation is to change just that annotation.
If any admitted record, answer, witness or ground **should** change, put
the distinction into the [formalization](formalization.md#choose-the-roles-before-choosing-the-wording).
If the change only affects what a reader might understand, it deserves a
wording review, even when every answer stays the same.

## What a larger dictionary would solve

In the [ten-law sample](naturalization.md#ten-random-laws), all 968
conclusions printed as labels lacked a matching vocabulary entry. The
other six had one. In a temporary vocabulary, marking `נשוי` on a person
as an adjective gave both “האדם נשוי” and “האדם אינו נשוי”. The book and
the Hebrew grammar stayed fixed.

There are two limits to that result.

* Of those 968 names with their ordered argument sorts, **927** appeared
  in just one of the 1,088 books, counting declarations in each last
  included edition. The same was true of 2,601 of the 2,922 calls phrased
  with an identifier, counting occurrences. Reuse by exact spelling and
  sorts reaches very little of this material.
* Even the signature `הורה(אדם,אדם)`, present in 34 books, can denote
  different relationships. In the register's formalizations, the
  Citizenship book (`il2000170`) tests biological and adoptive parenthood.
  The Torts book (`il2000894`) also includes a grandparent. Both can say
  “is a parent of” and link the expression to their own definitions.

The useful unit of reuse is often **how to say a relationship**.
Its legal definition can remain local.

## First, let each declaration say what it asserts

A planner cannot phrase a conclusion called “freeze” or “annual
publication” until it knows whether this is a duty, a ban or something
that happened. In the current editions of the 1,088 register books, a
scan on 22 December 2026 found 209 categories for 102,014 definitions.
Of 197,711 inputs, 559 name a field. The same gap appears outside Israeli
law. The United States lawbook has inputs such as `taken()`, with nobody
taking anything.

Before choosing words, give each declaration a small contract that
belongs to no language or legal system.

* **What it asserts.** An event, a state, a classification (“counts
  as”), an obligation, prohibition, permission, power or entitlement, a
  breach, or whether an act is valid or a provision applies. The default
  is a plain *condition*, which claims none of these. **Every kind with
  a legal effect quotes the words of the source that support it.** The
  denial of a permission says “this rule does not permit”. It never
  says that the act is forbidden.
* **Who and what is involved.** Name every field. A participant hidden
  in a “case” or in the predicate's name cannot become a subject. If the
  source does not say who bears a duty, record that too.
* **Names for participants.** A noun such as “the employee” appears
  only in a rule that requires the employment. Otherwise the reader sees
  “the person”. A vague sort such as “item” gets a noun in each rule.
  A field for the case or transaction is named once, at the start.
* **One question per input.** Split conditions that can be tested
  separately. An “or” inside a name is one answer to two questions.

A tool can list missing categories and fields. Filling them in means
returning to the source. The best time is when the declaration is first
written, together with its words.

The [assertions trial](../experiments/assertions/README.md) applied the
first two parts to an Israeli statute, two constitutional clauses and
the rules of chess. One grammar with seven kinds phrased all three in
English and Hebrew. It was written for the first two and handled six of
seven chess provisions before any change. The answers stayed the same
where the originals could express the case. It still needed an entry of
words for every declaration, so the contract removes the guesswork and
leaves the cost of vocabulary. [What the trial found](#what-the-trial-found)
gives that cost. Reading by people remains untested.

## What the author supplies

### A binding for one declaration

A *sense* identifies what a predicate is about and the roles needed to
express it. The default identity for a local term is its declaration in
the book. A shared sense is optional. The declaration can be a conclusion
in one rule and a premise in another. Both uses inherit the same meaning.
The wording may change for a question, a negation or a relative clause.

For example, [lost property](../views/lost-parties) and
[gifts](../views/delivery) currently supply separate vocabulary rows
for an actual handover. Give them one expression with three roles.

| Local declaration | Sender | Item | Recipient |
| --- | --- | --- | --- |
| `handover(item, sender, recipient)` | `sender` | `item` | `recipient` |
| `delivered(sender, receiver, item)` | `sender` | `item` | `receiver` |

In the [second book](../examples/parts/responses.law), the author
confirms the first line below. The reader derives the rest from the
rule. This is a sketch. The trial writes [one line per
declaration](../experiments/planner/ANNOTATING.md) in a file beside the book.

```text
delivered  ↦  actual handover  { sender ← sender, item ← item, recipient ← receiver }
call       =  delivered(q, p, ד)
roles      =  { sender ← q, item ← ד, recipient ← p }
```

The translator supplies the expression once per language. In this active
sentence the sender controls the verb, the item is its object and the
recipient takes “to” in English or ל־ in Hebrew. Here is a possible
result for a case with illustrative names.

> Yael handed the ring to Amir.
>
> יעל מסרה את הטבעת לאמיר.

The Hebrew adapter supplies מסרה for the reviewed grammatical form of
the subject and את before the definite object. A language can also offer
a passive with the item as subject. It works from the roles directly,
without translating through English.

The books keep their own sorts, conditions and evidence policies.
`handover` is open and `delivered` is closed. An unlisted handover
can still be in question in the first book. The shared verb tells us
nothing about which policy to apply.

The [custody example](../examples/challenges/keys.law) has a time
instead of an item. Reject a mapping that lacks the item field. A
*proposal* to hand something over could pass that check with identical
fields. Only a reviewer or a more specific declaration can catch that
distinction.

### How much to write for a new term

* **Existing sense.** Confirm the mapping. A matching library import
  can supply it. No new wording is needed in languages that already
  support the sense.
* **Local class.** Choose the field being classified and supply the
  class noun and its forms. The adapter can generate “הנכס הוא אבידה”
  and its negative. A rule that applies *to* the item has a different
  [purpose](types.md#same-arguments-different-questions) even though both
  signatures take one item.
* **Local relationship or act.** Choose a word and its complements.
  A verb entry can specify who acts, what it acts on and the preposition
  for a recipient. Reuse those choices across calls and clauses.
* **Single assessment.** Allow an explicit phrase for one predicate.
  Its internal “or” remains part of one judgment until the book gives
  the alternatives separate identities. Show that boundary on inspection.

A whole condition hidden in an assessment and restated in a vocabulary
row can read beautifully while leaving the engine unable to answer
questions about its parts. Count these explicitly in a trial.

### How a binding is resolved

Keep a small record alongside the book. A translator should be able to
correct a word without amending a statute or changing a legislative
journal. Most fields come from the declaration and the publication
manifest. The author chooses the sense and confirms the field mapping.

| Stored information | Use |
| --- | --- |
| Book, edition, declaration and any explicit local scope | Find the right definition even when two laws spell a word alike. |
| Expected signature with ordered names, sorts and required category or units | Detect a changed interface before reusing old wording. |
| Sense and mapping from its roles to declaration fields | Reuse a construction after an import or a local renaming. |
| Choice of vocabulary, revision and review origin | Explain why this sense and these words were selected. |

1. Prefer a reviewed choice for this use, then the declaration, then a
   default from an explicitly selected library or vocabulary. A use can
   specialize wording, for example by naming a party already fixed in
   that context. A different test requires a separate declaration.
   A tie or a stale choice needs review. Silently trying a broader
   meaning could conceal an amendment.
2. Account for every field, including context fields. Match each
   expression role to exactly one field. Check sorts and any required
   categories or units. A missing prerequisite disallows that expression.
   Apply the [library mapping](../views/interface.md#read-a-fragment-without-a-case)
   once. The expression tree already uses local argument order. Two
   fields can take the same value at a call.
3. Bind the actual terms to those fields at each occurrence. A field
   can be left unspoken only when the plan accounts for it, for example
   through a heading that names the same participant.
4. Render from this binding in the requested language. If words are
   unavailable, identify the predicate and its arguments explicitly.
   Preserve the choice of sense even in the fallback.

An anonymous `(Person, Person)` signature cannot detect a reversed
convention. Keep existing positional books readable. Before reusing a
binding across editions, name confusable fields. A reviewer can also
confirm a positional mapping for one edition. Distinct [role types](types.md#objects-and-positions)
can prevent exchanging the fields in a call. They still allow one
person to act in both capacities.

Offer suggestions from names, types, old editions and nearby calls.
Show a real use, its negative if available, and a case with two plausible
actors exchanged. A morphology tool can suggest inflections here. Save
the reviewed choice and its forms. Computing them afresh on each page
would make yesterday's published reading depend on today's suggestion
tool. A changed definition needs a new review even if the signature
still matches.

### What stays out of the rule language

* **No compulsory part of speech.** “Owns”, “is an owner of” and
  “belongs to” can express the same relation. Even their subjects differ.
  Keep parts of speech on expressions in a particular language.
* **No second set of legal definitions in the vocabulary.** Import a
  [legal concept](../library/legal/README.md) to reuse its test. Sharing
  a sense or a verb provides no evidence that two laws give the same
  answer. A permission needs support in the book. A word like “may”
  cannot create one.
* **No mandatory universal prose notation.** The [drafting trial](../experiments/drafting/README.md#design-decisions)
  recovered the same grounds from an existing book and a controlled
  draft. It also recovered the wrong assignment of sender and recipient
  when the dictionary itself was reversed. Keep drafting as a possible
  input to the same rules. Preserve addresses for later edits. Reading
  remains useful for constructions we cannot yet edit unambiguously.

## One planner for two readers

Start from the [occurrence index](../lawbooks/reading.mjs) already used
by both readers. It assigns identities to the declaration, each call,
each argument and the variable or value it refers to. Scope these
identities to an edition. Recheck the binding after an amendment, even
if the old text still fits.

| Input | What the planner may rely on | What remains available if a construction fails |
| --- | --- | --- |
| Parsed fragment from `law structure` | Written declarations and locally resolved references. Carry unresolved references explicitly. | A rendering of the parsed tree with the unresolved names visible. |
| Controlled publication from `law inspect` with its tree | The checked assembly, controlled wording and its links. | The original controlled page and its existing recovery check. |

A fragment can identify the signer field without a roster of people.
Filling in a sample roster to run the controlled publisher would make
local examples look like limits on the law.

**What we checked.** In a small compatibility trial we loaded the two
handover books with both commands. The trees matched. Each of the eight
styles in each of Hebrew and English retained all three argument links.
With the field mappings above, the fragment reader accepted one Hebrew
verb pattern for both declarations. It still rendered people with names
like `אדם q`. Getting the verb right leaves a separate task of finding
a clear name for a participant. The two readers still use separate
vocabularies.

### The shared interface

The planner needs three operations. Keep these internal until both
readers exercise them.

| Operation | Successful result | When it cannot proceed |
| --- | --- | --- |
| Resolve a declaration in context | A sense with its checked field mapping, or a local term and the fields actually known | Identify the missing declaration, conflicting choice or stale signature. Preserve the original call. |
| Propose a construction for a region of the tree | Its children, inputs from enclosing scopes, introductions, uses, omitted roles, required assumptions and a way to expand it | Keep the enclosing operator explicit. Try its children in their own scopes. |
| Express a plan in a language and medium | An ordered sequence of words and boundaries with links to the plan, including any silent positions | Explain the missing form or ambiguous reference. Try a more explicit construction. |

The planner gets the indexed tree, reviewed choices and language
resources. Keep sample answers, source quotations and statute names out
of the grammar. A vocabulary lookup can be specific to one book. A
grammar rule should work in another book with the same inputs.

### Compose locally and check the result

A construction pairs a way of saying something with a way of recovering
its structure. The planner offers choices. Each language can decline
them, choose a different subject or divide a provision into sentences
at different points.

```text
plan(ground, language, style)
    start with the explicit expression and its occurrence identities
    consider eligible subtrees in their actual scopes
    bind the phrase's roles and record any assumptions it needs
    expand the proposal and compare with the replaced subtree
    realize accepted choices in the language, checking references again
    check the whole ground and the links of the finished text
    on failure restore explicit wording and recheck the containing plan
```

Initially, try enabled constructions in a documented order and explain
declined choices on request. Minimizing word count would reward an
ambiguous pronoun. Keep a failed choice disabled for that occurrence
during this pass. The explicit form ends the search.

**Why subtrees?** The [event and noun constructions](../views/introductions.mjs)
share a check for an entire sequence of assertions. Only 11 of 92
definitions with local bindings in the sample passed even that first
step. A later comparison should leave an earlier phrase usable if the
binding is still clear throughout the provision.

Consider an age test inside one alternative. The following is schematic.

```text
married(p) or (some n (age(p,n) and n >= 18))
```

The language can describe a qualifying age in the right branch. Keep the
introduction inside that branch. For a married person the first branch
can succeed without any age finding. Allowing the phrase to introduce an
age for the whole provision would suggest that later tests can refer to
it. If the input permits several ages, choosing one as
*the* age could hide a [real disagreement](naturalization.md#ten-random-laws).
Require the unit and the relevant key, including time when needed,
before using a construction that presupposes them. The existential
supplies existence inside its scope. A separate constraint can establish
uniqueness. Record which constraint justifies the phrase and where it
holds. Never infer uniqueness from a sample with only one value or add an
assumption to make the sentence shorter.

### What the checker must recover

Expansion must follow the choices in the plan. Returning the original
subtree by its stored address would make every test pass, including a
reversed handover. Comparing only final answers would miss two grounds
that happen to agree on the current facts.

For example, in a proposed relative clause “an examiner who visited
the site signed the report”, recover the missing subject of “visited”
and the subject of “signed” from the same introduction. Check that
`visited(site, examiner)` and `signed(examiner, site)` both point to
that variable. In the [independent checks](../examples/reading/inspection.law)
the two variables are both spelled `p`. Merging them would reject a
visit by Ada and a signature by Bo. Reuse the introduction only when
the references have the same target.

Compare the recovered structure with the indexed original.

* Keep the heading and all its public fields, coverage, ordered grounds,
  labels, rule references and source links. One disjunction inside a
  ground is still one ground. Splitting it could change what can be
  repealed.
* Keep polarity, comparisons, units, quantifier scopes, alternatives,
  binder identities and both sides of a comparison between records.
  Preserve the difference between a claim and a finding about that
  claim. Flatten adjacent identical conjunctions or disjunctions only
  with their order, repetitions and original grouping recoverable.
* Account for every occurrence, including an omitted argument. A word
  like “majority” can express several operations. Its expansion must
  recover which people count in the denominator. Preserve a path from
  each operation back to the phrase.
* Check references after inflection. Two different pronouns can both
  become [`ihm` in German](naturalization.md#4-shorten-only-where-a-reader-can-follow).
  Repeat a distinguishing noun or name. A branch cannot export a new
  referent into its sibling. Recheck surrounding references after any
  fallback. If a local repair fails, restore the entire definition.

Recovering the plan says nothing about two plans that print alike. So
**parse the printed words and accept them only if they have exactly one
reading, the rule itself.** The parser gets the printed text and the
vocabulary of the whole book, and nothing else. It took three versions
to make that true. The first took its candidate names and numbers from
the rule, and a reviewer found seven pairs of rules it could not tell
apart. The second still took the list of participants from the rule.
Board members and council members were both called “the member”, and a
rule about either printed the same words. The parser now considers every
participant that the book could call by the printed noun. A test reads
each sentence with a planner whose own copy of the rule is different. An input
named “old and tall” would print the same words as two inputs joined by
“and”. The parser finds both readings and the planner falls back to
“the condition ‘old and tall’ is met”, or to a numbered list.

An earlier version edited the rule once and checked that the text
changed. That [test](../experiments/assertions/test_say.py) never moved a
grouping boundary and never exchanged two participants at once. Parsing
covers both. Keep random edits as a test of the parser.

Test the checks themselves. Remove the last visible mention of a
participant without accounting for the omission. The [layout check](../views/wording.mjs)
should restore the explicit reading. Merge the two independent examiners
into one introduction while retaining every link. The [expansion check](../views/subjects.mjs)
should reject that plan. Finally reverse sender and recipient in the
translator's own vocabulary. Both checks can pass. Give an independent
reader the two handover cases, described without using that vocabulary,
and ask who performed the act.

### What the reader sees

Open on the generated provision in the book's original language, with
its number and headings. Keep source comparison, translations, rival
interpretations, inspection and style controls outside the text. A
translation keeps the same rule. A different interpretation may change
its answers and needs its own [reading](readings.md).

A reader can select explicit wording or enable individual constructions.
The more compact style may decline a shortening. In Hebrew, simply
joining “person” and “file” produced “אדם ותיק”, also readable as a
veteran. The Hebrew adapter can repeat the preposition, “לגבי אדם ולגבי
תיק”. The common planner needs to know that there are two participants.
It need not know Hebrew spelling.

On request, show the expanded call, the field behind each participant,
its introduction, the origin of the wording and the rule or library
definition. Let one word point to several things, and several words to
one expression. Leave room for [word senses](naturalization.md#disambiguating-every-word)
inside a phrase and for an unresolved sense. A missing dictionary link
does not make an input unknown.

### Copying and listening

Treat plain text and speech as separate outputs. The sample found
129 changes of connective that survived as differences in HTML nesting
but disappeared on plain text copy. Generate a linear reading from the
plan. In copied text, keep parentheses around mixed groups. For speech,
use explicit group boundaries or numbered alternatives. If a selection
cuts through a group, offer to copy the enclosing condition.

| Copied condition | May a person drive an exempt vehicle they do not own? |
| --- | --- |
| `owns and (registered or exempt)` | No |
| `(owns and registered) or exempt` | Yes |

The [driving pair](naturalization.md#a-target-for-a-whole-provision)
gives this case with `distinguish`. Test actual paste and listening.
Browser accessibility structure alone cannot establish what a listener
hears.

## What the trial found

All five steps below have been carried out in the
[planner experiment](../experiments/planner/README.md). The numbers come
from the register on 22 December 2026.

| Question | Result |
| --- | --- |
| Can any book be printed with no words of its own? | In the register, 102,003 of 102,014 provisions, with the declared names in quotation marks. The 11 refusals are formulas, mostly for rounding. In the United States lawbook, all 404. |
| Can two rules print the same words? | None of 4,000 random rules did, each printed in three languages, nor 800 small rules about two kinds that share a noun. Earlier random rules missed that second trap, which a reviewer found by hand. All pairs from the reviews are now tests. |
| Is each sentence read back without help? | All 3,828 rules of the 18 annotated laws print in Hebrew and English. A second planner, whose book has a different body for every rule, recovered 7,636 of these 7,656 sentences. The other 20 quote a commencement date, which the second book had changed too. |
| Do the words say what the statute says? | A language model compared each entry with the enacted text. In the first ten laws it accepted 62 of 110 entries, and 31 said something else or hid a condition. The guide for annotators was corrected. In eight unseen laws it accepted 100 of 110, with 4 such errors, and in one whole law 65 of 67, with 1. The laws changed along with the guide, so the guide may not deserve all the credit. |
| Can a reader apply the printed rule? | Two rules one edit apart, with facts that separate them. A small language model answered both correctly in 27 to 29 of 35 Hebrew pairs and 34 or 35 of 35 English ones. With the item numbers removed it managed 14 or 15 and 21 or 22. With only the conclusion shown, 1 to 4. |
| Does it transfer? | Unseen laws and an archery game needed no new grammar in Hebrew or English. German needed its own word order in subordinate clauses, and case forms for numbers and ordinals. |
| What does it cost? | A model spent about 1,500 tokens and 2 to 3 seconds per declaration. The register has about 300,000 declarations, so words should be added when a law is read or formalized. |

What this changed in the design:

* **Parsing replaced comparison.** Expanding a plan shows that the plan
  is right. Only reading the words shows that nothing else fits them.
* **Every list item carries its full number.** Of everything tried, this
  helped readers most. Fluent sentences did no better than plain numbered
  lists in Hebrew, so offer both.
* **A condition must be one the reader can check.** The first page said
  “this Law, except section 6, applies” where the rule tests a date. The
  date now follows in brackets. Other defined conditions link to their
  definition.
* **A shorter sentence can lose a dependency.** For a while the date
  replaced “this Law applies”. That read well, and hid that the date
  comes from the commencement section. Withdraw or amend that section
  and the rule changes, but the sentence gave no hint. Keep the provision
  in the words, and keep a link from each printed test to its place in
  the rule.
* **Some conditions belong to the law and not to the rule.** Ten of the 25
  rules in the used-car law begin with its commencement. In a single
  sentence that is exact. On a page it is the same line ten times, which
  no drafter would write. A whole law is now numbered, and the
  commencement rule lists the rules that depend on it. The check reads
  the numbered page as one text, so moving the condition loses nothing.
* **A definition should look like one.** “The vehicle is a used vehicle
  as defined in section 1 if …” states the rule and hides what it is for.
  Its uses repeated “as defined in section 1”, which the statute never
  does. Terms are now defined once in the statute's form and then used.
  A list of conditions that another provision imposes is printed as that
  list, not as “all the conditions were met if all of these hold”.
* **Show which words the program did not write.** In the used-car law,
  about 90% of the letters come from phrases written in advance. The
  check covers what joins them. The page now shows each rule beside its
  sentence with those phrases marked, so a phrase that says more than
  its rule can be seen.
* **A good sentence can hide a poor rule.** Annotators read the statute
  first, so what a rule lacked was copied into its phrase, and the check
  cannot see inside a phrase. The order is now fixed: a sentence may not
  tell the reader anything its rule could not answer, and only sentences
  that pass are compared for style. An input is a question for somebody
  outside, so its phrase may be as complex as that question.
* **Better rules made better sentences.** With people, vehicles and dates
  in the rules, short phrases and a few general constructions gave “The
  buyer is entitled to receive the information from the holder if the
  buyer bought a used vehicle …”. No phrase says so. The text also shows
  what the rule leaves open, such as which repair starts the seven years.
* **The grammar carried over to a second law.** The Bailees Law was
  modelled the same way. It needed two more general constructions, and no
  phrase says “A keeper of property is liable for loss or damage to the
  property if …”. Equal answers were not enough: a second model that read
  only the rules and the statute found errors which both versions shared.
  [The two laws, what changed and why](../experiments/planner/model/README.md)
  are kept as pairs that could teach a model how to model.
* **Compiling is not reviewing.** The words were compiled again for each
  edition, and their fingerprints with them, so a changed unit or a
  permission turned prohibition went unnoticed. A lock beside the words
  now records what each line was written for. Only a person or an
  explicit command renews it.
* **The model's own furniture must not show.** A book that hangs every
  fact on one “case” made each passage open with “as regards the matter”.
  The case is now named only if there are two.
* **Dates and amounts need a grammar of their own.** A rule often names
  a date in one test and limits it in the next. Listed separately, “the
  hearing was set for the date” is nothing a reader can judge. A date
  that exists only to be compared now joins its test: “occurred on a day
  after 5 February 1988”. A date that the heading also mentions keeps its
  name: “was set for the date, which is 1 December 2026 or later”. This
  works in Hebrew and English. German still lists the two parts.
* **Vague sorts caused half of the serious wording errors.** “The item”
  tempts an annotator to invent a noun. Ask for a noun in each rule.
* **Writing the words raises good questions about the rules.** Annotators
  and the reviewer noted 17 places where a condition seemed to be missing
  or added. [Each was compared](../experiments/planner/GAPS.md) with the
  whole book and the statute. Four hold, eight are false alarms and five
  can be argued either way. An annotator needs to see the definitions a
  rule calls. The books were not changed.

Still open:

* No person has been tested. Model readers show whether the logic can be
  recovered from the page. They do not show whether it is pleasant,
  or clear to someone who is not a lawyer.
* Words can say more than the declaration holds. A sentence may name a
  garage, a vehicle and some information where the rule has one field,
  “the case”. All 175 annotated inputs have fields without names. The
  parser cannot see this, because the extra precision is in the
  vocabulary. The remedy is in the books: named fields for those who
  take part.
* The reviewer and the annotators are models from one company. Their
  agreement could share a mistake.
* Totals and comparisons across versions of the facts can be printed, but
  no reader has been tested on those forms, not even a model.
* A passage can be unambiguous and still awkward. “If if the prisoner …”
  passed every automatic check and appeared only when readers failed.
* A second participant is introduced as “possibly the same one” unless
  the rule says otherwise. The planner does not notice when the other
  conditions make that impossible.

## Delivery and decision points

Keep [repository responsibilities](repositories.md#what-stays-together)
clear. Hereby supplies the indexed structure and the controlled publisher
that can run without a browser. The reader owns the shared planning and
language adapters for display. A book supplies local bindings and
reviewed vocabulary. Register tools can report missing or stale entries
for an edition. Keep language resources usable across jurisdictions.

| Step | Deliverable | How to decide whether to continue |
| --- | --- | --- |
| 0. State the assertion | Apply the [contract](#first-let-each-declaration-say-what-it-asserts) to a fresh sample of register books. Record categories, named fields, split inputs and words from the source. | Answers are preserved or the difference is explained. Count minutes per declaration, unclear sources and inputs that needed splitting. Stop if the cost cannot be met while formalizing. |
| 1. Share one expression | Resolve the handover bindings from one author entry per declaration in both readers. Try a fragment with missing domains. | Recover identical fields and targets. Reject the custody signature. Catch a stale mapping and test an actor reversal. |
| 2. Compose a condition | Introduce a participant inside a branch and handle a quantity comparison. Try the inspection rule and the [game with two shots](../checks/test-introductions.mjs). | One shared witness and two independent witnesses stay distinct. An unrelated unsupported condition stays explicit. A competing participant blocks a pronoun. |
| 3. Preserve scope across outputs | Produce visual, plain text and spoken readings from the plan. | Replay the [driving pair](naturalization.md#a-target-for-a-whole-provision) and the list failures. A change in grouping remains detectable after copying. Check comprehension without showing the source. |
| 4. Test transfer | Freeze the planner. Use unfamiliar books, include a game and try a third language. Keep the ten laws as regressions. | Measure author effort and test readers on [paired questions](../examples/reading/README.md). Check which failures require a change to the model, the vocabulary or the grammar. |

These steps were the plan. [What the trial found](#what-the-trial-found)
has the outcome. The next one is to test the pages with people, then
decide whether the planner moves out of `experiments/`.

Start by reading [existing vocabulary rows](../views/README.md#name-the-participants),
[sentence forms](../views/interface.md#optional-forms-for-whole-sentences)
and register entries. Where a legacy phrase lacks reliable field links,
keep its existing display and decline transformations that need those
fields. Guessing from the printed words could assign the act to the
wrong person. A new binding should generate the data needed by both
paths so authors maintain one copy.

Keep existing publications readable and retain the controlled round
trip. A stale required entry still fails controlled publication. An
optional display enhancement can fail locally and explain why.
Promote a shared interchange format only when the second producer and
the third language can use it without depending on the first reader's
word order or layout.

### What would change the decision?

On a fresh sample, measure how far shared resources get with **no
book-specific additions**. Then allow only local bindings and words.
Record time, entries, cases left explicit and requests for new grammar.
Give independent readers either the explicit or the fluent version
without highlighting. Compare wrong answers, uncertainty and reading
time. Keep each misunderstood distinction as a regression case.

* If the book itself gives the same answer to cases the author meant
  to distinguish, fix the model before scoring the prose.
* If only one language repeatedly misleads, disable its construction
  and test a different expression on the same plan.
* If the same attachment fails across languages, inspect the shared
  plan and its scope check before adding exceptions to each adapter.
* If fluent output requires rewriting the whole provision in each
  language, revisit the authoring design. If even adequate vocabulary
  leaves readers confused, a higher count of rendered phrases cannot
  justify making that style the default.
