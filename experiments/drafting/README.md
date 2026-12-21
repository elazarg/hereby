# Can the author write the provision directly?

**Research question.** Can a small set of drafting constructions make it
easier to express the intended rule than writing a relation and designing
its wording separately? There is no proposal here to change the meaning of
a Hereby book.

**First result.** In the fragment we tried, generation and editing can
share a grammar. The same nine Hebrew grounds came from two directions,
one starting at an existing Hereby assembly and the other at a draft.
This makes a controlled editing view worth pursuing. It leaves little
reason to require every author to switch languages. The experiment has
no effect on the compiler or the published reader.

## Try one edit

Use Python 3.10 or newer. From the repository root, run

```sh
lake build law
cd experiments/drafting
python3 -B draft.py handover/same.en --to he
python3 -B draft.py handover/same.en --explain
python3 -B draft.py handover/same.en --compare handover/any.en 'met(Ada,Ring)'
```

Here is [the source](handover/same.en). The heading names the two
parameters of the question. A caller supplies the finder and the item.

> The finder met the requirement for the item<br>
> if the finder handed the item to an owner of the item<br>
> and notified that owner about the item.

The Hebrew version, generated without a Hebrew draft, reads

> המוצא יצא ידי חובתו לגבי האבדה<br>
> אם המוצא מסר את האבדה לאחד מבעלי האבדה<br>
> וכן הודיע על האבדה לאותו אדם.

`--explicit` repeats the subject in the translation. `--explain` shows
each field's source, including the omitted sender. The recipient of the
notice is the person introduced on line 3. The arrow reads “takes its
value from”.

```text
notified(sender ← finder, item ← i, recipient ← w1)
```

Suppose Ari and Bo own the ring. Ada handed it only to Ari. Read each
ending as a separate version of the requirement. These are fictional
rules. In this table the other facts stay fixed.

| Who did Ada notify? | [that owner](handover/same.en) | [an owner](handover/any.en) | [another owner](handover/another.he) |
| --- | --- | --- | --- |
| Neither | No | No | No |
| Ari | Yes | Yes | No |
| Bo | No | Yes | Yes |
| Both | Yes | Yes | Yes |

The comparison runs Hereby's `distinguish`, which can also find the
mirror image with the handover to Bo. Of 64 records varying the two
ownerships, handovers and notices independently, only two distinguish
“that” from “an”. A bystander's actions and another item's history are
in the book too. Neither can discharge Ada's requirement for the ring.

## Start at either end

Continue from this directory. The first command gives ordinary Hereby
on standard output. The second projects from an existing book using
only the vocabulary in [lost](lost). It never reads the draft.

```sh
python3 -B draft.py panel/order.he
python3 -B project.py ../../examples/parts/lost.parts lost he finder_reported sale_notice_condition
python3 -B draft.py lost/sections.he --restore ../../examples/parts/lost.parts --to en
python3 -B check.py
```

The [standing orders](panel/order.he) start in Hebrew. They give the
board two grounds for adopting the motion. In one, count the supporting
members. In the other, a supporting member and Dan must sign. Dan is a
named individual. Give Dan a seat and make him the only supporter and
signatory. His signature alone then suffices. If the rules require
different people they must say so. English makes the
voter the subject of “supported”. Hebrew makes the motion the subject of
“נתמכת בידי”. Both recover the same two fields.

The [lost-property exercise](lost/sections.he) uses eight of the existing
assembly's 34 definitions. `--restore` takes all the grounds of each
selected definition, identified by their existing labels. It replaces
their bodies with the ones it reads from the draft. An edit can change
the answer. The program writes a flattened listing to standard output by
default and never edits the assembly. Keep the original files for
imports, comments, the catalogue of readings and source locations.

## Who supplies what?

| Material | Supplied by hand | Composed or checked by the programs |
| --- | --- | --- |
| [Book](handover/book.law) | Types, relation signatures, categories, assumptions and facts. Leave the target definitions empty. | Hereby supplies the declaration tree and checks the completed book. |
| [Vocabulary](handover/words.terms) | Wording for one predicate at a time with one slot per named field, names, optional subject positions and features. | Match signatures, bind actual participants and consider every compatible reading of a line. |
| [Nouns](handover/nouns.terms) | Select the field a noun can introduce. Give its forms in each language. | Bind every other field in the restriction. Here an owner must be an owner **of this item**. |
| [Draft](handover/another.he) | A stable label, heading and one condition per line. Blank lines separate alternative grounds. | Introduce or reuse witnesses, insert restrictions, express difference, universals, counts and atomic negatives. |
| [Shared grammar](grammar.terms) | Each language's connectives, determiners and word joins. | Generate a complete provision, try omitting repeated subjects and require the result to parse back to the same structure. |

A vocabulary row has a column per language. Excluding headers, the handover takes
12 ordinary vocabulary rows, the board 10 and lost property 34. Each
uses four additional noun rows. Some rows name witnesses for the
existing controlled publisher. The board required no new grammar rule.
The Hebrew lost-property example exposed a useful annotation. A
definite noun can absorb its article after a preposition, as in
`ב` + `האבדה` becoming `באבדה`. A personal name beginning with
`ה` keeps the letter. The feature belongs to the wording of this name
in this language.

### The same person in a different case

The handover also has a small German vocabulary. Compare

```sh
python3 -B draft.py handover/same.en --to de
python3 -B draft.py handover/reversed.de --to en
python3 -B draft.py handover/reversed.de --compare handover/same.en 'met(Ada,Ring)'
```

| The second act | What the text needs | Argument |
| --- | --- | --- |
| Inform that owner | **diesen Eigentümer** über die Fundsache informiert | `notified.recipient` takes the accusative |
| Hand the item to that owner | **diesem Eigentümer** die Fundsache ausgehändigt | `handover.recipient` takes the dative |

