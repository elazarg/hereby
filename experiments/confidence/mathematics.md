# Which laws make Bayesian reasoning simpler?

Fix one reading of a law. Let $C$ be a conclusion and $E$ something we learn about the record. Ask what follows **before anyone supplies odds**. The answers depend on which priors the claim has to survive.

| Question | Assumptions | Exact test |
| --- | --- | --- |
| When is $P(C\mid E)\ge P(C)$ guaranteed? | Any dependence on any set of admissible records | $E$ implies $C$ or $C$ implies $E$. |
| When does learning a finding is true preserve or raise confidence in $C$? | Each context admits both values and the finding is independent of the entire remaining context | Turning the finding on can never turn the conclusion off. |
| Do individual finding rates always determine $P(C)$, or even a comparison with one fixed interior threshold? | Every Boolean assignment allowed, arbitrary dependence | Only for a constant or a single finding, possibly negated. |
| Do the rates always decide a comparison of $P(C\mid E)$ with a fixed interior threshold? | Same assumptions, $E$ can fail, both outcomes possible within $E$ | Exactly at half, and only when $E$ says two possibly negated findings disagree and $C$ selects the first on that disagreement. |

These are [Lean theorems about updates](Weights/Updating.lean) and [about marginals](Weights/Marginals.lean). The predicates may be noncomputable. Their input types need no enumeration. The last two classifications assume the relevant predicate or signed score depends on finitely many findings. The vocabulary itself may be infinite.

The proofs use finite lists of records with repetitions, hence all finitely supported rational priors. Two such priors can be given equal population sizes by repeating each list as needed. An interior threshold is a rational number strictly between zero and one. Both strict and inclusive comparisons are covered. Every conditional claim requires positive probability of its observation.

**Beyond rational weights.** The same classifications apply on paper when the quantifier ranges over all probability measures for which the events are measurable, keeping the same rational thresholds. Necessity already follows from the finite counterexamples. For sufficiency the logical inclusions hold pointwise, monotonicity can be integrated against the common distribution on contexts, and a literal or a difference of literals has expectation fixed by its marginals. No approximation at a tie is needed.

## A posterior we cannot calculate, but a decision we can make

Suppose only one of two grounds applied. Which one was more likely? Write $X,Y$ for their truth values, $E$ for their disagreement and $C$ for the first ground. Then

$$
P(C\mid E)-\tfrac12 = \frac{P(X)-P(Y)}{2P(E)}.
$$

The unknown overlap cancels from the numerator. Compare the two marginal rates and stop. For instance, both of these populations have $P(X)=3/5$ and $P(Y)=2/5$.

| Population | Both | First only | Second only | Neither | First given disagreement |
| --- | ---: | ---: | ---: | ---: | ---: |
| A | 0 | 3 | 2 | 0 | 3/5 |
| B | 2 | 1 | 0 | 2 | 1 |

Both cross half. They disagree at three quarters. The observation is learned **after** the two marginal rates were assessed. If the book itself excludes agreement, the set of admissible records has changed.

`conditional_iff` proves that this example exhausts the nontrivial possibilities up to choosing the findings, negating either, and changing $C$ outside $E$. In particular, if $E$ is contingent and both verdicts are possible within $E$, the original marginals can never identify the numerical posterior uniformly. Otherwise they would decide a comparison with one third, contradicting `other_threshold`.

## Why the classification is so narrow

For the threshold $a/(a+b)$, with positive integers $a,b$, assign a score to each record.

| Record | Score |
| --- | ---: |
| $E$ and $C$ | $b$ |
| $E$ and not $C$ | $-a$ |
| Outside $E$ | $0$ |

The sign of the total answers the comparison. Four observations give the proof.

