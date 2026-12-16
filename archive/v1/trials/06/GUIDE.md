# Try a refusal, a delay or a missing entry

From the project root with Lean 4.36.0, Lake, Bash and Python 3, run

```sh
d=trials/06
python3 "$d/explorer.py" > law-06.html
```

Open the file locally. The [exporter](Export.lean) computes the available paths and register assessments in Lean. A [separate checker](explorer.py) reconstructs replies, permissions, costs and the expected effects before packaging this [offline page](explorer.template.html). No data is submitted.

Try **refused**, undo it, then choose **no reply**. In the witnesses panel try A answering no, then switch to a requirement for C's own answer. In the US panel try day 30 with coverage one day short, first with no reply and then with a denial. In the UK panel try paying on the last day and clearing the other conditions for a duty.

## Follow a procedure

```sh
d=trials/06
desk=(trials/04/desk.rules trials/05/desk.fields "$d/referral.steps")
./cli/run process check "${desk[@]}"
./cli/run process review "${desk[@]}"
./cli/run process review "${desk[@]}" holder refused
./cli/run process review "${desk[@]}" holder refused register yes
./cli/run process review "${desk[@]}" holder "no reply"
./cli/run process --sorts review trials/05/revised.rules trials/05/will.fields "$d/direct.steps" C declined A no
./cli/run process --sorts review trials/05/revised.rules trials/05/will.fields "$d/indirect.steps" A no
```

The [command](../../cli/Process.lean) takes rules, fields, a procedure and zero or more pairs of step name and reply. It rejects an unavailable step, a second use, or a reply inconsistent with the remaining evidence. It displays all compatible records for inspection. The reviewer in the model does not get to see which one is actual.

Start from [the referral file](referral.steps). The [reader](../../Law/Protocol.lean) checks a target, steps and optional exits in that order. It checks exact recovery of the printed procedure and proves injectivity on admitted documents. The rules, record, role policy and interpretation of names are still separate inputs.

- `Determine` takes `presence`, `tuples` or `grounds` for one result. These compare existence, the set of result tuples, or that set with rule labels.
- `Ask` queries membership of one candidate in one field. Only truthful yes and no are possible, plus each listed non-answer. `Await` has only the named events. A non-answer conveys no factual information in this model.
- Every condition in a block must hold. `after` and `unless` inspect the history. `once established` checks membership or exclusion across every compatible record. A dependency cycle can leave steps blocked. The language makes no guarantee of reachability.
- An exit licenses closure for this review. The planner can also stop when the target is settled. Costs count each attempt equally, including waiting for an external event. They carry no assumption about actual duration or probability. The command limits search to 32 records, five steps and four replies per step.

The witness policies use fictional controls on access to the [previous trial's evidence](../05/will.fields). The admission and cashier procedures are early, incomplete translations. Reproduce the conflict in the [first score](FIRST_SCORE.md) with

```sh
d=trials/06
./cli/run decide trace "$d/admission.rules" "$d/admission.fields"
./cli/run process review "$d"/admission.{rules,fields,steps} "response period" "expired without qualifying reply"
```

## Test a period of silence

The [register command](../../cli/Register.lean) reads a separate four-line window plus ordinary relational rules and fields. The last arguments are the observation time and the last position with guaranteed coverage. Each is a natural number interpreted **at the close** of that position. A coverage of zero means only position zero is covered. All qualifying events in these fixtures have positive positions.

```sh
d=trials/06
us=("$d/default.rules" "$d/empty.fields" "$d/default.window")
./cli/run register "${us[@]}" 29 29
./cli/run register "${us[@]}" 30 29
./cli/run register "${us[@]}" 31 30
./cli/run register "$d/default.rules" "$d/response.fields" "$d/default.window" 30 29
./cli/run register "$d"/qualification.{rules,fields,window} 21 21
./cli/run register "$d"/qualification.{rules,fields,window} 111 90
./cli/run register "$d"/qualification.{rules,fields,window} 112 111
```

Read the [US window](default.window), [rules](default.rules), [empty](empty.fields) and [populated](response.fields) registers together. For the UK experiment see the [window](qualification.window), [rules](qualification.rules) and [records](qualification.fields). These use the [source assumptions](CHECKLIST.md) and ignore calendar arithmetic. The US producer requires response after service on this ordered scale. Use different positions for events ordered within a day.

[The implementation](../../Law/Register.lean) checks that every producer of the watched event positively requires the trigger with the declared roles. It groups by **all** arguments of the trigger, takes times from matching bindings, and looks only within the specified period through the observation time. The same coverage assertion is supplied for all keys in the file. Each key must actually have that coverage. `Complete` in the record enumerates stored facts, whereas coverage describes how well that register reflects events outside the file. The author still has to ensure the reply is linked to the right request.

The derived predicate is reserved. An assertion of it, a cycle through an event producer, or coverage in the future is rejected. Only rules consulting the derived predicate run in the second stage. A coverage gap that matters to any key withholds that stage for the whole alternative. This is conservative. Other findings, including court decisions, must already be accurate at the time of review. The interpreter has no general historical database.

## Replay

Run `bash check.sh` for all six trials. Trial 06 verifies the [freeze](frozen.sha256), [draw](draw.py), [interpretations](checklist.sha256), [first clients](first.sha256), development and transfer runs, post-score experiments, both commands and the explorer data. The [results](RESULTS.md) separate the evidence for each change.
