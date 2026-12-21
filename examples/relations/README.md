# Participation, delivery, possession and time

Run `examples/relations/check.sh` after building Law. The script checks the imported contracts with all inputs open, repeats them on specific records and checks the clients' conclusions. Both symbolic backends run the same finite domains. Use `--reference` for just the [role keys](../../library/authoring/README.md) and finite returns example.

## Returning borrowed equipment

The [desk](returns/desk.law) requires return by the next sitting after day 4. A camera and a lens have separate loan identities. The initial calendar lists days 3 and 12. The desk may sit on day 8 too. Bo returns the camera to Cy on day 12. There is a disputed receipt for a return from Ana to Bo on day 8.

```sh
law=.lake/build/bin/law
book=examples/relations/returns/desk.parts
"$law" ask "$book" 'punctual(camera)'
"$law" verify "$book"
"$law" verify "$book" examples/relations/returns/desk.contract
```

The answer is `¬?extra ∨ ?receipt`. Without the extra sitting the day 12 return is timely. With it the day 8 receipt matters. The [bindings](returns/model.parts) keep three questions distinct.

* **Which sitting?** [order.neighbours](../../library/time/neighbours.law) orders selected points by numeric value. The argument order is candidate, anchor. An anchor can itself be selected. It never counts as its own neighbour. Empty selections have no extrema. With calendar dates, supply every relevant candidate, including intervening dates. The computation cannot detect an omitted day outside its roster or convert a date to elapsed time.
* **Whose act?** [conduct.directed](../../library/relations/conduct.law) matches the actor and recipient as a pair on one subject. Ana can return the camera to Bo and Bo to Cy. Ana's return to Cy counts only for the lens. `matched(s,t)` looks at time `t`, and `by(s,t)` includes earlier acts. A client can ask this twice, at maturity and at review. A late act can change the second answer alone. Cases requiring independent dispatch and receipt evidence can use [delivery.directed](../../library/relations/delivery.law) to establish the act.
* **Who held what?** [possession.snapshot](../../library/relations/possession.law) checks the selected holder, item and time together. A missing or nonunique key makes `identified` false and supports neither finding. Check identification before interpreting a negative. Give each holder or observation its own review when there are several. Holding with entitlement can be true without title. Title alone cannot establish that a person held as owner. Any connection between observations at different times belongs in the client.

To see why both participant fields matter, compare the pairs of records
that become indistinguishable when either one is hidden.

```sh
book=examples/relations/returns/open.parts
.lake/build/bin/law --backend diagram forget "$book" handover.matched returned.actor
.lake/build/bin/law --backend diagram forget "$book" handover.matched returned.recipient
```

The [client contract](returns/desk.contract) covers all eight settings of the three disputed facts. The [open book](returns/open.law) uses two members of each sort, keeping the diagrams small while allowing role reversal, a competing match and an empty selection. These contracts check the computations on their supplied domains. The client decides what counts as a sitting, a qualifying act, evidence of title and a sufficient record.

## Participation, dispatch and change of rule

* Bind one instance of [requirements.all](../../library/relations/requirements.lib) per mode of action. An approval on the second matter cannot fill a gap on the first. An empty roster has neither applicability nor satisfaction. A client allowing an empty roster can ask for absence of outstanding requirements. Supply a complete roster or preserve uncertainty about membership.
* [delivery.directed](../../library/relations/delivery.lib) keeps each dispatch distinct. Use a fresh attempt for a resend. A receipt during a later attempt cannot complete an earlier one. Use the event-specific outputs for deadlines. The client decides what counts as receipt, whether knowledge matters and what legal effect follows. If the record allows several addressees on one event, each needs its own receipt.
* [time.transition](../../library/time/transition.lib) places the cutoff instant on the new side. Use the same numeric unit for both inputs. If either known roster is empty or ambiguous, both sides are false. Ask for identification before interpreting a negative. Missing open facts can still leave a question undecided.

The examples use distinct matters as subjects. For independently timed components of a matter, bind a more specific subject such as an accrual or a payment.
