# U.S. Constitution · provision index

This is a map of **questions**, including unfinished work. The National Archives transcriptions linked below supply the text and amendment notes. The short descriptions here are editorial. Use the [guide](README.md) for scope and assumptions.

The unit is a clause of the original Constitution, a numbered amendment section or a whole unsectioned amendment. Article V is one paragraph. The preamble is included. The signatures, drafting corrections and unratified proposals are outside the index. Superseded language keeps its place. The last column names the relevant relation with its typed roles. The grade applies **only to the stated question**, even if the source unit contains several other rules.

| Grade | Meaning |
| --- | --- |
| Rule | An executable test of the identified point on a stipulated record |
| Reading | A selected interpretation or an explicit choice between readings |
| Assessment | A legal or factual classification supplied by the record does substantial work |
| Context | A purpose, historical provision or background fact, with no operative test here |
| Open | No formalization offered for this unit |

## [Preamble and Article I · Congress](https://www.archives.gov/founding-docs/constitution-transcript#1)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| Preamble | Purposes of the Constitution | Context | | |
| I.1 | Vesting of legislative power. The two chambers are represented by the Chamber type. | Context | | |
| I.2.1 | Voter standard for electing Representatives. The qualifying State rule is supplied. | Assessment | [congress](congress.law) | `house_elector(p:Person,s:State)` |
| I.2.2 | Age, years of citizenship and inhabitation at election for a Representative | Rule | [congress](congress.law) | `house_qualifications(p:Person,s:State)` |
| I.2.3 | Original representation and taxation formula, later changes in XIV and XVI | Context | | |
| I.2.4 | Writs for House vacancies | Open | | |
| I.2.5 | House officers and impeachment | Open | | |
| I.3.1 | Two senators per state contribute to the elector count. Selection changed in XVII. | Rule | [election](election.law) | `full_count(b:poll.Body)` |
| I.3.2 | Senate classes and the old vacancy procedure | Open | | |
| I.3.3 | Age, years of citizenship and inhabitation at election for a Senator | Rule | [congress](congress.law) | `senate_qualifications(p:Person,s:State)` |
| I.3.4 | Vice President presiding and breaking ties | Open | | |
| I.3.5 | Senate officers | Open | | |
| I.3.6 | Impeachment trial, presiding officer and threshold | Open | | |
| I.3.7 | Limits and consequences of judgment | Open | | |
| I.4.1 | Regulation of elections | Open | | |
| I.4.2 | Original annual meeting date, see XX.2 | Context | | |
| I.5.1 | Judgment of returns, qualifications and quorum | Open | | |
| I.5.2 | House rules, discipline and expulsion | Open | | |
| I.5.3 | Journals and recorded votes | Open | | |
| I.5.4 | Limits on adjournment | Open | | |
| I.6.1 | Compensation, immunity and legislative speech | Open | | |
| I.6.2 | Appointment and incompatible offices | Open | | |
| I.7.1 | Revenue bill origination | Open | | |
| I.7.2 | Presentment, executive response, override and silence. Order and any prevention of return are supplied. | Assessment | [presentment](presentment.law) | `enacted()` |
| I.7.3 | Orders and resolutions | Open | | |
| I.8.1 | Taxation, spending and uniformity | Open | | |
| I.8.2 | Borrowing | Open | | |
| I.8.3 | Commerce | Open | | |
| I.8.4 | Naturalization and bankruptcy | Open | | |
| I.8.5 | Money and measurement | Open | | |
| I.8.6 | Counterfeiting | Open | | |
| I.8.7 | Postal service | Open | | |
| I.8.8 | Authors and inventors | Open | | |
| I.8.9 | Lower tribunals | Open | | |
| I.8.10 | Piracy and international offenses | Open | | |
| I.8.11 | War, letters of marque and captures | Open | | |
| I.8.12 | Armies and appropriation periods | Open | | |
| I.8.13 | Navy | Open | | |
| I.8.14 | Military governance | Open | | |
| I.8.15 | Calling the militia | Open | | |
| I.8.16 | Organization and training of the militia | Open | | |
| I.8.17 | District and federal sites | Open | | |
| I.8.18 | Means of carrying powers into execution | Open | | |
| I.9.1 | Historic restriction on prohibition of migration or importation | Context | | |
| I.9.2 | Suspension of habeas corpus | Open | | |
| I.9.3 | Attainder and retroactive penal laws | Open | | |
| I.9.4 | Direct taxes, see XVI | Open | | |
| I.9.5 | Export taxes | Open | | |
| I.9.6 | Port preferences | Open | | |
| I.9.7 | Appropriations and accounts | Open | | |
| I.9.8 | Titles and foreign emoluments | Open | | |
| I.10.1 | Absolute restrictions on states | Open | | |
| I.10.2 | Import and export duties | Open | | |
| I.10.3 | Tonnage, forces, agreements and war | Open | | |

