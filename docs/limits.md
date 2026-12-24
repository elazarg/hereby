# What the language cannot do, or does silently

Each limit has a small book in [examples/limits](../examples/limits/). `python3 -B examples/limits/check.py` runs them and fails when one no longer occurs. Then remove it from this page.

## Answers that can mislead

**A missing fact is a plain no.** For a `closed` input, an omitted row is false. The answer does not say that nothing was recorded. A plain `input` makes an omission an error, and an `open` one makes the answer wait for it. Use `closed` only where the record is meant to be a complete list.

**A misspelled name is another object.** In `silent.law` the contract was made under the name `sale` and delivered under `sael`. Both are members of the type, so `complete(sale)` is `never` and nothing warns that each is mentioned only once.

## Writing rules

**`some` and `every` take one variable.** `some x:Person, y:Person (…)` fails with `expected (`, as in `two-names.law`. Nest them: `some x:Person (some y:Person (…))`. So does `count`, as in `two-counted.law`. `sum` and the `for` of a clause take several.

**`extend` does not reach a type of another file.** `extend.parts` loads a book and a record that tries to add a person. It fails with `unknown domain Person`. Leave the type undeclared in the rules and declare it in the record, or declare spare members.

**An assumption reads inputs only.** `derived.law` uses a defined relation in `assume` and fails with `undeclared relation ground`, the same message as for a spelling error. State the assumption about the inputs.

**A clause needs a condition.** An unconditional rule is written `if 1 = 1`, as in `unconditional.law`, and it is printed that way too.

## Size

**A book of ordinary length can be too large.** The [limits](scale.md) count combinations over whole types, so days, persons and amounts multiply. A statute with dates and sums can reach them with ten days in a record. `law estimate` names the largest clauses. Keep records small, and give a definition few arguments.

**`run` prints every answer.** On a record of a long law that `check` reads in a second it can take a minute. Use `ask` and `why`.

**`verify` tries at most 16 open findings by default.** Two independent tables of three rows and three columns already have 18, as in `keys.parts`. `law --backend sat verify` accepts it.

## Printing rules as sentences

These concern the vocabulary files read by `inspect` and `publish`.

**One letter, one type.** A variable name cannot stand for a day in one clause and an hour in another (`two-sorts.law`).

**A phrase cannot contain a connective.** “There was notice or delivery” is split at “or” (`phrase.law`). A nonbreaking space after the word keeps it together.

**One wording for each fact.** The same fact cannot be said of the landlord in one rule and of the lender in another (`callers.law`). Often this shows that the rule should name the person.
