# Small books that challenge a formalization

Each example is fictional. Change one detail and predict which answers, grounds or decisions should change. The [checks](check.py) exercise the actual books through the CLI, independently calculate expected results and try five deliberately broken variations in a temporary folder.

```sh
lake build law
python3 -B examples/challenges/check.py
law=.lake/build/bin/law
d=examples/challenges
```

For an interactive copy, run `python3 -B views/audit.py examples/challenges/fund.parts --out .lake/fund.html`. Open the file and select `may_pay`. Change the findings, then compare `due` on the same record. The same command works with each of the books below.

## When must two acts belong to the same person?

[The site inspection](scope.law) varies two visits and two signatures.
`completed(site, examiner)` keeps the person available for later use.
`eligible(site)` asks whether anyone completed both acts. Its explanation
identifies each successful witness. `team_eligible(site)` asks separately
whether someone visited and someone signed. The same local name in two
definitions does not connect them. Exactly two of the sixteen records
separate these policies. Exchange the people and the difference persists.

## What does “or” let the reviewer ask?

[The award book](grounds.law) isolates a drafting choice suggested by the seating example. It holds eligibility fixed. “Supports” means an accepted sufficient reason in this fictional model. Considering a factor does not entail accepting it. The example makes no claim that either factor legally suffices.

| Report | Severity alone | Context alone | Both |
| --- | --- | --- | --- |
| One supplied assessment | Independent | Independent | Independent |
| One disjunctive clause | Alternative | Alternative | Alternative |
| Two independently labelled clauses | Seriousness | Circumstances | Both labels |

The first report can disagree with either of the others. For instance, both reasons can be individually insufficient but persuasive together. The second and third give identical outcomes in all eight records. A positive outcome certifies some basis in the disjunctive model. No outcome certifies severity alone. A reader with the third report's grounds can tell which reasons held.

```sh
$law why $d/grounds.law 'either(A)' --json
$law why $d/grounds.law 'separately(A)' --json
$law ask $d/grounds.law 'certifies_severity(A)'
```

## Which batch should we recall?

[Two batches](recall.law) left the line on different days. Exactly one day's test failed. The display reports the day, but its wiring might be reversed. A self-test reveals the wiring.

```sh
"$law" ask "$d/recall.law" 'always_one()'
"$law" ask "$d/recall.law" 'fixed_choice()'
"$law" plan "$d/recall.law" recall reads_monday
"$law" inquire "$d/recall.law" recall reads_monday alarm
```

Exactly one batch needs a recall in every record. Neither batch works in all records. A Monday display is consistent with a failed Monday test and correct wiring, or a failed Tuesday test and reversed wiring. Read both reports to choose safely. The checker follows the generated decision tree for every combination of day and wiring.

**What could go wrong?** Giving Tuesday its own unconstrained Boolean allows two failed tests or none. The two references to `monday` encode one shared uncertainty. No probability or assumption about the reliability of the display is needed.

## Can a custodian give away a key before receiving it?

[Custody](keys.law) starts with Ada. [The log](signatures.law) includes Ada's instruction to hand over to Bo, Bo's simultaneous instruction to hand over to Cy and a later attempt by Bo. Instructions take effect a tick later. If Ada cancels, she retains the key. Otherwise Bo's second attempt succeeds. The [release rule](dispatch.law) requires a signature by the custodian at that time for that parcel.

```sh
"$law" why "$d/dispatch.parts" 'released(tea)'
"$law" forget "$d/dispatch.parts" released signed.actor
"$law" forget "$d/dispatch.parts" released signed.tick
"$law" forget "$d/dispatch.parts" released signed.parcel
"$law" verify "$d/dispatch.parts"
```

Each deletion loses information. For instance Bo can sign the same parcel at tick 0 or 1. Only the latter can be effective. The tests check the actual signer and time behind every successful tea release across 32 records.

**What could go wrong?** Add a simultaneous second grant from Ada to Cy. The [signature contract](dispatch.contract) alone still passes. The inherited [custody contract](keys.contract) identifies two custodians at tick 1. Its guarantee ends at the last observed tick. To test the consequences of an instruction at tick 2, include tick 3.

**Can a parcel ever be released?** The [optional coverage contract](reachable.contract) asks for at least one admissible release of each parcel. The [blocked scenario](blocked.parts) excludes the only signature for rice. The signature requirement still holds, but the coverage check fails on rice.

```sh
"$law" verify "$d/reachable.parts" --json
"$law" verify "$d/blocked.parts"             # exit 2
"$law" verify "$d/blocked.parts" "$d/dispatch.contract"  # only the signature requirement
```

See [verification coverage](../../docs/types.md#can-the-trigger-occur) for a way to require the same checks on later runs.

## Can a vote fail both tests?

[Emergency repairs](repairs.law) require a quorum of six and a two-thirds majority. Four vote in favor and one against. Should abstentions count in the denominator? Keep the five votes fixed and vary the roll.

| Present | Quorum | Two thirds of votes cast | Two thirds of those present |
| --- | --- | --- | --- |
| 5 | No | Yes | Yes |
| 6 | Yes | Yes | Yes |
| 7 | Yes | Yes | No |

The sixth person creates a quorum. The seventh can reverse the outcome without casting a vote.

```sh
"$law" ask "$d/roll.parts" 'authorized()' --all strict
"$law" ask "$d/roll.parts" 'both_failed()'
"$law" ask "$d/repairs.law" 'both_failed()'
"$law" publish "$d/roll.parts" he @ --style compact
```

[One unknown turnout](roll.law) gives exactly one row of the table. Both objections together are impossible. The base book also admits a missing roll. With no roll, quorum awaits an attendance determination. The stricter fraction also awaits an answer. These are distinct provider answers. They can both be negative because the base book gives them no common numerical constraint. That record illustrates what is lost by asking for two judgments in place of one underlying fact. The roll is required evidence of quorum even if the votes alone could imply attendance.

## Was it one incident or two?

[Stock and flooring](damage.law) suffer damage of four and three crowns. Floor coverage is disputed. The [policy](flood.law) caps the award at five **per incident**. If both losses are covered, one burst pipe gives five, while a pipe failure and a separate storm give seven. If the floor is excluded, either account gives four.

```sh
"$law" forget "$d/flood.parts" due arose.incident
"$law" value "$d/flood.parts" 'sum i:Incident,a:Award (payment(i,a))' --into Total
"$law" verify "$d/flood.parts"
```

Dropping the incident column preserves the losses and destroys the answer. Changing the order of addition and capping does the same. The [contract](flood.contract) compares each award to the underlying insured losses, then reconciles the total. The checks also remove seven from the roster of possible totals. A missing result fails verification even though each individual payment is representable.

## Can the clerk pay what the fund owes?

[Combine the vote and the policy](fund.parts) for one repair claim. The clerk may pay up to five crowns independently. Larger payments require approval of this claim at this meeting.

```sh
"$law" ask "$d/fund.parts" 'may_pay(5)'
"$law" ask "$d/fund.parts" 'may_pay(7)'
"$law" ask "$d/fund.parts" 'may_pay(7)' --without 'Emergency repair'
"$law" ask "$d/fund.parts" 'due(7)' --without 'Emergency repair'
```

The small payment never needs the roll. Withdrawing the approval rule blocks the large payment and leaves the debt untouched. The [link](fund.law) assumes the meeting considers the only claim. Before introducing a second claim, bind the vote to the claim. Otherwise one approval can authorize both.
