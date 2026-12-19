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
| I.2.4 | Writs for vacancies in the House and, under XVII, the Senate. Temporary appointments require separate authority. | Rule | [chambers](chambers.law) | `election_writ(h:Chamber)` |
| I.2.5 | The House adopts an article against an incumbent President. The adoption decision is given. Selection of House officers remains open. | Assessment | [impeachment](impeachment.law) | `impeached(offence:Charge)` |
| I.3.1 | Two senators per state contribute to the elector count. Selection changed in XVII. | Rule | [election](election.law) | `full_count(b:poll.Body)` |
| I.3.2 | Senate classes and the old vacancy procedure | Open | | |
| I.3.3 | Age, years of citizenship and inhabitation at election for a Senator | Rule | [congress](congress.law) | `senate_qualifications(p:Person,s:State)` |
| I.3.4 | Division condition on an ordinary Senate vote. A positive tie and a business quorum are required. Availability of the Vice President is separate. | Reading | [sitting](sitting.law) | `vice_vote()` |
| I.3.5 | Absence or exercise of presidential powers as occasions for choosing a President pro tempore | Rule | [sitting](sitting.law) | `pro_tempore()` |
| I.3.6 | Senate trial on the same charge, oath or affirmation, Chief Justice and two thirds of those present. This proceeding concerns an incumbent President. | Rule | [impeachment](impeachment.law) | `convicted(offence:Charge)` |
| I.3.7 | Sanctions in the impeachment judgment are limited to removal and disqualification. Separate criminal liability is outside the test. | Rule | [impeachment](impeachment.law) | `excessive_judgment()` |
| I.4.1 | Federal alteration of congressional election rules, except the place of choosing Senators. The subject of the law is supplied. | Assessment | [chambers](chambers.law) | `federal_election_rule()` |
| I.4.2 | Ordinary assembly on the first Monday in December before the change of calendar. A statute may appoint a different day. | Rule | [assembly](assembly.law) | `original_day(t:Date)` |
| I.5.1 | Business quorum from membership and attendance. Adjudication of membership, day-to-day adjournment and compelled attendance remain open. | Rule | [sitting](sitting.law) | `business_quorum(h:Chamber)` |
| I.5.2 | Two-thirds expulsion threshold with alternative treatment of abstentions. Other disciplinary powers remain open. | Reading | [sitting](sitting.law) | `expulsion_threshold(h:Chamber)` |
| I.5.3 | Requests for yeas and nays measured against those present. General publication and secrecy remain open. | Rule | [sitting](sitting.law) | `journal_required(h:Chamber)` |
| I.5.4 | Other-house consent during a session for more than three days or another place | Rule | [chambers](chambers.law) | `adjournment_bar(h:Chamber)` |
| I.6.1 | Session and travel arrest privilege subject to the three classified exceptions. Legislative speech protection is separate. Compensation remains open. | Assessment | [offices](offices.law) | `arrest_privilege()` |
| I.6.2 | Creation or increased emoluments during the elected term, and the separate bar on simultaneous service | Rule | [offices](offices.law) | `appointment_bar()` |
| I.7.1 | Revenue bills must originate in the House. Treatment of a Senate amendment is left to the classification. | Assessment | [review](review.law) | `origination_bar(bill:Bill)` |
| I.7.2 | Presentment and responses follow each bill. Authority is tested on the day of signature or return. The record supplies the order of reconsideration and any prevention of return. | Assessment | [presentment](presentment.law) | `enacted(bill:Bill)` |
| I.7.3 | Presentment of a bicameral resolution except on adjournment. The subsequent approval and repassage procedure remains open here. | Rule | [chambers](chambers.law) | `present_resolution()` |
| I.8.1 | Distinguish taxing and spending grounds from the uniformity limit on duties, imposts and excises. Purposes are classified externally. | Reading | [powers](powers.law) | `fiscal_power(m:Measure)` |
| I.8.2 | Borrowing on national credit | Rule | [powers](powers.law) | `credit_power(m:Measure)` |
| I.8.3 | Regulation of foreign, interstate and tribal commerce. The scope of commerce is supplied. | Assessment | [powers](powers.law) | `commerce_power(m:Measure)` |
| I.8.4 | Uniformity for naturalization and bankruptcy laws | Rule | [powers](powers.law) | `uniform_law_power(m:Measure)` |
| I.8.5 | Coinage, coin values and measurement standards | Rule | [powers](powers.law) | `monetary_power(m:Measure)` |
| I.8.6 | Punishing counterfeiting of federal securities and coin | Rule | [powers](powers.law) | `counterfeiting_power(m:Measure)` |
| I.8.7 | Establishment of post offices and post roads | Rule | [powers](powers.law) | `postal_power(m:Measure)` |
| I.8.8 | Limited exclusivity for the author’s writing or inventor’s discovery, subject to the stated purpose | Assessment | [powers](powers.law) | `creative_power(m:Measure)` |
| I.8.9 | Constitution of tribunals inferior to the Supreme Court | Rule | [powers](powers.law) | `court_power(m:Measure)` |
| I.8.10 | Punishment for piracy, high-seas felonies and international offenses. Definition of offenses remains open. | Assessment | [powers](powers.law) | `offences_power(m:Measure)` |
| I.8.11 | Declaration, letters of marque and capture rules | Rule | [powers](powers.law) | `war_power(m:Measure)` |
| I.8.12 | Authority to raise and support armies. Separate two-year limit on appropriations for that use. | Rule | [powers](powers.law) | `army_power(m:Measure)` |
| I.8.13 | Establishing and maintaining the Navy | Rule | [powers](powers.law) | `navy_power(m:Measure)` |
| I.8.14 | Regulation of the land and naval forces | Rule | [powers](powers.law) | `forces_power(m:Measure)` |
| I.8.15 | Permitted purposes for calling the militia | Assessment | [powers](powers.law) | `call_power(m:Measure)` |
| I.8.16 | Organization, arming, discipline and governance in federal service. State training and appointments remain open. | Rule | [powers](powers.law) | `militia_power(m:Measure)` |
| I.8.17 | Seat of government by cession and acceptance, or qualifying purchased site with State legislative consent | Assessment | [powers](powers.law) | `enclave_power(m:Measure)` |
| I.8.18 | Necessary and proper means share a vested end. The two judgments are supplied separately. Circular support alone is insufficient. | Reading | [powers](powers.law) | `incidental_power(m:Measure)` |
| I.9.1 | Historic restriction on prohibition of migration or importation | Context | | |
| I.9.2 | Suspension requires both an emergency of a listed kind and a public safety necessity. The competent actor is left open. | Assessment | [limits](limits.law) | `suspension_bar(m:Measure)` |
| I.9.3 | Legislative penalties and ex post facto laws. Classification is supplied. | Assessment | [limits](limits.law) | `forbidden_legislation(m:Measure)` |
| I.9.4 | Capitation and other direct taxes with the income tax exception in XVI | Assessment | [limits](limits.law) | `apportionment_bar(m:Measure)` |
| I.9.5 | Federal taxes and duties on goods exported from a State | Rule | [limits](limits.law) | `export_bar(m:Measure)` |
| I.9.6 | Port preferences and compulsory entry, clearance or payment in another State | Assessment | [limits](limits.law) | `port_bar(m:Measure)` |
| I.9.7 | Drawing money under an appropriation by law. Periodic accounting remains open. | Assessment | [limits](limits.law) | `treasury_bar(m:Measure)` |
| I.9.8 | The federal bar on noble titles. The foreign benefit test uses the office, source and consent findings. | Rule | [limits](limits.law) | `nobility_bar(m:Measure)` |
| I.10.1 | Absolute restrictions on State undertakings, currency, tender, legislation and titles. The legal classifications are supplied. | Assessment | [limits](limits.law) | `unconditional_state_bar(m:Measure)` |
| I.10.2 | Consent, inspection necessity and the disposition of net proceeds. Congressional revision remains open. | Reading | [limits](limits.law) | `state_duty_bar(m:Measure)` |
| I.10.3 | Tonnage, peacetime forces, compacts and war. The emergency exception is applied to war. | Reading | [limits](limits.law) | `state_consent_bar(m:Measure)` |

