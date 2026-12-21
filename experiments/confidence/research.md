# Which question would change the decision?

For the prior question of what the law itself makes inferable before any probabilities are supplied, see [Which laws make Bayesian reasoning simpler?](mathematics.md).

**Ask about blocked days first.** In the two-scout example, a clear-day study always leaves a second question. A blocked-day study can settle the decision by itself, even though neither study is guaranteed to do so. This gives a concrete reason to care about the order of questions without assigning a probability to the answers.

The [experiment](README.md) takes a menu of assessments and checks which single question, if any, can settle the decision at least cost. If every option sometimes fails, it can still find answers that let the analyst stop early. Run `bash experiments/confidence/check.sh` from the root to reproduce the examples.

## A question the scout's log could answer

A gate is clear on one day in three. Ira is wrong on one day in five. Ira says clear. Should the convoy leave at a standard of 3/4?

Take 15 days in those proportions. Five days are clear and three notes are wrong. If all three errors occur on blocked days, five of the eight positive notes are correct. If they all occur on clear days, both positive notes are correct. So the exact range is **5/8 to 1**. The figures describe proportions in the model. They do not estimate population rates from a sample of 15.

Let $x$ be the number of false positives per 15 days. There are $3-x$ false negatives. The share for a clear gate among positive notes is

$$
\frac{2+x}{2+2x} \ge \frac34
\quad\Longleftrightarrow\quad x \le 1.
$$

There are ten blocked days. **Does Ira say clear on at most one in ten blocked days?** Either answer decides whether the threshold is met. The aggregate error rate must stay fixed for this equivalence to hold. Under the stronger model that Ira errs equally often in each gate state, the false positive rate is 1/5 and the share after a positive note is 2/3.

[The Lean prototype](Weights/Elicit.lean) gets the cutoff without the algebra above. The caller supplies the target question and a candidate share. For an open decision the search looks for a weighting where the decision is exactly tied. It proposes the candidate's share there and tries both directions of comparison. Before accepting it, Lean checks that the candidate denominator is positive in every admitted weighting and proves both implications. For a strict decision it checks the closed complements, preserving the tie.

| Target decision | Candidate | Checked comparison |
| --- | --- | --- |
| Release and knowledge exceed half, both marginals 3/5 | Knowledge among releases | Greater than 5/6 |
| Same decision | Ignorance among releases | Less than 1/6 |
| Clear given a positive note reaches 3/4, error 1/5 in each state | Prior share for clear | At least 3/7 |
| Same decision, prior 1/3 and error 1/5 overall | Positive notes on blocked days | At most 1/10 |

The guarantee is pointwise over weightings admitted by the original question. An expert who can give only a range crossing the cutoff has left the decision open. The proof does not establish the truth of an assessment, the suitability of a standard or the comprehensibility of a proposed question.

## When even an exact answer fails

Ira and Mo each err one time in five **in each gate state**. Both say clear. Let $q$ and $r$ be the chances of two positive notes on a clear and a blocked day respectively. Keep the prior at 1/3. The decision is

$$
\frac{q}{q+2r} \ge \frac34 \quad\Longleftrightarrow\quad q \ge 6r.
$$

Individual rates allow $3/5 \le q \le 4/5$ and $0 \le r \le 1/5$ by the bounds on overlap. There is no single copying parameter in these assumptions. The [check](Check.lean) fixes $r=3/25$ and finds two attained extremes.

| Both positive on blocked days | Both positive on clear days | Clear after both notes | Depart |
| --- | --- | --- | --- |
| 3/25 | 3/5 | 5/7 | No |
| 3/25 | 4/5 | 10/13 | Yes |