## [Article II · Executive](https://www.archives.gov/founding-docs/constitution-transcript#2)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| II.1.1 | Term and office assumed, see XX.1 for handover | Context | | |
| II.1.2 | Elector entitlement under full appointment. Individual elector disqualifications are open. | Rule | [election](election.law) | `full_count(b:poll.Body)` |
| II.1.3 | Original electoral procedure, replaced by XII | Context | | |
| II.1.4 | Timing of elector selection and voting | Open | | |
| II.1.5 | Citizenship finding plus age and years of residence | Assessment | [election](election.law) | `eligible_for_office(p:poll.Line)` |
| II.1.6 | Original succession language. See XXV for current modeled branches. | Context | | |
| II.1.7 | Presidential compensation | Open | | |
| II.1.8 | Oath before exercising office | Open | | |
| II.2.1 | Military command, opinions, reprieves and pardons | Open | | |
| II.2.2 | Treaties and appointments | Open | | |
| II.2.3 | Recess appointments | Open | | |
| II.3 | Presidential duties, convening and adjournment | Open | | |
| II.4 | Impeachable offenses and removal. A removal is supplied in XXV. | Open | | |

## [Article III · Judiciary](https://www.archives.gov/founding-docs/constitution-transcript#3)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| III.1 | Judicial power, tenure and compensation | Open | | |
| III.2.1 | Jurisdiction and controversies, see XI | Open | | |
| III.2.2 | Original and appellate jurisdiction | Open | | |
| III.2.3 | Jury and venue | Open | | |
| III.3.1 | Treason conduct and proof thresholds. The finder identifies overt acts and conduct. | Assessment | [treason](treason.law) | `clears_treason_tests()` |
| III.3.2 | Punishment, inheritance and forfeiture | Open | | |

## [Article IV · States](https://www.archives.gov/founding-docs/constitution-transcript#4)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| IV.1 | Recognition of acts and judgments | Open | | |
| IV.2.1 | Interstate privileges and immunities | Open | | |
| IV.2.2 | Extradition | Open | | |
| IV.2.3 | Historical fugitive service provision, see XIII | Context | | |
| IV.3.1 | Admission by junction of parts of several states under the consent test | Rule | [union](union.law) | `admission_clears_test()` |
| IV.3.2 | Territories and property | Open | | |
| IV.4 | Republican government and protection | Open | | |

## [Article V](https://www.archives.gov/founding-docs/constitution-transcript#5) · [Article VI](https://www.archives.gov/founding-docs/constitution-transcript#6) · [Article VII](https://www.archives.gov/founding-docs/constitution-transcript#7)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| V | Modern proposal routes, ratification mode, first crossing and equal suffrage proviso. Historical sunset excluded. | Reading | [ratification](ratification.law) | `valid(a:Article, t:Date)` |
| VI.1 | Earlier debts and engagements | Open | | |
| VI.2 | Priority for a qualifying federal statute against a contrary state rule. Treaty cases remain open. | Assessment | [priority](priority.law) | `federal_priority()` |
| VI.3 | Oaths and religious tests | Open | | |
| VII | Nine conventions and both states ratifying | Rule | [union](union.law) | `established_between(s:Founder,t:Founder)` |

## [Amendments I–X · Bill of Rights](https://www.archives.gov/founding-docs/bill-of-rights-transcript)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| A.I | Abridgment of speech by an enacted congressional bill. Other guarantees remain open. | Assessment | [priority](priority.law) | `speech_violation()` |
| A.II | Keeping and bearing arms | Open | | |
| A.III | Quartering | Open | | |
| A.IV | Searches, seizures and warrants | Open | | |
| A.V | Grand jury, jeopardy, self-incrimination, process and takings | Open | | |
| A.VI | Criminal trial rights | Open | | |
| A.VII | Civil jury and reexamination | Open | | |
| A.VIII | Bail, fines and punishment | Open | | |
| A.IX | Unenumerated rights | Open | | |
| A.X | Reserved powers | Open | | |