## [Article II · Executive](https://www.archives.gov/founding-docs/constitution-transcript#2)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| II.1.1 | Term and office assumed, see XX.1 for handover | Context | | |
| II.1.2 | Elector entitlement under full appointment. Individual elector disqualifications are open. | Rule | [election](election.law) | `full_count(b:poll.Body)` |
| II.1.3 | Original electoral procedure, replaced by XII | Context | | |
| II.1.4 | Uniformity of prescribed voting days, separately from each ballot’s timing. Timing of appointments remains open. | Rule | [electors](electors.law) | `uniform_day()` |
| II.1.5 | Citizenship finding plus age and years of residence | Assessment | [qualifications](qualifications.law) | `eligible_for_office(p:poll.Line)` |
| II.1.6 | Original succession language. See XXV for current modeled branches. | Context | | |
| II.1.7 | Compensation changes during the elected term and additional emoluments from the United States or a State | Assessment | [service](service.law) | `pay_violation(job:Post)` |
| II.1.8 | Entry into execution of the office after the prescribed oath or affirmation. Wording is assessed by the provider. | Rule | [service](service.law) | `entry_violation()` |
| II.2.1 | Command of the standing forces and called militia, and the impeachment exception to clemency. Requests for departmental opinions remain open. | Rule | [service](service.law) | `commands(force:Force)` |
| II.2.2 | Appointment to an established federal office. Exclusive statutory vesting for an inferior officer is the selected reading. Treaty consent is separate. | Reading | [offices](offices.law) | `appointment_route(appointor:Appointer)` |
| II.2.3 | Vacancy arising during recess and expiration at the end of the next session. Broader readings of vacancies are outside this rule. | Reading | [offices](offices.law) | `commission_current()` |
| II.3 | Presidential adjournment on disagreement about time and extraordinary convening. The remaining presidential duties are open. | Assessment | [chambers](chambers.law) | `presidential_adjournment()` |
| II.4 | Removal following impeachment and conviction of the President. Immediate effect is a selected reading. Other officers remain open. | Reading | [impeachment](impeachment.law) | `removal_due(p:poll.Line)` |

