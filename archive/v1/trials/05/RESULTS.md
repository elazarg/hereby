# Trial 05 · What does a reviewer actually need to know?

[Protocol](PROTOCOL.md) · [Draw](draw.txt) · [Interpretation checklist](CHECKLIST.md) · [First score](FIRST_SCORE.md) · [Running the experiments](GUIDE.md)

Suppose exactly two people out of A, B and C observed a will signing. A and B signed during the testator’s lifetime. C signed too late. Everyone understood the document. The proponent’s showing of testamentary intent is disputed.

**Ask whether C was present.** A negative answer identifies the two timely witnesses. In our model the reviewer can state the operative ground without resolving the intent dispute. A positive answer makes the intent question matter. This was the most useful result of comparing ways to represent a recipient.

Three things had to be kept separate. Which records are compatible with the evidence? Which questions can the reviewer ask? When do two answers count as the same result?

## The first comparison

The [field language](../../Law/Fields.lean) takes the finite relations from trial 04 and varies one argument while fixing the others.

```text
Field "delivery" fills "recipient" in "delivered to" fixing "letter"
  choose one of "Ada", "Ben"
```

For a single field, Lean proves that choosing allowed subsets of a duplicate-free candidate list gives exactly the lists obtainable by filtering on Boolean membership and requiring the same cardinalities. A second theorem reconstructs each ordered subset from its membership answers. The order is the order of the candidate list. These are statements about the generators. We test their integration with the evaluator on finite cases.

The [development run](development.txt) checked 51 cardinality profiles through six candidates, including impossible sizes. On two earlier records the full lists of matching rules and role bindings agreed. Counting UTF-8 bytes, the fictional desk record shrank from 405 to 387 and the German example from 636 to 580. Each former example generated four assignments and filtered to two. Each field generated two directly. At six candidates a mandatory choice produces six alternatives where an exhaustive bit search considers 64. For an arbitrary subset both can produce all 64. These are counts of alternatives, with no measured time advantage.

| Evidence about delivery | Field | Possible records for A and B |
|---|---|---|
| Exactly one received it | One value | A, B |
| Possibly undelivered, otherwise one recipient | Optional value | Nobody, A, B |
| Both are required to have received it | Exactly two | A and B together |
| Each might have received it | Any subset | Nobody, A, B, both |

A missing input remains an error in an open relation. An expressly complete relation treats an unlisted tuple as false. A possible answer of nobody is a concrete alternative. It is different from failing to supply the observation.

**Distance is representation dependent.** Switching from Ada to Ben changes one field and two Boolean memberships. The opposite outcomes agree under both encodings. A minimum number of changes is meaningful only with a specified unit.

**Independence failed.** The [original and copy](linked.fields) have one recipient in common by stipulation. Two separate fields permitted four assignments. The two impossible mixed deliveries survived. The [old constraint language](linked.record) could express this dependency. The later [shared choice](shared.fields) binds it once and repeats it for the second message. Its two records agree with the earlier constrained computation. This handles equality of a choice across uses. Other correlations still need constraints.

## Questions are an interface

For a given goal, stop when all remaining records agree on that goal. Otherwise, ask a permitted question. Each reachable answer selects a smaller or equal collection of records. A strategy may pick its next question in light of that answer. The cost is the maximum number of answers needed on any path. There is no probability distribution.

[The planner](../../Law/Questions.lean) checks strategies at increasing budgets. Lean proves that the budget test is equivalent to an inductive strategy specification. A returned optimum contains a proof of feasibility and a proof against every smaller budget. The proof concerns the supplied agreement test and question menu. The menu is a substantive assumption. One exact register lookup and one yes-or-no answer each cost one unit here. We have no empirical cost model.

| Example and goal | Read a whole field | Ask about one member |
|---|---:|---:|
| One of five known recipients, identify the person | 1 | 4 |
| One of five or nobody, identify the answer | 1 | 5 |
| German grant, establish the exact result set | 0 | 0 |
| German grant, also identify its supporting provision | 1 | 1 |
| GDPR correction, establish some communication duty | 0 | 0 |
| GDPR correction, identify every recipient owed communication | 1 | 2 |
| California witnessing, identify the result and operative grounds | 2 | 2 |

The first row has a simple lower bound. An adversary can answer no until one candidate remains. Allowing non-delivery removes the last inference. The developer controls check this calculation for one to five candidates. A separate selector example needs two adaptive questions. Any fixed choice of two misses a possible disagreement, so a fixed list needs three.

This is where the [connection to V](../../docs/CONNECTIONS.md) mattered. Carry the answer forward with the cost. An earlier answer can remove the need for a later inquiry. Charging for every possible inquiry in sequence can overstate the cost. Also, changing the in-memory encoding of a file gives no reason to assume an office can obtain a new kind of answer.

