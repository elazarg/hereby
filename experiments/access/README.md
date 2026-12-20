# Can both applicants obtain a copy?

Ana and Bo have the same right to a copy of their lease. The file is at the east or west desk. Each person books one day **before** learning the location, then chooses a desk using just their own notice. Neither can send a proxy, try twice or use the other's information.

A copy costs one crown. Waiting until day 1 costs another. Ana has two crowns and Bo has one. Under the ordinary procedure a notice arrives on day 1, the last permissible day. Bo could succeed today by guessing the right desk. Ana can guarantee success by booking day 1 and following her notice.

The [rules](copies.law) and [record](counter.law) are fictional. Compare three questions about the same goal of timely, affordable, permitted and effective personal presentation.

| Applicant and procedure | Some way in each record | If booking could use hindsight | Can secure a copy |
| --- | --- | --- | --- |
| Ana, ordinary | Yes | Yes | Yes |
| Bo, ordinary | Yes | No | No |
| Ana or Bo, deadline moved to day 0 (`cutoff`) | Yes | No | No |
| Ana, alternating desks (`rota`) | Yes | Yes | No |
| Bo, alternating desks | No | No | No |
| Ana or Bo, all four changes (`reform`) | Yes | Yes | Yes |

On the rota, the east desk opens only on day 0 and the west desk only on day 1. A notice is available immediately **after booking**. Even Ana with enough money cannot reserve the right day reliably. Choosing a date separately in each record would hide this obstacle. If the file is in the west, Bo cannot afford the only opening even with perfect information.

Run from the repository root after `lake build law`.

```sh
law=.lake/build/bin/law
book=experiments/access/copies.parts
"$law" ask "$book" 'access.safe(Ana,lease,ordinary,1,east)'
"$law" ask "$book" 'access.secure(Bo,lease,ordinary)'
"$law" ask "$book" 'gap(Bo,lease,ordinary)'
"$law" ask "$book" 'access.late_booking(Ana,lease,rota)'
"$law" ask "$book" 'access.secure(Ana,lease,rota)'
"$law" ask "$book" 'access.secure(Bo,lease,reform)' \
  --vary 'Early advice' --vary 'Fee waiver' --vary 'Either desk allowed' --vary 'Staff forward'
```

**Three minimal repairs** emerge from the last condition. Give Bo the information on day 0, waive the fee so Bo can wait, or allow presentation at either desk **and** have staff forward the request. Permission alone leaves the risk of a fruitless trip. Forwarding alone could get the copy by a forbidden route. The rule for `issues` describes what staff would do if approached. `successful` also checks authority, cost, time and entitlement. `gap` requires entitlement, so removing a right can make a gap disappear without delivering anything.

## Reuse and checks

The experimental [appointment template](appointment.law) takes a slot, a final action, a predicate for success and a binary report with a separate availability flag. At a fixed slot, an action is safe if it succeeds in every admitted record giving the same reply. A slot is usable if every possible reply has a safe action. Secure access requires one usable slot chosen in advance. The comparison holds the applicant, file, procedure and provision settings fixed.

The [copies contract](copies.contract) requires entitlement to be settled across those records. Otherwise, a record in which the applicant had no right could block access even in the eligible records. Run `law verify` before relying on a gap. The template masks any positive bit on an unavailable report and its own contract rejects a provider that sets such a bit.

`late_booking` is a diagnostic. It allows a different slot for each record but still tests the final act against **all** records giving the same reply at that slot. The chosen date conveys no extra clue. A scheduler who could communicate private information by assigning different dates would need a different model.

The [filing adapter](filing.parts) binds the same template to [Jo's existing book](../../books/filing.law). There is one possible decision day and exactly one released claim. With the report Jo can file for the other holder. Without it each record still admits a compliant affordable filing, yet no single bundle works in both.

```sh
book=experiments/access/filing.parts
"$law" plan "$book" feasible visible
"$law" plan "$book" feasible
"$law" ask "$book" 'access.secure()' --vary 'Report available'
python3 -B experiments/access/check.py
```

[The checks](check.py) verify both books' contracts, compare Jo's access with the inquiry planner and independently try every booking and every response function over silence, east and west. The 128 comparisons cover two people, four procedures and all 16 switch settings. Only the reform is meant to change. Further checks vary funds, personal notice and entitlement and reject a missing budget, unsettled eligibility and a hidden positive bit.

The guarantee covers the stated finite possibilities. It predicts neither actual take-up nor the cost of discovering the procedure. The appointment model assumes no private information before booking, a reliable report when present, one decision after booking and no competition for slots. A queue, a choice to gather evidence or sharing notices would require a different model.