## [Article III · Judiciary](https://www.archives.gov/founding-docs/constitution-transcript#3)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| III.1 | Compensation of a federal judge during continuous service. Vesting and tenure remain open. | Rule | [service](service.law) | `pay_violation(job:Post)` |
| III.2.1 | One individual against a State. Federal question, admiralty and two party-based grounds. Other parties and grants remain open. | Reading | [civil](civil.law) | `judicial_head()` |
| III.2.2 | Original jurisdiction for a State party within the listed grants, subject to XI. Appellate jurisdiction and statutory allocation remain open. | Reading | [civil](civil.law) | `original_jurisdiction()` |
| III.2.3 | Jury and place of trial for an ordinary federal crime. Impeachment, waiver and multi-State conduct are excluded. | Rule | [process](process.law) | `trial_defect()` |
| III.3.1 | Treason conduct and proof thresholds. The finder identifies overt acts and conduct. | Assessment | [treason](treason.law) | `clears_treason_tests()` |
| III.3.2 | Corruption of blood or forfeiture beyond the life of the person attainted. Sentencing power remains open. | Assessment | [service](service.law) | `treason_penalty_bar()` |

## [Article IV · States](https://www.archives.gov/founding-docs/constitution-transcript#4)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| IV.1 | Recognition duty for a public act, record or judgment of another State. Validity, proof and the precise effect of recognition remain open. | Reading | [states](states.law) | `recognition(document:Instrument,s:State)` |
| IV.2.1 | Interstate privileges and immunities | Open | | |
| IV.2.2 | Demand from the same State as the charge and flight, with the accused found in another State | Rule | [states](states.law) | `delivery(s:State,t:State)` |
| IV.2.3 | Historical fugitive service provision, see XIII | Context | | |
| IV.3.1 | Admission by junction of parts of several states under the consent test | Rule | [union](union.law) | `admission_clears_test()` |
| IV.3.2 | Needful regulation of federal territory and property. Disposal and competing claims remain open. | Assessment | [states](states.law) | `property_power(asset:FederalAsset)` |
| IV.4 | Protection against invasion or domestic violence and the fallback application by the State executive. Republican government remains open. | Rule | [states](states.law) | `protection(s:State)` |

## [Article V](https://www.archives.gov/founding-docs/constitution-transcript#5) · [Article VI](https://www.archives.gov/founding-docs/constitution-transcript#6) · [Article VII](https://www.archives.gov/founding-docs/constitution-transcript#7)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| V | Modern proposal routes, ratification mode, first crossing and equal suffrage proviso. Historical sunset excluded. | Reading | [ratification](ratification.law) | `valid(a:Article, t:Date)` |
| VI.1 | Earlier debts and engagements | Open | | |
| VI.2 | Priority against a particular State rule and a search for contrary versions across the States under review. The search takes federal validity and conflict as assessments. Treaty cases remain open. | Assessment | [priority](priority.law) | `federal_priority(bill:Bill,rule:StateRule)` |
| VI.3 | Religious test for a federal civil office. The general duty to swear or affirm support is open. | Rule | [offices](offices.law) | `test_violation()` |
| VII | Nine conventions and both states ratifying | Rule | [union](union.law) | `established_between(s:Founder,t:Founder)` |

