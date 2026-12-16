# What can a weight decide?

Three checks in one [experiment](../../experiments/confidence/README.md) put weights on readings and ask how likely an outcome is. This note records what they establish, what was already known, and what courts have said against the idea. Quotations were checked against the linked texts. A source marked *(abstract)* was checked against its abstract only, and one marked *(cited)* is described as later papers describe it.

**Keep the language and add weights as a layer.** A book already maps each complete reading to its results. A weight on each reading gives every result a share, with no change to rules or evaluation. The tool is useful where it asks a judge for less than a table of weights. Its answer should be “settled”, “refuted” or “open”. It should never be a probability of liability.

## Start with a separating question

Bo is liable if he released the gate and knew. A judge puts each at 3/5. Is the claim more likely than not?

| How knowledge goes with release | Each element | The claim |
|---|---:|---:|
| Unrelated | 3/5 | 9/25 |
| Only a keeper who knew would release | 3/5 | 3/5 |
| A keeper who knew would mostly refuse | 3/5 | 1/5 |

A number on each finding does not determine the answer. A weight on each whole reading does. This is the distribution semantics of [Sato](https://doi.org/10.7551/mitpress/4298.003.0069) *(abstract)* and [ProbLog](https://www.ijcai.org/Proceedings/07/Papers/396.pdf) *(abstract)*, in which a distribution over choices of facts induces one over what a program derives.

The questions a book can already ask are the case of no weights. With every table of weights allowed, “every reading supports” is a share of 1 under all of them and “some reading supports” is a share above 0 under one. “More than half of the listed readings” is the table of unit weights. The [check](../../experiments/confidence/Bounds.lean) compares the first two with the book's own answers.

## Where does this help a judge?

A judge asked for the weight of “released and knew” has to combine two findings unaided. The tool should avoid asking.

| Instead of asking for | The tool | Example |
|---|---|---|
| A table of weights | Bounds the share over every table consistent with what was said | At least 9/10 each puts the claim at 4/5 or more, whatever the dependence |
| The joint share | Finds the one share the decision turns on | With 3/5 each, the claim passes exactly when knowledge among releases exceeds 5/6 |
| A number | Accepts a comparison of whole accounts | “As likely as everything else together” gives at least half |
| A product | Derives it from shares | Knowledge at 3/5 and release at 3/5 “whether or not he knew” give exactly 9/25 |
| Trust | Names the judgments an answer rests on, or the ones that clash | “Release at most 3/5” and “liable at least 7/10” cannot both stand |

**The mathematics is old.** [Hailperin](https://doi.org/10.1080/00029890.1965.11970533) *(cited)* showed that the best bounds on one event given the probabilities of others are the optimal values of a linear program, a problem Boole had posed. [Nilsson](https://doi.org/10.1016/0004-3702(86)90031-7) brought it to artificial intelligence and observed that the conclusion is as a rule only bounded. Judgments that cannot all stand are exactly those against which a sure-win bet exists, by a variant of Farkas' lemma ([Nau and McCardle, Theorem 1](https://doi.org/10.1007/BF00132993)). [Druzdzel and van der Gaag](https://arxiv.org/abs/1302.4943) proposed the elicitation method used here. They express “all available information, whether qualitative or quantitative in nature” as equalities and inequalities over joint distributions. [Verheij, Corollary 2](https://doi.org/10.1007/s10506-017-9199-4) proves that a total ordering of finitely many whole cases can always be represented by a probability function that agrees with it.

**What is added is small.** The readings come from a rule book. Every answer carries a certificate that a [proven checker](../../Law/Weights/Certificate.lean) accepts by integer arithmetic, and the search that proposes it is not trusted.

## Traps

| Trap | What happens | Status here |
|---|---|---|
| **A condition with no weight** | “Among releases he knew in at least 3/5” and “among releases he did not know in at least 1/2” both hold where no reading with a release has weight. A single feasibility test accepts the pair. [Walley, Pelessoni and Vicig](https://sites.units.it/renatop/papers/NETecRep-2.pdf) give this example in §2.1 and warn in §1.1 that such tests “may give incorrect answers”. | My first version had the fault and reported the claim refuted. [`standing`](../../Law/Weights/Judgments.lean) now sorts judgments into layers and names a clash. A second layer is a finding in the alternative. Every question and range applies the layers and names what it set aside. |
| **Learning widens a range** | With release at 3/5 and knowledge at 3/5, release becomes 1/3 to 1 if Bo knew and 0 to 1 if he did not. [Seidenfeld and Wasserman](https://doi.org/10.1214/aos/1176349254) call this dilation and illustrate it with two tosses of a fair coin that may not be independent. | Inherent whenever dependence is unstated. The check asserts it. |
| **Silent independence** | Multiplying is a judgment that the facts are unrelated. In [*People v. Collins*](https://scocal.stanford.edu/opinion/people-v-collins-22583) and [*R v Clark*](https://caselaw.nationalarchives.gov.uk/ewca/crim/2003/1020) a figure reached by multiplying helped convict, and both convictions were set aside. | The bounds never multiply. The [model tables](../../Law/Weights.lean) of the first check still treat a variable with no declared parent as unrelated and ask for no source for that. |
| **The division into accounts** | “Likelier than each rival” reverses when the claim is told as two stories or the rivals as one. [Cheng](https://www.yalelawjournal.org/essay/reconceptualizing-the-burden-of-proof-) concedes the point at p. 1265 and answers with a rule. People also drift toward equal weight on whichever events are listed ([Fox and Clemen](https://doi.org/10.1287/mnsc.1050.0409), *abstract*). | A share of the total is immune, by `split`. The comparative question and the book's own “more than half of the listed readings” are both exposed. |
| **An observation with no weight** | A question asked after an observation ignores tables that give the observation nothing. The alternative is to say nothing whenever such a table is allowed. [Cozman](https://cdn.aaai.org/FLAIRS/2002/FLAIRS02-049.pdf) describes the two as regular and natural extension. | The first is implemented and pinned by a test. The second is not offered. |
| **Unsettled readings** | When a reading leaves the result or the observation unsettled, two conditioning rules give different ranges ([Fagin and Halpern](https://arxiv.org/abs/1304.1119)). | An unsettled reading is [divided](../../Law/Weights/Divide.lean) into complete parts whose shares of its weight are free. The search then gives the envelope, the wider of their two rules, and no rule has to be chosen. On Passage it gives 2/3 to 1 where intersecting and renormalizing gives 5/7. With exact weights it reproduces the first check's range, whose shape is that of the credal semantics of [Cozman and Mauá](https://doi.org/10.1613/jair.5482). Division treats two unsettled results as unrelated. |
| **Size** | There is one unknown per reading and the readings double with each finding. Deciding consistency is NP-complete in general ([Georgakopoulos, Kavvadias and Papadimitriou](https://doi.org/10.1016/0885-064X(88)90006-4)). | 256 readings took about a minute. [Column generation](https://doi.org/10.1287/ijoc.3.2.135) *(abstract)* is the known remedy and is not implemented. |
| **Wide answers** | Four elements at 4/5 each guarantee the claim only 1/5. They guarantee half only from 7/8 each. | “Open” will be common. That is information about the judgments and no defect of the method. |

## Where does the standard of proof sit?

“More likely than not” can apply to each element, to the whole claim, or to the claim against each rival account. The three disagree on the tables above.

| Table | Each element | Whole claim | Likeliest single account |
|---|---|---|---|
| Unrelated | Yes | No | Yes |
| Only a keeper who knew would release | Yes | Yes | Yes |
| A keeper who knew would mostly refuse | Yes | No | No |

**Practice is split, so the placement belongs to the question.** [Schwartz and Sober](https://scholarship.law.wm.edu/wmlr/vol59/iss2/5) surveyed American pattern jury instructions. A verdict follows once each element separately meets the standard in 11 of 47 jurisdictions for civil cases and 15 of 45 for criminal cases (p. 677). Of the civil instructions, 21 state the standard as a threshold, 17 as a comparison between the parties and 9 are ambiguous (n. 86).

Cheng proposes the comparison as the standard itself, “a probability ratio, in which the probability of the plaintiff's story of the case is compared with the defendant's story” (p. 1259). His rule for dividing accounts: “Aggregation may occur within a given legal element but not across legal elements” (p. 1265). [Pardo and Allen](https://doi.org/10.1007/s10982-007-9016-4) hold that in civil cases “proof depends on whether the best explanation of the evidence favors the plaintiff or the defendant” and that in criminal cases fact-finders should infer innocence “whenever there is a sufficiently plausible explanation of the evidence consistent with innocence” (pp. 234–239). The last is a question about single accounts. A total share cannot express it.

A comparative question therefore needs one more declaration from the author, namely which accounts may be merged. The whole-claim threshold implies the threshold for each element, so asking both costs nothing.

## What courts have said against numbers

| Source | Objection |
|---|---|
| [*R v T*](https://caselaw.nationalarchives.gov.uk/ewca/crim/2010/2439), ¶90 | “… outside the field of DNA (and possibly other areas where there is a firm statistical base), this court has made it clear that Bayes theorem and likelihood ratios should not be used.” |
| [*Nulty v Milton Keynes BC*](https://caselaw.nationalarchives.gov.uk/ewca/civ/2013/15), ¶35–37 | “… to express the probability of some event having happened in percentage terms is illusory.” “… you cannot properly say that there is a 25 per cent chance that something has happened … Either it has or it has not.” |
| [*Carmel Haifa Hospital v. Malul*](https://versa.cardozo.yu.edu/opinions/carmel-haifa-hospital-v-malul-summary) | The Israeli Supreme Court decided by majority “not to recognize a proportional liability exception in cases of ambiguous causation”. Liability stays all or nothing. A “recurring distortion” affecting a group of plaintiffs is the stated exception. |
| *State of Israel v. Bezalel*, CrimA 2921/18, Stein J., ¶1 ([unofficial translation](https://legal1.cit.cornell.edu/private/Bezalel.pdf)) | “… statistical data alone is insufficient to support a criminal conviction.” |
| Two Dutch criminal cases, in [Prakken](https://webspace.science.uu.nl/~prakk101/pubs/jurix17Bayes.pdf) | Courts set aside an expert's Bayesian analysis of the whole case. The fallback defence, that the analysis at least showed which questions had to be answered, was contested as well. |
| [Tribe, “Trial by Mathematics”](https://doi.org/10.2307/1339610) | Numbers crowd out what cannot be quantified. |

Five consequences for the design follow.

1. **The answer is a verdict on a stated threshold.** A share is an intermediate quantity for a standard the law already states in words. The tool should not print a probability of liability, and nothing in it supports liability in proportion to a share.
2. **Every weight and every judgment names its source.** The model tables and the judgments both refuse an unsourced one. *R v T* turns on exactly this.
3. **Nothing is multiplied unless someone says the facts are unrelated.** Bounds are the default. “Unrelated” is a judgment with a source and a stated share.
4. **“Open” is an answer.** It says the judgments given do not decide the question, and it names the further judgment that would.
5. **A share cannot carry everything.** Whether evidence concerns this defendant or only a class he belongs to is the point of *Bezalel*. How much of the available evidence was considered is a separate quantity in [Nance](https://www.cambridge.org/core/product/identifier/9781316415771/type/book). The tool can list the judgments an answer rests on and their sources. It cannot say whether those are enough.

## Will anyone be able to use it?

**The checks show that the computations are sound and small. They do not show that a judge is helped.** The Dutch objection above is aimed at the same claim this note makes for the “next question”.

| Finding | Source | Bearing |
|---|---|---|
| Three ways of eliciting a threshold for reasonable doubt gave “significantly different and uncorrelated” values | [Dhami](https://doi.org/10.1037/a0013344) *(abstract)* | Ask the same thing two ways and run the clash check |
| 124 judges, nearly all from state trial courts, put reasonable doubt at 90.1% and preponderance at 54.4% on average | [Hansberry and others](https://judicature.duke.edu/articles/legal-standards-by-the-numbers/) | Judges will give a threshold when asked |
| Judges and lawyers did not commit the conjunction fallacy that laypeople did | [Wojciechowski and Pothos](https://doi.org/10.3389/fpsyg.2018.00391) | Legally trained readers may handle conjunctions better than feared |
| Overconfidence nearly disappears when people judge a given interval, compared with producing one | [Winman, Hansson and Juslin](https://doi.org/10.1037/0278-7393.30.6.1167) *(abstract)* | Prefer “is it above 5/6?” to “give me a range” |
| Guidance for eliciting dependence is scarce | [Werner and others](https://doi.org/10.1016/j.ejor.2016.10.018) *(abstract)* | The conditional judgments this design leans on are the least studied kind |
| Laypeople undervalue likelihood ratios and often read weak support as pointing the other way | [Eldridge](https://doi.org/10.1016/j.fsisyn.2019.03.001) | State both propositions and the direction every time |
| Readers fill in a bare range according to their motives | [Dieckmann and others](https://doi.org/10.1111/risa.12639) *(abstract)* | A range is not neutral. Show the tables at its two ends |
| Tools that helped were tested on trained users with the probabilities supplied | [Korb and others](https://doi.org/10.3389/fpsyg.2020.01054), [Cruz and others](https://doi.org/10.3389/fpsyg.2020.00660) | No evidence yet for judges with vague inputs |

Forensic reports are a further mismatch. The [ENFSI guideline](https://enfsi.eu/wp-content/uploads/2016/09/m1_guideline.pdf) has experts report how much more probable the findings are under one proposition than under the other, and never the probability of a proposition. That ratio is a product of weights and is not a linear judgment unless the two component shares are given.

I found no executable legal language with a probabilistic extension among Catala, L4, Logical English and Blawx. The nearest work computes a party's chance of success in an argument game ([Riveret and others](https://cadmus.eui.eu/handle/1814/7220), *abstract*).

## Next, in dependency order

1. **Require a source for “unrelated” in the model tables.** A variable with no parent should say who judged it unrelated.
2. **Carry the book's relations into a division.** Two results a book makes exclusive should not need a judgment to say so.
3. **Let the author declare which accounts may be merged** before any comparative question is offered.
4. **Replace enumeration** before trying an example with more than eight two-valued findings.
5. **Then run a [reader trial](../TRIALS.md).** Syntax for weights in a book should wait for its result.
