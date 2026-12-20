# Selecting an evaluator

Use `lake build law` from the repository root. The standard CLI defaults to reference enumeration. Select a symbolic backend explicitly for a wider contract or information-loss check.

```sh
law=.lake/build/bin/law
book=experiments/scale/register.parts
"$law" --backend sat verify "$book"
"$law" --backend sat forget "$book" required published.topic --json
"$law" --backend diagram forget "$book" bulletin published.1
"$law" --backend diagram preserve "$book" required --from bulletin
"$law" --backend sat --scopes diagram preserve experiments/scale/board.parts possible --from -
```

The [bulletin example](register.law) has 84 open inputs. Keeping the publication year suffices for the existence of a bulletin, but the reporting duty depends on **which topic** appeared. `forget` keeps the rest of the evidence and relevant provider choices fixed. `preserve` exposes only the listed output tables. [The distinction](../../docs/scale.md#what-changes-with-the-question) affects which pairs are admissible.

### Experimental single-tuple queries

The additional runner accepts the same checks and a single output tuple. It defaults to SAT. The wrapper builds a native executable incrementally under `.lake/build/bin/scale` and uses `flock` to coordinate simultaneous builds. Portable diagrams and two-polarity witness searches remain separate from the ordinary `law ask` answer format.

```sh
scale=experiments/scale/check.sh
bash "$scale" --backend reference books/mandate.law 'review(Wed)' --all reinstated
bash "$scale" --backend diagram books/mandate.law 'review(Wed)' --all reinstated --json
bash "$scale" --backend diagram experiments/scale/board.parts 'possible()'
bash "$scale" --backend sat experiments/scale/handover.parts 'sender_matters()'
```

The [Wednesday example](../../books/mandate.law) gives an unconditional yes with **no unconditional ground**. The [board](board.parts) has twenty variable bits and asks whether any admissible vote separates two rules. The diagram answers yes. The [handover question](handover.law) imports the actual lost-property relations. SAT shows one setting for each possible outcome.

| Request | `reference` | `sat` (default) | `diagram` |
| --- | --- | --- | --- |
| One output tuple | Domain and decision tree | Search both polarities, replay each example | Always, never or depends |
| `--without LABEL`, `--vary LABEL` | Yes | Yes | Yes |
| `--all NAME`, `--some NAME` | Yes | Unsupported | Yes |
| `--json` for one output tuple | Existing complete answer and grounds | Unsupported | Shared diagram with domain and grounds |
| `verify BOOK [CONTRACT] [--expect FILE] [--json]` | Reference verification | Search for a counterexample | Search for a counterexample |
| `forget BOOK RESULT INPUT.ROLE ...` | Counts and possible pair | Search for a pair | Search for a pair |
| `preserve BOOK Q... --from S... [--grounds]` | Exact counts and possible pair | Search for a pair | Search for a pair |
| Wide assumptions | Up to 16 varying bits | Check a proposed model | Check a path through the domain |
| `across` in a rule | Explicit replay | Explicit replay or `--scopes diagram` | Direct quantification |

With no contract filename, `verify` checks the manifest's full list of inherited and local contracts. With a filename, it checks just that contract. The check stops at the first failure per property and reports every failing property. All three backends can [report and compare coverage](../../docs/types.md#keep-a-reviewed-list-of-obligations). A contract cannot supply evidence or assumptions. For `forget`, a completed search exits 0 whether or not a role matters. Symbolic `--json` includes the backend and the same `difference` as reference mode, without counts.

A witness is one possible assignment. A value supplied for an awaiting fact does not settle that fact. A single query exits 0 on a completed search, including when both answers are possible. For `verify` and `preserve`, exit 2 reports a replayed failure and exit 0 reports no failure found by the selected method. Exit 1 indicates an error such as an impossible domain, exhausted budget or unsupported operation. No backend silently falls back to another.

## Searching for mistakes in a book or its interface

```sh
bash "$scale" --backend sat verify examples/properties/grants.parts examples/typed/impartial.contract
bash "$scale" --backend reference preserve books/dispatch.law deliver --from northern eastern
bash "$scale" --backend sat preserve cases/il-lost/owners.parts finder_returned_to --from owner_received
bash "$scale" --backend sat preserve experiments/observations/receipts.parts owner_received --from owner_received --grounds
```

The first example finds a failure of equal treatment. The second shows that two reports identify the third depot because exactly one depot calls. The last two return a pair of records. Even when a relation preserves its own answers, its clause witnesses can change.

[Preservation](../observations/README.md) compares complete tables of named results. Only those tables are visible. Each copy can independently vary every unsettled fact and provider answer, subject to the same assumptions. The copies share settled facts and enabled provisions. [Search.lean](../../LawSearch/Search.lean) uses a separate record tag on each SAT input. Each proposed pair must pass the same replay check as enumeration. A solver can choose an unusual example, including a self-handover if the book permits one. It does not minimize the pair or add plausibility constraints.

## Choosing a SAT solver

```sh
bash "$scale" --backend sat --solver cadical experiments/scale/board.law 'impossible()'
bash "$scale" --backend sat --solver ./my-adapter experiments/scale/board.law 'separate()'
```

The default is CaDiCaL under the active Lean toolchain (located via `LEAN_SYSROOT` or `lean --print-prefix` in the main CLI). Supply a trusted executable or wrapper as a single argument. It receives two positional paths, the input DIMACS CNF and the destination for an LRAT proof. Paths are passed directly, without shell interpretation. For example a wrapper around a compatible CaDiCaL executable can run `exec cadical -q --lrat --plain "$1" "$2"`.

- On satisfiable input exit 10 and write DIMACS `v` lines terminated by zero to stdout. Omitted variables are completed with false. Lean checks the completed assignment against the original clauses. Law checks the proposed record again against the original program.
- On unsatisfiable input exit 20 and write a binary or text LRAT certificate to the second path. Lean checks the proof against the original clauses. An unsupported proof format, a bare verdict or an inconclusive exit is an error.
- Both executable adapters require GNU `timeout` and impose a ten-second wall limit per solver process. Construction, proof size, memory and checking time are separate costs.

A Lean client can `import LawSearch` and supply its own `Law.Search.Solver` to `Law.Scale.sat`. The [interface](../../LawSearch/Solver.lean) accepts a proposal function from clauses to evidence. All implementations go through the same checker. The solver has no authority over Law's vocabulary, domain, record identities or pins.

## Scopes and paired records

The [scope compiler](../../LawSearch/Reduce.lean) can reduce nested questions before SAT search. Use `--backend sat --scopes diagram` when explicit replay is too large. Each record sees the same provision switches. The reduction retains the original ordinary assignments. Candidate replay uses that reduced program. A checked graph refutation then establishes a fact about the reduced program, so the result still depends on the diagram implementation.

The [diagram pair search](../../LawSearch/Pair.lean) gives each parameter two independent positions. It keeps a report's inputs together where the original dependency order allows it. Putting all the first record's variables before the second record can make even a simple equality check expensive. Tests cover 100 individually reported bits, their parity, 50 reports joining distant bits and 3,840 small truth tables.

## Conditions for a reader

[Diagram.lean](../../LawSearch/Diagram.lean) interprets a validated schedule without expanding alternatives. It uses reduced ordered binary decision diagrams, with a budget of 100,000 allocated nodes and 400,000 cached decisions per construction. Intermediate nodes count against that budget. Variable order matters. A hard problem may still exhaust it. Projection removes a finding jointly from every occurrence of that finding.

[Portable.lean](Portable.lean) writes `law.diagram/0`, an experimental format independent of `law.snapshot/1`. One domain root and separate answer and ground roots share the same node array.

- References 0 and 1 are false and true. Even reference `2*(i+1)` names `nodes[i]`. An odd reference complements the preceding even one.
- Each node is `[parameterIndex,low,high]`. All indices start at zero. Select the low edge for false, the high edge for true. Both children precede the parent.
- Check the domain first. Outside it the answer and grounds are unspecified. Each ground carries a clause label and the witness bindings for the target. The parameter vocabulary retains the scheduled inputs, including ones irrelevant to a particular answer, except for fixed or quantified inputs. It may be larger than the reference query's focused roster. Never infer record counts from the number of reachable nodes.

See [check-diagram.py](check-diagram.py) for an independent reader. It checks the structure and replays every retained setting against the existing answers and grounds.

## Checks and proof boundary

```sh
lake build law
python3 -B checks/test-backends.py --sat
bash experiments/scale/check.sh
python3 -B experiments/scale/check-diagram.py
experiments/observations/run.sh --check
```

The SAT and diagram interpreters share [Boolean and signed comparison operations](../../LawSearch/Gates.lean). The tests exercise small truth tables, signed terms, aliases, changed provisions, repeated writes, empty matches, domain rejection and invalid certificates. They compare both polarities on 28 output and ground ports against enumeration and compare scoped diagrams on 3,280 individual evaluations. Larger tests run the open 100-signature book, a nested question with 100 signatures and a two-record check with 45 inputs per record.

[Lean proves](../../LawSearch/ArithmeticAIG.lean) that the actual SAT translation of a linked port agrees with `Model.run`, including [signed comparisons and repeated writes](../../LawSearch/Arithmetic.lean). Checked refutations cover empty domains, individual answers and sufficiency for a given observation task. An [accepted pair](../../LawSearch/Observations.lean) rules out every decoder of those reports.

The proofs start with a domain, linked program or observation task. They leave the book front end, assembly of checks and projections, concrete diagram algorithms and solver I/O outside their scope. See [admission and trust](../../docs/scale.md#admission-and-trust) for the precise claims.
