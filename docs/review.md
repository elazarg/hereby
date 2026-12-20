# Implementation review · 20 December 2026

**Law can show which distinctions matter to a decision.** It can find two records with the same published facts and different answers, or two versions with the same answer and different grounds. The most important remaining risk is comparing records that look identical to the evaluator but mean different things to their authors.

The published baseline is `4bcb610`. Run the examples on that revision to reproduce the findings. Later revisions deliberately change some answers and diagnostics. The [work plan](work-plan.md) tracks follow-up. The [book review](book-review.md) covers individual formalizations. The assessment here concerns the software and the supplied readings. It does not independently establish the authority, currency or translation of a legal source.

## What the project promises and what runs

The [README](../README.md) asks what follows from a finite set of provisions, what the answer depends on and what someone can do with the information available. The [design](design.md) makes those questions relative to a reading, evidence and a set of admissible records. Three examples show why the distinctions matter.

| Question | Reproduced result | Boundary |
| --- | --- | --- |
| Can one notice work under both readings of the pass? | In [Market](../books/market.law), naming both grounds works. Neither ground holds in every reading. | Choosing a witness inside a quantifier differs from choosing one in advance. |
| What changes if a tie passes? | In the [council comparison](../examples/decision/README.md), the school result changes. The bridge still passes on a different ground. | A verdict alone misses part of the amendment. |
| What must the clerk learn? | In [Inquiry](../books/inquiry.law), a fixed list needs all three reports. Asking for the district first allows a decision after two. | Each permitted report costs one request, returns its whole table and leaves the record unchanged. |

