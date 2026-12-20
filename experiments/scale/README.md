# Selecting an evaluator

These experiments use the ordinary Law notation, record and validation rules. Run from the repository root with the pinned Lean toolchain. The runner builds the experimental modules in a temporary directory. It leaves `law` and its existing resource limits unchanged.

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
| `--json` last | Existing complete answer and grounds | Unsupported | Shared diagram with domain and grounds |
| `verify BOOK CONTRACT` | Reference verification | Search for a counterexample | Unsupported |
| `preserve BOOK Q... --from S... [--grounds]` | Exact counts and possible pair | Search for a pair | Unsupported |
| Wide assumptions | Up to 16 varying bits | Check a proposed model | Check a path through the domain |
| `across` in a rule | Explicit replay | Explicit replay | Direct quantification |

A witness is one possible assignment. A value supplied for an awaiting fact does not settle that fact. A single query exits 0 on a completed search, including when both answers are possible. For `verify` and `preserve`, exit 2 reports a replayed failure and exit 0 reports no failure found by the selected method. Exit 1 indicates an error such as an impossible domain, exhausted budget or unsupported operation. No backend silently falls back to another.

## Searching for mistakes in a book or its interface

```sh
bash "$scale" --backend sat verify examples/properties/grants.parts examples/typed/impartial.contract
bash "$scale" --backend reference preserve books/dispatch.law deliver --from northern eastern
bash "$scale" --backend sat preserve cases/il-lost/owners.parts finder_returned_to --from owner_received
bash "$scale" --backend sat preserve experiments/observations/receipts.parts owner_received --from owner_received --grounds
```

The first example finds a failure of equal treatment. The second shows that two reports identify the third depot because exactly one depot calls. The last two return a pair of records. Even when a relation preserves its own answers, its clause witnesses can change.

[Preservation](../observations/README.md) compares complete tables of named results. Only those tables are visible. Each copy can independently vary every unsettled fact and provider answer, subject to the same assumptions. The copies share settled facts and enabled provisions. [Search.lean](Search.lean) uses a separate record tag on each SAT input. Each proposed pair must pass the same replay check as enumeration. A solver can choose an unusual example, including a self-handover if the book permits one. It does not minimize the pair or add plausibility constraints.

## Choosing a SAT solver

```sh
bash "$scale" --backend sat --solver cadical experiments/scale/board.law 'impossible()'
bash "$scale" --backend sat --solver ./my-adapter experiments/scale/board.law 'separate()'
```

The default is the toolchain's CaDiCaL. Supply a trusted executable or wrapper as a single argument. It receives two positional paths, the input DIMACS CNF and the destination for an LRAT proof. Paths are passed directly, without shell interpretation. For example a wrapper around a compatible CaDiCaL executable can run `exec cadical -q --lrat --plain "$1" "$2"`.

- On satisfiable input exit 10 and write DIMACS `v` lines terminated by zero to stdout. Omitted variables are completed with false. Lean checks the completed assignment against the original clauses. Law checks the proposed record again against the original program.
- On unsatisfiable input exit 20 and write a binary or text LRAT certificate to the second path. Lean checks the proof against the original clauses. An unsupported proof format, a bare verdict or an inconclusive exit is an error.
- Both executable adapters require GNU `timeout` and impose a ten-second wall limit per solver process. Construction, proof size, memory and checking time are separate costs.

A Lean client can supply its own `Search.Solver`. The [interface](Solver.lean) accepts a proposal function from clauses to evidence. All implementations go through the same checker. The solver has no authority over Law's vocabulary, domain, record identities or pins.

## Conditions for a reader

[Diagram.lean](Diagram.lean) interprets a validated schedule without expanding alternatives. It uses reduced ordered binary decision diagrams, with a budget of 100,000 allocated nodes and 400,000 cached decisions per construction. Intermediate nodes count against that budget. Variable order matters. A hard problem may still exhaust it. Projection removes a finding jointly from every occurrence of that finding.

[Portable.lean](Portable.lean) writes `law.diagram/0`, an experimental format independent of `law.snapshot/1`. One domain root and separate answer and ground roots share the same node array.

- References 0 and 1 are false and true. Even reference `2*(i+1)` names `nodes[i]`. An odd reference complements the preceding even one.
- Each node is `[parameterIndex,low,high]`. All indices start at zero. Select the low edge for false, the high edge for true. Both children precede the parent.
- Check the domain first. Outside it the answer and grounds are unspecified. Each ground carries a clause label and the witness bindings for the target. The parameter vocabulary retains the scheduled inputs, including ones irrelevant to a particular answer, except for fixed or quantified inputs. It may be larger than the reference query's focused roster. Never infer record counts from the number of reachable nodes.

See [check-diagram.py](check-diagram.py) for an independent reader. It checks the structure and replays every retained setting against the existing answers and grounds.

## Checks and proof boundary

```sh
lake build law
bash experiments/scale/check.sh
python3 -B experiments/scale/check-diagram.py
experiments/observations/run.sh --check
```

The SAT and diagram interpreters share [Boolean and signed comparison operations](Gates.lean). The tests exercise small truth tables, signed terms, aliases, changed provisions, repeated writes, empty matches, domain rejection and invalid certificates. They compare both polarities on 28 output and ground ports against enumeration and compare scoped diagrams on 3,280 individual evaluations. Larger tests run the open 100-signature book, a nested question with 100 signatures and a two-record check with 45 inputs per record.

Lean proves the [specialization and abstract evaluation invariants](../../Law/Program.lean), the [mathematics of scoped elimination](ScopeLaw.lean) and the [consequence of replaying a separating pair](../observations/Observations.lean). `Search.checked` connects LRAT acceptance to unsatisfiability of the generated graph. **Translation from Law to that graph and the concrete diagram algorithms are tested.** A negative SAT result establishes a refutation of the encoding. It does not issue a verified Law theorem. See the [design and remaining work](../../docs/scale.md).