1. **Knowing the sign uniformly forces the entire total.** Suppose two populations agree on all finding counts and differ in score. Append the same records to both so that one ties. For a strict comparison put the lower one on the line. For an inclusive comparison put the higher one there. Padding is always possible. A block of $a$ wins and $b$ losses totals zero, so add the rest of such a block for each existing win or loss, then a complete block to ensure the observation occurs. The marginals still agree but the decisions differ. This is `decides_iff_known`.
2. **A finding must have the same effect in every context.** Exchanging one bit between two records preserves every marginal. Equality of the score totals therefore forces the score change from toggling that bit to be independent of the other bits. With finitely many relevant bits, any two settings are connected by such changes. For a nonconstant binary score, some bit changes the score by one. That exhausts the available range, making the score a single literal. This proves `binary_iff`. Without conditioning the signed score is just a rescaled binary score plus a constant, giving `unconditional_iff`.
3. **A genuine third value forces half.** A record and its bitwise complement always supply one yes and one no per finding. Every complementary pair must have the same total. Reflection must exchange the extreme scores $b$ and $-a$, so that total is $b-a$. The complement of a zero-score record must itself score $b-a$. The only possibility among $-a,0,b$ is zero, hence $a=b$.
4. **At half only two literals can matter.** Divide the scores by their common scale. At a zero-score record some bit must change the score, or the score would be constant. Orient the bit as a literal $X$ so its effect is $+1$. With values confined to $-1,0,1$, the residual $X-\text{score}$ is binary. Its total is also fixed by the marginals, so it is a literal $Y$. Thus the score is $X-Y$. Conversely this score plainly has total fixed by the marginals. This is `difference_iff`.

The universal quantifier matters. Particular marginal rates can settle much more. In [Release](release.law) the rule is $C=R\land K$. Rates of at least 9/10 for both findings force $P(C)\ge 4/5$. Rates of 3/5 each leave the comparison with half open. In the [strict reading](strict.law), $C=(R\land K)\lor R=R$. Knowledge disappears from the calculation for **every** prior.

## When the direction alone matters

In Release, liability implies release. Thus $P(C\mid R)=P(C)/P(R)\ge P(C)$ whenever $P(R)>0$. The reverse implication would also suffice, since then the posterior would be one. If neither implication holds, put equal mass on a record with $E$ but no $C$ and a record with $C$ but no $E$. Observing $E$ takes the probability from half to zero. This proves the converse in `helpful_iff`, including books with assumptions.

Monotonicity alone is weaker. In a law $C=(X\land K)\lor D$, turning on $X$ never defeats the conclusion. Yet if half the records have only $X$ and half have only $D$, learning $X$ defeats it. Holding the remaining context distribution fixed across both values of $X$ prevents that reversal. The two conditional probabilities then average the two branches of the law with the same weights. Conversely a single context where the law reverses gives a counterexample. This is `apart_iff`. Pairwise independence of $X$ from each other finding does not ensure independence from their joint context.

## Two extensions on paper

These arguments go beyond the Lean files above.

**Which assumptions make a complicated law easy?** On a finite set of admissible records, form a matrix with one row of ones and a row for each reported event. A score is determined by those event rates for all priors exactly when its vector belongs to the row span over the rationals. A row combination gives the calculation. Otherwise elimination gives a rational null vector on which the score is nonzero. Its positive and negative parts have equal total and equal reported counts. Clear denominators for two populations with different scores. The padding argument still applies when both verdicts occur inside the observation. For example, mutually exclusive grounds make the probability of their union the sum of their rates. Without that constraint the missing overlap matters. This also suggests a query for a book with assumptions. Which smallest set of additional event indicators puts a chosen score in the span?

**When is multiplying branch probabilities sound for every product prior?** On a full finite Boolean cube two conclusions are independent for every product prior exactly when they share no essential input. An input is essential if flipping it alone can change the conclusion. Disjoint inputs suffice by independence. Conversely, express each probability as a polynomial in the input rates by summing the probabilities of satisfying assignments. Each variable occurs to degree at most one, and occurs exactly when essential, as can be checked by fixing the other inputs to zeros and ones. If both polynomials depend on the same rate, their product has a nonzero quadratic coefficient in that rate. The intersection probability has degree at most one. Equality throughout the cube is impossible. This gives a semantic test even if the same name occurs in two branches and cancels from one of them.

The distinction leads to a practical question for a proposed rule change. Does it remove a genuinely necessary dependence assessment, merely shorten the expression, or require an extra independence assumption to get the simpler calculation?
