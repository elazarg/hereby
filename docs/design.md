# What Law should make dependable

Law lets a reader ask **what follows from these provisions, under this reading, on this evidence, and what would change the answer?** A book should expose enough structure to ask the next question without translating the source again.

The immediate goal is a dependable finite reference model. The [roadmap](roadmap.md) separates work on that model from proposals for broader use. The [implementation review](review.md) tests these goals against current behavior. The [work plan](work-plan.md) translates the gaps into acceptance checks. [Writing a formalization](formalization.md) covers individual books. [Meaning and verification](kernel.md) gives the mathematics and the current proof boundary.

The [methods survey](methods.md) compares ways to evaluate the model, discover what information a reader needs and synthesize rules over permitted reports. The [bulletin example](../experiments/observations/bulletin.md) tests the reader's and the publisher's requirements separately.

## Who needs which guarantee?

| User | Question | Evidence of success | What can still go wrong |
| --- | --- | --- | --- |
| Author and reviewer | Did we formalize the right distinction? | A cited passage, an explicit reading and two records that should come apart, plus one change that should make no difference | The author and the tests can share a mistaken reading. |
| Reader | What do these words make the book test? | Generated text, inspectable operators, role bindings, direct uses and a path back to the clause and cited source | A fluent translation can conceal an atomic judgment. |
| Investigator | What follows, what is missing and why? | An answer condition on the admitted records, its grounds and the inputs still capable of changing it | A closed table can turn silence into a substantive denial. |
| Drafter or institution | Which cases, decisions or protections change? | Explicit alignment of the two books, changes in scope and reasons, and counterexamples | Accidental identity across versions can create spurious agreement. |
| Decision maker | What can I do with information I am allowed to use? | A response for each possible observation, or a group of indistinguishable cases with no common response | The reports may be unavailable, costly or affected by the choice. |
| Implementer | Does independent code respect the stated rule? | A mapping of inputs and observable results, shared fixtures and a replayable difference | Two implementations can agree on a domain that omits the hard cases. The [SQLite comparison](../examples/calendar/README.md#an-independent-calculation) illustrates this risk. |

Keep three claims separate. A human reviews the **reading** of the source. Theorems and tests establish properties of the **evaluation** of a formal book. A comparison establishes **agreement** between two specified observations over a specified domain. Success at one level leaves the others open.

## Scope has several meanings

Take “the proceedings were in time.” A list of dates fixes possible values. It cannot tell us whether the record is complete, whether the provision applies or which anniversary convention governs. Use the following questions when specifying a book or comparing two of them.

| Boundary | What it fixes | Example of a mistake |
| --- | --- | --- |
| Authority and version | Instrument, jurisdiction, effective text, relevant date, named interpretation and any incorporated definitions | Switching a clause off to simulate repeal says nothing about who could enact that repeal. |
| Identity and context | The subjects, occurrences and roles that must match across tests | A request about different evidence or at another hearing triggers an instruction. |
| Values and units | Finite rosters, measured quantities, axes, candidate results and precision | A sum outside the roster is mistaken for a zero award. |
| Evidence | Which rows are observations, complete lists, unresolved findings, assessments or derived results | A missing date becomes a missed deadline. |
| Admissibility | Which combinations describe a possible record under the stated assumptions | Banning an unauthorized filing as impossible prevents testing the effect of the filing. |
| Applicability and coverage | When a rule applies, and separately when its provider undertakes to answer | Treating a negated, uncovered result as proof of the opposite conclusion. |
| Alternatives and control | What stays fixed, who can choose, what may vary, what can be seen and what may be used | Each record permits a different act, yet the actor cannot tell the records apart. |
| Observation and comparison | Which outputs, direct grounds, amounts or policies must agree, and how to identify them across versions | A comparison limited to final verdicts misses a change in the rule that supports them. |
| Computational bounds | The particular query, enumerated parameters, grounding cost and search budget | A refused query is reported as a negative answer. |

An exception can defeat an applicable duty. A provider can decline to settle the duty. An assumption can exclude a record entirely. These have different behavior under negation and comparison. Each should have its own example in any book that uses all three.

## One model, several kinds of subject matter

The language supplies typed relations, logical connectives, witnesses, aggregates, positive recursion within strata and quantification over alternatives. Additional meaning enters through rules and bindings. The following domains organize reusable work. A single provision can use several of them.

| Domain | Objects and distinctions to preserve | Home and current boundary |
| --- | --- | --- |
| Events and time | Occurrence, dispatch, receipt, effective time, review time, elapsed duration and calendar period | [Formation](../cases/cisg-formation/rules.law) chooses which event and when delivery matters. Arithmetic on days is available. An [anniversary table](../examples/calendar/README.md) supplies civil dates. Each institution supplies its own opening schedule. |
| Quantities and allocation | Exact amount, unit, denominator, candidate set, rounding point and remainder | [Appropriation and the joint account](../library/quantity/README.md) test exact division, priority and conservation. The language computes signed integer expressions. A rate, rounding convention or currency conversion needs a stated source. |
| Evidence and interpretation | Event, report, admissibility of evidence, finding, legal effect and rival readings of the text | [Survival](../examples/parts/survival.parts) separates proof from truth. A [reading catalogue](readings.md) names alternative interpretations. Neither assignment counts nor clause counts supply probabilities. |
| Duties, permissions and powers | Bearer, other affected parties, required conduct, attempts, exercise of power, effect, performance and breach | [Compatibility](../examples/duties/README.md) tests candidate acts against several duties. [Performance](../library/performance.law) checks conduct at review. In the [registry](../books/registry.law) an attempted release can violate a rule and still take effect. No general sanction follows. |
| Institutions and change | Membership, eligibility, quorum, voting, continuity of office, authority to change rules and actual enactment | [Voting](../examples/decision/README.md) binds the electorate explicitly. [Succession](../examples/properties/succession.law) uses prior state. Ordinary books describe bounded histories and known alternatives. |
| Properties and decisions | A question about one record, a comparison across records, a policy restricted to reports, or a property of the available actions | [Sentencing and equal treatment](properties.md) test selected criteria. The criterion and the comparisons it permits are part of the specification. A contract checks them without restricting the client's records. |
| Expression and publication | Cited words, formal meaning, vocabulary, omitted but bound roles, translations and formatting | [The reader](../views/README.md) projects a structured book. The source language sets the initial presentation. A locale can change phrasing and example names while identities and answers remain fixed. |

A shared definition earns its place when two clients agree on the computation **and its prerequisites**. The duty library works for one alternative obligation and one cumulative obligation because each client defines the conduct. A common operator for “reasonable time” would silently settle a question those clients have yet to answer.

Consider a filing deadline. The book selects the event that starts the clock, the period, the treatment of the last day and any exception. A library can count days on a given axis. A calendar provider supplies which days exist or count as open in a particular place and period. A record supplies dispatch and receipt. A contract can require a unique deadline whenever the calendar covers the period. A translation can render that deadline in a local style. These responsibilities can change independently. Combining them in a single function called `in_time` would hide which change affected the result.

## Architecture and direction of dependence

```text
source passages + issues + attributions ──────────► comparison with cited text
                       │ editorial links
book + interpretations + bound libraries + record
                       │ composition
                       ▼
                structured Book ────────────────► vocabulary and checked prose
                       │ types, grounding, linking              │
                       ▼                                        ▼
             finite executable model ───────────► answers and interactive reader
                       │
                       ├─► questions, grounds, comparison and contracts
                       └─► reports, policies and inquiries
```

1. **Authoring.** Keep the manifest, source references, library identities, vocabulary and record. The flattened book preserves rules and supplied data. It loses some editorial and assembly information. The [type checker](types.md) verifies bindings, units and categories. It cannot select the intended obligation from two equally typed duties.
2. **Evaluation.** Keep the finite, inspectable book as the common input for text and Lean authors. Compile the same rules to conditions over identified unknowns. The reference evaluator remains available for checking future optimizations. Preserve admissibility, coverage and direct clause applications through every optimization.
3. **Observation.** Bind a question to a particular assembly, record and set of choices. A result used outside the engine needs the domain on which it is valid. Retain grounds when the client's question concerns explanations. Contracts observe the model. They cannot add assumptions to make a failing case disappear.
4. **Presentation and integration.** The reader and any future foreign client consume these observations. A vocabulary entry cannot implement an exception. A host-language calculation must declare its inputs, units, convention and failure behavior before its result can be trusted as evidence. Preserve a way to inspect the computation or mark the result as externally supplied.

The [kernel proofs](kernel.md#what-lean-establishes) include conditional correctness of stratum evaluation, alternatives, compilation and decision operations. The complete path from a passage to a running answer has unproved steps, including parsing, grounding, scheduling, alignment and rendering. The independent [metatheory bridge](realization.md) establishes selected correspondences under explicit readings. It remains a separate package.

## What a result promises

For a fixed book, let **D** be the admissible settings of the free parameters after the query's quantifiers. Let **Y** be the settings in D where the answer holds. The decision tree is meaningful on D. The possible negative answers are **D ∖ Y**. A parameter omitted by simplification can still affect a ground. An answer that holds throughout D can have different grounds in every record.

| Situation | What a consumer should preserve |
| --- | --- |
| The question is malformed, a mandatory input is missing or a unit is incompatible | A validation failure with a diagnostic. |
| Assumptions admit no record, or versions have no common record | The former rejects the book. In the latter case report the separate domains and the empty overlap. |
| The answer is fixed on the relevant domain | Yes or no there, even if unrelated evidence is missing. |
| Admitted completions disagree | A condition retaining shared findings, pending cells and provider keys with their subjects. One pending cell can occur negatively or inside a larger condition. |
| A value lies outside its candidate type | Preserve the computed value and report the range problem. Check output relations for existence and uniqueness where promised. |
| Evaluation exceeds a resource bound | Report which operation could not finish. No result was established. |

Today `ask --full-json` supplies the domain and condition. `why --json` includes direct grounds before quantification. `review` compares common outputs on the intersection and reports records lost and gained separately. The [command guide](books.md) describes the different formats. Use a [versioned snapshot](amendments.md#saving-and-replaying-a-result) to preserve a query or comparison for replay.

### The same case under a second description

A comparison needs a correspondence between cases, and an observation on each side. Two separately named records may represent the same situation. Two records with the same names may represent different transactions. Check which situations each side covers **before** measuring agreement on the overlap.

For example, the [nullity scenarios](../cases/uk-nullity/nullity.cases) can supply a finding or compute it from two dates. The [worked comparison](../examples/calendar/records/README.md) fixes four pairs from a reviewed timing convention before testing the calculation. Matching against the calculation under test could conceal an error in it. The two descriptions agree on availability of an order in those pairs. A supplied answer still cannot tell the filing day. Comparing them with all their inputs varying independently asks a different question.

For comparisons beyond the current name-based alignment, specify a relation **R** between admissible cases on the two sides. Several dated cases may correspond to one assessment. Report three things separately.

1. Which cases on the left have no partner? Which on the right have none? For a refinement the required coverage may be one-way.
2. For every pair in R, do the selected observations agree under their declared mapping? Keep a disagreeing pair for replay. If R is empty, report that there was no comparison.
3. Which additional questions survive? Two detailed cases mapped to the same summary must give the same answer to any question recoverable from the summary. For choosing an act, all cases indistinguishable to the actor need at least one **common** acceptable act. Pairwise overlap can miss a conflict among three cases.

The same distinction applies to a future foreign client. Agreement on completed records alone cannot establish that both systems ask for the same missing evidence, preserve the same reasons or permit the same policy.

This is the design test for future extensions. Name the new question, give two cases the current representation merges, identify the layer that can distinguish them, and specify which old observations must survive.
