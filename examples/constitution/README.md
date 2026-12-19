# Constitution developer cases

These are clients of the [Constitution lawbook](../../lawbooks/us-constitution/README.md). Each `.parts` file includes the relevant assembly. The people, rosters, votes, calendars and events live here. All cases are hypothetical except for the selected historical dates in the prohibition case. The small federations and names borrowed from historical elections do not reconstruct those elections.

From the repository root, run

```sh
lake build law
python3 -B examples/constitution/check.py
python3 -B examples/constitution/view.py
```

Open `.lake/constitution-dev/index.html`. Change a finding or reading, expand an answer to see the live grounds, or follow the predicate into the complete circuit explorer. The prompts and initial settings are authored here. Answers and grounds come from `law why --json`. Each guided case has only Boolean decisions under its controls. The tests exercise unresolved inputs separately.

| Record | Useful contrast |
| --- | --- |
| [Presidency](presidency.parts) | Losing a thirteenth State vote, death before noon, a term limit, resignation and temporary inability can put the same person in charge with different titles. |
| [Eligibility](eligibility.parts) | Vary the reading of XII and XXII for a twice-elected former President. |
| [Dispute](dispute.parts) | Change one Senate vote at the restoration deadline. |
| [Congress](congress.parts) | Compare the same State elector assessment across chambers. Move each candidate across an age, citizenship or residence boundary. |
| [Legislation](legislation.parts) | A return on day twelve versus thirteen, an override and a law delayed by XXVII. |
| [Amendment](amendment.parts) | Two proposal routes, two ratification modes and a State whose equal suffrage would be lost. |
| [Prohibition](prohibition.parts) | Compare ratification, commencement and repeal using the [historical dates](../../cases/us-amendment/SOURCE.md). |
| [Voting](voting.parts) and [grounds](grounds.parts) | The [local rule](denial.law) makes payment necessary. Another bar can be sufficient on its own. The second record separates race and sex grounds. |
| [Treason](treason.parts) | Two witnesses to different acts versus corroboration of one act. |
| [Union](union.parts) | Ratification at founding and the later consents to a junction are separate decisions. |

```sh
law=.lake/build/bin/law
d=examples/constitution
"$law" why "$d/presidency.parts" 'acting_now(Johnson)'
"$law" verify "$d/dispute.parts" "$d/presidency.contract"
"$law" ask "$d/voting.parts" 'readings_differ(federal_primary)'
"$law" ask "$d/prohibition.parts" 'prohibition(19331205)' --without 'XXI.1 Repeal'
"$law" trace "$d/legislation.parts" federal_priority
```

[The checks](check.py) bind each executable index entry to a concrete question. They compare selected outputs against independently written expectations across all settings, verify client and library contracts, change evidence and withdraw provisions. The presidency contract includes conditions specific to these records, including one exerciser of the powers. A different record may require the unmodeled statutory fallback.

The browser checks require Playwright and Chromium. After building the respective pages, `node examples/constitution/browser.cjs` compares every guided setting to the explorer and `node views/constitution/check.cjs` tests the independent lawbook reader. The original election and amendment studies in `cases/` remain separate regression baselines.