Run the shell blocks in order from the repository root, in one Bash session. The reproductions share `law` and a temporary directory. Use the [toolchain and SAT prerequisites](roadmap.md#0--reproduce-the-baseline) and Node for the snapshot checker.

```sh
lake build law
law=.lake/build/bin/law
work=$(mktemp -d)
"$law" why books/market.law 'covered()'
"$law" ask books/market.law 'covered()' --all pass
"$law" review examples/decision/council.parts examples/decision/council-half.parts vote.passed
"$law" reports books/inquiry.law correct east west district
"$law" inquire books/inquiry.law correct east west district
```

The implementation is a finite relational language written in Lean. It combines typed tables, exact integer comparisons, stratified rules, shared Boolean unknowns and quantification over records. Authors define the legal significance of the predicates. A category can prevent a fact from filling a port for an obligation. Two obligations of the same type can still be exchanged by mistake. The [finder example](formalization.md) uses a separate client property to catch just such a substitution.

A reviewer therefore needs three kinds of evidence. Check the reading against the passage and distinguishing cases. Check evaluation against the semantics of the formal book. Check each consumer against the information it actually receives. Passing one of these tests leaves the other two open.

## Architecture and assurance

| Stage | Implementation | What to preserve when changing it |
| --- | --- | --- |
| Read and assemble | [Text](../Law/Text.lean), [Syntax](../Law/Syntax.lean), [Compose](../Law/Compose.lean), [Library](../Law/Library.lean), [Instantiate](../Law/Instantiate.lean), [Context](../Law/Context.lean) | A structured `Book` with roles, labels, assumptions and evidence. Retain the assembly for origins, inherited checks, instance identities and [attributed readings](readings.md). |
| Check and ground | [Types](../Law/Types.lean), [Book](../Law/Book.lean) | Check role bindings, carriers, units and categories while types are available. Enumerate domains and witness bindings. Keep required omissions, implicit negatives and pending cells distinct. |
| Schedule | [Link](../Law/Link.lean), [Model](../Law/Model.lean), [Stratum](../Law/Stratum.lean) | Validate references, specialize settled inputs and order components of ground tuples. Compute the least solution of positive recursion. Keep strict dependencies across components and emit direct grounds at convergence. |
| Evaluate | [Logic](../Law/Logic.lean), [Program](../Law/Program.lean), [Alternatives](../Law/Alternatives.lean), [Decision](../Law/Decision.lean) | A read sees the preceding write. Replacing a finding changes all aliases, including complements. Keep the original program available for replay. Project the admissible domain with the answer. |
| Analyze | [Choice](../Law/Choice.lean), [Projection](../Law/Projection.lean), [Review](../Law/Review.lean), [Interpretation](../Law/Interpretation.lean), [Evidence](../Law/Evidence.lean), [Contract](../Law/Contract.lean) | Distinguish reports from underlying facts, feasible actions from a common policy, direct grounds from outcomes and excluded settings from negative answers. Contracts cannot narrow the record. |
| Search | [Backend selection](../LawSearch/CLI.lean), [queries](../LawSearch/Challenges.lean), [solver](../LawSearch/Solver.lean), [diagrams](../LawSearch/Diagram.lean) | Enumeration is the reference. `verify`, `forget` and `preserve` also support SAT and diagrams. Replay positive witnesses and check SAT refutations. A search for a pair supplies no count of summaries. |
| Publish and replay | [Prose](../Law/Prose.lean), [publication](../Law/Publish.lean), [program export](../Law/Explore.lean), [reader](../views/README.md), [snapshot checker](../checks/snapshot.cjs) | Controlled prose must recover the source object. Browser phrasing has additional transformations. The independent checker runs the saved program and assumes it came from the stated source. |

The strongest design choice is the common model. The same input identity can occur in several tables, in an assumption and behind a report. Separate registers for tuples and applications make it possible to retain a reason after simplifying away a dependency of the verdict. Keep the main package independent of the solver process, Mathlib and experimental models of evidence.

**What the proofs buy.** [The kernel inventory](kernel.md#what-lean-establishes) includes local component correctness, substitution, slicing, preparation, alternative replay, constrained decisions and abstract criteria for policies and recovery. [SAT results](scale.md#admission-and-trust) connect successful translations and checked evidence to a supplied model or task. With diagram scopes that model has already undergone [scope reduction](../LawSearch/Reduce.lean).

**What remains open.** A component can meet its local hypotheses and still receive the wrong inputs if its schedule is incomplete. Parsing, assembly, grounding, selection and ordering of components, scope isolation, construction of observation tasks, alignment and actual search for a shortest inquiry still rely on executable checks and tests at important boundaries. The browser and concrete diagram implementation add separate obligations. A successful round trip cannot settle the wording's accuracy. Start the next proof with a checker for the scheduler's output and test it on deliberately damaged schedules.

## Findings and reproductions

These are observations at the reviewed revision. The linked work items describe proposed changes. Commands that demonstrate current limits are expected to fail as indicated. Keep the positive controls when turning these examples into regression tests.

### Shared names can hide incompatible evidence

[W01](work-plan.md#w01) · [Comparison guide](amendments.md#what-is-being-compared)

[Review.checkAlignment](../Law/Review.lean) checks the requested output signature and library identities. The alignment of pending inputs then uses their ground tuples. A unit can disappear from consideration when the output is a proposition with no arguments.

```sh
cat > "$work/days.law" <<'BOOK'
type T = 1
unit T = day
input provided(t:T) open
define ok()
  under Available for n:T if provided(n)
BOOK
sed 's/unit T = day/unit T = EUR/' "$work/days.law" > "$work/money.law"
"$law" types "$work/days.law"
"$law" types "$work/money.law"
"$law" distinguish "$work/days.law" "$work/money.law" 'ok()'
"$law" review "$work/days.law" "$work/money.law" ok
"$law" snapshot review "$work/days.law" "$work/money.law" ok > "$work/review.json"
node checks/snapshot.cjs "$work/review.json" --propose > "$work/alignment.json"
cat "$work/alignment.json"
```

The interfaces show different units. Both books share `awaiting provided(1)`. Both `distinguish` and `review` report agreement. To demonstrate the effect of **accepting this deliberately unsuitable correspondence** on these test files only, run the replay.

```sh
node checks/snapshot.cjs "$work/review.json" "$work/alignment.json"
```

It reports two common settings, zero changed answers and zero changed grounds. The replay is consistent with the proposed identity. The objection is to that identity. Inspect the input signatures, subjects and witnesses before accepting any real comparison. As a control, exposing `T` in the output already causes a signature mismatch, as exercised in [the snapshot tests](../checks/test-snapshot.cjs).

### A contract can succeed with no obligations

[W02](work-plan.md#w02) · [Contract guide](types.md#check-promises-independently)

```sh
printf '# No declarations or properties\n' > "$work/empty.contract"
for backend in reference diagram sat; do
  "$law" --backend "$backend" verify books/market.law "$work/empty.contract"
  echo "$backend exit $?"
done
"$law" verify examples/challenges/dispatch.parts
```

All three methods returned 0 for the empty file. The reference path reported `matched 0 signatures`. Symbolic checks also reported no property tuples. [Verification.passed](../Law/Contract.lean) accepts an empty list. The last command is a positive control. Both inherited contracts also report zero signatures, yet `unique_custody` checks three tuples and `signed_release` checks two. Look for the particular obligations the client depends on. Signature-only and unit-only specifications have legitimate uses too.

The distinction matters when fixing the problem. Try an inherited empty contract and a contract requiring just one unit.

```sh
cp books/market.law "$work/market.law"
printf 'define covered()\n' > "$work/valid.contract"
printf '' > "$work/blank.contract"
printf 'book market.law\ncontract valid.contract\ncontract blank.contract\n' > "$work/inherited.parts"
printf 'unit T = day\n' > "$work/unit.contract"
for backend in reference diagram sat; do
  "$law" --backend "$backend" verify "$work/inherited.parts"
  "$law" --backend "$backend" verify "$work/days.law" "$work/unit.contract"
  "$law" --backend "$backend" verify "$work/money.law" "$work/unit.contract" || echo "$backend mismatch exit $?"
done
```

The manifest succeeds, checking one signature in the first file and nothing in the second. The unit contract reports zero signatures on the days book and rejects the money book. A check for empty contracts must inspect the declarations in each file before reducing them to signature and property counts.

### A compact answer can lose its domain

[W03](work-plan.md#w03) · [W06](work-plan.md#w06) · [Query guide](books.md#asking-questions)

```sh
"$law" ask books/dispatch.law 'needed()' --json
"$law" ask books/dispatch.law 'needed()' --full-json
"$law" why books/dispatch.law 'needed()' --json
"$law" ask books/dispatch.law 'needed()' --all north --full-json
```

The first response is `true`. The full answer also gives the exactly-one-depot restriction. The third retains the different grounds. In the fourth, only east and west remain visible. Both may be false because north could have called. Both cannot be true. A decision can take arbitrary values outside its projected domain. Use the domain returned for that question. The original `possible` result can still mention hidden inputs.

There is a second interface risk. [Main.snapshotStatus](../Main.lean) reconstructs `invalid`, `inconsistent` and `limit` from diagnostic text. A wording change can alter a status. Keep typed reasons until the final rendering step and test classifications independently of wording.

### Unrelated work can exhaust the budget

[W04](work-plan.md#w04) · [W05](work-plan.md#w05) · [W07](work-plan.md#w07) · [Scale analysis](scale.md#where-the-work-occurs)

```sh
cat > "$work/cells.law" <<'BOOK'
type T = a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q
input f(T) open
BOOK
cp "$work/cells.law" "$work/wide.law"
cat >> "$work/wide.law" <<'BOOK'
define tiny()
  under Always if 1 = 1
define big()
  under Many if across some record (some x:T (f(x)))
BOOK
"$law" ask "$work/wide.law" 'tiny()'
"$law" value "$work/cells.law" '1'
"$law" value "$work/wide.law" '1' || echo "value exit $?"
"$law" ask "$work/wide.law" 'big()' || echo "big exit $?"
```

The small question returns `always`. The constant on the input-only book gives `1  always`. Both remaining commands exit 1 with a 17-parameter scope limit. [Book.value](../Law/Book.lean) builds the whole program before selecting the cells needed for the expression. The constant needs none of those scope replays. The large question genuinely asks for the scope.

```sh
cp "$work/cells.law" "$work/before.law"
cat >> "$work/before.law" <<'BOOK'
input admitted()
vary admitted() = x
assume admitted()
define ok()
  under Vote if some i:T (f(i))
BOOK
sed 's/^assume admitted()/assume not admitted()/' "$work/before.law" > "$work/after.law"
"$law" possible "$work/before.law"
"$law" possible "$work/after.law"
"$law" distinguish "$work/before.law" "$work/after.law" 'ok()' || echo "distinguish exit $?"
"$law" review "$work/before.law" "$work/after.law" ok || echo "review exit $?"
```

The domains are `?x` and `¬?x`. `distinguish` reports no common admissible world. `review` computes the domains, then requests both individual answers for the common tuple and reaches 18 parameters. A complete v1 report includes each side's own condition. A cheaper domain-only result needs an explicit representation of what was left unevaluated.

Even within the limit, the [12-signer experiment](scale.md#where-the-work-occurs) increased the linked program from 25 writes to 102,428 with one scope, and 104,093 with two. Grounding, aggregate products, unrolled recursive rounds, replicated scopes, policy search and serialized answers need separate accounting. A larger bit limit would make several of these costs worse.

### A direct ground can depend on the answer

This example follows the [recursion test](../Tests.lean). First inspect both grounds for `a()`. Then withdraw just the seed provision.

```sh
cat > "$work/recursive.law" <<'BOOK'
input seed()
vary seed() = start
define a()
  under Back if b()
  under Seed if seed()
define b()
  under Forward if a()
BOOK
"$law" why "$work/recursive.law" 'a()'
"$law" why "$work/recursive.law" 'a()' --without Seed
```

Both `Back` and `Seed` hold under `?start` at convergence. Removing `Seed` leaves `a()` false in every record. The cycle cannot start by itself. A request for sufficient evidence, a defeated premise, a smallest reversal or a justification common to several records needs analysis beyond `why`.

### Modeling and maintenance risks

- **Omission.** [The primary inventory](book-review.md#current-review) contains 148 closed inputs among 159. For a disputed notice, test whether treating silence as a negative changes the result, including when several omissions change together. Record the source and scope of each completeness claim.
- **Maintenance.** At review time [Main](../Main.lean) combined routing, loading, presentation and status handling. [Tests](../Tests.lean) combined over 2,000 lines of tests. The reader has a second evaluator and separate phrasing logic. Retain cross-implementation checks when splitting these responsibilities. There was no repository CI workflow. The [stability script](../checks/stability.sh) already provides a starting point.
- **Scope of the repository.** The [archive](../archive/v1/README.md) supplies a differential oracle for a particular relational stage. Experimental packages test additional assumptions. Treat each import into the main language as a separate design decision.

## Evidence from the review

Use the [reproduction guide](roadmap.md#0--reproduce-the-baseline) for commands and prerequisites. The confidence run included local work in progress beyond `4bcb610`. Its numbers describe that working tree. These finite checks leave arbitrary books outside their scope.

| Check | Observed |
| --- | --- |
| Lean tests, CLI and source scenarios | Passed. 22 runner tests and 779 expectations in 22 source cases, zero failures, gaps or pending expectations. Five amendment reviews. |
| Legacy bridge | 121 successful books, 791 readings, 49,068 tuples and 469,822 applications. [Comparison scope](kernel.md#what-we-compare). |
| Components, snapshots and reader | 24,576 editable and 288 focused answers in the graph check. 30 live snapshots plus historical fixtures. 46 books and edits, 1,573 admitted records, 1,027,368 cells and applications. Browser checks covered 37 editions and 13 interview paths. |
| Independent clients | SQLite agreed on 38 baseline records and detected the changed boundary. Five civil-law books at `17aca77` passed seven properties and reference changes. |
| Search and research | The CLI checked an 84-input projection. The SAT, diagram, interview, population, access, invariance, bitset, observation and confidence suites passed. The confidence sweep checked 600 generated problems. |
| Separate experiments | Preservation passed 20,736 exhaustive comparisons. Interaction, symmetry and the metatheory bridge passed their own checks. |

To inspect the assumptions of the eight sampled theorems, use the temporary directory created above.

```sh
cat > "$work/Proofs.lean" <<'LEAN'
import Law
import LawSearch
#print axioms Law.Stratum.checked_correct
#print axioms Law.Alternatives.record_complete
#print axioms Law.Model.prepare_correct
#print axioms Law.Decision.within_correct
#print axioms Law.Choice.inquiry_iff
#print axioms Law.Search.goal_iff
#print axioms Law.Search.checked_pair
#print axioms Law.Observations.Task.replay_sound
LEAN
lake env lean "$work/Proofs.lean"
```

The reported dependencies were subsets of `propext`, `Classical.choice` and `Quot.sound`. None used `sorryAx` or a project-specific axiom. This check says which assumptions the selected theorems use. Their statements and hypotheses determine what they guarantee.
