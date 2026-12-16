# Review of trial 06 · A result can lose a party

Two fresh reviewers independently challenged opposite sides of [the register](../../Law/Register.lean). Both counterexamples were reproduced on synthetic extensions of the trial 06 fixtures. The claims here concern the translations. They say nothing about how a court would decide the extended facts.

## Can a second program use only the public result?

Take two requests in the same action about the same matter. One is directed to D and the other to X. Exactly one person returns the qualifying response. Switch the signature and service between them. Both variants publish the same tuple, (A, delivery, first), under the same named rule. Yet the party covered by the restriction on use in B changes.

The combined program got this distinction right by reading the variable assignment of the rule that produced the answer. A separate consumer of the printed result alone could not reconstruct it. The [new producer](default.rules) includes every trigger role and then the dated event in the result. [The consumer](../../Law/Handoff.lean) uses ordinary result tuples. It no longer needs the producer's local assignment. The test changes provider labels without changing the report.

## Can a second rule combine the wrong records?

This time keep the respondent D fixed and change the requester. In [the two-request file](competing.fields), P received a timely reply. X did not. The court is persuaded of the specified prejudice for X alone.

| Requester | Default | Prejudice condition for change satisfied | Both |
|---|---|---|---|
| P | No | Yes | No |
| X | Yes | No | No |

The [earlier window](../06/default.window) projected the default onto action, matter and respondent. The motion rule combined X's default with P's absence of prejudice. It found support where there was no joint witness. Removing the positive request guard in a second example makes even a single request unsafe. The consumer can bind a requester who never made one.

**The general criterion.** Let A be the trigger keys, Q the keys the consumer might test, and π the shorter representation. To preserve membership for every possible selection of defaults, whenever a key in A and one in Q have the same projection, the two must be equal. If this fails, select just the colliding trigger as the sole default. This also breaks a negative use. [Lean proves both directions](../../Law/Handoff.lean) without assuming that every candidate is an actual trigger.

The [new US window](default.window) asks for separation. The [fee window](qualification.window) deliberately groups by authority and request. In the [synthetic multiple-notice test](Test.lean), any unpaid trigger suffices. That grouping is an experimental policy. The [two fixtures](qualification.rules) are outside the original first score.

```sh
./cli/run register trials/06b/{default.rules,competing.fields,default.window} 30 30
./cli/run register trials/06b/qualification.rules trials/06/qualification.fields trials/06b/qualification.window 111 111
```

The command still reads old files. It refuses collisions and unguarded reintroduction of omitted trigger roles on that compatibility path. The original evaluator remains available to reproduce both failures. [Test output](check.txt).

Keeping the whole declared key cannot recover an omitted occurrence ID. An order recorded only against an action and a matter still cannot withdraw just one of two admissions about that matter. The theorem characterizes the key comparison, not fidelity of a chosen legal vocabulary.
