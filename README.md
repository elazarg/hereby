# Hereby

Write a finite set of rules. Ask what follows, which facts or provisions the answer turns on, and what someone can do with the information available to them.

The starting point is an ordinary question about a tuple. The answer is a condition. A clause application has its own condition, so the reason can change even when the answer stays the same.

Hereby is a finite relational language and evaluator written in Lean. The author supplies a reading of a rule, the people and objects in scope, and the evidence policy. Hereby computes the consequences within that model. A missing entry can mean false, an open question or an error, depending on the declaration.

The command is `law`, the Lean namespace is `Law` and book files use `.law`. See the [repository layout](docs/repositories.md) for how the language, reader and lawbooks fit together.

Hereby shares a logic programming foundation with the [Game Description Language (GDL)](docs/gdl.md). An optional experiment uses GDL-II's model of simultaneous moves and private observations. It compares what participants learn in two procedures with an independent GDL-III engine. Ordinary books need no players, turns or payoffs.

Explore the [legal standard library](library/legal/README.md). Two books import the same definition of duty performance under a Hebrew name. Does dispatch suffice, or must the notice arrive?

Try [four small challenges](examples/challenges/README.md). Which batch should be recalled if the display might be reversed? Can a signature be effective before a handover? Can two objections to a vote both succeed? Do two flood losses share a payout cap? Then combine the vote and the loss calculation to test who can release the payment.

See [references to other law](examples/environment/README.md), [one dispute across several laws](examples/issues/README.md) and [what each of the 22 source examples decides](docs/semantics.md). The [design](docs/design.md) explains where each kind of definition belongs.

