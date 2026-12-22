# One planner for every reader

A Hereby rule becomes a sentence only if the sentence can be read back.
The planner composes a candidate, parses the printed words, and accepts
the candidate if they have exactly one reading and it is the rule. If a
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
| `contract.mjs` | Matches a record to a book. A changed signature disables an entry. A changed definition asks for review. |
| `outputs.mjs` | The same provision as a page and as speech. |
| `words.mjs`, `ANNOTATING.md` | The one-line-per-declaration format an annotator writes. `check-words.sh` validates a file and prints it back. |
| `words/`, `words-transfer/`, `words-whole/`, `words-game/` | Records for ten sampled laws, eight unseen laws, one whole law and an archery game. |
| `terms.mjs`, `examples.mjs` | Read the existing bilingual vocabularies in `views/` as records. |
| [`GAPS.md`](GAPS.md) | Places where a rule seemed to differ from its statute, and what checking them showed. |
| `fuzz.mjs`, `test_*.mjs` | Random rules over misleading words, and pairs that once printed alike. `check.sh` runs everything. |
| `coverage.mjs`, `folder.mjs` | How much of a journal prints with no records, or a folder with its own vocabulary. |
| `site.mjs`, `site/page.html` | Build the [public page](https://elazarg.github.io/hereby/sentences/) of examples and comparisons: `node site.mjs JOURNAL OUT_DIR`. |
| `prepare.mjs`, `quiz.mjs`, `ask.py`, `score.mjs` | The comprehension test: write the sheets, put them to a model, score pairs. |
| `sample.py`, `packets.py`, `sample.json`, `transfer.json`, `whole.json` | Which provisions were annotated, and the packets given to annotators. |

```sh
node fuzz.mjs 1500 7
node examples.mjs en
node coverage.mjs JOURNAL 120 20
./check.sh
```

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
  The reader must be allowed a line of working. Asked for bare
  answers it did no better than chance on the fluent form.
- **Wording.** Claude Fable compared every entry with the enacted text.
  Its corrections are in the files, so the files are better than the
  counts in the design.
- **Speed.** Most rules take a few milliseconds. The slowest three are
  tables in the budget and customs laws, at 9 to 12 seconds. The whole
  register takes about three minutes with five jobs. A page can pass `limit` to decline such a rule.
- **Totals.** A total gets a letter and the list after the comparison
  defines it: “2 × [A] is more than [B], where: 1) [A] is the number of …”.
  A comparison across versions of the facts lists what may change, what
  must match and what is claimed.
- **Refusals.** Formulas for rounding, 11 in the register. A formula with
  numbered participants would be ambiguous.
