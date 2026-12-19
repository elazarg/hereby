# Constitution developer cases

These 27 cases are clients of the [Constitution lawbook](../../lawbooks/us-constitution/README.md). Each `.parts` file includes the relevant assembly. The people, rosters, votes, calendars and events live here. All cases are hypothetical except for the selected historical dates in the prohibition and assembly cases. The small federations and names borrowed from historical elections do not reconstruct those elections.

From the repository root, run

```sh
lake build law
python3 -B examples/constitution/check.py
python3 -B examples/constitution/challenges.py
python3 -B examples/constitution/view.py
```

Open `.lake/constitution-dev/index.html`. Change a finding or reading, expand an answer to see the live grounds, or follow the predicate into the complete circuit explorer. The prompts and initial settings are authored here. Answers and grounds come from `law why --json`. Each guided case has only Boolean decisions under its controls. The tests exercise unresolved inputs separately.

| Record | Useful contrast |
| --- | --- |
| [Six electors and two lists](electoral.parts) | Move both choices onto the same paper. The attested counts still reconcile. Cy is third on both lists. Compare the House and Senate when Cy dies. |
| [Which meeting counts?](assembly.parts) | Move the date by law and vary the opening minute. Compare annual occurrence with compliance under [two readings](hour.readings.json) of the noon rule. |
| [Who could sign?](handover.parts) | Change who signs the mint bill, then compare resignation and temporary inability. The earlier postal bill is unaffected. |
| [A seventh Senator](removal.parts) | Keep both signatures fixed. Change attendance by one abstainer. Trace the consequences from concurrence to removal, succession and the second bill. |
| [State law](supremacy.parts) | A statute replaced on day 2, a constitutional provision assessed separately, and a conditional answer about sources outside the register. |
| [Signed bill](review.parts) | Presentment succeeds. Test whether the same end justifies the means, whether the bill originated in the House and whether the army appropriation runs one month too long. |
| [Grants](powers.parts) and [limits](limits.parts) | Vary the qualifications for a power, invasion and safety, or a levy and the disposition of its proceeds. |
| [Enforcement](enforcement.parts) | Multiple amendment grounds for a single bill and a measure appropriate for a different guarantee from the one it implements. |
| [Chambers](chambers.parts) | Adding abstainers can establish quorum while defeating a one-fifth request. Compare two expulsion denominators. |
| [Impeachment](impeachment.parts) | Four affirmative votes with six present versus seven. Trace a conviction through removal into presidential succession. |
| [Offices](offices.parts) | Distinguish the route to appointment from the candidate’s disability and congressional relief. |
| [Service](service.parts) | Compare a raise for a President with a raise for a judge. |
| [Prosecution](process.parts) | A defective warrant with a separately assessed reasonable intrusion. Test which military conditions excuse the grand jury. |
| [Civil guarantees](civil.parts) | A federal question remains even when a different State of residence changes the literal Amendment XI exclusion. |
| [States](states.parts) | A demand from the wrong State cannot require return. Change who requests protection against domestic violence. |
| [Presidency](presidency.parts) | Losing a thirteenth State vote, death before noon, a term limit, resignation and temporary inability can put the same person in charge with different titles. |
| [Eligibility](eligibility.parts) | Vary the reading of XII and XXII for a twice-elected former President. |
| [Dispute](dispute.parts) | Change one Senate vote at the restoration deadline. |
| [Congress](congress.parts) | Compare the same State elector assessment across chambers. Move each candidate across an age, citizenship or residence boundary. |
| [Legislation](legislation.parts) | A return on day twelve versus thirteen, an override and a law delayed by XXVII. |
| [Amendment](amendment.parts) | Two proposal routes, two ratification modes and a State whose equal suffrage would be lost. |
| [Prohibition](prohibition.parts) | Compare ratification, commencement, repeal and continuing shipment restrictions. The [Archives dates](https://www.archives.gov/founding-docs/amendments-11-27) for congressional passage serve as submission dates. Calendar endpoints are supplied in the record. |
| [Voting](voting.parts) and [grounds](grounds.parts) | The [local rule](denial.law) makes payment necessary. Another bar can be sufficient on its own. The second record separates race and sex grounds. |
| [Treason](treason.parts) | Two witnesses to different acts versus corroboration of one act. |
| [Union](union.parts) | Ratification at founding and the later consents to a junction are separate decisions. |

```sh
law=.lake/build/bin/law
d=examples/constitution
"$law" why "$d/electoral.parts" 'ballot_checks(One)'
"$law" ask "$d/electoral.parts" 'death_case(House,Cy)'
"$law" ask "$d/electoral.parts" 'death_case(Senate,Cy)'
"$law" verify "$d/electoral.parts"
"$law" why "$d/handover.parts" 'approved_by(mint,Blair)'
"$law" forget "$d/handover.parts" approved signed.actor
"$law" verify "$d/handover.parts"
"$law" ask "$d/removal.parts" 'federal_priority(mint,currency)'
"$law" why "$d/review.parts" 'federal_priority(budget,local)'
"$law" ask "$d/impeachment.parts" 'president_now(Johnson)' --without 'I.2.5 House acts'
"$law" why "$d/presidency.parts" 'acting_now(Johnson)'
"$law" verify "$d/dispute.parts"
"$law" ask "$d/voting.parts" 'readings_differ(federal_primary)'
"$law" ask "$d/prohibition.parts" 'prohibition(19331205)' --without 'XXI.1 Repeal'
"$law" trace "$d/legislation.parts" federal_priority
```

The two signature cases share [ballots](ballot.law), [identity and qualification](officers.law), [bills and signatures](signatures.law) and [a client contract](handover.contract). One takes declarations and departures as evidence. The other derives departure from the [Senate proceeding](trial.law). In both, the executive on day 1 signs the postal bill. On day 2, a different person may exercise the powers. Change the day, actor or bill while preserving the remaining signature columns and `forget` can find an outcome that changes. The checks construct those records separately. The first case as written varies the signer.

[The checks](check.py) bind each executable index entry to a concrete question. They compare selected outputs against independently written expectations across all settings, verify client and library contracts, change evidence and withdraw provisions. The presidency contract includes conditions specific to these records, including one exerciser of the powers. A different record may require the unmodeled statutory fallback.

[Record challenges](challenges.py) retain the manifests and inherited contracts. They move the calendar transition, remove evidence and test conflicting dates. The election checks change the [papers](electoral.law) independently of the [reported totals](offered.law), remove an order and vary when the chambers finish. A separate calculation sorts eight vote distributions, checking cutoff ties and confirming that a zero tally has the same effect as an omitted tally.

The browser checks require Playwright and Chromium. After building the respective pages, `node examples/constitution/browser.cjs` compares every guided setting to the explorer and `node views/constitution/check.cjs` tests the independent lawbook reader. The original election and amendment studies in `cases/` remain separate regression baselines.
