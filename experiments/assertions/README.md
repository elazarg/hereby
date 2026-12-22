# What does this name assert?

A register calls one of its conclusions `הקפאה`, "freeze". Did someone's
pay freeze? May it be frozen? Must nobody raise it? The statute says the
last. The formalization computes the right cases and leaves the reader
to guess what follows from them.

**Question.** If each declaration says what it asserts and names who and
what is involved, can one small grammar phrase rules from unrelated
sources? We tried an Israeli statute, two clauses of the United States
Constitution and the chess rules on castling and repetition.

**Result.** Yes for these three, in English and Hebrew. The grammar knows
seven kinds of assertion and no predicate, book or legal system. The
answers did not change. The cost is one entry of words per declaration
in each language, and nothing was reused between the books.

```sh
lake build law
cd experiments/assertions
python3 -B say.py freeze en frozen
python3 -B say.py freeze he frozen
python3 -B say.py --contract before/freeze.law
./check.sh
```

> The pay component must not be updated on the day by the change in the
> index, for the person in the office if …
>
> רכיב השכר לא יעודכן ביום לפי השינוי במדד, לגבי האדם במשרה אם …

Change the category of `frozen` from `Prohibition` to `Obligation` and
only the opening changes, to "must be updated".

## The contract

1. **What it asserts.** `category` already accepts any word. The grammar
   uses `Event`, `Status`, `Assessment`, `Obligation`, `Prohibition`,
   `Permission` and `Breach`.
2. **Who and what is involved.** Every participant has a named field. The
   words must mention every field or the sentence is refused.
3. **One question per input.** Conditions that can be tested separately
   get separate inputs. None of these three books needed a split, so this
   part is untested here.

`--contract` lists missing categories, missing fields and one-letter
names. It found something in all 38 original declarations. Among the
rewritten ones only `wartime()` remains, and a country at war needs no
participant. The list is a minimum. It did not notice that the chess book
never says whose right to castle is at stake.

## What the rewriting exposed

| Source | The original | What the contract made us ask |
| --- | --- | --- |
| [Pay freeze](freeze.law), §2 | `הקפאה` | It is a prohibition, and the Act does not say on whom. |
| [Takings](takings.law), amendment V | `taking_violation()` | Whose act, and which property? Must the taker be the federal government? The original could not express the question. We left it open. |
| Same | "violation" | The rule finds a breach. It does not state the prohibition that was broken. |
| [Castling](castling.law), article 9.2 | `claim(t)` | Who may claim the draw? The player to move. |

[The comparison](check.py) loads each original beside its rewrite, derives
the original's inputs from the new ones and has the kernel compare the
answers. They agree in every record tried, with one property and with
White alone. They part where the original has no way to tell participants
apart. If a house and a farm are involved, payment for one hides the
taking of the other. If Black's king moves, the original still calls two
positions the same.

## Was the grammar really general?

We wrote it for the statute and the Constitution, then ran chess without
touching it. Six of the seven provisions came out in both languages. The
last was declined because nothing could express a count. We added that,
a Hebrew agreement for feminine nouns and no other construction.

[A second test](test_say.py) edits the rules one step at a time, changing
a connective, a limit, a negation or a participant. Across the two
languages, none of the 318 edited rules shares its words with another. Groups are numbered in the
text itself, so this also holds after copying as plain text. It covers
single edits in this one style. It never regroups “A and (B or C)” or
exchanges two participants at once, so the [planner](../planner/README.md)
that followed parses its own output instead. Neither shows that a person
reads the sentence correctly.

Our own words went wrong once. "The earlier turn" was the name for a turn
that the rule on equal positions never requires to be earlier. The
comparison still passed. Someone still has to ask whether a noun promises more than
the rule tests.

## What this does not show

- The text is clear and stiff. There are no relative clauses or pronouns.
  That is the work of the [planner](../../docs/reading-design.md#one-planner-for-two-readers).
- One author wrote the rewrites, the words and the grammar. The three
  sources are small. No reader has been tested.
- `Status` covers most declarations and reads the same as `Assessment`.
  The categories that change a sentence are the normative ones, `Event`
  and `Breach`. Powers and amounts did not come up.
- Words cost 41 predicate entries per language for 41 declarations. At
  the size of a national register that is only plausible if they are
  written together with the declaration, by whoever is reading the source.
- The statute was the first of 184 register books with 6 to 14
  definitions, ranked by SHA-256 of `assertions-trial`, a zero byte and
  the directory name. The other two sources were chosen by hand.