## [Amendments I–X · Bill of Rights](https://www.archives.gov/founding-docs/bill-of-rights-transcript)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| A.I | Six grounds for reviewing an enacted congressional bill. The effect on each guarantee is assessed. | Assessment | [priority](priority.law) | `first_violation(bill:Bill)` |
| A.II | Keeping and bearing arms | Open | | |
| A.III | Consent in peace and the legally prescribed manner in war | Rule | [civil](civil.law) | `quartering_violation()` |
| A.IV | Four warrant requirements. Unreasonable intrusion is a separate question, with no exclusionary remedy inferred. | Assessment | [process](process.law) | `warrant_defect()` |
| A.V | Grand jury routes and military exceptions, repeated jeopardy and compelled testimony. Jeopardy is a preliminary objection. Includes the civil due process and takings tests. | Reading | [process](process.law) | `grand_violation()` |
| A.VI | Trial rights on a complete list. Jury locality includes the previously fixed district. The quality of each protection is assessed externally. | Assessment | [process](process.law) | `sixth_defect()` |
| A.VII | Common-law suits over twenty dollars and an independent restriction on reexamining jury findings. Amounts are whole dollars. | Rule | [civil](civil.law) | `civil_jury()` |
| A.VIII | Bail, fines and punishments. Excessiveness and the character of punishment are assessed separately from imposition. | Assessment | [process](process.law) | `penalty_violation()` |
| A.IX | Unenumerated rights | Open | | |
| A.X | Residual authority under the grants and prohibitions recorded here. Allocation between the States and the people remains open. | Reading | [limits](limits.law) | `reserved(m:Measure)` |

## [Amendments XI–XXVII](https://www.archives.gov/founding-docs/amendments-11-27)