## The two source exercises

### GDPR Article 19 · purposive probe

We selected [Article 19, Official Journal p. 45](https://eur-lex.europa.eu/eli/reg/2016/679/oj/eng/pdf#page=45) before designing the experiment. It supplied a known challenge about communicating a change to recipients and, on request, informing the data subject about them. The [draft](gdpr.rules) covers rectification, erasure and restriction with their stated cross-references as classifications. We assess impossibility and disproportionate effort separately for each recipient and use the original disclosure list for the second duty. This is our reading of the scope. Each result identifies a recipient. Multiple results need not mean multiple messages.

**Full within this reading.** The [direct comparison](First.lean) enumerated 256 records and matched all 312 recipient-specific duties across them. A disconnected change yielded no duty. We included an unrelated disclosure on another file. The reference and the draft share one author's assumptions, including the interpretation of the exceptions. An empty disclosure list leaves open other obligations to respond.

In the [sample](gdpr.fields), two of three candidates received the data. Communication to C is classified as disproportionately difficult. At least one communication duty is guaranteed. The exact recipients can still be A alone, B alone, or both. Knowing that *some* duty exists and knowing how to discharge it have different information requirements.

### California Probate Code §6110(c) · drawn probe

[The California Legislature's text](https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?sectionNum=6110.&lawCode=PROB) distinguishes the ordinary witness route in paragraph (1) from treatment under paragraph (2) when the former fails. The [draft](will.rules) assumes a written will signed by the testator. We model joint observation with a shared occurrence, compare each witness signature time to death, and require two distinct people. The assessment of the proponent's showing about intent at signing is an input. We model only the witness requirement.

**Partial on the first run.** The [frozen execution](first.txt) agreed on all 64 bottom-line outcomes and gave the wrong supporting provisions in six. The test grid contained four event classifications, eight subsets of three candidates and two judgments on intent. Additional cases cover three timely signers, a failure of understanding, a repeat signature by one person, separate occasions, and proof relating to another signing. The same occurrence variable prevents combining two separate meetings. The two signatures can have different times. Sorted application permits reusing a witness predicate in both positions. Exact role pinning refused this legitimate use.

A qualifying pair can be matched in both orders. Three eligible people yield six ordered pairs. The reported result set and ground set discard these duplicates. The raw trace preserves the bindings. This exposes a cost of modeling thresholds by naming a fixed number of roles. It gives no reason to treat ordered pairs as additional corroboration.

## After scoring · separate possible evidence from operative grounds

In the six misses, both routes matched. The [revised rule](revised.rules) names the ordinary routes that displace the fallback **for the same result tuple**. Another will's result cannot do so. [Lean proves](../../Law/Review.lean) that this filtering preserves the set of conclusions on arbitrary match lists. A retained fallback has no named primary match for its conclusion. The raw matches are preserved. There is no implicit priority by order of appearance.

The [revised run](revision.txt) matched all 64 sets of grounds. In a smaller [record](settled.fields) that already fixes the ordinary witness pair, the original reviewer needed one unnecessary question about the showing of intent to identify its full list of grounds. The revised reviewer needs zero.

I expected the membership question about C to be uniquely optimal on the six possible records of the [larger file](will.fields). That prediction, made during revision, failed. Both C first and intent first have worst-case cost two for identifying the operative grounds. Asking about C first can finish in one step on the two A+B records. Asking about intent first always needs a follow-up for this goal. The two strategies tie under the specified objective. Changing the goal to the ultimate outcome changes when the inquiry can end.

## What I would keep

1. Use values for real choices and sets for genuine plurality. Reuse an observation explicitly where two clauses depend on the same unknown. Retain constraints for dependencies that sharing cannot express.
2. Keep admissible records, permissible observations and the review goal separate. A blanket request for all facts can ask for information irrelevant to the requested answer.
3. Preserve raw matches alongside operative grounds. A condition on failure of a whole provision needs semantics above individual fact negation.

A plausible next test is whether the law permits a reviewer to ask a decisive question at a particular stage, and what to do when the answer cannot be obtained. Today every offered question is equally costly and always answerable. We also assume finite complete candidate lists. An unknown person outside the list, refusals, mistaken reports and procedural deadlines could each defeat this design.

The [draw](draw.py) uses a [frozen manifest](frozen.sha256) over the original design, development controls and known examples. The checklist and first run have separate checksums. The draw is reproducible. The pools, legal readings, comparisons and later repairs were all produced by one author. No independent legal validation or human readability study has occurred.