## [Amendments XI–XXVII](https://www.archives.gov/founding-docs/amendments-11-27)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| A.XI | Limits on judicial power in suits against states | Open | | |
| A.XII | Separate ballots, majorities, contingent elections and vice presidential qualifications. Superseded deadline excluded. | Reading | [election](election.law) | `eligible_for_vice(p:poll.Line)` |
| A.XIII.1 | Abolition and penal exception | Open | | |
| A.XIII.2 | Enforcement power | Open | | |
| A.XIV.1 | Citizenship, privileges, due process and equal protection | Open | | |
| A.XIV.2 | Representation and reductions | Open | | |
| A.XIV.3 | Oath, insurrection and removal of disability | Open | | |
| A.XIV.4 | Public debt and repudiation | Open | | |
| A.XIV.5 | Enforcement power | Open | | |
| A.XV.1 | Established race, color or former servitude ground of a denial | Assessment | [voting](voting.law) | `race_violation(e:Election)` |
| A.XV.2 | Enforcement power | Open | | |
| A.XVI | Income taxation | Open | | |
| A.XVII | State voter standard in direct Senate elections. Vacancies and transition remain open. | Assessment | [congress](congress.law) | `senate_elector(p:Person,s:State)` |
| A.XVIII.1 | Commencement of the historical prohibition. The classification of an individual transaction is open. | Rule | [ratification](ratification.law) | `prohibition(t:Date)` |
| A.XVIII.2 | Concurrent enforcement | Open | | |
| A.XVIII.3 | Legislative ratification in seven years | Reading | [ratification](ratification.law) | `timely(a:Article)` |
| A.XIX | Established sex ground of a denial. Enforcement power open. | Assessment | [voting](voting.law) | `sex_violation(e:Election)` |
| A.XX.1 | Presidential term at the January 20 boundary. Congressional terms open. | Rule | [opening](opening.law) | `new_term_authority(p:poll.Line,minute:Minute)` |
| A.XX.2 | Congressional assembly | Open | | |
| A.XX.3 | Death, absence of choice, failure to qualify and need for a statutory fallback | Reading | [opening](opening.law) | `acting_at_start(p:poll.Line)` |
| A.XX.4 | Death among contingent election candidates | Open | | |
| A.XX.5 | Effective date of sections 1 and 2 | Context | | |
| A.XX.6 | Ratification deadline | Open | | |
| A.XXI.1 | Repeal of XVIII | Rule | [ratification](ratification.law) | `repealed(a:Article, t:Date)` |
| A.XXI.2 | Alcohol movements contrary to local law | Open | | |
| A.XXI.3 | Convention ratification in seven years | Reading | [ratification](ratification.law) | `timely(a:Article)` |
| A.XXII.1 | Election cap and the service test. Historical transition excluded. | Assessment | [election](election.law) | `election_bar(p:poll.Line)` |
| A.XXII.2 | Ratification deadline | Open | | |
| A.XXIII.1 | District allotment cap, with the two Senate seats added in the full count | Rule | [election](election.law) | `district_electors(total:Electors)` |
| A.XXIII.2 | Enforcement power | Open | | |
| A.XXIV.1 | Two causal tests for nonpayment in federal elections | Reading | [voting](voting.law) | `readings_differ(e:Election)` |
| A.XXIV.2 | Enforcement power | Open | | |
| A.XXV.1 | Death, resignation or removal after taking office | Rule | [succession](succession.law) | `president_now(p:poll.Line)` |
| A.XXV.2 | Vacancy, nomination and both confirmations. The votes and nominee's qualifications are supplied. | Assessment | [succession](succession.law) | `vice_now(p:poll.Line)` |
| A.XXV.3 | Voluntary inability and restoration declarations | Assessment | [succession](succession.law) | `acting_now(p:poll.Line)` |
| A.XXV.4 | One contested restoration, time limits and bicameral decision. The initial declarations are supplied. | Reading | [succession](succession.law) | `unable(p:poll.Line)` |
| A.XXVI.1 | Established age ground for an adult citizen | Assessment | [voting](voting.law) | `age_violation(e:Election)` |
| A.XXVI.2 | Enforcement power | Open | | |
| A.XXVII | Delay for a change in congressional pay pending a House election | Rule | [priority](priority.law) | `pay_delay()` |
