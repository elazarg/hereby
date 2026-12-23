# A rule you can read back

The publication target is a [`Law.Book`](../Law/Syntax.lean). It retains the roles, conditions and clause identities that a reader needs to inspect. Lean can compute constants, generate this object and prove facts about it. An arbitrary Lean function that answers questions supplies no such description.

To compare 29 examples in English and Hebrew, run `python3 -B views/audit.py` from the repository root. Open the resulting `.lake/audit/index.html` in a browser. The copy is self-contained. The script builds the guided examples and embeds a compiled program for each edition. The explorer runs those programs locally, including when the browser is offline.

To publish a book for another machine, see [Publish once, read offline](interface.md). It covers the versioned JSON format and the portable Python renderer.

## Read a document

The [catalogue](catalogue.py) can place a named definition on the page or
in **Definitions**. For instance, `#agency?rule=ratified` opens the helper
that forgets the time of a ratification. Its uses in the main text still
lead there. In `#filing`, the imported rules for meeting a duty and
leaving it outstanding appear alongside the local rule for giving credit.
In both places the generated text and its inspection links come from the
same rule tree. A missing name in the placement table fails publication.

Open `#filing?rule=credit.via&inspect=represents` and expand **Library and
local fields**. The local applicant supplies the library's party slot.
The filer supplies the actor slot. Every mapping declared for that
provider is listed, including multiple uses of one table. The numbered
slots above it show the actual call in the selected clause.

A plain book link opens the automatic projection of the rules in the book's own language. The sixteen examples with cited passages offer **Source** for comparison. The running title identifies the layer. Print uses the paper alone. The menu **…** includes size, the book list, definition lookup, checks on wording and the formal record.

**Definitions** opens a side panel or a drawer on a small screen. The builder uses each rule's component of origin to separate the main book from shared definitions, interpretations and record assumptions. When an example consists of an imported rule and an implementation, the main document shows the results that other rules do not call. In **#council**, this keeps the voting rule on the page. Follow “the electorate” to see who counts.

In **#inspection**, read the two payment rules. Could a visit by Ada
and a signature by Bo suffice? Use **Explain** on “signed” in each
sentence and follow the examiner back to its introduction. Then open
**#inspection?ask=grant(port)&ask=rebate(port)** and select the row
where the payments differ. The example comes from the rule model.
Both predicates talk about an examiner, in different argument positions.

The [reading exercises](../examples/reading/README.md) take sentences
directly from these pages. A reader can try applying the rules without
seeing the formalization, highlights or answers.

The menu button opens a browsing tree. Expand a region, then a book, to reach its numbered rules. The active edition supplies the rule links. Move the panel to the other side with its header button or **…** → **Browsing panel**. The side is a browser preference shared across books and languages. On a wide screen the tree can stay open as you read. On a phone it closes after navigation.

To see how a short phrase can stand for more than one operation, turn on
**Explain** and select “more than half of” in **#council**. The two counts
identify eligible voters and the eligible voters who voted in favour.
In **#grants** select “agreeing with this one on” to compare the questions
about applicants A and B. In **#inquiry** the same phrase compares one
question in two records. Both evaluations are present even when the
question is printed only once.

Try **#responses**.

1. Hold Ctrl or ⌘ to highlight the model temporarily, or turn on **הסברים** to inspect it by touch or keyboard. Select a phrase to see its role, origin and clause label. Ctrl-click or ⌘-click follows the definition. Escape dismisses an explanation, then retraces a jump.
2. Choose **נוסח המקור** for the eight sections of the Gift Law. With **הסברים** enabled, follow the link about a timely reply under section 3. The links are editorial. They make no claim that the model implements an entire section or that the evaluator parsed the quoted text.
3. The language menu offers a single other language or a parallel view of the rules. An available text translation stays at the same section. Otherwise the menu labels the alternative as translated rules. The next book starts in its own language. Technical details and the guided exercises are in English.
4. Press **Q** or select **שאלה**. Find a phrase such as הסכמה, choose a question and select its arguments. The input also accepts a full call like `הסכמה(טבעת)`. Use `*` for any value in one position. **#responses?ask=הסכמה(טבעת)** opens that question directly. Names and values in a call are the book's identifiers. Free words search the question list.
5. Expand a result to see possible direct grounds and examples of settings for a conditional answer. Follow a ground back to its clause. **Record & checks** uses the same circuit and choices as **Ask**. **Guided example** has its own scenario controls.

The [passage catalogue](documents.py) selects existing excerpts and checks that every linked result exists in each edition. Section captions and grouping of judicial extracts are editorial aids. The [draft translations](translations/) cover the Gift Law, the quoted Penal Law fragments and section 184 of the Law of Property Act. The builder checks the source digest, section keys and number of paragraphs. These checks detect drift. Translation accuracy still needs human review.

In books with source links the margin and contents use the source
locations. In **#gift**, the first modeled provision is §2. The two
grounds marked §5(c) explain different routes through one paragraph.
Enable **Explain** and select either number to go to that paragraph.
A rule without a citation gets no invented section number. In a
comparison of statutes, the enactment can appear in the caption.

### What the reader can shorten

