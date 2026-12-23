# One planner for every reader

A Hereby rule becomes a sentence only if the sentence can be read back.
The planner composes a candidate and gives the printed text to a parser
that knows the book's vocabulary but not the rule. It accepts the
candidate if there is exactly one reading and it is the rule. If a
wording has two readings, that phrase falls back to an explicit form. If
nothing works, the planner declines and says so.

The words come from a record kept beside the book. For each declaration
it holds what kind of claim it makes, how to say it and its denial, and
the words of the source that support a legal effect. The planner needs no
record to work. Without one it prints the declared name as a condition.

| File | Purpose |
| --- | --- |
| `planner.mjs` | Composes and reads back. |
| `languages.mjs` | English, Hebrew and German constructions. |
| `screen.mjs`, `model/` | Phrases that say more than their rule knows, and three laws rewritten so that they do not. |
| `contract.mjs` | Matches a record to a book. A changed signature or unit, or a category that contradicts the words, disables an entry. A changed definition asks for review. |
| `outputs.mjs` | The same provision as a page and as speech. |
| `words.mjs`, `ANNOTATING.md` | The one-line-per-declaration format an annotator writes. `check-words.sh` validates a file and prints it back. |
| `words*/NN.lock.json` | Which definition each line was written for. See [below](#when-a-book-changes). |
| `words/`, `words-transfer/`, `words-whole/`, `words-game/` | Records for ten sampled laws, eight unseen laws, one whole law and an archery game. |
| `terms.mjs`, `examples.mjs` | Read the existing bilingual vocabularies in `views/` as records. |
| [`GAPS.md`](GAPS.md) | Places where a rule seemed to differ from its statute, and what checking them showed. |
| `identities.mjs` | Participants that a rule loses sight of, with the smallest record found in which it matters. |
| `presumed.mjs` | Participants that a sentence calls by different names, although one person could be both. |
| `model/cases/`, `model/run-cases.mjs` | Cases written from the statutes alone, put to the actual engine. |
| `model/UNSEEN.md` | A third law, modelled to test the method: what was decided first, the scores before repair, and what failed. |
| `model/tables.mjs` | A second evaluator, for records that are too large for the engine and for checks that ask thousands of times. |
| `model/unused.mjs` | Parts of the rules that no case tests: each is taken out in turn, and some answer has to change. |
| `future.mjs` | Conclusions that something later could change: those that rest on a dated event and have no date, and a search in random records. |
| `fuzz.mjs`, `test_*.mjs` | Random rules over misleading words, and pairs that once printed alike. `check.sh` runs everything. |
| `reread.mjs` | Prints the annotated laws and has each rule recovered by a planner that holds a different one. |
| `coverage.mjs`, `folder.mjs` | How much of a journal prints with no records, or a folder with its own vocabulary. |
| `site.mjs`, `site/page.html` | Build the [public page](https://formal-law.github.io/hereby/sentences/) of examples and comparisons: `node site.mjs JOURNAL OUT_DIR`. |
| `prepare.mjs`, `quiz.mjs`, `ask.py`, `score.mjs` | The comprehension test: write the sheets, put them to a model, score pairs. |
| `sample.py`, `packets.py`, `sample.json`, `transfer.json`, `whole.json` | Which provisions were annotated, and the packets given to annotators. |

```sh
node fuzz.mjs 1500 7
node examples.mjs en
node coverage.mjs JOURNAL 120 20
./check.sh
```

## Faithful first, then natural

The check compares a sentence with its rule, but a phrase is sealed to
it. A fluent phrase can say who, to whom and when although the rule
knows none of that. So there are two steps.

1. **Screen.** `screen.mjs` lists phrases that mention a thing which other
   phrases mention too and no field holds, and conclusions with an amount
   or a condition of their own. On the annotated laws it flags 97
   of 287 phrases, 56 of them in the used-car law, and 38 of 70 rules.
   About a quarter of the flags outside the used-car law are false alarms.
   It also misses things: a second model without our notes found a test that
   had moved into a phrase of the copy below.
2. **Improve the text** with constructions that serve every law. The
   independent reader has a counterpart for each: bring somebody in at
   first mention (“received a letter … the letter”), use a defined term as
   a noun (“bought a used vehicle”), put a fixed amount in the conclusion
   (“for 7 years”), define a relation (“information on a vehicle”), and name
   whoever a conclusion is about (“A garage that worked on a vehicle must
   keep …”), with each ground as a statement of its own, and say what
   happened on a date (“from the date on which the garage repaired …”).

`model/` tries this on sections 1 to 3 of the used-car law and on most
of the Bailees Law. [`model/README.md`](model/README.md) records what
changed, why, and which check found each mistake. People,
vehicles, items, payments and dates are things in the rules.
`model/compare.mjs JOURNAL` finds that the copy and the published rules
agree on all 196,608 answers both can give, and that the copy separates
what a garage and an insurer owe when both are involved. Agreement with
the older rules says nothing about cases they cannot describe. For those
there are cases written from the statute and `identities.mjs`. About 85% of the
English letters still come from phrases, so that share is no measure of
faithfulness. What changed is what a phrase may say.

## Definitions

A rule that defines a term is printed as a statute prints it:
“used vehicle” means a vehicle that was registered … Other rules then
say “the vehicle is a used vehicle”. The kinds `definition`, `term` and
`requirements` in [ANNOTATING.md](ANNOTATING.md) do this. The reader
recognizes a definition from its words, like any other sentence.

`authored(text, names)` splits a sentence into words somebody wrote for
this law and words from the grammar. About 90% of the letters in the
used-car law were written in advance. The program supplies the order,
grouping, grammar and check. It cannot catch a phrase that says more than
its condition tests.

## A condition of the whole law

“This Law applies” is a condition of many rules. `whole(rules)` numbers
the rules and says it once, as a statute does: “24. This Law, except
section 6, applies if the date in question is 6 December 2008 or later.
Only then do rules 6, 8 to 11 and 21 to 23 apply.” The other rules leave
it out. `readWhole` gets the numbered text, puts the condition back and
must find the original rules. Otherwise each rule keeps the condition.

The test must be an `applicability` phrase, hold in every ground of at
least two rules, and be about the only participant it could be about. A
rule printed alone still has it in full.

## When a book changes

`words.mjs` compiles the words against the current book. The lock file
beside them says what each line was written for, and compiling does not
renew it. After an amendment the changed entries are reported as
`disabled` or `review`.

```sh
node words.mjs words/03.txt STRUCTURE.json --lock          # add new and edited lines
node words.mjs words/03.txt STRUCTURE.json --accept NAME   # an old line was checked and still fits
```

The definitions behind the first locks are those of the register on
22 December 2026. All 70 sampled definitions that the words were written
from were unchanged by then.

## Results

The [design](../../docs/reading-design.md#what-the-trial-found) has the
summary and what it changed. Details that matter for rerunning:

- **Comprehension.** Each pair is a rule and a neighbour one edit away,
  with facts on which they differ. A pair counts only if both answers
  are right. Pairs right of 35, unseen laws, each number one run of
  Claude Haiku 5.5:

  | Form | Hebrew | English |
  | --- | --- | --- |
  | fluent | 27, 29, 27 | 35, 34 |
  | numbered lists only | 30, 34, 28 | 32, 33 |
  | fluent, numbers removed | 15, 14, 15 | 21, 22 |
  | conclusion only | 4, 3 | 2, 1 |

  The Hebrew runs of the first three forms follow a correction that the
  earlier Hebrew runs prompted. The English runs came before it. Those gave 27 and 29, 30 and 28, 15 and 15.
  All runs came before dates and amounts were joined to their tests. One
  altered rule then split a date from its limit, so it was not a fair item.
  They also had the date of commencement in the rule and among the facts.
  The reader must be allowed a line of working. Asked for bare
  answers it did no better than chance on the fluent form.
- **Wording.** Claude Fable compared every entry with the enacted text.
  Its corrections are in the files, so the files are better than the
  counts in the design.
- **Speed.** Most rules take a few milliseconds. The slowest are
  tables in the budget and customs laws, at 9 to 23 seconds. The whole
  register takes about five minutes with four jobs. A page can pass `limit` to decline such a rule.
- **Totals.** A total gets a letter and the list after the comparison
  defines it: “2 × [A] is more than [B], where: 1) [A] is the number of …”.
  A comparison across versions of the facts lists what may change, what
  must match and what is claimed.
- **Refusals.** Formulas for rounding, 11 in the register. A formula with
  numbered participants would be ambiguous.
