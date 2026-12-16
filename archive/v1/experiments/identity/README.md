# Which obligation did the act satisfy?

Two statements can support one order. Two orders can require the same performance. One delivery can be assigned to both. A book needs to say what happens in each case.

Build the standalone inspector from the project root.

```sh
bash experiments/identity/build.sh /tmp/identity.html
```

Open the HTML and use these fragments. Select the other readings to keep the same question and change only the facts. Hover or focus a symbol to see the checked declaration, identity columns and conditions for inferring absence. **Where the rule gets its evidence** follows every declared dependency, including alternatives, counts and negative tests. The application cards show what actually happened on one assignment. The browser displays results computed by Lean.

| Fragment | Inspect |
|---|---|
| `#1/1/9/0` | Two statements at the same instant support claim A. The witnesses P and Q are distinct. |
| `#1/2/53/0` | Order B has the same terms as A. Only A has received credit. The roster query succeeds while the individual question about B fails. |
| `#1/3/53/0` | A second receipt settles B. The book accepts early performance. |
| `#1/4/37/0` | Two competing assignments block credit for R. Both ordered pairs of witnesses survive. |
| `#2/2/50/0` | G was revoked. The history of H ends before the review. The roster question about Mae remains unresolved. |
| `#2/2/50/1` | The same question in Hebrew syntax. Quoted vocabulary belongs to this book. |

## Identity

In [orders.book](orders.book), a client supplies the finding that a particular statement constitutes an undertaking for a particular order. The [claim library](../../Law/Library/Commitments.lean) checks time, preserves statement IDs as witnesses and projects the performance to an ordinary duty. It checks consistency of each order's terms. A changed commitment would need a new identity or an explicit revision policy.

The delivery library checks parties and item, then calls the client's timing and credit relations. The example uses one unit per receipt. To try shared delivery, remove the allocation import, declare `varying "assigned" for "receipt", "order"` after the imports and insert this local rule before the timing rule.

```text
  "credited" for "receipt", "order"
    under "Shared performance" if "assigned"
```

Reading four now settles both orders. [Check.lean](Check.lean) exercises this change. Neither policy computes quantities, default, excuses or damages.

[Grants](grants.book) combines an [issuance rule](../../Law/Library/Grants.lean) with an independent [history](../../Law/Library/History.lean). A qualified import renames the grant ID to `mandate`. The book adds its own compound key after the finding declarations.

```text
  varying "revocation" for "notice", "mandate", "stop"
  key "revocation" for "mandate", "notice"
```

The same notice may end several mandates. For a given mandate and notice only one end time can appear. An unused ID is fine. `with one` continues to require exactly one value for **every** combination of the other columns. Explicitly false rows do not compete with positive ones. Identical derived tuples can have several grounds. Conflicting tuples fail the reading and the error names both tuples. Each reading is independent.

Library authors use `Interface.keys` with the same relation and role names. The compiler resolves keys against each import's own declarations, including definitions supplied by the client. A key can constrain raw evidence, a computed relation or a derived result in the initial stage. Raw keys are checked before selection. Keys do not certify completeness, assign precedence or resolve opposing claims.

## Evidence

```sh
./lawbook query experiments/identity/grants.book 'any "active grant" over "candidate" holding "holder" = "Mae" holding "scope" = "archive"'
./lawbook --he query experiments/identity/grants.book 'קיים "active grant" מתוך הרשימה "candidate" בקיבוע "holder" = "Mae"'
./lawbook query experiments/evidence/revocation.book 'any "qualifying receipt" over "acceptance.inspect" holding "offer" = "A"'
```

A query selects two declared results at the same stage with identical ordered roles. The roster must have unconditional coverage. The author is responsible for which opportunities the roster enumerates. Each distinct roster tuple that matches all fixed roles is tested with its full key. The query grants no new permission to negate a projection inside a rule.

* Any supported member suffices. The report keeps the other members, even unresolved ones.
* Without a witness, missing coverage stays visible. A negative answer requires absence for every candidate. An empty completed roster is explicit.
* A blocked register returns pending. Errors validating inputs or exhausting resources abort the query. The CLI returns 2 if any aggregate is pending or uncovered, 3 on error and 0 for settled queries.

[Query.lean](../../Law/Query.lean) proves the aggregation laws for absence and support, retains the roster coverage check and shares the grounded coverage test with ordinary queries. These results concern the declared roster. They cannot establish that all real-world occurrences were recorded. A `.queries` file immediately following a book in the reader build adds one initial-stage query per line.

## Evaluation and diagnostics

[Indexed evaluation](../../Law/Indexed.lean) joins the positive premises of a plain rule on roles already bound. It handles repeated roles, deduplicates the input to each later layer and restores domain order before checking the original guards. It retains each successful assignment. It checks comparison domains up front. [The later engine experiment](../engine/README.md) covers partial Yes/No tables, earliest views, linear induction and joins on both sides of calculations and settlement. Missing cells in the required set and oversized intermediate joins trigger exhaustive evaluation of the affected layer. That layer can still return a resource error.

[Explanation.page](../../Law/Explanation.lean) takes a checked book, one-based reading, clause label, zero-based offset and page size. It returns the total number of assignments, that slice of attempts, and a continuation offset when more remain. Use the same book and reading for the next call. The page concerns a single clause and carries no negative verdict. The existing static inspector still exports exhaustive attempts and is intended for small books.

```sh
bash experiments/check.sh
bash experiments/limits/check.sh
```

[Index.lean](Index.lean) compares complete traces on six books and every directed graph on two vertices, checks eager errors on blocked assignments and compares concatenated pages with full replay. The [limits probe](../limits/README.md) keeps the 181 and 182 order cases. These tests provide differential evidence. The equivalence of the two evaluators has no general proof yet.
