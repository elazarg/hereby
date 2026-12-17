# Which majority?

All four books import [the same strict majority](../../library/decision/majority.lib). A voter counts once per proposal. Each client supplies the electorate and the affirmative votes. The rule doubles the count of eligible supporters and compares it with the whole electorate. The [contract](../../library/decision/majority.contract) independently compares the two groups, eligible supporters and all remaining eligible voters. It checks both directions in every admitted record.

Run these commands from the repository root after `lake build`.

```sh
law=.lake/build/bin/law
d=examples/decision
"$law" concepts "$d/council.parts" "$d/trustees.parts"
"$law" distinguish "$d/council.parts" "$d/participants.parts" 'vote.passed(park)'
"$law" publish "$d/participants.parts" he @
"$law" verify "$d/trustees.parts"
"$law" verify "$d/trustees.parts" "$d/exclusive.contract"
python3 -B "$d/check.py"
```

`concepts` shows how each client binds the two types and two predicates. In the council the electorate is a rule. In the trust it is recorded panel membership. The replay checks the library contract for each binding, compares outcomes in every admissible record and reads the published English and Hebrew laws back into the same source.

## The council

Ada votes for the park. Cy abstains. Bo either abstains or objects. The two books read the same ballots. Only the definition of the electorate changes.

| Motion | All entitled members | Participants only |
| --- | --- | --- |
| Park | Never | Exactly when Bo abstains (`¬?objection`) |
| School | Never | Never |
| Empty electorate | Never | Never |
| Bridge | Always | Always |

The school vote is tied after excluding Bo’s recused vote. No one is eligible for the empty vote. The bridge wins two to one.

## The trust

Each trustee can sign at most one of two plans. With a common panel of three, any two majorities share a signer. The [trust’s extra contract](exclusive.contract) therefore holds. With [separate panels](panels.law), Ada can authorize East while Bo and Cy authorize West. Both votes still satisfy the library contract.

```sh
"$law" ask "$d/panels.parts" 'double_authorization()'
"$law" verify "$d/panels.parts" "$d/exclusive.contract"
```

The first command gives `?adaEast ∧ ?boWest ∧ ?cyWest`. The second intentionally returns a counterexample and exit status 2.
