# Participation, delivery and transitions

Run `examples/relations/check.sh` after building Law. The script checks the imported contracts with all inputs open, repeats them on a concrete closed record and checks the client's conclusions. Both symbolic backends run the same finite domains.

* Bind one instance of [requirements.all](../../library/relations/requirements.lib) per mode of action. An approval on the second matter cannot fill a gap on the first. An empty roster has neither applicability nor satisfaction. A client allowing an empty roster can ask for absence of outstanding requirements. Supply a complete roster or preserve uncertainty about membership.
* [delivery.directed](../../library/relations/delivery.lib) keeps each dispatch distinct. Use a fresh attempt for a resend. A receipt during a later attempt cannot complete an earlier one. Use the event-specific outputs for deadlines. The client decides what counts as receipt, whether knowledge matters and what legal effect follows. If the record allows several addressees on one event, each needs its own receipt.
* [time.transition](../../library/time/transition.lib) places the cutoff instant on the new side. Use the same numeric unit for both inputs. If either known roster is empty or ambiguous, both sides are false. Ask for identification before interpreting a negative. Missing open facts can still leave a question undecided.

The examples use distinct matters as subjects. For independently timed components of a matter, bind a more specific subject such as an accrual or a payment.
