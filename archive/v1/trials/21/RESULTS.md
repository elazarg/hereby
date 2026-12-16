# Trial 21 · Can the rules be satisfied together?

These are development tests. The examples are fictional. The [direct cases](Cases.lean) were written independently of the checker to an agreed contract. The accompanying [controls](Controls.lean) test domain collisions, final decisions, alternatives, permissions, imports and capacity. The [CLI tests](check.py) also exercise incomplete evidence and a pending register.

## Two questions

```sh
./lawbook conflicts examples/compatibility/notice.book
./lawbook plans examples/compatibility/notice.book
```

The first command succeeds with zero direct clashes. The second exits with status 1. The service rule requires notice and provides two ways to give it. The paperless policy bars post, and confidentiality bars email.

| Plan | Unsatisfied requirements |
|---|---|
| Neither | Give notice |
| Post | Do not post |
| Email | Do not email |
| Both | Do not post and do not email |

Every pair can be met. All three together are impossible under these choices. The [tour example](../../examples/compatibility/shift.book) instead gives a guide two assignments with one capacity slot. Changing `at most one` to `any subset` produces a compliant plan.

### Direct opposition

[Audit](../../Law/Audit.lean) pairs a derived duty or express permission with a derived prohibition for the same verb and typed tuple. A missing target or time differs from a specified one. Matching uses ordered domains and exact values. Different role names can denote the same value. Two time labels at the same instant remain different values. Multiple supporting clauses are displayed together. The checker separates readings, register stages and the final decision. It does not inspect unasserted possibilities or classify arbitrary predicate names as opposites. It neither resolves an opposition nor infers unrelated facts from it.

### Finite compliance

`plans` asks an existential question about **all choices declared in this file**. Supply one fixed background and one or more fields varying actions with status `did`. A field fills one argument while fixing the others in signature order. Field shapes and their product declare the possible bundles. The command asserts that these possibilities are exhaustive for this query. Only use it on candidate actions under the decision maker’s control. Omitted tuples require explicit evidence or a complete relation. A missing field, empty choice space or unanswered query is an error. Existing limits are 16 candidate values per field and 512 generated bundles.

The checker evaluates the ordinary rules separately for each bundle, including conditional duties. A prohibition requires absence of the matching act. A duty uses its declared fulfillment routes, treated as exhaustive for this query, or requires a matching performance finding. Express permissions impose no positive performance requirement. A failure here makes no claim about past breach. Only derived duties and prohibitions are checked. Named readings, registers, across-reading decisions, filtered action evidence and input norms are excluded from this planning mode.

[Compatibility](../../Law/Compatibility.lean) receives the list of failed grounded requirements for each bundle. It returns a witness or one inclusion-minimal conflict. The Lean theorem `Law.Compatibility.incompatible` shows that every candidate fails some member, and each member has a witness failing only it within that group. The theorem concerns this finite failure table. It does not establish completeness of the author's model. Minimization relaxes constraints on the existing rows. Deleting a rule from a program could change dependent conclusions. A different minimal group may exist and may be smaller.

We independently checked all 255 nonempty families of failure sets for three requirements. For each reported conflict the test checks every proper subset.

### Priority and identity

[Archive](../../examples/compatibility/archive.book) composes two opt-in libraries. [Occurrences](../../Law/Library/Occurrences.lean) keeps the same occurrence and purpose through classification. Consent to storage cannot stand in for permission to publish. [Priority](../../Law/Library/Priority.lean) retains every maximal candidate within a question. The client supplies applicability, ranks and the mapping to actionable conclusions. A tied permission and prohibition remain visible. Raising the hold's rank resolves this example in favour of the restriction. It is a policy change.

### Reproduce

The audit commands use 0 for success, 1 for a direct clash or no compliant bundle, 2 for an unresolved register (even if another clash is present), and 3 for input or evaluation errors. A clean direct audit is limited to the evaluated readings. `run` and `check` remain usable on conflicting rules.

```sh
lake build Law.AuditReport
lake env lean --run trials/21/Explore.lean | python3 -B trials/21/explore.py > /tmp/notice.html
```

The offline reader displays eight precomputed Lean runs. Switches vary the evidence that activates each rule. Run `bash check.sh --live` for all controls.
