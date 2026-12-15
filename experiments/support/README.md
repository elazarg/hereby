# One set of clauses, several ways to answer

A clerk says an envelope arrived but was dispatched late. The courier says it was dispatched on time but never arrived. A fictional office must review a filing if the envelope arrived **and** dispatch was timely.

Should the office review it? Ask first whether a reasoner may combine parts of incompatible reports.

| Treatment of the two reports | Accounts | Duty to review |
|---|---:|---|
| Pool all active statements as grounds | 1 pool | Supported in the pool |
| Keep each statement intact | 2 | Supported in neither |
| Allow each statement to be split | 4 | Supported in one |
| Insist that every statement be accepted in full | 0 | No admissible account |

[Compare.lean](Compare.lean) computes these results from one rule list. The second and third procedures use inclusion-maximal sets of accepted testimony among the supplied rows. The fourth requires all testimony. A pool can contain incompatible findings and can include claims rejected by every admissible row. Its answer describes what the collection supports under unrestricted combination. A court or decision maker needs an independent reason to adopt that policy.

## Two independent choices

1. **Which grounds may be combined?** The [testimony bridge](../../Law/Support/Testimony.lean) passes active reports to the existing [account selector](../../Law/Testimony.lean) or pools them. Dates and withdrawals matter. A reconstruction may assume a fact to check consistency, but only accepted reports seed derivations. A report can affirm, deny, dispute in combination with another report, or leave a question open.
2. **What follows from competing norms?** In [Norms.lean](Norms.lean) the desk requires sending a copy and the board forbids it. Equal rank retains both. Giving the board priority leaves a prohibition. Both answers preserve the duty to log the request and both sources in the audit. A duty to refrain is a positive normative conclusion. Denying that a duty to send exists is a different claim.

The priority operation here is a final query. If another rule uses the duty to send as a premise, filtering the final results could leave a consequence of an overridden duty. Such a theory needs a separate derivation stage or different rules for defeat. The experiment gives no general semantics for defaults, defeat cycles or remedies.

## What Lean verifies

The [kernel](../../Law/Support.lean) works over any decidable ground atoms and source identities. A ground has a source, a list of required atoms and a head. A fact is a ground with no requirements. Each successful step moves one applicable ground to the trace. No arbitrary search bound is needed. A cycle without a seed produces nothing. Additional grounds for a conclusion remain visible even after its first derivation.

| Theorem | Guarantee |
|---|---|
| `exact_support` | The executable evaluator finds exactly the atoms with finite derivations. |
| `exact_ground` | The trace contains exactly the supplied grounds whose premises all have support. |
| `monotone`, `localize` | Adding grounds preserves support. If all rules concluding within a region are unchanged and depend only on the region, answers there are unchanged. |
| `pooled` | With shared single-premise rules and the union of the two sets of facts, support in the pool is precisely support in either input. |
| `shared_support` | Any conclusion derived from the common grounds is supported in each account. |

The filing example breaks the single-premise restriction with a conjunction. It shows what pooling can add. The theorem concerns an actual union. If the selector rejects some testimony everywhere, comparing that selection with all raw reports does not meet its hypotheses.

The kernel uses ordinary Lean logic. Signed findings are data. No inference goes from opposed signs to an arbitrary head. A rule can explicitly use both signs as premises, for example to require an investigation. Adding a report can change the selected inputs, so monotonicity of derivation does not imply monotonicity of adjudication.

## Two failed shortcuts

**Everyone agrees on the final rule, so they agree on a proof.** An office logs attempts on receipt or on failed delivery. Every intact account supports logging, each for a different reason. A shared archive rule then fires in both. Even that common last step lacks a common derivation. Intersect the available grounds and derive again. The test includes source identity all the way down to the statements. Changing what counts as the same source changes the question.

**A rule ignores ink color, so a dispute about ink cannot affect its answer.** In [Boundary.lean](Boundary.lean) a clerk affirms both the signature and the ink color. A witness disputes only the ink. Under whole-report selection the signature-based duty moves from all accounts to some. Splitting the statements keeps it supported throughout. The dependency runs through the selection of sources. A future impact analysis must account for this path.

## Scope and replay

This is a small alternative semantics for finite, already instantiated clauses. It can coexist with the existing language. It does not reinterpret the book reader's negative conditions, assume all missing findings are false, or compile arbitrary books. An implementation that wants exceptions based on absence must specify where a set of evidence is complete. The scan favors a simple proof over speed. It stores applicable grounds, not every proof tree.

Run from the repository root.

```sh
bash experiments/support/check.sh
```

The check also compares 9,261 ordered triples of rules over three atoms with the intersection of all closed sets. That finite cross-check uses a separate executable specification. The Lean proofs apply to arbitrary finite ground lists.
