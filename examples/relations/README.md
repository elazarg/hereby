# Participation, delivery, possession and time

Run `examples/relations/check.sh` after building Law. The script checks the imported contracts with all inputs open, repeats them on specific records and checks the clients' conclusions. Both symbolic backends run the same finite domains. Use `--reference` for the [role keys](../../library/authoring/README.md), attribution and the finite returns example.

## Who acted and whose duty was met?

Ada files a licence application in Bo's name. Each owes a filing. Did
Ada meet her own duty? Did Bo meet his? The [register](attribution/register.law)
leaves two things open. Ada might file a second time, this time for
herself. Bo might have authorized her to file the licence application.
Authority over his separate appeal is settled.

| Ada files again | Bo authorized this filing | Ada filed | Ada's duty met | Bo's duty met |
| --- | --- | --- | --- | --- |
| No | No | Yes | No | No |
| No | Yes | Yes | No | Yes |
| Yes | No | Yes | Yes | No |
| Yes | Yes | Yes | Yes | Yes |

```sh
law=.lake/build/bin/law
d=examples/relations/attribution
"$law" contrast "$d/filing.parts" 'credit.personal(Ada,licence)' 'duty.met(Ada,licence)' 'duty.met(Bo,licence)'
"$law" concepts "$d/filing.parts" "$d/return.parts"
"$law" verify "$d/filing.parts" "$d/filing.contract"
"$law" contrast "$d/return.parts" 'owner_received(מפתח,שמעון)' 'finder_returned_to(מפתח,שמעון)' 'credit.attributed(ראובן,מפתח)'
```

[Attribution](../../library/relations/attribution.law) keeps the act and
policy joined on actor, matter and detail. The [filing book](attribution/filing.law)
uses the attempt as the detail. This stops the first filing combining
with instructions for the retry. It uses the resulting credit to assess
the duty. A party may get credit without owing a duty, as Bo does on
the appeal.

The [second book](attribution/return.parts) extends a lost property
example with a **hypothetical** question. Would the finder get credit
if an appointed person returned the key? The detail here is the recipient.
The appointment has to cover this sender, item, recipient and finder.
The source book still asks who personally returned the key. The added
policy makes no claim about what its author meant.

The [open model](attribution/open.law) leaves all 24 input cells open.
The [check](attribution/check.py) swaps the applicant and filer in a
copy of the [bindings](attribution/open.parts). The types and the
library's own contract still pass. The [client contract](attribution/open.contract)
produces a counterexample because it checks the direction of credit
against the local record. This is why a shared concept needs a local test.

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