**For contributors** follow the [roadmap](docs/roadmap.md#0--reproduce-the-baseline) to reproduce the current baseline.

## Try it

Use the Lean version in `lean-toolchain`. The main package has no external library dependencies.

```sh
lake build
lake test
law=.lake/build/bin/law
"$law" why books/market.law 'covered()'
"$law" ask books/market.law 'covered()' --all pass
```

A trader arrived late and paid one crown. Without a pass the delay counts against her. With a pass she owed two crowns, so the shortfall counts instead. A notice must name a ground that actually applies. The author chooses whether to name delay (`d`) and shortfall (`s`). The pass is disputed.

```text
covered()  (if ?d then (¬?pass ∨ ?s) else (?pass ∧ ?s))
  8.4 At least one [g=D]  (?d ∧ ¬?pass)
  8.4 At least one [g=S]  (?pass ∧ ?s)
```

Quantifying over the pass gives **`?d ∧ ?s`**. A notice naming both works in either reading. Asking about either *particular* ground with the same quantifier gives `never`. The difference comes from where the witness is chosen. See the complete [market book](books/market.law).

Use [a snapshot](docs/amendments.md#saving-and-replaying-a-result) to save a question or comparison with the assembled books. A separate checker tests the answer and its examples against the saved programs, including records that only one version admits.

## Does the book mean what its words suggest?

The owner got the key back. [Did the finder return it?](https://formal-law.github.io/hereby/#lost?ask=owner_received(מפתח,שמעון)&ask=finder_returned_to(מפתח,שמעון)) The same example
can answer several questions together and show a record for each possible
combination. See [which claims can come apart](docs/formalization.md#which-answers-can-hold-together).

```sh
"$law" contrast examples/parts/lost.parts 'owner_received(מפתח,שמעון)' 'finder_returned_to(מפתח,שמעון)' 'finder.met(ראובן,מפתח)'
```

Ada filed a licence application in Bo's name. [Whose filing duty did she meet?](https://formal-law.github.io/hereby/#filing?ask=credit.personal(Ada,licence)&ask=duty.met(Ada,licence)&ask=duty.met(Bo,licence))
Select a row to see one record that gives those answers. Then [inspect
the filing rule](https://formal-law.github.io/hereby/#filing?rule=credit.via&inspect=represents)
to see how the local applicant and filer correspond to the party and
actor in the [shared definition](examples/relations/README.md#who-acted-and-whose-duty-was-met).

In [Lost property](https://formal-law.github.io/hereby/#lost?case=1), make the police notice late. The finder has yet to perform the duty for the watch. Permission to deliver to the police remains. Now switch the recipient to the municipality. The permission disappears. Select [the police](https://formal-law.github.io/hereby/#lost?rule=qualifying_act&inspect=@IsraelPolice) to see which rules name that institution. The [formalization guide](docs/formalization.md) shows how to test the connection and how a well-typed book could get it wrong.

## When the law asks about alternatives

A rule can ask whether there is one action that works whatever another party does. In the [manufacturer example](cases/us-preemption/rules.law) the manufacturer chooses the action while the contents of the original label remain open.

```text
define preempted()
  under "No independent compliance" if not some a:Action (across every (brand_strengthened()) (lawful(a)))
```

```sh
"$law" ask examples/parts/generic.parts 'conflict()'
"$law" ask examples/parts/generic.parts 'preempted()'
"$law" ask examples/parts/brand.parts 'preempted()'
```

The first answer is `¬?stronger_label`. The second is `always`. The third is `never`. The [guide](docs/books.md#alternatives-inside-a-rule) explains the order of the two choices, how settled facts behave and how to refer to a particular ground.

What if the state duty were withdrawn? [Joint compliance](examples/duties/README.md) separates removing a requirement from deleting the only way to satisfy it. Try `"$law" why examples/duties/warnings.parts 'joint.excluded(keep)'` to see which standards rule out keeping the warning. The same library checks competing demands on a finder and Jo's choice of a filing below.

## What can the clerk do?

```sh
"$law" plan books/filing.law feasible
"$law" plan books/filing.law feasible visible
"$law" reports books/filing.law feasible visible cleared letter
```

Exactly one of Cy and Di released a claim. Jo must file for the other person and respect both the budget and the deadline. Without a report, the first command shows the two cases that rule out a common filing. With the visible release, the second gives an action for each observation.

```text
policy exists (visible)
  true tuples [visible(Cy)] → [feasible(Di)]
  true tuples [visible(Di)] → [feasible(Cy)]
```

The third command returns `(visible ∨ letter)`. Either report suffices. The `cleared` report says one release occurred, which is already certain. The [three-action book](books/triple.law) shows why looking only for incompatible *pairs* of cases fails.

## What properties does a law have?

An [example charter](examples/properties/charter.law) requires a grant decision to depend only on exam results. It compares two applicants in possibly different records. A separate provision specifies what a breach does to payments.

```sh
g=examples/properties/grants.parts
"$law" ask "$g" 'personal()' --vary 'Named award' --vary Residence
"$law" ask "$g" 'breach()' --vary 'Named award' --vary Residence
"$law" why examples/properties/family.parts 'king(Cy,2)'
```

A residence preference can treat names symmetrically and still breach the charter. A succession rule can name a founder and treat later candidates symmetrically. See [questions about a body of law](docs/properties.md) for the distinction, the two fictional constitutions and the experimental test of renaming.

## Which question comes first?

A permit depends on clearance in the applicant’s home district. The two registers can disagree. Which reports must the clerk request?

```sh
"$law" reports books/inquiry.law correct east west district
"$law" inquire books/inquiry.law correct east west district
```

A fixed list needs **all three**. With follow-up questions, **two** suffice. Ask for the district, then consult only its register. The engine discovers this order from the acceptable decisions and the three reports.

The [book](books/inquiry.law) independently tests what the clerk can do at each step. In the rule below, `d` is the register already selected. A decision is safe if it is correct in every admissible record with the same two replies.

```text
define safe(d:District, a:Decision)
  under "After the extract" if across every record matching (district(), extract(d)) (correct(a))
```

[Independent review](books/review.law) separates access to information from authority to act. Try varying both powers.

```sh
"$law" ask books/review.law 'independent()' --vary Correction --vary 'Independent access'
```

The result is `(§Correction ∧ §Independent access)`. A second copy of a possibly mistaken entry adds no information.

Can changing one line on a receipt change what a courier can guarantee? In the [interaction experiment](experiments/interaction/README.md), both editions allow the same filings and give each filing the same effect. Only one lets the courier reliably comply. The [GDL comparison](docs/gdl.md) explains why a participant's remembered observations and the reports an official may rely on can differ.

## Check what a rule can say

```sh
"$law" types examples/typed/delivery.law '5:Rate * (4:Date - 1:Date)'
"$law" verify examples/typed/delivery.law examples/typed/delivery.contract
```

The charge is measured in crowns. The checker rejects a reversal of the sender and recipient roles and a comparison of money with elapsed time. The contract checks a separate promise that each late delivery has exactly one charge. See [types, agreement and contracts](docs/types.md).

A [manifest](docs/types.md#checks-inherited-through-composition) can attach its own checks with `contract FILE`. Run `"$law" verify examples/challenges/dispatch.parts` to check both custody and the signature required for each release. Giving a second file to `verify` tests just that contract. Each file needs a declaration or property. Use [`--json` and `--expect FILE`](docs/types.md#keep-a-reviewed-list-of-obligations) to detect a missing obligation. A separate [coverage property](docs/types.md#can-the-trigger-occur) checks whether a release is possible for each parcel.

## Check a wide record

A [board](experiments/scale/register.law) selects at most one topic a year. A reporting duty arises if that topic appears in the bulletin. Can the archive discard the topic and keep just the publication year?

```sh
book=experiments/scale/register.parts
"$law" --backend sat verify "$book"
"$law" --backend diagram forget "$book" bulletin published.topic
"$law" --backend sat forget "$book" required published.topic
"$law" --backend diagram preserve "$book" required --from bulletin
```

The [contract](experiments/scale/register.contract) holds across all six years. A list of years tells us when a bulletin appeared. It cannot tell us whether the board's selected topic appeared. Try the third command to see two records that agree on the selection and bulletin years but disagree about the duty. The fourth gives the reader only the bulletin table, so even the selections can differ.

[Who can write the report?](experiments/observations/bulletin.md) A sender who sees both tables can restore every answer with six bits. A publisher who sees only the notices needs 42 bits in the worst case for a single fixed-length message. Try the two checks for what the reader can recover and what the publisher can compute.

These [opt-in backends](experiments/scale/README.md) can check the 84 open cells without listing every record. The default enumerator still counts records and summaries within its 16-bit limit. SAT uses GNU `timeout` and the active Lean toolchain's CaDiCaL or a [chosen solver](experiments/scale/README.md#choosing-a-sat-solver). The diagram method runs in process.

## Share definitions across books

Two statutes can both define `effective()` under a clause called `1 commencement`. [Give each statute a name](docs/definitions.md#link-two-statutes) to ask about them independently. Try `"$law" trace examples/statutes/linked.parts second.effective` to see exactly where one statute starts relying on the other.

```sh
d=examples/decision
"$law" concepts "$d/council.parts" "$d/trustees.parts"
"$law" verify "$d/council.parts"
"$law" distinguish "$d/council.parts" "$d/participants.parts" 'vote.passed(park)'
```

A council and a trust share one definition of a strict majority. Each supplies its own electorate. The park motion changes outcome exactly when Bo abstains. [Shared concepts](library/README.md) explains identities, parameter bindings, contracts and reusable language tables. The [trust example](examples/decision/README.md) shows how two valid majorities can jointly defeat a separate safeguard.

The [equipment desk](examples/relations/README.md) combines selection of the next sitting, performance by the right parties and an assessment of possession. The [role key generator](library/authoring/README.md) shows how two leases can share a flat while keeping tenants and notices separate.

[Exact allocation](library/quantity/README.md) uses the same calculation for a payment and an independent check on a joint account. Ask `division.missing(rent)` when a payment appears to give the creditor nothing. A positive share can be impossible to express at the selected precision.

## What changes if a tie can win?

```sh
"$law" review "$d/council.parts" "$d/council-half.parts" vote.passed
"$law" review "$d/pair.parts" "$d/pair-half.parts" disposition
"$law" reports "$d/pair-half.parts" disposition approval vote.passed
```

The school motion now passes. The bridge passes either way, on different grounds. At the trust, Ada signs East and Bo signs West. Both plans now pass. The register has one slot and must record every approval. Even knowing all the votes leaves the registrar with no permitted entry.

[Review an amendment](docs/amendments.md) explains how to distinguish a changed answer, a changed reason and a changed set of admissible records. The [amendment report](examples/decision/REPORT.md) follows the change through both clients and their separate safeguards. [Replay the evidence](examples/decision/impact/README.md) with an independent reader.

Two controls show why the comparison matters. In [one edit](examples/decision/README.md#can-a-contract-pass-because-records-disappeared) the safeguard passes because all six blocked records disappear. In [another](examples/decision/README.md#can-a-longer-list-leave-the-registrar-less-informed) the registrar receives a different list. Every record still has exactly one permitted entry. The list no longer shows which one to make. [Allowing referral](examples/decision/README.md#can-the-registrar-choose-safely-without-knowing-every-option) restores a safe response while leaving some options unknown.

```sh
"$law" domains "$d/pair-half.parts" "$d/no-split.parts" disposition
"$law" plan "$d/notice.parts" disposition notice.passed
```

Before relying on agreement, inspect the [shared evidence](docs/amendments.md#what-is-being-compared). Matching output types alone cannot tell you whether two inputs named alike measure the same thing.

## Read and amend a rule

Try `node checks/edition.cjs` after building Hereby to reproduce the [overtime example](examples/edition/README.md). It connects a source passage, two readings, their English and Hebrew projections and the grounds for each result. Use `node checks/edition.cjs --replay .lake/overtime.edition.json` to check the saved calculations without invoking the compiler.

```sh
"$law" publish cases/survivorship/rules.law he views/survivorship > reading.he
"$law" --prose he views/survivorship publish reading.he en views/survivorship
"$law" --prose he views/survivorship source reading.he
```

The Hebrew page says that A is younger than B. The English page says that B is older than A. Reading either restores the same roles, clause label and rule. Edit the sentence to reverse the two people and `distinguish` can find a record where the result changes.

[Export a book for offline reading](views/interface.md) with a portable renderer that needs no Lean installation.

Run `python3 -B views/audit.py` to build the [bilingual reader](views/README.md) in `.lake/audit/index.html`. Browse the [published collection](https://formal-law.github.io/hereby/) by region, expand a book in the side panel or search in either language. Books open on the generated rules. Choose **Source** to compare a cited passage. Try **Aiding an attempt** to [test a sentencing property](docs/properties.md#can-a-helper-face-a-higher-minimum-sentence) under two readings, or **Council majority** and **One registry slot** to replay an amendment. Hold Ctrl or ⌘ for temporary highlighting or enable **Explain** to inspect expressions and their argument bindings. Ctrl-click or ⌘-click to follow a definition. Press **Q** to ask a question.

Choose **Explore all results** to change facts, disable clauses or find a counterexample to an implication between two rows. To [explore your own book](views/README.md#explore-any-book) without a vocabulary or custom interface, run `python3 -B views/audit.py books/ledger.law` with your path in place of `books/ledger.law`. Open `.lake/explore/index.html`.

Choose a [reading style](views/README.md#reading-styles) independently for each language. In **Land charges**, compare Compact English with Explicit Hebrew. Click the change count to see the full phrase, the vocabulary entry responsible and where a missing subject came from. Every style must read back as the same book.

[From rules to readable law](docs/naturalization.md) explains which words an author needs to supply, how to [name the participants](views/README.md#name-the-participants) in a bilingual vocabulary and how to test whether a reader understood the rule.

[One rule, several languages](docs/reading-design.md) shows how one [sentence planner](experiments/planner/README.md) prints rules in English, Hebrew and German, accepts a sentence only if it reads back as the rule, and lets two books share a phrase even when they define it differently. [Compare its sentences with a statute](https://elazarg.github.io/hereby/sentences/), then try to tell similar rules apart.

Can we also write the law that way? The [drafting experiment](experiments/drafting/README.md) lets you change “that owner” to “another owner” in a controlled sentence, compile the result and find a case where the answers differ. Try the reverse direction by generating Hebrew clauses directly from the lost-property book.

## Open up a definition

```sh
"$law" trace examples/parts/survival.parts survived
"$law" why examples/parts/survival.parts 'evidence.supported(HusbandLast)'
"$law" distinguish examples/parts/survival.parts examples/parts/alternative.parts 'survived(wife,husband)'
```

Use [named readings](docs/readings.md) to track where interpretations come from and compare them while holding the facts fixed. Try `.lake/build/bin/law readings examples/properties/sentencing.parts --on 'floor_reversal(attempt)'`. The catalogue belongs to the manifest. The same rules and record run without it.

The short book takes “the evidence establishes that” as an input. The expanded book supplies a rule for it. A log supports one order of death and a letter disputes it. Two standards of proof change the legal result exactly when the letter is admitted. The actual order of death can vary independently.

[Where a definition belongs](docs/definitions.md) follows that chain from the provision through a chosen interpretation and shared rules to the record. It also covers consent, priority in time and proof of an exception.

## Which roles matter?

```sh
g=examples/contexts/gifts.parts
"$law" forget "$g" completed delivered.receiver
"$law" forget "$g" handed_over delivered.sender delivered.receiver
```

Ari hands the ring to Noa in one record and Dan in another. Dan rejected the gift. Losing the receiver changes what we can tell about completion. Keeping just the item still suffices to tell whether anyone handed it over. Compare [omitting words in a sentence](views/README.md#shorten-a-sentence) with [discarding a role in a record](docs/definitions.md#can-a-record-discard-a-role).

Sometimes the **question** changes while the underlying transaction stays the same. In the [five-book example](examples/issues/israel/civil.parts), an exception concerning repairs can leave the tenant's status intact. The manifest says [which inputs vary](docs/definitions.md#which-facts-change-with-the-question) and [which question each external call may ask](docs/definitions.md#can-another-rule-ask-the-wrong-question).

## Restrict possible records

```sh
"$law" possible books/dispatch.law
"$law" ask books/dispatch.law 'needed()' --full-json
"$law" why books/dispatch.law 'needed()'
"$law" reports books/dispatch.law deliver northern eastern western
```

[Dispatch](books/dispatch.law) gives each depot its own finding. The assumption `count d:Depot (called(d)) = 1` leaves three possible records. A courier is always needed. Any two of the three reports tell the courier where to go.

In `--full-json`, read `domain` first. The `condition` is meaningful only there. The [compact answer](docs/books.md#asking-questions) here is just `true` and omits the restriction to one depot.

## Audit in another vocabulary

```sh
"$law" transcribe books/market.law lexicons/he.txt > market.he.law
"$law" --lexicon lexicons/he.txt why market.he.law 'covered()'
"$law" --lexicon lexicons/he.txt transcribe market.he.law -
```

The parser accepts a dictionary of keyword spellings. Identifiers, provisions, comments and evidence keep their author's words. A dash selects the default vocabulary. [Hebrew](lexicons/he.txt) is one data file. A new dictionary needs no Lean changes. This is controlled notation with shared syntax. A different grammar can construct the same `Law.Book` directly.

## Where to look

- [Writing books and running queries](docs/books.md) covers evidence, witnesses, recursion, aggregates, coverage and the command line.
- [How to model a law](docs/modelling.md) is for somebody who has the enacted text and has not seen this project.
- [What the language cannot do, or does silently](docs/limits.md) lists the current limits, each with a small example.
- [Meaning and verification](docs/kernel.md) gives the proof boundary, the comparison with the first generation and the limits of this implementation.
- [Interaction](experiments/interaction/README.md) follows knowledge through private and public moves. Its assembly votes on a replacement for its own voting rule.
- [Selectable backends](experiments/scale/README.md) search for counterexamples with checked SAT evidence or evaluate nested alternatives using decision diagrams. The [design notes](docs/scale.md) describe the remaining proof obligations.
- [What can a library safely forget?](experiments/observations/README.md) tests whether a set of published tables determines the answers and grounds its clients need.
- [Methods from programming languages, databases and constraint solving](docs/methods.md) surveys 45 techniques and proposes four experiments, from partial answers to cheaper evaluation.
- [How would we find out that we formalized the wrong rule?](docs/borrowings.md) draws on experimental design, jurisprudence, social choice and other fields. Try the bilingual [wallet interview](https://formal-law.github.io/hereby/#lost?interview=challenge) or [overtime interview](https://formal-law.github.io/hereby/#overtime?interview=readings). Decide a case, see which readings remain and test the match on another case.
- [What does this name assert?](experiments/assertions/README.md) gives a statute, a constitution and the rules of chess one small grammar in two languages.
- Challenge a result by [changing who is on the roster](experiments/populations/README.md), [checking whether someone can secure an entitlement](experiments/access/README.md) or [recoding grades, dates and prices](experiments/invariance/README.md).
- [Comparing larger books](experiments/bitsets/README.md) searches batches of assignments for a single disagreement and replays the witness in both books.
- [Metatheory](https://github.com/formal-law/normative-metatheory) is an independent research project on law, morality and conventions. The [realization proofs](experiments/realization/README.md) import both libraries. The executable still has no external library dependencies.
- [Confidence](experiments/confidence/README.md) asks what stated judgments about shares of weighted records settle. The kernel lists the records and gives none of them a weight.
- [The previous generation](archive/v1/README.md) is a separate Lake project. The tag `v1` preserves its original layout. The [conditional experiment](archive/v1/experiments/conditional/README.md) and [Bayesian evidence experiments](archive/v1/experiments/confidence/README.md) live with the code they use.

The [evidence guide](docs/book-review.md) gives examples where fluent wording or missing evidence can conceal a modeling choice. [Inspect the record](docs/books.md#inspecting-the-record) with `audit`, reopen selected facts together with `reopen` or check a computed result against a finite type with `value ... --into`.

Run `bash checks/stability.sh` for the Lean tests, the [22 source cases](cases/README.md), the runner checks and amendment replays. Add `--legacy` for the archived comparison, `--reader` for replay and browser checks, `--external` for the [SQLite pilot](examples/calendar/README.md#an-independent-calculation) or `--research` for the drafting, judgment, population, access, interaction, invariance, bitset, observation, solver, diagram and confidence experiments. Use `--all` to include those four groups. With a separate lawbook checkout, `--israel PATH` adds the pinned civil-law comparison. See the [prerequisites](docs/roadmap.md#0--reproduce-the-baseline) and the [separate external GDL check](experiments/interaction/README.md#compare-with-an-independent-gdl-engine).
