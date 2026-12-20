# What can Law borrow from programming languages, databases and constraint solving?

Suppose an archive keeps the year of every bulletin but discards its contents. The board keeps its selections. Can a clerk still tell which duties arose?

- **Database theory** asks whether the retained views determine the answer. If they do, can we express the answer as a query over just those views?
- **Programming languages** asks which inputs each participant can read, what an equivalent program must preserve and whether we can synthesize a readable one.
- **Constraint solving** can produce two indistinguishable records with different answers, certify that none exist, or search for a cheapest repair to the interface.

The [worked example](../experiments/observations/bulletin.md) uses the same book for all three. Some answers survive the loss. Six more bits recover every answer if the sender sees the selections. A sender who only sees publications needs 42 bits in the worst case. **A report can be sufficient for its reader and impossible for its writer.** Both questions can be asked today with `preserve`.

The 45 methods below are grouped by the work they could do. The links give background. The applications and [four proposed experiments](#four-experiments-worth-doing-first) are specific to Law. The [roadmap](roadmap.md) sets project commitments.

The [companion survey](borrowings.md) looks beyond computing. Its [review interview](../experiments/judgments/README.md) reverses the task. The clerk knows the rule and wants to learn the facts. A reviewer supplies hypothetical facts to learn which rule someone is using.

## Start from the result a user needs

| Request | Evidence to return | Starting point in Law |
| --- | --- | --- |
| Find a breach | One admitted record and the failing tuple, or evidence excluding all of them | `verify` and [contract preparation](../Law/Contract.lean) |
| Can we discard the sender's identity? | Two records with the same retained facts and different outcomes, or a sufficiency check | `forget` for input columns, `preserve` for arbitrary output tables |
| What can the clerk still answer? | The region where each answer is determined and the unresolved region | Proposed [partial answers](#1-return-what-survives-an-insufficient-report) using the existing model |
| Give the clerk a usable rule | A decoder over the allowed observations and an independent equivalence check | A decoder can be written and verified today. [Generating one](#2-turn-a-successful-check-into-a-program) is open. |
| What evidence should we buy? | A sufficient set, an optimality bound and the failures that justify the cost | `reports` and `inquire` for small choices. [Costed search](#3-use-counterexamples-to-price-a-report-menu) is a proposal. |
| What can an actor safely do? | One decision per attainable observation, or a group with no common action | `plan`, [uniformity](../Law/Choice.lean) and [policy comparison](../experiments/preservation/README.md) |
| Why did a change matter? | Distinguish changes in admission, answers, grounds and usable policies | [Amendment review](amendments.md), `--grounds` and the policy experiment |

**Current boundary.** Books are typed and grounded over finite rosters. A linked model exposes admissibility, answers and grounded clause applications. The reference evaluator can enumerate small cases. The [selectable backends](scale.md) also support `verify`, `forget` and `preserve`. A checked SAT refutation has a [Lean theorem](../LawSearch/ArithmeticAIG.lean) about the supplied model or observation task. Proposed witnesses are replayed. Task construction, source interpretation and the diagram implementation have different [assurance boundaries](kernel.md). An exhausted budget settles no question.

## Programming languages

### Meaning, access and presentation

| Method | What could it give us? | Where to draw the line |
| --- | --- | --- |
| 1. [Refinement types](https://arxiv.org/abs/2010.07763) and module signatures | Extend [roles, units and contracts](types.md) with obligations such as one covered deadline per filing. Check a replacement library against what its clients require. | Distinguish a provider promise to prove from an assumption that removes records. A bad delivery can be a perfectly valid input. |
| 2. [Effect systems](https://research.ibm.com/publications/polymorphic-effect-systems) | Infer which inputs, provisions, external assessments and scopes a definition may consult, including through helpers. Show the author where a dependency entered. | A possible read can cancel out. Track potential access separately from actual influence and authority to use information. |
| 3. [Information flow and noninterference](https://cseweb.ucsd.edu/~dstefan/cse227-spring21/papers/sabelfeld%3Aifc.pdf) | Check whether a decision can vary while permitted reports agree. Apply the same test to the report producer. Check published reasons separately. | A function can be independent of a secret yet its implementation reads it. Check the allowed operations of the actual decoder too. |
| 4. [Relational verification and hyperproperties](https://www.cs.cornell.edu/fbs/publications/Hyperproperties.JCS.pdf) | Run two copies with a specified relation between inputs. Compare editions, swap two applicants, or hold the evidence fixed while changing a reading. | Specify which names and output roles move. Two copies suffice for a separating pair. Some policy failures need three or more situations. |
| 5. [Abstract and concrete grammars](https://www.cambridge.org/core/journals/journal-of-functional-programming/article/grammatical-framework/09C4B3F43447ADDB0F632C64F195BC9C) | Render one typed binding structure in several languages. Allow “it” when the reader can recover the same unique antecedent. Keep origins for elided arguments. | Test role recovery, negation scope and witness sharing. Grammar alone cannot establish that a source phrase was formalized correctly. |
| 6. [Bidirectional transformations and lenses](https://arxiv.org/abs/1807.01948) | Give [edits through a view](../views/README.md) a precise meaning. Reading back a supported edit should show that edit. Saving an unchanged view should preserve the book. | If the view hides the sender, an edit to a receipt may have several possible origins. Require a disambiguation or reject that edit. |
| 7. [Default and exception calculi](https://arxiv.org/abs/2103.03198) | Make competing exceptions visible to an author. Generate overlap and uncovered-case checks from an explicit priority policy. | Two grounds supporting one outcome may coexist. Two competing amounts may require adjudication. Encode the policy before treating overlap as an error. |

### Evaluation, synthesis and assurance

| Method | What could it give us? | Where to draw the line |
| --- | --- | --- |
| 8. [Program slicing](https://faculty.cc.gatech.edu/~harrold/6340/cs6340_fall2009/Readings/Weiser.Slicing.TSE.pdf) | Work backwards from a requested answer and its chosen grounds. [Law's scheduled program](../Law/Program.lean) already supports this after grounding. | Include control, scope, coverage and admission dependencies. Even a disconnected contradiction can invalidate a book. |
| 9. [Partial evaluation](https://raspi.itu.dk/people/sestoft/pebook/) | Specialize a book to a fixed edition, roster or set of pins. Reuse the residual program for many callers. [Query specialization](../Law/Decision.lean) provides a starting point. | A fact fixed in the current record may still vary inside `across`. Specialize only where the binding is fixed. |
| 10. [Abstract interpretation](https://www.di.ens.fr/~cousot/COUSOTpapers/POPL77.shtml) | Bound a tally by guaranteed and possible votes. Prove a threshold settled cheaply. Track exactly-one groups when independent intervals are too loose. | Two occurrences of a finding share its value. A loose bound can suggest further work but cannot witness a real ambiguity. |
| 11. [Counterexample-guided abstraction refinement](https://web.stanford.edu/class/cs357/cegar.pdf) | Start with coarse quantities or omitted roles. When a proposed counterexample has no concrete completion, restore a distinction and retry. | Validate every witness. An absence result requires a sound overapproximation of all concrete failures. |
| 12. [Equality saturation](https://arxiv.org/abs/2004.03082) | Explore equivalent expressions before choosing one for evaluation or prose. Factor a repeated guard out of several alternatives without losing its origin. | Use typed, scope-aware identities. A truth-preserving rewrite can change named grounds, witnesses or a count's multiplicity. |
| 13. [Translation validation](https://cs.nyu.edu/home/people/in_memoriam/pnueli/transval-icalp98.html) | Check each optimized result against the original program. This lets experiments propose decoders, faster plans or arithmetic encodings outside the trusted core. | Check both domain and chosen outputs. Reusing an erroneous front end on both sides cannot detect its mistake. |
| 14. [Property-based testing](https://research.chalmers.se/en/publication/155860) and [shrinking](https://leepike.github.io/pub_pages/smartcheck.html) | Generate small well-typed books, rename actors, split irrelevant evidence, compare backends and shrink discrepancies into fixtures. | Preserve validity and the actual discrepancy during shrinking. Add independent expected answers and mutations that *should* change the result. |
| 15. [Syntax-guided synthesis](https://www.cis.upenn.edu/~alur/SyGuS13.pdf) | Search a grammar of small, readable rules over the permitted reports. Each failed equivalence check supplies a new example for the synthesizer. | Failure within a grammar or size bound leaves arbitrary decoders open. A fixed-roster lookup table may generalize poorly. |

## Databases and logic programming

### What can be inferred from a representation?

| Method | What could it give us? | Where to draw the line |
| --- | --- | --- |
| 1. [Conditional tables and certain answers](https://cs.uwaterloo.ca/~david/tud/il84.pdf) | Associate each tuple with a condition on shared unknowns. Test whether it holds in every admitted completion. This is close to [Law's model](../Law/Model.lean). | Keep the same unknown wherever it recurs. An absent row of a closed table, an open cell, a provider outside coverage and malformed input have different meanings. |
| 2. [Query completeness](https://www.vldb.org/pvldb/vol4/p749-razniewski.pdf) | Given which portions of a register are certified complete, infer whether this particular query is settled despite missing regions. Ask which additional coverage would suffice. | A complete event log can coexist with an uncertified interpretation on Thursday in [mandate](../books/mandate.law). State what the provider promises. |
| 3. [Domain independence and safe range](https://lsv.ens-paris-saclay.fr/~goubault/BD/abiteboul-vianu-foundations-of-databases.pdf#page=87) | Detect a rule that changes when an unused person is added to a roster. Test expansion with no new relevant facts and compare old outputs. | A quorum over every member can intentionally depend on the roster. Adding an open cell can change the possible records. Specify an embedding first. |
| 4. [Functional dependencies and the chase](https://cs.uwaterloo.ca/~david/kbdb/html/backchase.pdf) | Use a proved key to identify witnesses. In the bulletin, two selections in the same year must be the same topic. This justifies the decoder's join. | Uniqueness gives at most one. Totality needs a separate argument. Never infer a key just because today's sample happens to satisfy it. |
| 5. [Query containment and minimization](https://www.cs.ubc.ca/~laks/cpsc504/chandra-merlin-1977.pdf) | Ask whether a new positive clause can add any answers or whether a conjunct is redundant. Seek a separating database when containment fails. | Classical conjunctive-query tests have a restricted fragment. Counts, negation, finite rosters and observable grounds change the obligation. |
| 6. [View determinacy and rewriting](https://lsv.ens-paris-saclay.fr/Publis/PAPERS/PDF/NSV-tods10.pdf) | Separate “is an answer a function of these views?” from “can we write that function in a given language?” Law already checks the first on a [finite task](../Law/Projection.lean). | A decoder on today's roster need not be a uniform query on all future rosters. Label the scope of every result. |
| 7. [Consistent query answers](https://marceloarenas.cl/publications/pods99.pdf) | On conflicting evidence, ask what survives every authorized minimal repair. Show which disputed entries separate outcomes. | This adds a repair policy. Keep the existing empty-domain rejection for ordinary queries. Never silently discard a finding or relax a provision. |
| 8. [Bitemporal databases](https://www2.cs.arizona.edu/~rts/pubs/TRmerged.pdf) | Ask both what applied on the filing date and what a clerk could have retrieved then, even after a retroactive correction. | Legal validity and time in the database are separate axes. A provider's certification or a person's knowledge can differ from both. |

### How can we evaluate and explain it?

| Method | What could it give us? | Where to draw the line |
| --- | --- | --- |
| 9. [Magic sets](https://columbiadb.github.io/files/papers/datalog.pdf#page=41) and [lazy grounding](https://arxiv.org/abs/1903.12510) | Propagate a bound item and year into the rules before expanding all owners, years and witnesses. Materialize only potentially relevant applications. | Retain global validation and domain checks. An unanswered guard is still possible. A cycle elsewhere can still make a book invalid. |
| 10. Indexed joins and [worst-case optimal joins](https://arxiv.org/abs/1203.1952) | Join known handovers to ownership by item and person. In cyclic joins, try binding several relations together to avoid large intermediate products. | Indexes help sparse tables. A fully open relation can make every tuple possible. Compare with simple indexed binary joins first. |
| 11. [Semi-naive fixed points](https://courses.cs.washington.edu/courses/cse544/20wi/papers/datalog-NOW-2013.pdf#page=32) | For recursive definitions propagate newly supported consequences each round. Compare to [full simultaneous rounds](../Law/Model.lean). | An existing tuple can gain new worlds or an additional ground. Tracking only newly inserted tuple names would lose both. |
| 12. [Variable elimination and factorization](https://arxiv.org/abs/1504.04044) | Eliminate a local witness before combining years. Share repeated subanswers and keep independent components separate when projecting alternatives. | A cross-year threshold can couple components. Respect aggregation order, shared findings and allowed quantifier dependencies. |
| 13. [Incremental view maintenance](https://arxiv.org/abs/2203.16684) | Reuse work after a changed finding, repeal or new register entry. A reader could see exactly which answers and grounds changed. | Test deletion of one of two supports, then the last support. Recheck admission, negative guards and scope changes against a clean rebuild. |
| 14. [Provenance semirings](https://web.cs.ucdavis.edu/~green/papers/pods07.pdf) and [derivation circuits](https://openproceedings.org/2014/conf/icdt/DeutchMRT14.pdf) | Preserve alternative derivations and joint premises when a Boolean result simplifies. Explain which evidence is shared across several grounds. | Positive provenance does not by itself explain negation, thresholds or competing exceptions. A derivation count gives no probability. |
| 15. [Why and why-not provenance](https://arxiv.org/abs/1808.05752) | Explain why no handover by the finder was established. Show the failed role match, blocked clause or missing evidence for each candidate witness. | A failed test in one record need not be decisive across completions. Keep a trace of failure separate from a sufficient change to the evidence. |

## Constraint solving and verification

### Find a record, a conflict or a cheapest change

| Method | What could it give us? | Where to draw the line |
| --- | --- | --- |
| 1. [SAT, clause learning and incremental assumptions](https://www.cs.toronto.edu/~fbacchus/csc2512/Readings/Hickey-Bacchus2019_Chapter_SpeedingUpAssumption-BasedSAT.pdf) | Reuse one common formula while checking many tuples or report menus. [Law's SAT path](../LawSearch/Search.lean) currently asks for evidence per goal. | Tie each witness or refutation to its exact assumptions. A learned fact valid under one provision setting may need a guard elsewhere. |
| 2. Cardinality and [pseudo-Boolean reasoning](https://veripb.org/) | Keep vote quotas, exactly-one findings and weighted sums as integer inequalities. Compare propagation and proof size against [the verified adder](../LawSearch/Arithmetic.lean). | A new proof format needs a checker and a connection to the original comparisons. Watch negative offsets and strict boundaries. |
| 3. [Constraint programming and global constraints](https://docs.minizinc.dev/en/stable/lib-globals.html) | Represent assignments to offices directly. A single [all-different constraint](https://cdn.aaai.org/AAAI/1994/AAAI94-055.pdf) can expose that three posts have only two eligible candidates between them. | Propagation can eliminate impossible values without proving global feasibility. A finite-domain variable assumes a value exists. Model absence explicitly. |
| 4. [SMT and arithmetic theories](https://z3prover.github.io/papers/programmingz3) | Solve inequalities between day indices and linear bounds on amounts without listing every integer combination. Test a counterexample at an exact boundary. | A day index needs a calendar convention. An integer outside a declared roster changes the question. Products of two unknowns exceed linear arithmetic. |
| 5. [MaxSAT](https://www.cs.toronto.edu/~fbacchus/Papers/DB_CP2011.pdf) and [integer optimization](https://neos-guide.org/guide/types/integer/) | Minimize changed findings in a counterexample, report costs, or staff requirements under hard constraints. | Name the objective and who set it. To claim a minimum, exhibit a feasible solution and exclude every cheaper one. |
| 6. [Unsatisfiable cores and correction sets](https://alexeyignatiev.github.io/assets/pdf/impms-aicom16-preprint.pdf) | For an empty domain, isolate conflicting declarations. Show sets of permitted withdrawals that restore at least one record. | A solver core can contain redundancies. Inclusion-minimal and least-cost are different. Preserve mappings from clauses back to declarations. |
| 7. [Logic-based abduction](https://www.dbai.tuwien.ac.at/staff/pichler/complexity/eiter1995.pdf) | Find a small set of allowed findings `H` that would establish a claim. Require both a model of `D ∧ H` and a refutation of `D ∧ H ∧ ¬Q`. | Distinguish additional observations from changes to the underlying events. Keep the original scope when conditioning a result. |
| 8. [Implicit hitting sets](https://www.cs.toronto.edu/~fbacchus/Papers/DB_CP2011.pdf) | Repeatedly buy a cheapest menu separating the failures known so far. Ask the existing checker for one more failure. | Use separating pairs for exact answers and incompatible groups for choices. An adaptive inquiry has a different cost model. |

### Compute a condition, a strategy or a guarantee over time

| Method | What could it give us? | Where to draw the line |
| --- | --- | --- |
| 9. [Craig interpolation for functional dependence](https://people.eecs.berkeley.edu/~alanmi/publications/2007/iccad07_fd.pdf) | Turn an impossibility of disagreement into a Boolean decoder using only shared report bits. | Give the two records disjoint private variables, including auxiliary gates. Today's refutation checker does not extract interpolants. |
| 10. [Knowledge compilation](https://arxiv.org/abs/1106.1819) into decision diagrams or decomposable circuits | Pay once for a representation supporting repeated conditioning, projection or counting. Try [variable ordering](https://course.ece.cmu.edu/~ee760/760docs/paper1-rudell.pdf) on the [bulletin](../experiments/observations/bulletin.md). | Choose the representation for the desired operations. Some orders explode. Eliminating hidden inputs can destroy the structure needed for cheap counting. |
| 11. [Projected](https://arxiv.org/abs/1507.07648) and [weighted model counting](https://arxiv.org/abs/1211.4475) | Count distinct observable situations once each, or combine a supplied joint model with an observation. Attach [uncertainty analysis](../experiments/confidence/README.md) above the book. | Neither auxiliary variables nor extra completions should give a vote more weight. Free variation alone gives no independence or prior. |
| 12. [Symmetry breaking](https://web.eecs.umich.edu/~imarkov/pubs/TR/UMICH-CSE-TR-463-02.pdf) | Search one representative among interchangeable unnamed actors, then instantiate the witness with readable local names. | Prove exchangeability of the whole task first. When *testing* identity blindness, assuming that symmetry could remove the very counterexample sought. |
| 13. [Quantified Boolean formulas and dependency-restricted synthesis](https://arxiv.org/abs/2301.10556) | Ask for several choices, each allowed to depend on different reports. For repeated decisions consider [imperfect-information games](https://arxiv.org/abs/0706.2619). | A report can be a many-to-one function. Give the decision function only the report value. Exposing its raw inputs could leak hidden distinctions. Require uniform actions on equal observable histories. |
| 14. [Bounded model checking](https://www.cs.cmu.edu/~emc/papers/Conference%20Papers/Symbolic%20Model%20Checking%20Without%20BDDs.pdf) and [Horn-clause invariants](https://arxiv.org/abs/2108.00739) | Search for a sequence of transfers leaving two holders. To go beyond a horizon, prove an invariant initially, under every step and strong enough to imply safety. | Fix the event model, including failed attempts. Agreement today may fail after the next transfer. A bounded search alone says nothing beyond its horizon. |
| 15. [Answer set programming and stable models](https://www.cs.utexas.edu/~ai-lab/?gel88=) | Experiment with mutually defeating exceptions or competing candidate plans. Compare what holds in some and in every stable model. | Alternative semantics for cycles belong in an explicit experiment. Zero, one and many stable models require distinct treatment. Keep current stratification errors meaningful. |

## Four experiments worth doing first

These are ordered by the new answers they would give users. The performance experiment can proceed independently. Each uses the [existing solver boundary](scale.md) and has a small reference check.

### 1. Return what survives an insufficient report

Fix one admitted book with its original scopes. Write `D(x)` for admission, `S(x)` for the reports and `Q(x)` for one Boolean question. For a proposed report value `s` compute two conditions.

```text
Y(s) = ∃x. D(x) ∧ S(x) = s ∧  Q(x)
N(s) = ∃x. D(x) ∧ S(x) = s ∧ ¬Q(x)
```

| Y | N | Meaning for the reader |
| --- | --- | --- |
| 0 | 0 | No admitted record produces this report. Check the supplied report. |
| 1 | 0 | Yes on every compatible record. |
| 0 | 1 | No on every compatible record. |
| 1 | 1 | The answer varies. Show a compatible pair. |

This is the most precise sound partial answer using just `s`. In the last row, either definite answer would misclassify a real record. Adding a report can split a group but cannot reverse a definite answer if the book and domain stay fixed. A solver timeout is a separate failure. For a whole table keep the sharing between outputs. Two individually possible duties might never be possible together.

For **one supplied report**, two SAT searches suffice, even when producing the entire table of conditions is impractical. For **all reports**, try existential elimination on diagrams using [the scope laws](../LawSearch/ScopeLaw.lean). Feed the observation in after evaluating the book. Adding evidence to the book itself can change the alternatives inside a rule.

**Acceptance test.** The [bulletin contract](../experiments/observations/bulletin.contract) states the expected answer by hand. Recover it from the original definitions. Check all 16 observations of one year against direct enumeration. In [dispatch](../books/dispatch.law), “both North and East called” must be unreachable.

### 2. Turn a successful check into a program

If no report permits both answers, `Y` itself decodes `Q` on reachable reports. In dispatch, the West delivery rule can be written `¬northern ∧ ¬eastern`. A second route is [Boolean functional synthesis by interpolation](https://people.eecs.berkeley.edu/~alanmi/publications/2007/iccad07_fd.pdf). For each output bit refute

```text
A(x,s) = D(x) ∧ S(x) = s ∧  Q(x)
B(y,s) = D(y) ∧ S(y) = s ∧ ¬Q(y)
A(x,s) ∧ B(y,s)
```

Use fresh copies of all private inputs and auxiliary gates. Only the report bits `s` may be shared, including after conversion to clauses. An interpolant `I(s)` with `A ⇒ I` and `B ⇒ ¬I` is the required decoder. It can choose either value on impossible reports. Keep a reachability guard for callers. If the expression must be readable, try a restricted grammar and use disagreement witnesses to refine it.

Validate any candidate twice. Inspect its transitive reads against the permitted interface, then refute `D(x) ∧ (I(S(x)) ≠ Q(x))` on the original model. Check each required ground separately. In dispatch `needed()` is constant but its witness changes. A decoder for the outcome cannot reconstruct that witness from silence.

**Check the sender too.** Let `P` be the publisher's available inputs, `R` what the reader already has and `M` a proposed message. The two tests are `P determines M` and `(R,M) determines Q`. If even `(R,P)` fails, no deterministic one-way message can work. If sending all of `P` is allowed, that last test also settles feasibility.

For small cases we can even minimize the message alphabet. Use the [characteristic graph of zero-error coding](https://pmc.ncbi.nlm.nih.gov/articles/PMC11049120/) on attainable values of `P`. Connect two values whenever records with those values agree on `R` and disagree on `Q`. A self-loop rules out any protocol. Otherwise a valid message must color adjacent vertices differently. Conversely, with any proper coloring, equal colors and equal `R` force equal answers. Thus the fewest colors is the fewest messages. This argument allows arbitrary finite decoders and charges no cost for computing them.

**Acceptance test.** Recover the [six-bit decoder](../experiments/observations/bulletin.md), reject it for a publisher who lacks the selections, and break it when two selections are allowed. Test the graph calculation on tiny rosters before trying symbolic synthesis. The 42-bit lower bound uses a counting argument, so we need never build the enormous graph.

### 3. Use counterexamples to price a report menu

Often a clerk may order only existing forms. Fix a finite menu with nonnegative costs and require an exact answer.

1. Start with no known failures. Choose a cheapest subset satisfying the constraints collected so far.
2. Run `preserve` with that subset. If it succeeds, stop.
3. For the returned pair, collect **all** menu reports that differ between its records. Every sufficient subset must contain at least one of them. If the set is empty, even buying everything fails.
4. Add this constraint and repeat. Keep the pair with the constraint.

Each failure excludes the current candidate. The finite process terminates if every search completes. An optimal solution to the accumulated constraints gives a lower bound because every constraint was necessary. A sufficient subset attaining that bound proves optimality. Replay the pairs and check the bound independently on small menus.

For **choice**, replace the failed pair by a group with no common action. Require a report that is nonconstant on that group. In [triple](../books/triple.law) every pair of situations shares an action but the three together share none. The report `isA` says whether A is excluded. If it is, choose B. Otherwise choose A. This works even though the report cannot always tell us whether B is safe.

```sh
law=.lake/build/bin/law
"$law" preserve books/triple.law safe --from isA  # differing answers, exit 2
"$law" plan books/triple.law safe isA             # a policy exists
"$law" plan books/triple.law safe                 # a blocked group of three
```

**Acceptance test.** Match exhaustive menu search on dispatch and triple, including ties and an impossible menu. Keep [inquiry](../books/inquiry.law) as a boundary test. Its fixed list needs three reports. An adaptive inquiry asks first for the district, then for one register. It costs two requests in the worst case.

### 4. Locate the cost before replacing the solver

[Grounding](../Law/Book.lean) currently expands role and witness assignments before downstream slicing. [Recursive components](../Law/Model.lean) run full rounds and refresh grounds at convergence. A SAT solver sees the result of that work. Time grounding, admission, linking, solving, checking and rendering separately.

| Change one dimension | Compare | Required control |
| --- | --- | --- |
| Add many people, keep known handovers sparse | Full grounding vs indexed joins driven by the requested item | Repeat with open handovers. Omitted possibilities must survive. |
| Increase the length of a chain of transfers | Full rounds vs propagation of changed conditions | Add an alternative final witness without changing the answer. Check grounds too. |
| Add independent years to the bulletin | SAT, diagrams ordered by year and per-year elimination | Add a cross-year rule to invalidate a naive split. Compare the written decoder with the two-record task. |
| Ask many tuples or change one finding repeatedly | Fresh process vs cached grounding, incremental views or SAT assumptions | Compare every step with a clean run, including deletions and a disconnected contradiction. |

Record peak intermediate sizes and time to a **checked** result. Keep invalid input, no admitted record, a real counterexample and resource exhaustion distinct. Retain solver selection. A fast producer is valuable when its output can be checked cheaply against the same question.

## Design consequence

The reusable boundary is a question over a fixed model, with explicit observations, allowed inputs and an evidence requirement. A solver can search, a database plan can avoid constructing irrelevant work, and a program generator can propose a simpler rule. All three can serve the same question. A repair policy, a probability model or a new interpretation of cycles changes the question and deserves an explicit place above or beside the existing semantics.
