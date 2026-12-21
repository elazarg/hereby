# Exact shares of a finite fund

[allocation.exact@1](exact.lib) distributes one fund. Each participant has one positive ceiling and a rank. A higher rank takes priority. Peers receive the same fraction of their ceilings. The [payment](../../cases/de-appropriation/allocation.parts) and [joint account](../../cases/survivorship/split.parts) examples bind the same [rules](exact.law) in different ways.

| Port | Payment | Two-owner account |
| --- | --- | --- |
| `pool` | Amount paid | Account balance |
| `ceiling` | Balance owed on a due debt | What each owner would receive as sole survivor |
| `ahead` | The priority derived by the book | One owner is established to have survived the other |
| Unit | Whole euros | Whole currency units |

In `ahead(x,y)`, x has priority over y. The two positions of this
version's port are anonymous so clients can supply a comparison with
their own local role names. Check the order against a case in which
the two awards differ.

The account is a check on the abstraction. The [local rule](../../cases/survivorship/massachusetts.law) states half or whole directly. The [client contract](../../cases/survivorship/split.contract) compares each owner's award under every admitted order of survival, including neither order established. Reversing priority leaves the total and the generic contract intact but fails this comparison.

## Calculation and scope

Let the fund be P, the total of prior claims H, and the sum of ceilings at the current rank W. An individual ceiling is b. The computation has three cases.

- When P ≤ H, this claim receives nothing.
- When P ≥ H + W, the full ceiling is payable.
- Otherwise a positive candidate k below b qualifies exactly when `k × W = (P − H) × b`.

All three monetary types must have compatible units. There is no roster of intermediate balances and no rounding. Each positive award must be representable on the supplied award roster. If a positive share is due but unavailable, `division.missing(x)` holds. Inspect it before treating a missing award as zero. The flag alone does not tell whether a finer unit or an extra candidate would suffice. Choosing which owner receives an indivisible remainder would require an additional rule.

The [contract](exact.contract) checks a single fund no larger than the total claims, positive ceilings, a strict weak order on participants, representability, conservation, caps, priority and proportionality. These are checks on the admitted records. They do not remove records from consideration. A failing check calls for reviewing the input, its precision or the proposed allocation. Neither client models an overpayment policy.

## Run the examples

```sh
law=.lake/build/bin/law
account=cases/survivorship/split.parts
debt=cases/de-appropriation/split.parts
"$law" concepts "$account" "$debt"
"$law" verify "$account"
"$law" verify "$account" cases/survivorship/split.contract
"$law" ask "$account" 'division.share(wife,2500)'

"$law" why "$debt" 'credited(rent,300)'
"$law" ask "$debt" 'division.missing(loan)'
"$law" verify "$debt"
"$law" verify "$debt" cases/de-appropriation/allocation.contract
```

The [worked manifest](../../cases/de-appropriation/split.parts) supplies a payment and extends both numeric rosters. The [scenario template](../../cases/de-appropriation/allocation.parts) leaves that to each case. Flattening with `source` preserves the rules but drops attached library contracts. The [Lean tests](../../Tests/Contracts.lean) also verify those contracts on the bound instances. They compare eight payments against integer division with a remainder and test an excessive payment, cyclic priority and incompatible units.
