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
| `words.mjs`, `ANNOTATING.md` | The one-line-per-declaration format an annotator writes. |
| `terms.mjs`, `examples.mjs` | Read the existing bilingual vocabularies in `views/` as records. |
| `fuzz.mjs` | Random rules over misleading words. No two may print alike. |
| `coverage.mjs` | How much of a journal prints with no records. |
| `sample.py`, `sample.json`, `packets.py` | Thirty provisions from ten random statutes. |

```sh
node fuzz.mjs 1500 7
node examples.mjs en
node coverage.mjs JOURNAL 120 20
```