| Unit | Point covered or still open | Grade | Definition | Relation |
| --- | --- | --- | --- | --- |
| A.XI | Literal party and suit categories for an individual suing a State. No broader sovereign immunity doctrine or exceptions. | Reading | [civil](civil.law) | `eleventh_bar()` |
| A.XII | Distinct ballots, residence restriction, reconciliation, majorities, contingent elections and vice presidential qualifications. Superseded deadline excluded. | Reading | [qualifications](qualifications.law) | `eligible_for_vice(p:poll.Line)` |
| A.XIII.1 | Within US jurisdiction. This reading applies the punishment exception to involuntary servitude. Penal purpose and conviction must concern the same crime. | Reading | [civil](civil.law) | `thirteenth_violation()` |
| A.XIII.2 | Congressional enforcement of abolition of slavery. Suitability of the measure for this specific guarantee is assessed externally. | Assessment | [powers](powers.law) | `enforcement_power(m:Measure,protection:Protection)` |
| A.XIV.1 | Citizenship by birth or naturalization, State residence, national privileges, due process and equal protection. The rights assessments come from the record. | Assessment | [civil](civil.law) | `state_violation()` |
| A.XIV.2 | Representation and reductions | Open | | |
| A.XIV.3 | Prior oath, subsequent conduct and bicameral removal of disability for a federal civil post. No determination of enforcement procedure or disputed office categories. | Reading | [offices](offices.law) | `office_disability()` |
| A.XIV.4 | Public debt and repudiation | Open | | |
| A.XIV.5 | Congressional enforcement of Fourteenth Amendment guarantees. Suitability of the measure for this specific guarantee is assessed externally. | Assessment | [powers](powers.law) | `enforcement_power(m:Measure,protection:Protection)` |
| A.XV.1 | Established race, color or former servitude ground of a denial | Assessment | [voting](voting.law) | `race_violation(e:Election)` |
| A.XV.2 | Congressional enforcement of equal voting regardless of race. Suitability of the measure for this specific guarantee is assessed externally. | Assessment | [powers](powers.law) | `enforcement_power(m:Measure,protection:Protection)` |
| A.XVI | Income tax without apportionment. The classification of income is supplied. | Rule | [powers](powers.law) | `income_power(m:Measure)` |
| A.XVII | State voter standard in direct Senate elections. For writs and temporary appointment see I.2.4. Transition remains open. | Assessment | [congress](congress.law) | `senate_elector(p:Person,s:State)` |
| A.XVIII.1 | Commencement of the historical prohibition. The classification of an individual transaction is open. | Rule | [ratification](ratification.law) | `prohibition(t:Date)` |
| A.XVIII.2 | Concurrent federal and State authority while XVIII is operative. Legislative preparation may precede the prohibition itself. | Reading | [liquor](liquor.law) | `enforcement_available(authority:Enforcer,t:Date)` |
| A.XVIII.3 | Legislative ratification in seven years | Reading | [ratification](ratification.law) | `timely(a:Article)` |
| A.XIX | Established sex ground of a denial and authority for appropriate enforcement legislation. | Assessment | [voting](voting.law) | `sex_violation(e:Election)` |
| A.XX.1 | Presidential term at the January 20 boundary. Congressional terms open. | Rule | [opening](opening.law) | `new_term_authority(p:poll.Line,minute:Minute)` |
| A.XX.2 | Third of January at noon, separate annual minimum and two readings of the hour on a day appointed by law. | Reading | [assembly](assembly.law) | `proper_start(t:Date,k:Minute)` |
| A.XX.3 | Death, absence of choice, failure to qualify and need for a statutory fallback | Reading | [opening](opening.law) | `acting_at_start(p:poll.Line)` |
| A.XX.4 | Scope of congressional provision for death within each chamber’s choice pool. The example uses the interval from certification until the decision. | Reading | [contingency](contingency.law) | `death_case(h:Chamber,p:poll.Line)` |
| A.XX.5 | Commencement of sections 1 and 2 on the first October 15 strictly after effective ratification. | Reading | [assembly](assembly.law) | `sections_in_force(t:Date)` |
| A.XX.6 | Legislative ratification within seven years of submission, including the anniversary | Reading | [ratification](ratification.law) | `timely(a:Article)` |
| A.XXI.1 | Repeal of XVIII | Rule | [ratification](ratification.law) | `repealed(a:Article, t:Date)` |
| A.XXI.2 | Shipment into a covered jurisdiction for delivery or use there contrary to its law | Assessment | [liquor](liquor.law) | `shipment_bar(t:Date)` |
| A.XXI.3 | Convention ratification in seven years | Reading | [ratification](ratification.law) | `timely(a:Article)` |
| A.XXII.1 | Election cap and the service test. Historical transition excluded. | Assessment | [qualifications](qualifications.law) | `election_bar(p:poll.Line)` |
| A.XXII.2 | Legislative ratification within seven years of submission, including the anniversary | Reading | [ratification](ratification.law) | `timely(a:Article)` |
| A.XXIII.1 | District allotment cap, with the two Senate seats added in the full count | Rule | [election](election.law) | `district_electors(total:Electors)` |
| A.XXIII.2 | Congressional enforcement of presidential electors for the District. Suitability of the measure for this specific guarantee is assessed externally. | Assessment | [powers](powers.law) | `enforcement_power(m:Measure,protection:Protection)` |
| A.XXIV.1 | Two causal tests for nonpayment in federal elections | Reading | [voting](voting.law) | `readings_differ(e:Election)` |
| A.XXIV.2 | Congressional enforcement of federal voting free of tax conditions. Suitability of the measure for this specific guarantee is assessed externally. | Assessment | [powers](powers.law) | `enforcement_power(m:Measure,protection:Protection)` |
| A.XXV.1 | Death, resignation or removal after taking office | Rule | [succession](succession.law) | `president_now(p:poll.Line)` |
| A.XXV.2 | Vacancy, nomination and both confirmations. The votes and nominee's qualifications are supplied. | Assessment | [succession](succession.law) | `vice_now(p:poll.Line)` |
| A.XXV.3 | Voluntary inability and restoration declarations | Assessment | [succession](succession.law) | `acting_now(p:poll.Line)` |
| A.XXV.4 | One contested restoration, time limits and bicameral decision. The initial declarations are supplied. | Reading | [succession](succession.law) | `unable(p:poll.Line)` |
| A.XXVI.1 | Established age ground for an adult citizen | Assessment | [voting](voting.law) | `age_violation(e:Election)` |
| A.XXVI.2 | Congressional enforcement of the voting protection from age eighteen. Suitability of the measure for this specific guarantee is assessed externally. | Assessment | [powers](powers.law) | `enforcement_power(m:Measure,protection:Protection)` |
| A.XXVII | Delay for a change in congressional pay pending a House election | Rule | [priority](priority.law) | `pay_delay(bill:Bill)` |
