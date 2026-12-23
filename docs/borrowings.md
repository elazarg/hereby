# How would we find out that we formalized the wrong rule?

Imagine reviewing a rule about returning a lost item. One interpretation asks whether each owner was accounted for. Another counts entries on a form. A third reflects the votes of three people. Different mechanisms can give exactly the same answers to every example in a test suite.

The most useful question I found outside the [computing survey](methods.md) is **which observation could distinguish the proposed explanations?** It changes how we should write examples, review a law and decide which features to add.

## What we tried

The [wallet interview](../experiments/judgments/README.md) starts from the existing lost-property book. It combines [experimental design for distinguishing models](https://pmc.ncbi.nlm.nih.gov/articles/PMC2743521/), [factorial vignettes](https://majournals.bib.uni-mannheim.de/mda/article/view/2009.003) and [judgment aggregation](https://pure.uva.nl/ws/files/163401714/judgment-aggregation.pdf). We use deterministic predictions and worst-case interview length. No response probabilities or survey data are assumed.

| Change to the review | What we learned |
| --- | --- |
| Ask only whether the finder left a duty unmet in the original wallet example | Three of the four readings look identical across every available setting. |
| Vary who received the wallet and whose abandonment is presumed | Two carefully chosen cases identify the four readings. |
| Include a per-person test, a faulty tally and a panel voting on the outcome | Six patterns for seven candidates. No test on this two-owner menu can separate the tally from the panel. |
| Add a third owner who has neither a return nor a presumption | The tally and panel diverge in four cases. Keeping both rosters identifies all seven candidates with five fixed questions or at most three adaptive ones. |
| Vote separately on the duty, the act and the result in the original example | Every pair of majority answers has a witness. All three together violate the common performance rule. |

The example suggests keeping two different kinds of tests in a book review. **Identification** separates mistakes we have thought of. **Challenge cases** test whether the list of possibilities itself was adequate. A minimum interview is excellent at the first and can give unwarranted confidence about the second. A novel approach could reproduce every answer in the interview.

The [quota proof](../experiments/realization/Quotas.lean) also made an existing result useful in a new way. Knowing how many entries are needed to expose a conflict tells us how much agreement suffices to combine answers safely. See [the registry application](realization.md#combining-answers-from-different-reviewers).

## What else is worth borrowing?

These are design proposals. The examples link to places where we could test them. The cited work supplies the method. The suggested experiments are ours.

### Recover the intended meaning

| Source | Question for an author | Test in Law |
| --- | --- | --- |
| [Jurisprudence, Hohfeld's incidents](https://plato.stanford.edu/entries/rights/) | Who owes what to whom? Whose act can change that relationship? | In the [registry](../books/registry.law), vary the holder, signer and person with leave separately. Test the effect of a prohibited filing. To question who *gave* leave, add the missing issuer role. |
| [Linguistics, distributivity](https://www.annualreviews.org/content/journals/10.1146/annurev-linguistics-011718-012528) | Does a requirement apply to each owner, the set as a whole, or different members for different parts? | Put a return and a presumption on the same person, then on different people. Require the [projection](../views/README.md) to reveal which quantifier contains the disjunction. |
| [Legislative drafting, logical paragraphing](https://www.justice.gc.ca/eng/rp-pr/csj-sjc/legis-redact/legistics/p3p2.html) | Which condition governs the entire list? Are several alternatives allowed together? | For a proposed layout, try no alternatives, each alone, two together and a failed common guard. Keep the grouping in every language. A fluent list can hide an exclusive reading. |
| [Measurement theory, invariance](https://plato.stanford.edu/entries/measurement-science/) | Does the result survive every permitted change of representation? | Extend [renaming tests](../experiments/symmetry/README.md) to order-preserving relabeling of ranks, translation of an elapsed-time axis and exact unit conversions. A sum of ranks may change. A statutory calendar date can intentionally fix an origin. |
| [Evidence theory](https://plato.stanford.edu/entries/evidence-legal/) | What fact is alleged, who supports it, and what establishes it for this issue? | In [survivorship](../examples/parts/survival.parts), vary actual death order, admissibility of the letter and the proof standard separately. A ground citing evidence can hold even when the claim it supports is false. |

### Test the institution around the rule

| Source | Question | Test in Law |
| --- | --- | --- |
| [Mechanism design, incentives](https://web.stanford.edu/class/cs206/ch07.pdf) | Could someone benefit by reporting a different fact? | Split circumstances, permitted declarations, checks and awards in the [grant example](properties.md). Hold the true circumstances fixed and search for a permitted deviation that strictly improves the outcome under an explicit preference. |
| [Public administration, administrative burden](https://academic.oup.com/jpart/article-abstract/25/1/43/885957) | Who has to find, pay for and transmit the evidence? | In [filing](../books/filing.law), vary postage, waiting cost, available funds and deadline independently. Return the first obstacle and who bears it. Treat unmeasured learning or psychological costs as outside this calculation. |
| [Capability approach](https://plato.stanford.edu/entries/capability-approach/) | Do people with the same entitlement have the same attainable options? | Compare the sets of results each applicant can secure using only permitted information and available actions. A difference warrants investigation even if observed awards coincide. A judgment of unfairness needs an explicit standard. |
| [Decision theory, minimax regret](https://cemmap.ac.uk/wp-content/legacy/resources/files/manski09_7.pdf) | If no uniformly safe action exists, which choice minimizes the worst shortfall from knowing the facts? | In [triple](../books/triple.law), first show that all three actions tie under a unit loss for failure. Vary the stated losses. A ranked choice remains a failure wherever it breaches a hard rule. |
| [Human factors, slips and mistakes](https://www.hse.gov.uk/humanfactors/assets/docs/toolkit.pdf) | Could the official know the rule and still enter the wrong outcome? | In [review](../books/review.law), model a mistaken entry, an unavailable original and an absent power of correction separately. Distinguish detecting an error from being able to repair it. |

### Decide how much assurance the evidence warrants

| Source | Question | Test in Law |
| --- | --- | --- |
| [Econometrics, partial identification](https://arxiv.org/abs/2004.11751) | Which whole explanations remain jointly possible? | Keep the set of compatible readings after each interview answer. Reporting each issue's remaining choices independently could reintroduce combinations that the answers already excluded. |
| [Causal inference, intervention](https://ftp.cs.ucla.edu/pub/stat_ser/r350-reprint.pdf) | Are we learning what happened or changing a mechanism? | Contrast finding that a report was late with changing the office delivery schedule. An amendment comparison holds matched facts fixed. Predicting the response to it needs extra assumptions about behavior. |
| [Reliability engineering, common causes and minimal cut sets](https://s3vi.ndc.nasa.gov/ssri-kb/static/resources/Fault%20Tree%20Handbook_NASA.pdf) | Which smallest combinations of failures disable a safeguard? | Remove the [reviewer's](../books/review.law) access to the original and power to correct, singly and together. A second copy of the entry shares the original error. Check every removal from a proposed minimal set. No failure probabilities are required. |
| [Accounting, reconciling stocks and flows](https://ec.europa.eu/eurostat/cache/metadata/en/nasa_10_f_esms.htm) | Which specific event explains each change of balance? | Reconcile the [registry](../books/registry.law) per claim and holder across dates. Exchange the identities of two equally valued claims. The total can balance while one party's claim silently disappears. |
| [Archival science, authenticity](https://www.interpares.org/display_file/ip1_atf_report.pdf) | Is a later copy the same institutional record? | In the [edition pilot](../examples/edition/README.md), compare the same text from different issuers and a corrected version from one issuer. Reproducible output establishes neither authority nor authenticity. |
| [Assurance cases](https://shemesh.larc.nasa.gov/arg/uac-all5.pdf) | Which claims survive if one piece of supporting evidence is withdrawn? | For a published answer, trace the source reading, evidence coverage, model construction, calculation and independent replay. A theorem about the circuit cannot fill a gap in a particular source attribution. |
| [Statistical election auditing](https://www.stat.berkeley.edu/~stark/Preprints/gentle12.pdf) | What could checking a sample of physical records establish? | Keep uncertainty about the recorded ballots separate from proof that the [vote rule](../examples/decision/README.md) counts those ballots correctly. A statistical guarantee needs its own sampling design, assumptions and stopping rule. |

## Four checks for a plausible answer

| What might we have missed? | Try it | Result |
| --- | --- | --- |
| Another reading fits the examples | [Ask a reviewer](../views/README.md#test-a-reading) about a case that separates the remaining interpretations. Then challenge the match. | In [overtime](https://formal-law.github.io/hereby/#overtime?interview=readings), answer yes for the driver and yes again for the worker who only packs for distribution. The first answer identifies a candidate. Together the two answers rule out both candidates. |
| The roster hides a difference | [Add trustees](../experiments/populations/README.md) in every combination. Compare separate panels with a pooled electorate. | Two additions allow double approval in 3 of 243 settings. A third addition masks the difference in all 729 settings. Trying only the smallest and largest rosters misses it. |
| The applicant needs information too early | [Book an appointment](../experiments/access/README.md) before seeing the notice. Check both entitlement and the ability to secure the copy. | On a rotating schedule Ana has a successful route in every record, yet cannot reliably book the right day. In the ordinary procedure Bo can secure a copy with earlier advice, a fee waiver, or both permission to use either desk and staff forwarding. |
| A number encodes only order | [Change the grade codes](../experiments/invariance/README.md) from 1, 2, 3 to 10, 30, 40. Move the cutoff with them. | Requiring each grade to clear the cutoff gives the same nine answers. Taking the mean changes two. Exact conversions of a delivery clock, durations and prices preserve all tested charges. |

The common design decision is **what to keep fixed across a comparison**. The interview holds the facts fixed across readings. Roster changes can introduce newly admissible facts and can also change answers on old facts. In the appointment test the choice of day must stay fixed across records the applicant cannot yet distinguish. In the measurement test two different numbers can denote the same observation.

These experiments run on ordinary books. Each one needs an explicit choice by the author about competing readings, possible participants, available information or permissible recodings. Agreement covers the declared comparison. It leaves open whether that choice was adequate.

## What to try next

Take a reviewer's account of a missing reading and encode it independently. Keep their original answers as regression cases. Can the system find a new case that distinguishes the revised reading from the old ones? If it cannot, report what the reviewer would have to vary beyond the original menu. The wallet experiment supplies one example of this step by hand. Testing it on a fresh book would tell us how much of the process can be reused.