In [the combined example](https://formal-law.github.io/hereby/#writing),
the provision names the case and “התחייבות לתת מתנה בעתיד” supplies
the subject. Select “טעונה” to inspect the result and all three fields.
The source caption itself is the condition selecting this provision.
Turn off shortening to see the field tests separately.

In [the Gift Law](https://formal-law.github.io/hereby/#gift?rule=רשאי_לחזור_בו),
select “התנהג בצורה מחפירה” to see which incident the verb introduces.
“התנהגות זו” refers to that incident. Follow the family alternative to
inspect the individual targeted and the relationship to the donor.
The consent-and-time example fixes the parties in the vocabulary. There
the predicate has no actor field and this shortening is unavailable.

Open **#drive** and switch languages. Compare “a vehicle they own” with
“רכב שבבעלותו”. Select the relative clause to see which two fields it uses.
Select the person in the heading to find their implicit appearances.
In **#drive/wider**, the exemption is a separate alternative. Try an
exempt bus that only Bo owns and ask `may_drive(Ari,Bus)` in each edition.
The [worked example](../docs/naturalization.md#a-target-for-a-whole-provision)
explains what the grammar adds to an ordinary vocabulary.

In **#lost?rule=may_hand_to_authority**, select “המשטרה” or “the police”.
The authority remains a parameter. For this ground the rule itself
requires it to equal the police. Follow **Show the condition** to see
the equality. Switch off **Shorten sentences and repeated names** to read the
requirement separately. A change to the recipient of a report can still
change the answer. Try the same question about the municipality.

There are two distinct operations. The Lean printer supplies the [checked wording styles](#reading-styles). The reader can then typeset the same occurrences as a conclusion followed by its conditions. When a leading sequence of positive calls binds witnesses, the remaining tests are for that same choice. There must be a match. Turning this conjunction into an implication inside the existential would admit a nonmatch.

The [reader](phrasing.js) recognizes patterns in the printer's expression tree and uses [language-specific forms](locales.js) for the participating predicates. For example, twice the count of voters who belong to an electorate and vote in favour exceeding the count of that same electorate becomes “more than half of the electorate”. The two populations must agree on the relation, type and arguments. **#council/ties** also requires a nonempty electorate. **#quorum** and **#quorum/amendment** distinguish an inclusive two-thirds threshold from a strict one.

In **#sentencing** the first two rules carry a value directly from a condition into the conclusion. The reader can name the quantity once when every clause passes through that same slot unchanged. The test against half a minimum retains the requirement that a minimum exists. Inspect a shortened comparison to see the full condition. Disable natural phrasing in **…** to see the printer's wording throughout. These display choices are automatic given the vocabulary. Unrecognized structures retain the explicit form. The Lean round trip checks the underlying publication only.

In **#writing**, a condition can also give a named result such as “a written document”. Each branch tests the same role against a distinct constant, checks a positive prerequisite and sets the result role to a constant of its type. These cases can leave the result unspecified. The reader checks the whole definition and keeps the equality and its role attached to the result in **Explain**. If two branches test the same constant it leaves the equalities explicit.

The [binding layout](bindings.js) handles a narrower case too. With an assumption `∀x. count y. R(x,y) = 1`, the phrase “the R of x” can stand for the unique y in `∃y. R(x,y) ∧ P(y)`. This needs an authored noun, the key from the heading and visible uses in the remaining test. The reader checks binder identities. It never infers uniqueness from a sample, an upper bound or a name. See **#responses?rule=נמסר** and **#survival?rule=actually_survived**. Explain shows the witnesses, the shortened sentence and links to the assumptions. The layout switches in **…** are independent of the checked styles. Layout and noun substitution are browser conveniences outside the Lean round trip.

In **#lost?rule=occupier_is_finder**, the occupier “took possession of it” or “קיבל אותה לידיו”. Use **Explain** on “it” or “אותה” to follow the earlier mention of the item. Ctrl-click still goes to the role binding in the heading. Turn off **Shorten sentences and repeated names** (קיצור משפטים ושמות חוזרים) to keep the full names while retaining the other layout choices.

The [pronoun rule](phrasing.js) handles two calls joined by a single conjunction. Both must explicitly name the same bound role. A second role of the same type or spelling in the heading blocks the change. [Each language](locales.js) lists the noun forms and which argument slots can introduce and resume a reference. A bare pronoun requires explicit approval of both phrases and the heading. Both calls must use every heading role exactly once. The item can therefore recur alongside the same person. Otherwise the reader can use a named form such as “that flight” or “טיסה זו”, or repeat the name. This linguistic review matters because a phrase may mention a competing object even when it has only one formal argument. The option covers repeated roles. Fixed wording in a dictionary or a quantity phrase has its own rules.

For a [demonstrative with a noun](../docs/naturalization.md#4-shorten-only-where-a-reader-can-follow), supply the definite noun and its grammatical features in the checked vocabulary. In the language's forms file, give it an indefinite form and opt in after reviewing its uses, for example `"ההודעה": {"introduce":"הודעה","demonstrative":true}`. The reader can then generate “הודעה זו” from two mentions of the same notice. It can handle adjacent tests within a longer conjunction, including a negative second test. The original occurrence, the previous mention and the full wording remain available through **Explain**.

Try **#preemption?rule=federal**. In the second ground, one requirement applies to both alternatives. It appears above the list. Select “at least one” to inspect just the disjunction, then compare it with the full condition. In Hebrew the two branches begin with “פעולה א היא”. The [vocabulary](preemption) declares a feminine singular noun. The reader can use that information when a condition identifies the role with a named value. Disable natural phrasing to see the nested parentheses and explicit equality. **#agency** also shows lists in which every item is required.

### Writing a layout for another reader

The [printer](../Law/Prose/Document.lean) assigns occurrence paths before translating or reordering the arguments. [`projectionTree(block, edition)`](bindings.js) reconstructs a bound expression from a checked clause or assumption, its signatures and its reference graph. This is a partial view of the printed syntax. It needs no DOM, local dictionary or access to the legal source.

- The result has `body` and a list of `witnesses`. A clause also supplies its `heading` path and, when present, the witness introduction `intro`. Binary expressions have `l` and `r`. Quantifiers and counts have a binder `x` and a `body`. Use `sameRole(argument, binder)` within a tree to check a binding.
- A call has `name`, `args` in signature order and `pieces` in reading order. Each node retains its printer part `p`. Use `p.target` for navigation. A direct negative is a call with `negative` set. An explicit negation has kind `neg` and child `l`. Check polarity before substituting a positive phrase.
- Unsupported shapes, unconsumed occurrences, mismatched roles and previously rewritten bodies yield `undefined`. Leave the checked block intact in that case. Shared subjects, mentioned claims, clause applications and comparisons across records have their own scope and currently stay outside this tree.

Pass a function of `(block, lang, tree)` as the fourth argument of [`clauseLayout`](phrasing.js) to choose an additional layout. Return a block with the original label and occurrence identities, or decline with `undefined`. The collection uses `conditionLayout`. An adapter can narrow its leaves, for example to predicates of one subject inherited from the heading.

```js
function aboutOneSubject(block, lang, tree) {
  return conditionLayout(block, lang, tree, t =>
    t.kind === 'call' && t.args.length === 1 &&
    t.args[0].p.kind === 'implicit' &&
    t.args[0].p.target === tree.heading + '.1')
}
```

[`conditionGroup`](bindings.js) combines adjacent uses of one connective and preserves the order and boundaries of the others. A list title represents the whole group. Its inspector retains the full printed clause. The list items keep their original predicate pieces, fixed values, implicit arguments and links. Locale adapters supply captions and agreement forms. A book that uses integers to encode dates still has to declare the meaning of those integers to its own adapter.

### Comparing the Hebrew projections

**Explain** shows direct references in either direction. Select the notice in lost property to see the three rules using it. Select the conduct heading and follow `finder.met` into the shared definition. Input links go to the test in the rule. Clicking a rule name opens its definition. The graph comes from the compiler’s `Relation.references` traversal. Publication checks it against the annotated calls in each language, including coverage and excluding claims merely mentioned. These links describe possible calls, independently of the record. Check **Show grounds** for the particular answer.

In **#lost?rule=qualifying_act&inspect=@IsraelPolice**, select the police in the report of finding. **Rules naming this value** links to each rule that explicitly names this member of `Institution`, including the separate §6(b) provision. Each link goes to an occurrence of the value. **Next use** also visits repeated mentions in one rule. The list matches the type and formal value across the assembled book, independently of the displayed spelling. Indirect uses through other rules can be followed through the ordinary rule links.

In **#lost?rule=must_hand_to_occupier&inspect=occupier_request**, follow the color of בעל הרשות from the person demanding the item to the person owed delivery. The inspector matches the bound arguments even when the verb reverses their order. Follow **להגדרה** to see how the request is checked. In the guided example switch between a demand by Levi and a demand by Shimon. Change Levi’s receipt separately.

**Trace roles** shows where a short question gets its participants. Open **#lost?rule=qualifying_act&inspect=returned_to_owner** or turn on **הסברים** and select “המוצא השיב את האבידה לבעליה”. The call on this line takes the finder and item. The linked definition `returned_to(sender, i, recipient)` gives names to all three roles. Matching colors follow argument positions, including when a phrase uses a different word order. Choose **מעקב אחר התפקידים** to jump to each binding or to a particular call. **שאלה** in that panel opens the linked relation. The button above the panel asks the original question.

The [inspector](relationships.js) follows the checked reference graph to definitions and inputs with more argument slots. It shows the widest first, preferring a short path. Select another relation to see its signature. Each trace follows one shortest path, mapping formal slots to the actual variables or constants passed at each step. A local witness has its own binding even if its name occurs elsewhere. Other paths may bind different people. The trace describes structure. Use **Ask** to see which grounds hold in the record. The optional `inspect` parameter on a rule link selects the first direct call with that name or the first literal with the supplied `@value`.

The [Israeli collection](https://formal-law.github.io/hereby/#library?region=il) includes eight examples drawn from seven laws. Each example covers selected provisions and has an English rule projection. **Source** opens the corresponding Hebrew passages.

- In [Writing](https://formal-law.github.io/hereby/#writing), [compare the two form tests](<https://formal-law.github.io/hereby/#writing?ask=form.met(gift,first,written_document)&ask=form.met(land,first,written_document)&ask=common_record(first)>). Each succeeds. Whether a single document meets both depends on the terms in the first file. Follow the [document test](https://formal-law.github.io/hereby/#writing?rule=form.records) to see the connection between a statement, its form and its content.

- In [Gifts](https://formal-law.github.io/hereby/#gift?rule=רשאי_לחזור_בו), select “התחייבות זו” in §5(b) to follow the same promise back to its earlier mention. [Compare two promises](<https://formal-law.github.io/hereby/#gift?ask=טעונה_מסמך(Ari,Noa,שנייה,מלגה)&ask=מקיימת_דרישת_כתב(Ari,Noa,ראשונה,מלגה)&ask=מקיימת_דרישת_כתב(Ari,Noa,שנייה,מלגה)>) of the same scholarship. The second needs a document. Only the first has one. Open the [definition of documentation](https://formal-law.github.io/hereby/#gift?rule=תועדה) and select “מעגן” to see both parties inherited from the heading, the shared document and the particular promise. In §5(c), select “או” in “כלפי הנותן או כלפי בן משפחתו של הנותן” to see both calls. Follow the family branch to the test for a family member.
- [Lost property](https://formal-law.github.io/hereby/#lost) uses “זולת אם” for the exception. The separate conduct test contains a genuine disjunction. “או אם” gives its second branch a new conditional. The layout applies only to a single ground with two positive alternatives, each a call or a conjunction of calls. The operator retains the parenthesized formula in **Explain**. In the [guided example](https://formal-law.github.io/hereby/#lost?case=1), clear the low-value presumption for the key and switch the person returning it. Shimon gets it back either way. Open **Which roles can the record leave out?** and select **Person handing it back**. Compare receipt with performance by the finder. Try `returned_to(*,מפתח,שמעון)` to see each sender separately. In the [ownership grid](https://formal-law.github.io/hereby/#lost?explore=owner), switch between `title_holder`, `entitled_to_possess` and `owner`. Change a right in **Settled facts** and check `common_owner` and `same_owners` to see which pairs of items are affected.
- [Withdrawal](https://formal-law.github.io/hereby/#contracts) distinguishes the time the offeree gives notice from the time the offeror receives it. In the sale example both withdrawals tie with the relevant event. Ask `can_revoke(מכר)` and `can_retract(מכר)` to compare the two independent tests.
- [Agency](https://formal-law.github.io/hereby/#agency) uses the same temporal construction for a right acquired before ratification. The reader recognizes two positive event predicates ending in time arguments on the same declared tick or day axis. Both events remain required. If either time is used elsewhere, the reader keeps both variables explicit.
- [Voting](https://formal-law.github.io/hereby/#knesset) names a tally directly only when the assumptions require exactly one value per key. Inspect “מספר המצביעים בעד” to follow that assumption. The comparison against half of 120 uses exact integer arithmetic. In **Guided example**, change the second reading from 61 to 60 votes in favour. Only one of the two thresholds still passes.

### Language and audience

Document language, display language and the naming conventions of a particular audience serve different purposes. [Locale adapters](locales.js) provide direction, controls and wording for the reader. The [catalogue](catalogue.py) supplies document titles and context-specific nouns. The current published projections use English and Hebrew vocabularies. Another language needs the corresponding checked prose support as well as a reader adapter.

For future generated examples, an audience vocabulary could supply a pool of names per type, such as ראובן and שמעון for anonymous people, and שעון קיר for an object. Assign names once per typed identity across the entire comparison, including counterexamples and their witnesses. Keep role descriptions separate, since the same person can occupy different roles. Preserve supplied names, expose the underlying identifiers, avoid collisions and fall back to unambiguous numbered terms. This is a design note. No generated aliases are assigned today.

With Playwright and Chromium available, run `node views/check-reader.cjs` after the build. The optional browser checks cover every edition, query round trips, missing or weakened uniqueness assumptions, Hebrew and English navigation, printing and phone layouts. The offline page itself has no Playwright dependency.


## Browse the collection

The [collection](catalogue.py) groups examples by region. Choose a region such as **#library?region=il** or **#library?region=us** to browse its books by topic. Combine this with the cited-text filter or search either language, an expression such as `floor_reversal`, a clause label or a source title. Press `/` to search from a book. Press Enter to open a single match. Return through the header to recover the filters. Open **…** to step through the matches or pick a book from the full collection.

The address identifies the selected edition. For example, `#overtime/drivers` opens the drivers’ reading. **Jump to a definition** moves to a predicate by name. On questions with interactive controls, a successful answer can also show the direct grounds and their witnesses. Following a ground takes you to that clause in the current view.

## Explore any book

In **Ask**, expand one answer and choose **Compare answers**. Search
for another question and add its answer. The numbered columns refer to
the questions above the table. Their argument values follow the words of
the selected language, even when those words introduce the recipient
before the item. Open a row with **+** to see choices sufficient to give
all those answers together. Removing any choice from a shortened example
would allow a different answer in at least one column. If that extra
search reaches its limit, the original example remains available.

Try **#lost?ask=owner_received(מפתח,שמעון)&ask=finder_returned_to(מפתח,שמעון)**.
Both possible rows agree about receipt. Only one attributes the handover
to the finder. The address bar keeps the questions in selection order
and the chosen reading. [Try both sentencing readings](https://formal-law.github.io/hereby/#sentencing?reading.reference-minimum=&ask=floor_reversal(attempt)&ask=comparable(attempt)).
Switching readings in Explore and returning to Ask updates the link.
Changing evidence or switching off a provision keeps the comparison
local. The address then identifies the book alone.
Use a concrete question for each `ask` in a comparison. A wildcard still
works for finding individual rows. Adding the same row twice selects
one column. A single leading backslash escapes a name as in a command,
so a literal leading backslash is written twice. The reader searches for attainable
combinations over the current selection, with a display limit of 128
questions and 128 answer rows. A limit or inconsistent selection yields
a diagnostic. See [contrast](../docs/formalization.md#reading-a-contrast)
for complete example settings on the command line.

Open **Ask → Record & checks** in any example, or pin a defined phrase and choose **Ask**. The result menu includes every declared conclusion. Select a row or matrix cell to see its direct grounds. Follow a clause back to the text. Pin a result to compare several relations while editing the same record.

- **Aiding an attempt** (`#sentencing?explore=available`) opens directly on `available`. Raise the minimum to 6. With the completed offence as reference, the pinned `floor_reversal(attempt)` now has two witnesses, 1 and 2. Switch to the principal at this stage (`#sentencing/attempt`) and both disappear. Choose **Both readings** to find which result depends on the interpretation. The [auditor](../examples/properties/bounds.law) defines the tests. The [record](../examples/properties/sentence-record.law) lists the positive whole years in scope. A first available term alone says nothing about the presence of a statutory minimum.
- **One registry slot** (`#registry/ties?explore=double_authorization`). Choose **Always no**. A counterexample gives enough settings to obtain two approvals. Select **Apply** to inspect that case. Switch to strict majority and repeat the check. Changing editions starts a new exploration.
- **Ledger** (`#ledger?explore=payable`). Choose **If … then …** and test fuel → meals. The two items depend on the same journey. There is no setting in which fuel is payable and meals are not payable for the same amount. Try rent → meals instead.

**Always yes** searches for a negative answer and **Always no** searches for a positive answer over the displayed arguments and matching records. **If … then …** fixes all other arguments, substitutes two values for one role, and searches for a single admissible record where the first tuple holds and the second fails. The count is of rows with a counterexample. Several records may witness the same failure. More complex properties belong in the book as ordinary definitions.

**Yes** and **No** hold throughout the remaining admissible records. **Depends** offers choices sufficient to replay either answer. An impossible combination of settings shows an error and clears the results. Edits to facts and provisions are local and shared across the readings examined by a rule. Selecting a finding filters the outer query. For example, an `across` rule can still examine alternative findings. Close the panel to return to the original text. The address identifies the book, edition, result and any named reading. Reloading resets other edits and filters.

### Compare readings

In **Guided example**, expand **Source & readings** to see the disputed passage, the positions attributed to each party or author, their reasons and the linked clause labels. A search for a passage ID, proponent or quoted phrase also finds the example in the collection.

In the explorer choose **Check → Compare readings**. The comparison holds the other inputs equal, including any local edits. It searches only records admitted on both sides. Each difference shows one direction of disagreement and enough choices to replay it on their common domain. For rows that agree, **Both · Depends** means the answer can still change with the shared facts.

- `#sentencing?explore=floor_reversal&compare=readings` compares interpretations of the reference minimum. Try changing the minimum to two.
- `#overtime?explore=protected&compare=readings` keeps both interpretations available to the rule. Switch to the dairy edition to compare books in which the interpretation is already settled.
- `#survival?explore=survived&compare=readings` compares two proof standards. The same letter can change the answer for both people.

The [catalogue guide](../docs/readings.md) explains identity, attribution, compatibility and the CLI query. The ordinary generated prose describes the rules. The author-supplied quotation and reasons are separately identified commentary.

### Test a reading

Open **Ask → Test a reading** (בירור פרשנות) in the original lost-property or overtime edition. Choose the language in the reader. Each case is a separate hypothetical, independent of the edits in **Record & checks**.

| Exercise | Candidates | Cases | Most yes or no answers needed to identify a listed candidate |
| --- | ---: | ---: | ---: |
| [Wallet with two owners](https://formal-law.github.io/hereby/#lost?interview=readings) | 4 readings | 12 | 2 |
| [Wallet with two or three owners](https://formal-law.github.io/hereby/#lost?interview=challenge) | 7 alternatives | 24 | 3 |
| [Maine overtime](https://formal-law.github.io/hereby/#overtime?interview=readings) | 2 readings | 3 | 1 |

**Unsure** sets a case aside and keeps every remaining candidate. Skips can leave several indistinguishable options. After a match use **Test another case** to challenge a prediction. If nothing fits, the marked answers form one conflict that would disappear if any member of that set were removed. Other conflicts may remain in the full history. Withdraw any answer to reconsider it.

**Save review** downloads a `law.interview/1` JSON file with the questions answered, model inputs, candidate identities, predictions, replies and any note. The link selects the exercise only. Replies and notes stay in memory in this page. Save before switching books or editions, reloading or resetting.

The [builder](interviews.py) uses the [judgment experiment](../experiments/judgments/README.md) to evaluate hypotheses over jointly admitted cases. The descriptions and their translations are editorial. **Model inputs** gives the book, target and settings to audit them. The larger wallet exercise includes a per-owner rule, a deliberate counting error and a simulated panel. Python takes the majority of three named readings for the panel. The other predictions come directly from Law.

The [browser](interview.js) chooses a question minimizing the worst remaining interview length over the available splits. The extra challenge favors an unused split. A match establishes agreement on the replies given. Unlisted readings could match them too. After building the collection, run `node views/check-interview.cjs` with Playwright and Chromium to exercise all 13 candidate paths and the review controls.

### A standalone copy without a dictionary

```sh
python3 -B views/audit.py books/ledger.law
python3 -B views/audit.py examples/properties/sentencing.parts --out .lake/terms.html
```

For a book in another directory, invoke the script by its path from there. For example, from `examples/challenges` run `python3 -B ../../views/audit.py fund.parts --out ../../.lake/fund.html`. Book and output paths resolve from the caller’s directory. The CLI also carries its own grammar. Lake tracks changes to [the grammar](grammar) when rebuilding the executable.

The first command writes `.lake/explore/index.html`. Both use the same controls as the collection. They need no catalogue entry, natural language vocabulary or named questions. The standalone page links directly to the compact source. Run `.lake/build/bin/law explore BOOK` for just the [portable program](../Law/Explore.lean).

Every displayed program contains the record, including closed-world defaults. Only share a page if the reader may see its complete contents. The catalogue is a set of public examples.

### What the browser checks

Lean checks, grounds and schedules each book. The export assigns a register to every parameter and every write. A read refers to the latest preceding write, including inside a recursive component or a replay. The exported assumption test still constrains edited inputs. A unary table with an explicit `count … = 1` assumption and only settled cells gets one selector. The remaining settled facts have checkboxes. If lifting the settled facts would prevent compilation, the explorer explains the restriction and uses the checked program with those facts locked.

The [browser interpreter](circuit.js) bounds each signed sum with exact integers. If nine votes suffice and ten are in favour, the answer is already settled however the remaining votes fall. Copies and negations of a single register share one contribution. In the [watch roster](../books/watch.law), one keeper works precisely when the other does not, so the count is always one.

If the bounds leave a question open, the interpreter selects an unsettled parameter and checks both values everywhere it occurs. The interval may include unattainable counts. **Depends** requires an admissible witness for each answer. Each witness records enough choices to ensure the answer and admissibility. The search is bounded and reports exhaustion separately. It does not assign probabilities or promise minimal witnesses. Run `node views/check-bounds.cjs` to compare partial records against all their completions and test the voting example with a budget of one evaluation.

After building the collection, run `node views/check-explore.cjs`. The [reference](Reference.lean) rebuilds printed books with the ordinary compiler and evaluates every output and ground over the relevant settings. The test compares these with the browser interpreter, including witness bindings, and recompiles examples with changed facts. This is a differential test. The [Lean proofs](../docs/kernel.md) cover the kernel, leaving JSON export and browser execution outside their scope.

### Reading a complete answer

A client can read a CLI answer without loading the book or the evaluator. Use [answer.js](answer.js) as a browser script or a CommonJS module. Give `readAnswer` the parsed object from [`ask --full-json` or `why --json`](../docs/books.md#asking-questions). The compact `ask --json` form omits the domain. Keep using it only where the admissibility test is already available separately.

```sh
.lake/build/bin/law ask books/dispatch.law 'needed()' --all north --full-json |
  node -e '
    const {readAnswer} = require("./views/answer.js")
    const question = readAnswer(JSON.parse(require("node:fs").readFileSync(0, "utf8")))
    const east = {finding:"east", value:true}
    console.log(question.at([east]))
    console.log(question.at([east, {finding:"west", value:true}]))
    console.log(question.at([east, {finding:"west", value:false}]))
  '
```

Dispatch requires exactly one caller. After hiding North the first call reports `incomplete` with West missing. The second is `excluded` because two visible depots called. The third says `yes`. With both visible calls false there is also a legal completion in which North called. A caller never supplies North to this projected query.

Read `question.parameters` for the complete list of free inputs. Attach a Boolean `value` to each, in any order. Keep the kind, name and both fields of a provider identity. The same spelling on a provision and a finding denotes different inputs. `at` returns `yes` or `no` only on admitted records. When reading `why` it also returns the active direct grounds with named witnesses. A direct ground refers to a single record before projection. The reader rejects a disabled provision as an active ground. It also rejects a positive answer with no active ground unless the record supplies a positive provider answer for the target itself. For example, an outside answer to `effective(Thu)` can establish that tuple directly. A positive `review(Thu)` still needs a route through the [review clauses](../books/mandate.law).

The reader checks structure and input identities. The answer alone cannot authenticate unused inputs or detect every change to a plausible condition. [The browser test](check-answer.cjs) compares all settings with a separate circuit evaluation. For a retained program and independent replay use [snapshots](../docs/amendments.md#saving-and-replaying-a-result).

## Inspect a phrase

Enable **Explain** in the rules view and hover, click or tap a phrase. In parallel mode both readings highlight the same part of the rule. Click to pin the explanation. Ctrl-click or ⌘-click follows a definition. With the keyboard, use Tab to reach a phrase, Enter to inspect, F12 or Ctrl-Enter to follow it and Escape to dismiss or return.

- In **Delivery charges**, select “owes” to see a verb agreeing with the sender. The Hebrew column uses its own agreement table. Select the minus sign to inspect the duration, then multiplication to see the resulting currency. See [types and grammar](../docs/types.md).
- Blue phrases test input facts. In **Survivorship**, select “is older than”. The entire phrase with two slots denotes `elder(y, x)`. Hebrew presents the slots in reverse order. Follow the phrase to its input declaration and evidence.
- A dashed underline marks a mentioned claim. In “the evidence establishes that A survived B”, select “survived” for the factual question and “the evidence establishes that” for the finding. Use **Inspect claim** and **Inspect outer phrase** to move between them. Negating the finding leaves the claim positive.
- Purple phrases name conclusions. In **Hearsay**, follow “is hearsay for” from the exclusion clause to the rule defining hearsay.
- Green roles lead to the place where they are bound. Rose values lead to a type declaration. The three counts in **Quorum** each introduce their own seat variable.
- Brown words and symbols express the grammar. Selecting a connective shows its operands and the formula they form. In **Land charges**, the “or” inside “money or money’s worth” belongs to the input phrase. It never becomes a logical alternative.
- A bracketed label identifies the ground. Select **Source** in the inspector to see the compact line for any phrase.

The mapping comes from the [Lean printer](../Law/Prose/Document.lean). It assigns identities before the vocabulary puts arguments in reading order. A phrase can therefore occupy several spans. The browser uses the identities to pair occurrences and follow bindings. The agreement check covers the rendered book. Human review is still necessary to judge the wording.

```sh
.lake/build/bin/law inspect cases/survivorship/rules.law he views/survivorship
```

The JSON contains the checked `page`, its ordered `blocks` and compact `source` lines. Each block has a source origin. A piece with a node identifies an occurrence, its kind and its expression. A target points to a declaration or binder. The optional text in `typing` gives a category, sort declaration or inferred measure. The `grammar` field identifies declared noun features and inflections. Predicate pieces carry their vocabulary pattern, and each argument carries its slot number. These locations describe this edition of the generated text. Whitespace and grouping punctuation can be plain text.

## Follow a concept between books

In **Council majority**, open **Shared definitions**. Follow `vote.passed` to the rule or choose **Competing plans** to see the same calculation applied to trustees. Change from a common panel to separate panels while keeping the signatures fixed. The example permits each trustee to sign one plan or neither. Both panels can authorize a plan.

The [builder](audit.py) compares formal sources for shared identities across the displayed books. It runs the attached contracts on the finite records before labelling properties verified. [Shared concepts](../library/README.md) describes the checks and their limits.

## Replay an amendment

In **Council majority**, select **Accept ties**. Compare the school result and the bridge ground. Try **Wording only** to see the changed electorate phrase in both languages. Select **Ballots cast** and tick Bo's objection. Use **Show a record where this changes** to load an example from the comparison.

In **One registry slot**, select **Accept ties**. Give Ada and Bo different plans. Both pass and none of the three entries is permitted. Give them the same plan. Filing it now works for this record. The warning remains because it covers every admissible record. The safeguard comes from a separate contract and the information requirement comes from `reports`.

The [amendment review](../docs/amendments.md) supplies the comparisons and examples. This reader pairs controls only for editions with identical admissible records and tuple rosters. The builder rejects differences in either and checks that it can evaluate the answer and domain with the available controls.

## Compare two scopes of uncertainty

In **Conflicting duties** click “No action works for every response”. The linked clause first asks for an action, then tests that one action against each possible response. Click “for every admissible answer to” to inspect the scope. Select **Brand-name maker** and compare all three answers. The same open response can cease to matter.

In **Overtime**, compare **Dairy reading** and **Drivers’ reading**. Is distribution a listed activity of its own, or a purpose of packing? The driver and someone packing solely for distribution trade places. The example treats packing for shipment as a separate activity. Select **Both readings** to see the last rule require exemption on every available reading. This protects both workers in dispute.

## Ask about the law

In **Equal treatment**, switch off the award to Ada. Residence still matters. Compare the auditor’s test on both facts with the charter’s test on the exam alone. Follow the second row to the rule, then follow the reference to unequal treatment and inspect the two occurrences of “passed the examination”. One refers to the current record and the other to a possible alternative. Switch off suspension to separate a breach from its remedy.

In **Succession to the crown**, change whether Ari survives John. This chooses a branch of the existing condition. Disabling the founding designation changes the law instead. Both tests use the same source and the engine’s decision trees. See [questions about a body of law](../docs/properties.md).

## Try the clerk’s questions

In **Which register to ask**, select a district and a reply. Change the district. The clerk must obtain a new extract before issuing a decision. The page walks the tree returned by `inquire --json`. The fixed list comes from `reports`. The table below shows conditions derived independently by the rules in the book. Follow the first row to see which reports are available at each step. In either language, inspect “agreeing with this one on” and each report that follows it.

In **Independent review**, turn off access to the original. The recording officer still has the original determination. Now turn off the power to correct the entry. The page evaluates the book’s `--vary` answers at the selected switches and strikes through the disabled switches in the guided example. The source remains intact.

## Follow a definition across files

In **Survivorship**, “the evidence establishes that” asks for an input. The short book has no facts about the times of death. Choose **Explore definitions** to open a separate example record. “Survived” now leads to the comparison of death times. “The evidence establishes that” leads to a different rule. Follow the proof standard to the rule for admitted support, then a report to its record. Toggle **Unopposed support** and **Any support** to see which answers change. Each question at the top links to its definition.

**Consent and time** and **Time of registration** use the same strict clock as **Evidence of survival**. **Evidence of a storm** shares its rules for admissible support. These are [illustrative interpretations](../docs/definitions.md) of the input relations in the short books. The original provisions remain unchanged.

```sh
book=examples/parts/survival.parts
.lake/build/bin/law publish "$book" en @ > survival.en
.lake/build/bin/law --prose en "@$book" source survival.en
```

The `@` form loads the client and library vocabularies. A comma-separated list selects explicit vocabulary tables. Each key must occur once. An assembled book's `inspect` output also includes `origins` linking declarations to component files. A key like `supply.r3` identifies the file that originally requested the input now defined by rule 3. The published page reads back as a single book. The manifest retains the division into parts.

## Reading styles

Each language has its own style. Try **Compact** English beside **Explicit** Hebrew in **Land charges**. Click the change count to inspect the next changed phrase. On “acquires a legal estate”, follow **From subject** to the person giving consideration. In **Gifts**, select “was delivered as a gift” and follow **From heading** to either party. Changing style keeps the record and the answers in place.

| Style | Wording rules |
| --- | --- |
| Explicit | Keep every role visible and spell out logical negation where a positive phrase exists. |
| Direct | Use the dictionary's direct negatives, such as “was not registered”. |
| Compact | Also carry roles from a heading and share a repeated subject where licensed. |
| Custom | Select any combination under **Choose wording rules**. |

The browser starts in Compact and remembers each language separately. A link such as `?en=coordination,negatives&he=explicit#charges` selects the initial styles. You can highlight changes and hide the delimiters around names on screen. Those delimiters remain in the editable text. Select an input to see how many rows default to no, how many explicitly say no and which are unsettled. Select a role to inspect its roster.

```sh
law=.lake/build/bin/law
book=cases/uk-land-charges/rules.law
"$law" publish "$book" en views/charges --style compact > /tmp/charges.en
"$law" --prose en views/charges source /tmp/charges.en
"$law" inspect "$book" en views/charges --style negatives,coordination
"$law" inspect "$book" en views/charges --styles
```

For `publish` and `inspect`, use `explicit`, `direct`, `compact` or a comma-separated subset of `negatives,headings,coordination`. Omitting the flag preserves the earlier printer default of `negatives,headings`. With `--styles`, the inspector checks all eight selections and returns changed blocks in `variants`. A changed phrase records its expanded wording, rules and keys in `change`. The `dictionary` maps those keys to the original file, line and spelling, even for a library term rebound by a client. A hidden role retains its binder. An inherited subject also has an `antecedent` pointing to its previous occurrence.

In [charges](charges), `subject legal_estate | 1 | 1` licenses the first argument as the subject in both languages. Give a different slot number where the word order changes, or `-` to disable sharing in that language. The slot must lead the positive template and remain first in any short form after the heading supplies its arguments. For example, full slot 3 becomes short slot 1 after two heading arguments. Mentions stay explicit. Two adjacent positive calls can share the same licensed bound role under `and` or `or`. Only `and` can continue a chain. A literal, another person of the same type, a compound alternative or a change of scope breaks it.

The reader tries every licensed interpretation, including the full and inherited forms. Style choices never resolve a collision. The printer rejects an ambiguous phrase or a page that fails to recover the original book. These checks protect the formal reading. A human still has to judge how a subject or a negation will be understood.

### Shorten a sentence

The `headings` rule uses short forms supplied by the book's vocabulary. The heading itself stays explicit. In **Hearsay**, check which hearing supplied the missing role, then inspect the separate judgments of admissibility by purpose and the act of admission.

```sh
law=.lake/build/bin/law
book=examples/contexts/gifts.parts
full=views/parties,views/delivery,views/order
short=$full,views/brief-gifts
"$law" publish "$book" en "$short" > /tmp/gifts.en
"$law" --prose en "$short" publish /tmp/gifts.en he "$full"
```

For a predicate with a named signature, write `short` and its name, then use the fields you want to keep. For example, a posting rule might already identify the addressee and site in its heading.

```text
language | en
sent(from:Person, to:Person, item:Item, site:Site) | $(item) was sent to $(to) by $(from) at $(site)
short sent | $(item) came from $(from)
```

The short sentence still expresses `sent(from,to,item,site)`. Fields 2 and 4 must refer to the heading roles `to` and `site` of the declared sorts. The printer checks the actual arguments. The reader restores the two roles at their original positions, even though the sentence puts field 3 first. The short form must keep at least one field and omit at least one. Each retained field occurs once. An inherited role cannot also serve as an omitted subject in a coordination.

Positional entries can inherit a prefix. The table entry `short delivered donor donee` permits a short form when the call starts with the heading's donor and donee in that order. The remaining slots in the shorter template start at `$1`. For `delivered(donor,donee,item)` the visible slot is the item. In both forms, a reversed pair, literal participant or locally introduced witness in an inherited slot requires the full wording. An ambiguous reading fails. Templates containing a mentioned claim keep their full form.

The reader restores the arguments from the heading. The printer checks the resulting book including evidence, labels and argument order. The inspector receives both the full signature and the omitted role occurrences with links to their binders. The separate [projection experiment](../docs/definitions.md#can-a-record-discard-a-role) asks what would happen if someone discarded the corresponding input columns.

## Amend a sentence

These commands work in Bash from the repository root. The [original](../Law/Examples/Survivorship.lean) is a Lean definition with two disputed findings, one settled fact and a restriction on the evidence.

```sh
lake build law Law.Examples.Survivorship Law.Examples.Quorum
law=.lake/build/bin/law
d=$(mktemp -d)
lake env lean --run views/Example.lean survivorship > "$d/start.law"
"$law" publish "$d/start.law" he views/survivorship > "$d/before"
sed 's/‹אדם א׳› צעיר יותר מ־‹אדם ב׳›/‹אדם ב׳› צעיר יותר מ־‹אדם א׳›/' "$d/before" > "$d/after"
"$law" --prose he views/survivorship publish "$d/after" en views/survivorship
"$law" --prose he views/survivorship distinguish "$d/before" "$d/after" 'survived(wife,husband)'
```

The last condition in the edited English ground reads “‹person A› is older than ‹person B›”. Both roles have type `Person`. The Hebrew wording uses “younger” and reverses the arguments. The unchanged clause label identifies which ground was amended.

The husband is older in this record. In the original book the wife counts as having survived unless the contrary order is established. In the amended one she needs proof. The books disagree exactly when neither order is established, `¬?hers ∧ ¬?his`. A record establishing both orders violates the visible assumption.

## Change the rule without changing the answers

```sh
lake env lean --run views/Example.lean quorum > "$d/quorum.law"
"$law" publish "$d/quorum.law" en views/quorum > "$d/inclusive"
sed 's/is at least/exceeds/' "$d/inclusive" > "$d/strict"
"$law" --prose en views/quorum distinguish "$d/inclusive" "$d/strict" 'quorate()'
"$law" --prose en views/quorum source "$d/strict"
```

The two comparisons agree for all 32 records. Three times the attendance cannot equal ten. With six seats, four members would separate the rules. The source check detects the changed comparison even on five seats.

## How to read a page

- A line beginning with `!` restricts the possible records.
- A heading names a conclusion and introduces its roles. A scope line beginning with `>` can limit its applicability.
- Each bracketed label starts an alternative ground. A clause witness after the label ranges over its type and appears in `why`. Parentheses preserve nesting. The explicit connectives carry the meaning across line breaks.
- After `---` comes the finite vocabulary of types, input declarations and evidence in compact notation. The reader rejects rules and assumptions in this appendix.

`publish` and `source` reconstruct the book from the printed result and check the structure before emitting it. They accept drafts. Use `check` to validate a book for execution. For example, `"$law" --prose he views/survivorship check "$d/after"` validates the amendment. For byte-level preservation of spacing and comments while translating keywords, use `transcribe`.

## Vocabulary and trust

[Grammar](../lexicons/grammar) provides common forms. Each remaining table supplies terms for a subject. A column selects a language. The reader can use a table with just the requested language. Add corresponding columns to the grammar and the terms for another language that fits these constructions.

| Entry | Interpretation |
| --- | --- |
| `role x Person` | A visible name for a typed variable. Use a distinct name for each role. |
| `value wife` | A named constant. |
| `type Seat` | The type named by a size expression. |
| `elder` | A phrase with one slot for each argument. The numbers in `$2` and `$1` specify positions in the relation. |
| `before(u:Time, v:Time)` | A phrase tied to an ordered declaration. Use `$(u)` and `$(v)` to refer to its fields. |
| `!established` | An optional negative phrase for the same predicate. |
| `claim actually_survived Person Person` | The wording and argument types of a claim when another expression mentions it. |

### Name the participants

Prefer a checked signature when two fields could be exchanged. The
[request](../cases/il-lost/premises.law) has two people. Copy its signature
once into the first column of the [vocabulary](lost).

```text
language | en | he
delivery_request(requester:Person, item:Item, addressee:Person) | $(requester) requested delivery of $(item) from $(addressee) | $(requester) דרש מאת $(addressee) את מסירת $(item)
```

At the call `delivery_request(occupier,i,finder)`, the requester is the
occupier. The addressee is the finder in both languages. Other calls can
supply different people. Each full phrase uses every field once. A verb
can also refer to a field for agreement, as in
`$(sender) [verb deliver $(sender)]` in [typed](typed). That reference
causes no extra mention of the sender.

The key uses the same names, order and sorts as the input or definition.
Publication and reading a controlled page both check this against the book.
If an edition reorders the fields, review the new signature and update the
key. Named slots then follow their fields. Positional slots such as `$2`
always follow the new order, so check them by hand. A direct negative
can use the same signature with a leading `!`. Library bindings qualify
the predicate and substitute local sorts, preserving the original row for
inspection. See [order.terms](../library/order.terms).

A bare key continues to use positional slots. A phrase can still describe
the wrong event or assign the wrong word to a correctly named participant.
See the [plan for readable law](../docs/naturalization.md) for how to test
those choices.

The [collection test](../checks/test-reading.mjs) checks for a signature
on each full positive and negative predicate row with two fields of the
same sort. This includes rows that acquire two people through a context
such as [donor and recipient](../examples/contexts/gifts.parts). The
publisher checks the field order against the assembled declaration.
Positional phrases remain available to other books. A signature cannot
disambiguate two legal interpretations of the same relationship.

### Mention a claim

Three rows from [survivorship](survivorship) distinguish an assertion from a mention.

```text
actually_survived | $1 died after $2 | $1 מת אחרי $2
claim actually_survived Person Person | $1 survived $2 | $1 נותר בחיים אחרי $2
established | the evidence establishes that {actually_survived $1 $2} | הוכח כי {actually_survived $1 $2}
```

The reader expands the braces into an ordinary template for `established`. The inspector also keeps a separate occurrence for the claim. The numbers in braces select arguments of the surrounding relation. In [deaths](deaths), `order_claim` uses slots 2 and 3 because the first slot names the assertion. The printer checks the types and links to the factual predicate when the book declares it. Otherwise it marks the claim as wording only.

A mention introduces no additional premise. Reading the sentence still recovers `established(x,y)`. A book can explicitly require the truth of the claim too, as the definition of `correct` does in [order-of-death.law](../examples/parts/order-of-death.law). This vocabulary supports one mention per template. The wording and choice of factual predicate are subject to review.

[Publication](../Law/Publish.lean) compares ordered declarations, labels, bindings, guards, formulas, assumptions and evidence including polarity and shared finding names. [The sentence reader](../Law/Prose.lean) uses only the page, grammar and [vocabulary](../Law/Prose/Vocabulary.lean). The check runs for each publication. There is no theorem for all grammars or guarantee that a phrase faithfully conveys its intended meaning. Keep the vocabulary with the text and review both. Two reviewers who disagree about a term may agree on the entire recovered tree.

This experiment uses a shared grammar with localized terms and argument order. A role name has one sort per vocabulary. Reserve “curly quotes” for words inside an atomic phrase. An alternative that can change the answer belongs in the rule, even when it shares most of the sentence with its neighbour. Missing forms, unrepresentable evidence expressions and failed recovery are errors. The reader accepts controlled sentences. It does not interpret arbitrary legal prose.

## Examples

| Terms | Source |
| --- | --- |
| [survivorship](survivorship) | [Two people and an unknown order](../cases/survivorship/rules.law) |
| [parties](parties), [delivery](delivery), [order](order), [brief-gifts](brief-gifts) | [Gifts with explicit parties](../examples/contexts/gifts.parts) |
| [hearings](hearings), [brief-hearings](brief-hearings) | [Two hearings](../examples/contexts/hearings.parts) |
| [gift](gift), [responses](responses), [order](order), [delivery](delivery) | [Consent and time](../examples/parts/gift.parts) |
| [gift](gift) | [Hebrew source](../cases/il-gift/rules.law), read with `--lexicon lexicons/he.txt` |
| [wording.terms](../examples/issues/writing/wording.terms) | [Written gifts and land transactions](../examples/issues/writing/example.parts) |
| [charges](charges) | [A charge relative to a purchaser](../examples/parts/purchasers.parts) |
| [sentencing](sentencing) | [Aiding an attempt](../examples/properties/sentencing.parts) |
| [hearsay](hearsay) | [Two purposes and a scope condition](../cases/us-hearsay/rules.law) |
| [overtime](overtime) | [A disputed reading of a list](../cases/me-overtime/rules.law) |
| [preemption](preemption) | [Absence of a common action](../cases/us-preemption/rules.law) |
| [quorum](quorum) | [Counting and an exact ratio](../books/quorum.law) |
| [grants](grants) | [A proposal, a charter and an audit](../examples/properties/grants.parts) |
| [succession](succession) | [A founding designation and succession](../examples/properties/family.parts) |
| [inquiry](inquiry) | [Choose a register after a first report](../books/inquiry.law) |
| [review](review) | [Separate access from the power to correct](../books/review.law) |
| [ledger](ledger) | [A sum over pairs](../books/ledger.law) |
