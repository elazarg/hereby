# Payment priority and shares

## Scope

[Section 366](SOURCE.md) is read here for one payment against debts to one creditor. The first question is which debts rank first. The [worked allocation](split.parts) computes amounts with [shared arithmetic](../../library/quantity/README.md). It considers positive balances on due debts without a designation.

## Evidence

The record supplies the designation, due debts and pairwise comparisons. It must describe a coherent ranking. Missing directions on both sides mean a tie on that criterion. The base priority rules take coherence as given. Run `verify cases/de-appropriation/split.parts` to check the order and its ties on participants. The separate client contract checks uniqueness and conservation only. A designation bypasses the ranking. For allocation the record gives one payment and at most one positive balance per debt. Unlisted debts have no balance in that calculation.

## Checks

In [the payment records](payment.cases), compare “Equal ranks split the payment by balances” with “Keeping only the original balances loses both shares and fails conservation”. The same payment and balances need results of 300 and 200. The [contract](allocation.contract) detects their loss. In the sparse case, `division.missing(rent)` and `division.missing(tax)` hold. No share is due for the loan, so `division.positive(loan)` and `division.missing(loan)` are both false. Use the checks on `division` for the statutory allocation without designation. A designation blocks the `credited` grounds even when a hypothetical distribution can be calculated. The book leaves rounding of fractional shares open.

## Precision

The allocation example uses whole euros. It pays a higher rank before dividing the remainder in exact proportion within the next rank. It records positive credits only. No rounding stage or recipient for a residual unit has been specified. In “Half a unit per debt needs a precision or rounding decision”, both one-unit credits fail and the independent conservation check rejects the allocation. A finer unit can represent halves here. Other fractions may still need an explicit remainder policy.
