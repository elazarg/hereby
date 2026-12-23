# When does a book describe a normative system?

This experiment imports both the executable language and the independent [metatheory](https://github.com/formal-law/normative-metatheory). This directory is a separate Lake package. It uses the local language and a [pinned revision](lakefile.toml) of the published metatheory. Lake fetches it automatically. The main language package still builds without Mathlib. From the repository root run

```sh
experiments/realization/check.sh
```

The script builds the proofs, then rechecks both source books even if only a `.law` file changed. To use the prebuilt Mathlib cache on a new machine, run `lake exe cache get` from this directory before the first build.

## A test for a proposed reading

A book gives conditional answers about tuples. An interpretation supplies the situations, actors, acts, event frame, candidate standards and their contents. For every question it also specifies an assignment, an output tuple, which truth value counts as a positive answer and the corresponding normative test. One assignment can describe several dates. Several questions can refer to one test.

[Reading.represents_iff](Reading.lean) proves an equivalence for any `Law.Model`. All selected assignments must be admissible and all selected tuples must be declared outputs. Subject to these checks, a single system agrees with all answers under the proposed rules iff every positive answer still has a witness after [propagating the exclusions](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/theory/realization.md#existence-and-uniqueness-from-partial-observations) from the negative answers. `Reading.answers_eq` also permits evaluation of the same outputs by compilation or by slicing to a list containing them.

Given existence, `Reading.identifies_iff` tests uniqueness. Take each standard at each point that survived the exclusions. Deny that it was live and propagate the consequences again. The system is unique exactly when each such challenge destroys every witness for some required positive answer. This includes standards that the book never names directly.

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

## How many answers can expose a conflict?

[Audit.lean](Audit.lean) treats a record as a question and its Boolean answer. A file can include answers from several sources, even opposite answers to one question. It is compatible if one system explains all its records. [Conflicts.lean](Conflicts.lean) proves two sharp bounds.

| Assumption about effective filings | Answers needed to identify the observed system | Worst case to refute an incompatible file |
|---|---:|---:|
| Effects unspecified | 8 | 3 |
| Remove just the released claim | 6 | 2 |

Consider three hypothetical answers under the genuine signature. Rent is absent at opening. Repairs are live at opening. Repairs are absent on day two. The first answer rules out the grant, so inertia requires the repairs balance to stay unchanged. With unspecified effects every pair is possible. Drop the first answer and rent could have been live, allowing the filing to change both balances. With known effects the two repairs answers already contradict each other.

Why do three always suffice? Unless a record rules out opening rent, set it live and fill the other independent entries consistently, which only requires checking pairs. Otherwise attach the record ruling out rent to each pair. Inertia now leaves just the opening entries to check. `minimum_audit` and `minimum_audit_carry` prove the bounds for arbitrary files over the 28 questions.

Two uses of these bounds are worth separating.

- `represents_iff_triples` applies to any executable model under the registry reading. Check validity, then check that each selection of up to three answers has some explanation. Those explanations may differ. The theorem gives a single explanation for the entire table.
- `Reading.pool` applies the metatheory's [sample coverage theorem](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/Normative/CommonWitness.lean). Suppose each source file has an explanation. If every group of up to three records from their union occurs together in some file, one system explains all the files. With known effects, pairs suffice. These are sufficient conditions for pooling.

## Can we combine answers by voting?

[Quotas.lean](Quotas.lean) turns the conflict bounds into voting thresholds. For every positive k, `audit_iff_quota` equates the k-entry audit guarantee with compatibility of every file whose entries each have strictly fewer than one in k dissenters. Use a fixed panel and let each voter answer according to one system. Checking this for panels of k + 1 voters already suffices.

The registry allows strict majority with the carry rule. With unspecified effects a three-person majority can fail, while support strictly above two thirds suffices. See [the argument and the scope of the result](../../docs/realization.md#combining-answers-from-different-reviewers) and the [book experiment](../judgments/README.md).

## Which reports can replace one another?

[Choice.lean](Choice.lean) connects the language's one-step policy expression to [policy feasibility](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/Normative/Policy.lean). The expressions comparing reports must implement equality of the indicated views. `tupleGuidance_screen_iff` gives a second test for a fixed action relation. Filtering the available menu for permission before choice must always give the same answer as filtering the chosen acts afterwards.

[Reports.lean](Reports.lean) expands each situation to one row per possible reply and uses `Law.Choice.policy`. Each situation has a finite nonempty list of replies. All its rows agree on the accepted actions. Restricting the file keeps every reply to each retained situation. The proof uses [`Channel.Solves.separating_subsets`](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/Normative/ReportChoice.lean) to reduce any loss on a finite file to equally many situations and actions, even if the original menu was infinite.

- `Reports.substitutes_iff` tests whether replacing a report preserves every successful policy query on finite files and menus. Look at each finite nonempty group where each situation rules out some act accepted by all the others. If the new report can leave the entire group possible, the old one must have been able to do so too.
- `Reports.full_information_iff` specializes the comparison to seeing the situation itself. Matching full information on all these queries is equivalent to having one ranking per reply whose maximal acts are acceptable whenever the menu contains an acceptable act.

In [slips.law](slips.law), one desk is closed and a slip names one of the two open desks. [Slips.lean](Slips.lean) shows that every pair of closures can produce a common slip. Only the whole triple distinguishes slips from silence on the three-desk menu. Restrict the menu and the possible closures to A and B. A slip naming C now leaves no safe action, so no ranking per slip works on every feasible menu.

## Verification boundary

The proofs concern the specified readings, systems and expression evaluations. Executable `#guard` checks in [Registry.lean](Registry.lean) and [Slips.lean](Slips.lean) parse and build the actual books. They check the registry table, signature parameter and both recorded filings, and compare the six expanded slip rows with the cases from `Choice.prepare`. These are regression tests. The parser, row preparation and CLI planner remain outside the proofs. See the [implementation comparison](../../docs/realization.md) for other readings and their limits.
