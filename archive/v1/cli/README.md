# Earlier command-line tools

For new rule books, start with [lawbook](../README.md). Earlier trials tested other document formats. Their launchers now share one entry point. Replace an old command such as `./register` with `./cli/run register` and keep the remaining arguments.

From the repository root, try a register decision with two different coverage cutoffs.

```sh
./cli/run register trials/10/quay.framework 9 8
./cli/run register trials/10/quay.framework 9 9
```

The first run leaves the decision unresolved. The second has enough coverage to decide. Paths are relative to the directory where you invoke the command.

| Commands after `./cli/run` | Purpose | Guide |
|---|---|---|
| `lab`, `why` | Compare drafts, inspect grounds and run event traces | [03](../trials/03/GUIDE.md) |
| `relate`, `audit` | Check relational rules, role assignments and edits | [04](../trials/04/GUIDE.md) |
| `fields`, `decide` | Explore disputed findings and plan questions | [05](../trials/05/GUIDE.md) |
| `process`, `register` | Run procedures and inspect dated records | [06](../trials/06/GUIDE.md), [10](../trials/10/GUIDE.md) |
| `evidence`, `history-law` | Compare testimony and dated corrections | [07](../trials/07/RESULTS.md) |
| `probe` | Find cases that distinguish two interpretations | [08](../trials/08/GUIDE.md) |
| `office`, `groups` | Export a file and test what a recipient can infer | [09](../trials/09/GUIDE.md) |
| `register` | Evaluate the earlier market and voting format | [11](../trials/11/GUIDE.md) |

The [launcher](run) selects a Lean client and builds its dependencies. Each client reads and prints one family of documents. The underlying interpreters live in [Law](../Law/README.md).
