# Can Jo afford to find out whom to file for?

Jo owes Cy and Di separate filings. Each can release Jo from their own claim. Under this fictional office policy, a release also bars filing for that person to protect their privacy. The registry records even a prohibited or late filing.

Suppose Jo knows exactly one person released the claim. Filing costs one credit per person. Jo must either act today or spend one credit to wait until tomorrow for a report, then act. There is no free wait and no second attempt. Reports are truthful and list all releases when they arrive. If a report is late, Jo sees no releases. The file contains the real releases in either case.

| Report available | Filing deadline | Credits | Can guarantee compliance today? | Can guarantee it after paying to wait? |
|---|---|---:|---|---|
| Tomorrow | Tomorrow | 1 | No | No |
| Tomorrow | Tomorrow | 2 | No | Yes |
| Later | Tomorrow | 2 | No | No |
| Tomorrow | Today | 2 | No | No |
| Today | Today | 1 | Yes | No |

In every row a compliant action exists today in each possible world. If the report arrives in time, file for Di on seeing Cy's release and for Cy on seeing Di's. With one credit, paying to learn the answer leaves nothing for filing. The fee and available protocols are assumptions of this example.

## Where the rules live

The [book](office.book) derives the outstanding duties, prohibitions, timely performance, registration and the releases observable by a particular day. It uses separate roles for the clerk and holder. It keeps release, disclosure and legal effect separate. The ordinary planner evaluates four bundles per background. Try the background in which Cy released the claim.

```sh
./lawbook run experiments/filing/office.book
./lawbook plans experiments/filing/office.book
```

The plan witness assumes knowledge of that background. The [test](Check.lean) supplies the other backgrounds and two protocols. It fixes the protocol before learning the signal. For each protocol, [Planning.strategy](../../Law/Strategy.lean) compares books with identical rules, domains, dates and performance fields. Only the evidence in the base record may differ. Each row gives the visible tuples and affordable compliant bundles. The assessment sees every row. The clerk's choice receives only the visible tuples.

```lean
let rows ← Planning.strategy books ["visible release"] (affordable budget fee)
let possible := Law.Strategy.feasible rows
let guaranteed := Law.Strategy.wins rows
let recommendation := Law.Strategy.choose rows signal
```

The caller must justify the possible backgrounds, the information actually available, the cost function and the completeness of the menu. A signal must have the same tuples for every candidate bundle in a background. The adapter rejects attempts to use the resulting registrations as advance information. It ignores differences in proof order and hidden witnesses. A visibly empty list can be a real observation. An unreachable signal has no recommendation.

## What the modal question adds

For a fixed protocol, write `good(w, m)` when bundle m is affordable and compliant in world w. Two worlds are indistinguishable to Jo precisely when they give the same signal.

- **Feasibility** asks whether every world has some good move.
- **Knowledge** of a move's success at a reachable signal requires that move to be good in every world giving the signal.
- **A guarantee** requires a choice for each reachable signal. [`wins_iff`](../../Law/Strategy.lean) proves equivalence to a single policy from signals to moves that succeeds on a nonempty family. The executable choice picks the first common successful move. There is no claim of optimality.

The paired test changes only disclosure time. It checks equality of the complete candidate tables, including failed norms and their grounds. The two guarantees still differ. Aggregating the per-world feasibility bits cannot answer the question.

The observation relation and success condition belong to the library query. In particular, a legal permission does not imply that a person can secure its effect. This experiment covers one observer, one signal and one subsequent choice per protocol. The [handoff experiment](../handoff/README.md) adds a registrar who sees different facts and an inquiry that depends on what Jo received. It uses [composable Lean operators](../../docs/semantics/operators.md) with this same book.

## Replay and bounds

```sh
lake build Law.Strategy Law.Hebrew
lake env lean --run experiments/filing/Check.lean
```

The test varies all four release sets, two decision days, three report dates and two deadlines. It checks the legal effects of all four bundles in each of 48 backgrounds. For each timing combination it tries all 15 nonempty families of release sets and four budgets, giving 720 comparisons.

A separate calculation uses the number of outstanding claims, the time left, and whether the release sets can be distinguished. In this policy the only compliant bundle, if one exists, is the complement of the release set. A separate control tests overlapping menus with several successes per world. The Lean theorem concerns the supplied rows. The modeling choices and the calculation translating books to rows are tested by execution.