An exact joint false positive rate cannot distinguish these accounts. A study recording both outcomes on **clear** days would address the remaining uncertainty. At this value of $r$ the prototype finds a second question. Does $q$ reach 18/25? For comparison, the [copying model](copying.law) ties the two rates together and gives a different deciding question about copying frequency. A [review of sequential tests](https://doi.org/10.1186/s41512-024-00175-3) explains the analogous difficulty of inferring joint performance from separate studies.

### Which study to request first

Suppose each study reports its exact rate at a fixed positive cost. At the **inclusive** 3/4 standard, the blocked-day log gives the following rule.

| Joint rate $r$ on blocked days | What to do |
| --- | --- |
| $0 \le r \le 1/10$ | Leave. Even $q=3/5$ suffices. |
| $1/10 < r \le 2/15$ | Ask whether the clear-day rate $q$ reaches $6r$. |
| $2/15 < r \le 1/5$ | Stay. Even $q=4/5$ falls short. |

Under a **strict** 3/4 standard, the middle interval becomes $[1/10,2/15)$ and the follow-up asks whether $q>6r$. Asking about clear days first never saves a study. For every feasible $q$, both $r=0$ and $r=1/5$ are possible and lead to opposite decisions. Asking about blocked days first costs weakly less on every account and strictly less outside the middle interval. The worst case costs both studies either way. No expected savings can be calculated without a distribution over the answers.

**A range can be worth reporting.** Suppose the only answer is $11/100 \le r \le 3/25$. At the inclusive standard, $q \ge 18/25$ now suffices and $q < 33/50$ rules departure out. In between, learning $q$ exactly still leaves both outcomes possible. For example, $q=7/10$ passes at $r=11/100$ and fails at $r=3/25$. Replacing the range with its midpoint would silently choose a side.

There are two independent checks.

* [`Issue.screen`](Weights/Elicit.lean) looks for the least and greatest candidate shares at a tie. It uses those only to propose two tests. Lean checks on the original problem that the candidate is defined, that the stronger test implies the decision and that the decision implies the weaker test. A general screen makes no promise about the gap. The replay checks both signs at the endpoints and reruns the menu after exact and interval answers.
* [The count proof](Weights/Scouts.lean) shows that these particular gaps are sharp. In $15n$ days let $a$ and $b$ count double positives on $5n$ clear and $10n$ blocked days. The two logs allow **every** pair $3n \le a \le 4n$, $0 \le b \le 2n$. If each scout reports clear on $k$ of $m$ days, the four cell counts for overlap $j$ are $j,k-j,k-j,m+j-2k$. Departure means $a\ge3b$. The proof constructs opposing logs wherever a second answer is needed. The [book replay](Check.lean) checks the independent model against all 28 possible pairs for $n=3$ under both standards. The translation from this book to two count tables is tested, without a general proof of the translation.

### How to find the pair without guessing a rate

`Threshold.counterexample` takes two copies of the original linear problem. Require positive mass on the observation in each, with the decision passing in one and failing in the other. For the candidate $A$ given $B$, write $w(E)$ for the unnormalized mass of $E$. Impose

$$
w_1(B)=w_2(B)>0,\qquad w_1(A\cap B)=w_2(A\cap B).
$$

These constraints are linear. Any pair with the same conditional share and positive denominators can be put in this form by multiplying each copy by the other's denominator. Scaling preserves every homogeneous constraint. The search uses one additional positive unit to express strict inequalities.

On the scout example the search independently found a pair at $r=2/15$ giving **3/4 and 9/13**. One reaches the threshold exactly. Lean rechecks both weightings against the original question, checks the two equalities and proves that no rule on these two counts can match both decisions. This proof does not depend on the search finding every possible pair. Both search procedures can return `none` without a proof of impossibility.

## What the cheapest question means

In [Release](release.law), the claim needs both release and knowledge. Each has share 3/5. The following menu uses illustrative costs in arbitrary units. They are inputs to the search.

| Source and proposed share | Cost | Evidence |
| --- | ---: | --- |
| File, the claim under another name or its complement | 0 | Both repeat the target on the same population. |
| Clerk, knowledge overall | 1 | Same answer in two weightings with opposite decisions. |
| Log, knowledge when exactly one of the two findings holds | 1 | The two findings may always coincide, leaving a zero denominator. |
| Audit, knowledge among releases | 3 | **Greater than 5/6** decides. |
| Interviews, ignorance among releases | 5 | Less than 1/6 decides. |

[`Threshold.review`](Weights/Menu.lean) keeps a typed result for every named offer in the author's order. It recognizes repetitions by comparing the populations on the enumerated patterns and the events inside the population. It does not try to identify all equivalences implied by the numerical judgments. A source must have a defined share for every weighting admitted by the original observation.

The selected comparison carries a proof of sufficiency. For every cheaper offer the checker requires a reason it cannot qualify. A missing result on a cheaper row leaves the cost claim open. An unresolved row at the same or a higher cost cannot improve the price. Equal verified costs use the first offer. The proof covers one question from this menu. It assumes the listed prices and the ability to answer the question.

A source reports only the two counts behind its conditional share. In [Release](release.law) a log might say “knowledge in 4 of 4 releases”. There could be four cases altogether or six further cases without release. Liability exceeds half in the first population and falls below half in the second. Reporting the total population size as well would be a different offer. The exclusion proof allows the two populations to have different sizes.

The [generated check](Check.lean) varies the two marginal counts from zero to six, tries all four comparisons with half and repeats the run after renaming, reordering and duplicating events. A separate count uses the minimum and maximum overlap and the tie at three. Of **392** cases, **356** were settled already and **36** returned the predicted minimum, direction and cutoff. These small cases test the implementation. They do not prove search completeness.

## What related work already supplies

| Research | Consequence for this experiment |
| --- | --- |
| [Druzdzel and van der Gaag](https://arxiv.org/abs/1302.4943) express partial qualitative and quantitative assessments as constraints on joint distributions. [Logical Credal Networks](https://arxiv.org/abs/2109.12240) combine logic with probability bounds. | The set of admissible distributions is familiar. Keep the focus on named findings, which grounds applied, and which assessment would change a specified decision. |
| [Chan and Darwiche](https://arxiv.org/abs/1207.4124) identify changes to Bayesian network parameters that enforce query constraints. [Nakharutai, Troffaes and Destercke](https://doi.org/10.1016/j.ejor.2026.06.008) study iterative elicitation for robust decisions and report favorable results for comparing alternatives pairwise. | Use decision-directed elicitation as the baseline. Here the candidate may be a conditional share of derived book events. Lean checks equivalence for a complete answer and one implication per test for a partial answer on the original feasible set. No claim of priority or optimal query count follows. |
| [Walley, Pelessoni and Vicig](https://sites.units.it/renatop/papers/NETecRep-2.pdf) handle consistency of conditional assessments with null events. [De Bock and de Cooman](https://doi.org/10.1016/j.ijar.2015.08.006) distinguish rules for updating when lower probability is zero. | If some models give the observation weight, we condition those models, as in regular extension. If none do, this API reports an error. Only an explicit supposition can drop layers. The order of those layers is tested separately. |
| [Choi, Xue and Darwiche](https://doi.org/10.1016/j.ijar.2012.04.005) quantify how often learning hidden variables would preserve a decision. [Grünwald and Halpern](https://arxiv.org/abs/cs/0510080) give examples where ignoring information is optimal under a set of distributions. | Keep two menus. A request for a record changes the observation. A question about reliability narrows the allowed weightings. The first can widen the range, while the second preserves any settled implication on a fixed, still possible observation. |

## The next three experiments

### 1. Find a sequence when no single question works

Generalize the two-scout stopping rule. Start with two studies at known costs. For each possible first reply, check whether it decides, leaves a verified follow-up, or still permits opposing accounts after both studies. Compare worst-case costs. Also check whether one order never costs more and costs less on some accounts. Report ties. Expected cost would require an additional judgment about the answers.

For a menu with a common denominator the same two-copy test works for several answers together. With different denominators, the rescalings may conflict. Try groups with a common denominator first. When an expert gives an interval, add only the bounds actually supplied and run the checks again. Keep a strict answer strict. The current judgment language only accepts closed bounds, so a strict branch needs separate handling before it can be reused in a later question.

### 2. Compare questions people can answer

Use [Release](release.law), [Passage](passage.law) and the [survivorship example](../../examples/parts/survival.parts). In the last example record actual order of death, the evidence finding and the rule's output separately. Hold the interpretation fixed during each run. Do not assign odds to the choice of an interpretation.

Give participants complete synthetic logs in some trials and only aggregate counts in others. Compare asking for a joint table, asking a fixed sequence of marginal questions and offering one verified cutoff at a time. Allow “unknown”. Randomize order and use equivalent cases with changed names. Record decision accuracy, false confidence when the file is insufficient, time, questions answered and reversals of the conditioning direction. Include a copied report, an impossible observation and a tie.

A [study of expert evidence presentations](https://pubmed.ncbi.nlm.nih.gov/24814330/) found that format affected how readers interpreted weak evidence. Test the wording with readers before designing book syntax. A faster method that increases false certainty should fail the trial.

### 3. Scale the proof before expanding the language

[The crowd example](crowd.law) compresses 2,048 records to four patterns. That is favorable. Benchmark questions that distinguish every record too. Measure enumeration, search and proof checking separately, including the cost of one support check per pattern in the decision planner.

[Finger and De Bona](https://ijcai.org/proceedings/2011/96) use logic-based column generation for probabilistic satisfiability. Try solving on a small set of records, then looking for an admitted record where the proposed certificate has negative residual. Such a record refutes the bound and belongs in the next search. Accept a final bound only with a proof that no violating record remains. Compare against exhaustive enumeration within the current 16-unknown limit.

For fully specified independent weights, circuit-based counting is a separate route. [Fichte and Szeider](https://arxiv.org/abs/2610.36196) turn exact model-counting certificates into Lean theorems. Using that approach here would still require a verified translation of the book and a treatment of weights. Counting alone cannot optimize over partially specified distributions.
