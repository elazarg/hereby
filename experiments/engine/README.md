# Which parcels need another courier?

Read [the book](relay.book) from the first declaration through the evidence. A ferry goes one way. Bridges work in both directions. A trip needs a route to the stated address and two qualified couriers at the origin. An inspection may still be missing. Once the receipt register closes, the dispatcher can ask who could take over an overdue trip.

```sh
./lawbook run experiments/engine/relay.book at 3 3
./lawbook query experiments/engine/relay.book '"retry" for "P"' at 3 3
./lawbook query experiments/engine/relay.book '"quarantine" for "S"' at 3 3
./lawbook --he articles experiments/engine/relay.book
```

The first 3 is the observation time. The second certifies how far the register is complete.

| Question | Normal crossings | Ferry suspended | Wrong landing |
|---|---|---|---|
| Retry P? | Yes | No | Yes |
| Retry Q? | No | No | Yes |
| Quarantine S? | No | Outside scope | No |

P's receipt dated day four cannot prevent expiry on day three. Closing the ferry removes the route for P. A receipt for Q at B fails to match its address at C. The inspection of S is missing in one account, so the final decision asks for another check. R was damaged in every account.

The 25 clauses distinguish three kinds of identity. A path can have several proofs. A courier counts once per parcel, even when many paths exist. A replacement names an **ordered pair** of distinct couriers. Swapping those two people gives a different assignment.

## What to keep and what to replace

Keep the meaning of a checked book independently testable. The [exhaustive evaluator](../../Law/Layers.lean) provides an executable specification on small finite domains. A replacement can change search order internally. Its public trace still has to explain the same findings with the same labels, bindings, multiplicities and order. A successful larger run can exceed the reference evaluator's resource budget.

* **Evidence.** A missing input is an error on a full run unless closure licenses absence. A missing applicability guard leaves a negative answer unresolved. An unsettled register can block a stage. Conflating these outcomes makes faster evaluation unsafe. A [focused question](../impact/README.md) explicitly checks a smaller dependency set.
* **Plans.** [The compiler](../../Law/Book/Compile.lean) tracks dependencies of definitions and calculations. After settlement, independent earlier results retain their witnesses and coverage keys. The register event relation and its direct and indirect consumers stay private to the initial stage. This includes dependencies through coverage guards. The cutoff governs the register scan. An author reading original findings directly can still see future data. A global historical snapshot would require a time interpretation for each source.
* **Search.** [The index](../../Law/Indexed.lean) admits closed relations and open relations whose explicit Yes and No cells cover the entire domain. Counting rows works only after checking arity, membership and uniqueness. Hash membership answers guards. Positive joins enumerate candidates and domain ranks restore witness order. [Grounding](../../Law/Induction.lean) is shared with the reference.
* **Recursion.** A recursive candidate waits on one exact tuple. A ready queue chooses the earliest enabled instance, just as the reference scan does. A tuple releases waiting instances once. Every enabled proof still appears in the trace. A cycle without a base never enters the queue.
* **Interface.** `lake build` builds the native client. The file reader normalizes CRLF, locates malformed whitespace and unpaired quotes, and maps uniquely identified clauses to their original headings. A heading can precede the offending term. The library still returns string errors. Full source spans need to survive translation, continuations, expansion and lowering.

## A real loss of information

Suppose one alternative supplies evidence for slots `x,y` and another for `x,z`. Intersecting them leaves only `x`. Now bind `y` and `z` to the same witness. **Both alternatives supply that witness.** Intersecting before substitution loses the reason why.

[Anchors](../../Law/Anchors.lean) keeps the minimal sets of evidenced slots. Conjunction combines sets, alternatives supply separate sets, and the call maps formal slots to actual roles. A superset can be dropped because substitution, union and projection preserve inclusion. Iteration starts from no derivations. A clause with no positive evidence contributes an empty set, which differs from having no derivation. A hidden witness must occur on every path or have a singleton domain.

[The independent check](Anchors.lean) varies both bases, the step and all maps of three slots, including repeated roles. It follows each base through the possible evidence sets until a set recurs. The former checker lost guarantees in 84 of 13,824 shapes. The revised analysis agrees on every shape and all 41,472 single-slot projections. This finite comparison covers syntactic evidence paths. It makes no claim about the feasibility of every path under arbitrary comparisons. The number of incomparable sets can grow exponentially with arity.

## Evidence and remaining work

Run `lake test` for the live suite. For these checks alone use the following commands from the project root.

```sh
lake build lawbook Law.Coverage.Keys
lake env lean --run experiments/engine/Anchors.lean
lake env lean --run experiments/engine/Check.lean
lake env python3 -B experiments/engine/cli.py "$(lake env which lean)"
```

| Check | What it establishes |
|---|---|
| [Coverage key theorem](../../Law/Coverage/Keys.lean) | For any successfully grounded call, instantiating its guard before grounding agrees with instantiating the guard on the target tuple. This includes repeated and permuted arguments. |
| [Graphs](Check.lean) | All 512 directed graphs on three vertices agree with the reference on ordered hits, including cyclic support and multiple grounds. Removing one explicit cell in each graph forces fallback and a missing-finding error. |
| [Ring](Check.lean) | A cycle on 96 stations yields 9,216 reachable pairs, 192 extra direct grounds and every expected return. The full three-role product would contain 884,736 assignments. This check uses the known answer for the cycle. |
| [Relay](Check.lean) | Three accounts agree with the reference on initial hits. Short, expanded and article forms round-trip in two languages. Mutations check hidden events, coverage, merged witnesses and conflicts across stages. |
| [CLI](cli.py) | Native and interpreted check output agrees on this book. Physical locations survive separate evidence, CRLF and bilingual clause headings. |

For the broader regression, `python3 -B experiments/induction/regression.py corpus` compares the live reader with the [frozen trial 23 cases](../../trials/23/RESULTS.md). All 595 cases in 73 books and 1,088 cases in six generated sweeps agreed. Each run also checked the expanded Hebrew and compact English forms against the original source and trace. This exercises varied vocabulary and existing decisions. The graph and witness tests separately exercise the engine on many argument bindings.

## Next design decisions

1. Separate validation of the cells a rule can read from the search for supporting bindings. The current planner falls back for genuinely incomplete reads, views and calculation boundaries. Focus, later stages and many validation and reporting operations still use the reference machinery. The 65,536 bound on intermediate joins remains. A sparse input can still produce a large set of deferred instances.
2. Prove candidate completeness and order for one join, then prove that the ready queue refines finite support. The coverage theorem addresses key substitution. General correctness of the analysis, join and queue remains open.
3. Give resolved predicates and argument positions typed internal identities, and attach source spans to the syntax that produced them. Keep action status as structured data through resolution. Preserve the current printers as compatibility tests. This removes reliance on display strings for relation identity and diagnostics.
4. Evaluate richer rules against those contracts. Named counts, totals and roster decisions already supply useful computed values and bounded quantification. Inline disjunction must specify how overlapping branches affect grounds. Mutual positive recursion needs a shared least fixed point and a documented order for explanations. Domain concepts such as ferry direction, inspection policy and replacement eligibility belong in books or libraries.
