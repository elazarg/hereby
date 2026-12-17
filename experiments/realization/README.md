# When does a book describe a normative system?

This experiment imports both the executable language and the independent [metatheory](https://github.com/elazarg/normative-metatheory). This directory is a separate Lake package. It uses the local language and a [pinned revision](lakefile.toml) of the published metatheory. Lake fetches it automatically. The main language package still builds without Mathlib. From the repository root run

```sh
experiments/realization/check.sh
```

The script builds the proofs, then reads the current registry book again even if only the book changed. To use the prebuilt Mathlib cache on a new machine, run `lake exe cache get` from this directory before the first build.

## A test for a proposed reading

A book gives conditional answers about tuples. An interpretation supplies the situations, actors, acts, event frame, candidate standards and their contents. For every question it also specifies an assignment, an output tuple, which truth value counts as a positive answer and the corresponding normative test. One assignment can describe several dates. Several questions can refer to one test.

[Reading.represents_iff](Reading.lean) proves an equivalence for any `Law.Model`. All selected assignments must be admissible and all selected tuples must be declared outputs. Subject to these checks, a single system agrees with all answers under the proposed rules iff every positive answer still has a witness after [propagating the exclusions](https://github.com/elazarg/normative-metatheory/blob/main/theory/realization.md#does-a-partial-description-admit-a-system) from the negative answers. `Reading.answers_eq` also permits evaluation of the same outputs by compilation or by slicing to a list containing them.

The rules rank acts by inclusion of violation sets, require compliance with mandatory standards and recognize steps by live grants. This asks about the chosen observations and model class. It leaves unasked questions open and makes no claim that the book supplies every possible history.

## The registry

In [the book](../../books/registry.law), Ada files for rent on day one without leave. She files for repairs with leave on day two. She holds the rent claim alone. The clerk records both filings.

[Registry.lean](Registry.lean) considers each date under each signature assignment with all provisions enabled. Each history has its own opening stock. The possible standards are the two claims and a rule requiring leave. The rule, if live, persists within a history. Filing for a claim is the act. A live rent claim gives Ada power to release it with a genuine signature. She has no such power over repairs. The frame includes just the two attempts in each history.

| Signature | Rent after day one | Repairs after day two | First filing prohibited | First filing effective |
|---|---|---|---|---|
| Genuine | Absent | Live | Yes | Yes |
| Defective | Live | Live | Yes | No |

The test reads both claims' `live` and `release` outputs on all three days and the two actual filings' `violation` outputs. This gives 14 Boolean answers per assignment. The signature histories share the rules above. We do not assume in advance that their opening balances agree or that the leave rule is in force.

**Uniqueness.** `checked_unique` proves that every model passing this table check has exactly one explanation under these rules. The first prohibition forces the leave rule into force. Its persistence and the observed balances then determine the full stock, hence also the ranking, guidance and recognition.

**A weaker premise.** `forbidden_but_effective` uses only the genuine signature's first step and three answers. Rent was live, it ceased to be live, and filing was prohibited on the singleton menu. Inertia alone forces recognition. Equating recognition with permission would rule out every explanation of these three answers.

## How many answers are necessary?

Count individual Boolean entries from this table, with the signature fixed for each question. The result concerns identification of the system giving these answers among the stipulated alternatives. The alternative systems need not themselves come from the book.

| One smallest selection | Defective | Genuine |
|---|---|---|
| Opening rent, opening repairs and violation on day one | 3 | 3 |
| Rent and repairs on day two, if the effect of a recognized act is unknown | 0 | 2 |

**Eight with unspecified effects.** Inertia fixes every balance across each ineffective filing. Only the first step with a genuine signature can break that equality. [Identification.lean](Identification.lean) groups the questions by the fact each reveals. For example, with a genuine signature the day-one rent release reveals whether rent was live at opening. Each of the eight facts can be changed separately from the observed answer pattern while retaining the rules. Missing any group therefore leaves an alternative system. `identifies_iff` characterizes every sufficient selection and `minimum` proves the minimum.

**Six with known effects.** Now require an effective filing to remove just the released claim. [Carry.lean](Carry.lean) proves that the opening stocks determine all later balances. Each of their six entries can still vary. `identifies_carry_iff` and `minimum_carry` give the sharper test and bound. `carries_expected` also proves that the original full table already entails this effect on these histories.

## Verification boundary

The kernel proofs concern arbitrary models satisfying the stated hypotheses and the explicit finite answer table. An executable `#guard` in [Registry.lean](Registry.lean) parses and builds the actual source and checks the table, the sole free signature parameter and both recorded filings. This step tests the current parser and book. The parser uses partial definitions and its correctness is outside the proof.

Separately, [Choice.lean](Choice.lean) connects the language's one-step policy expression to [policy feasibility](https://github.com/elazarg/normative-metatheory/blob/main/Normative/Policy.lean). It assumes the expressions comparing reports implement equality of the indicated views. It also characterizes the guidance obtainable from a fixed action relation on all menus. See the [implementation comparison](../../docs/realization.md) for the other readings and their limits.
