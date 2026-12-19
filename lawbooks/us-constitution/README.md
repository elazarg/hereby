# Constitution of the United States

Start with the [provision index](SOURCE.md). It follows the document from the Preamble to Amendment XXVII, retaining superseded provisions in their original places.

**The text is complete within that boundary. The formalization is partial.** Of 134 units, 32 have at least one executable question. The grade describes that question alone. Twelve use a rule, seven involve a selected or contested reading, and thirteen depend substantially on an assessment. Ten other units provide context and 92 are open. A single clause can contain many more questions.

## Read the document

From the repository root, run

```sh
lake build law
python3 -B views/constitution/build.py
```

Open `.lake/us-constitution/index.html`. The first build retrieves the [original instrument](https://www.archives.gov/founding-docs/constitution-transcript), [Bill of Rights](https://www.archives.gov/founding-docs/bill-of-rights-transcript) and [later amendments](https://www.archives.gov/founding-docs/amendments-11-27) from the National Archives. The builder caches those pages under `.lake/constitution-sources/`, extracts plain paragraphs, checks their order and verifies a digest of the normalized text. The resulting page works offline. Signatures, scribal notes, unratified proposals and editorial material stay at the Archives. Original spelling and historical language remain, subject to whitespace normalization. Consult the linked notes for later changes.

* **Lawbook** shows the generated rules for each indexed question and original text where there is no rule. Choose **With formal rules** in the contents to read just the projections. The smaller descriptions and navigation titles are editorial.
* **Original** shows the whole transcription. Use **Details** to compare a provision, the corresponding formal clauses and the assembly's assumptions.
* **Explain** or holding Ctrl or ⌘ identifies defined predicates and inputs. Select a phrase to follow it. An input marks a boundary at which a record, an assessment or a separately supplied definition is required.

The English phrasing lives in `.terms` files. [The edition builder](edition.py) calls `law inspect` and checks recovery of the rules from that controlled language. The reader omits role delimiters, puts alternative clauses in a list and reveals clause labels under Explain. The round trip checks the generated language before those display changes. It gives no guarantee that the reading captures all the meaning of the original text.

## Structure of the lawbook

A provision has a stable location such as `II.1.5` or `A.XX.3`. A relation can depend on several provisions. A single provision can define several relations. The index records a typed entry point. The reader follows its references within the relevant assembly and can also show related entry points.

Each manifest below selects a coherent set of rules at one decision or review point. A name is local to its assembly. In particular, a chamber tally in a veto override is independent of one on presidential inability. The lawbook supplies normative definitions, fixed alternatives such as the two houses, interpretation choices, units, constraints and wording. A client includes a manifest and supplies the finite domains and facts for that decision. These fragments do not assert any election results, enactment dates, individuals or case histories.

| Manifest | What the rules decide | Record and limits |
| --- | --- | --- |
| [Congress](congress.parts) | House and Senate qualifications and the parallel voter standards under I and XVII | Supply completed years of age and citizenship at the relevant review, inhabitation at election and the State voter standard. Other disqualifications, the validity of the State standard and adjudication of returns are open. |
| [Election and opening](opening.parts) | Full electoral allotment, selection by the electors or the houses, eligibility and the January 20 handover | Supply States, House entitlements, the least populous State, the District equivalent, ballot lines including `not_voting`, tallies, participation, candidates and qualifications. All electors are assumed appointed. No allocation dispute or judicial recount is determined. |
| [Presidency](presidency.parts) | Who holds the office, who exercises its powers and whether a vice-presidential nomination is required | Adds one later review with at most one departure, one nomination and one inability dispute. No later qualification, vice-presidential departure, repeated succession or statutory line of succession. |
| [Contested restoration](dispute.parts) | The four-day renewal and congressional decision windows, with a two-thirds decision in each house | Specializes the presidency by supplying time and vote predicates. Review follows the renewal window. Elapsed days are measured at a common hour. The reading allows two days to assemble when out of session. |
| [Legislation](legislation.parts) | Presentment, return, override, signature or silence, the pay delay, a speech violation and federal priority | One ordinary non-revenue bill. Supply consecutive day offsets starting at zero, Sunday classifications and a complete response log through review. Order of reconsideration, prevention of return, abridgment, conflict and other requirements of federal validity are assessed. No severability or treaty question. |
| [Amendment](amendment.parts) | Proposal by Congress or convention, the first three-fourths crossing in the selected mode and the equal suffrage proviso | Extend `Article` with one draft. Assents follow proposal and persist. Applications are for the same convention. No rescissions, early historical restriction or dispute about the convention's remit. |
| [Prohibition](prohibition.parts) | The deadlines in XVIII and XXI, delayed commencement and repeal | The instrument fixes the two ratification modes. The record provides submissions, threshold crossings and civil calendar endpoints. The seven-year comparison includes the anniversary. Commencement follows the first anniversary. Individual transactions remain open. |
| [Voting](voting.parts) | Denials under XV, XIX, XXIV and XXVI and a comparison of two causal readings | One citizen and a record of government denials. Supply the affected elections, established grounds, tax status and causal assessments. Federal elections are limited to the offices in XXIV. Abridgments short of denial are open. |
| [Treason](treason.parts) | Both conduct and proof, including whether two distinct witnesses testify to the same overt act | One accused and charge. The fact finder supplies qualifying conduct, overt acts, testimony and any confession in open court. These are necessary tests for conviction. |
| [Union](union.parts) | Establishment between ratifying States under VII and admission by junction under IV | Separate founding and later State rosters. The later question concerns parts of at least two States. Supply the affected legislatures, consents and Congress's act of admission. |

### Decisions that must stay explicit

* **Qualification and selection** are separate. The model retains the electoral result through a failure to qualify. `election_bar_extends_to_vice` selects whether the election limit in XXII also bars vice-presidential eligibility under XII. The historical transition in XXII is excluded.
* **Counting** requires a complete denominator. Each electoral ballot includes its nonvoting remainder. The Senate attendance return can be omitted when participation alone establishes quorum. A tie straddling a contingent-election cutoff needs a provider. Missing certification is different from a certified absence of a winner.
* **A vote** uses the shared [two-thirds calculation](../../library/decision/two-thirds.lib) after the client identifies the legally relevant denominator and establishes quorum. The calculation checks the tally. It cannot choose the denominator. Vice-presidential confirmation is separately supplied as a majority decision in each chamber.
* **Cause** can mean payment alone would change the result, or that an applicable tax ground suffices even with another exclusion. The book requires both nonpayment and denial. The comparison ranges over the selected reading, leaving the other inputs fixed.
* **Scope** matters for negative answers. Closed lists must be complete. Open cells can remain unsettled. Numerical result rosters must include the values under consideration. No assembly decides the validity or consistency of the entire Constitution.

## Check or extend the edition

Run `python3 -B lawbooks/us-constitution/edition.py` for the offline structural check. The publisher needs sorts for Lean elaboration. It temporarily instantiates unbound sorts with singletons, checks the prose round trip, and retains only rule blocks, input signatures, assumptions and their links. It never evaluates those singletons as a case. This verifies a publication instance, without proving correctness for all rosters.

To add a reading, update its rules, manifest and vocabulary. In [SOURCE.md](SOURCE.md) identify the exact question, remaining limits, grade and typed relation. Register any new assembly or additional entry points in [edition.py](edition.py). Keep case records outside the book. For a decision, [include](../../docs/definitions.md) the appropriate manifest in the client's `.parts` file, declare its finite domains and evidence in a `record`, then run `law check` on that client. A parameterized manifest alone is generally incomplete for evaluation.