Both refer to the same witness in their respective clauses. Reversing
the order of the **mentions** changes the case of the reference. It
leaves the answer unchanged. This book contains no times for the two
acts. Even the most natural reading cannot impose a deadline here.

In the first trial a single fixed form survived recovery despite being
wrong for one verb. In the [revised vocabulary](handover/nouns.terms),
three fields request a grammatical case. The two above select the
recipient's form. `owner.item` requests the genitive, giving *Eigentümer
der Fundsache*. A separate [table](handover/forms.de) supplies 16
forms by hand. The interpreter checks their slots and uses them in
both directions. The data still needs linguistic review. This tests
one example with German case marking. A [separate reading test](../../docs/naturalization.md#4-shorten-only-where-a-reader-can-follow)
uses the standard publisher's German column and other books. The two
vocabularies remain independent.

## What the checks establish

- [The checks](check.py) compare the labels, people and answers from
  `law why` with independent sets of people. The handover has five drafts,
  eight questions and 64 records. The board has four questions and 128
  records. Four disagreements between drafts are replayed by inserting
  the reported facts and asking again.
- The [projector](project.py) works from `law structure`. It reads back
  what it generates and recompiles it. The full structure must match up
  to local names under `every` and `count`. A clause witness is public
  in `why`, so changing its name fails this check. The lost-property test
  also checks both uses of the one locally renamed variable explicitly.
- “Every owner” includes the empty set. [Requiring an owner as well](handover/nonempty.en)
  changes exactly 16 of 64 records. “An owner” and “at least one owner”
  agree on every answer in the notice test. Only the first introduces
  a person the next line can refer to. This is a convention of the
  controlled notation. It needs testing with readers.
- Six permutations of phrase order preserve the roles. Swapping sender
  and recipient **in the meaning assigned to the words** survives both
  this grammar's recovery check and Hereby's controlled publication check.
  A separating case exposes the error. A translator still needs to check
  who did what to whom.
- There are 27 deliberate refusals, including two possible antecedents,
  a reference escaping a count, an ambiguous translation and a stale
  signature. The parser never breaks ties by the order of the roster
  or by which facts happen to hold today.
- A separate test combines six owner phrases in one to four alternating
  handover and notice conditions. Of the 1,554 English sequences, 526
  have valid references and read back in all three languages. The other
  1,028 fail in English for a missing or ambiguous antecedent. Give each
  accepted sequence its own clause label. Over the 64 ring records, all
  33,664 sets of witnesses from Hereby agree with an independent search
  over the actual recipients.

### Limits

This reads controlled lines with exact vocabulary, punctuation and
clause boundaries. It tries combinations of typed phrases for a single
call. It is intended for small examples. It has no general Hebrew or
English parser. It allows one restricted noun per call and a negative
form for an individual call with its participants already in scope.
“Did not notify every owner” needs an explicit scope choice. The trial
refuses it. It also cannot safely turn a disjunction within one ground
into two separately repealable grounds.

The reverse direction recognizes particular arrangements of calls and
binders. It will decline a bare witness in `returned_to_any`, a covered
heading or a different grouping even when a lawyer could find a good
paraphrase. The existing publisher can still read a larger language.
The Python code has no correctness proof.

The inventory in `check.py` inspects the 22 primary `cases/*/rules.law`
files. Among 207 clause bodies, 50 consist of positive calls or their
conjunctions with no witnesses. Allowing individual negative calls adds
45. This measures syntax alone. It ignores vocabulary availability,
context and whether a person would understand the result.

## Design decisions

- Let one structured provision be the author's source. A language can
  supply a controlled notation for it. Keep the choice of construction and
  references when translating or editing. Compile to ordinary Hereby so
  that the same evaluation, checks and counterexamples apply.
- Give “an owner”, “that owner” and “another owner” different operations.
  The first introduces a participant. A fresh variable may still denote
  someone already in the rule. The second refers back to one particular
  participant. The third introduces someone and requires a difference.
- **Reject a mandatory part of speech on a predicate.** Even within one
  language, ownership can be expressed as “owns”, “is an owner of” or
  “belongs to”. The last puts the other participant first. Such a tag
  would suppress useful readings and would still leave the roles unresolved.
  A language may have several expressions for the same relation. An
  inflection describes a word. An alias for a person describes how to
  name one identity, and never entails equality or difference.
- **Defer making fluent prose the sole stored form.** Natural wording can
  omit a participant, combine several tests or support more than one
  reading. A reader may accept a richer layout than an author can edit
  unambiguously. When in doubt, expose the choice and test it on a case.

## What would justify adopting this?

The first three checks have small working examples. The fourth remains
open and is the test for changing how authors work.

1. Read and regenerate the same structure in English and Hebrew. Change
   the words or order of a phrase without editing the executable rule.
   Check a genuinely different relation with a new vocabulary.
2. Check the generated book against an independently written book and
   expected answers. Distinguish readings with a replayable example.
   Preserve labels, actual participants and the scope of each choice.
3. Test a new domain without adding a special case to the grammar.
   Record what a book author and a translator had to supply. Count refusals
   and hidden assumptions alongside successes.
4. Before adoption, give new authors unfamiliar material. Compare their
   edits and misunderstandings with those produced using ordinary Hereby
   and a vocabulary. Machine round trips alone cannot answer the question.

## If we stop here

The [reading plan](../../docs/naturalization.md#the-next-stages) remains
the main route. Both readers now have shared occurrence identities, including
the two sides of a matching report. Continue testing whole provisions from
existing Hereby books. Keep explicit wording and the identity of each
field available for a future editor. This experiment can stay independent.
