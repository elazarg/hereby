# Trial 16 · Can a reader edit the rule itself?

[Read the executable Hebrew text of §5](../../examples/il/gift/withdrawal.ruleset#L24-L61) · [Read the original enactment](https://fs.knesset.gov.il/6/law/6_lsr_210199.pdf)

A giver plans to withdraw from a written promise. Does the rule permit it? Has the giver acted? These questions can have different answers. The earlier [eight-section model](../../examples/il/gift/gift.ruleset) expresses withdrawal through a named predicate. The focused model uses the new action syntax. It keeps planning and exercise as separate case facts. The final question about a plan is a diagnostic added by the author.

## Run or edit

```sh
d=examples/il/gift
./lawbook run "$d/withdrawal.ruleset" "$d/withdrawal.evidence"
./lawbook expand "$d/withdrawal.ruleset" "$d/withdrawal.evidence"
./lawbook articles "$d/gift.ruleset" "$d/violin.evidence" > /tmp/gift.book
./lawbook run /tmp/gift.book
python3 -B trials/16/reader.py > /tmp/gift.html
```

The article form is a program. Each heading names a conclusion. Brackets on a heading name its arguments. Brackets after a clause label name local existential witnesses. Each clause supplies an alternative way to reach the heading. Within a clause, every condition must pass with the same bindings. Each `unless` excludes one condition. It has no effect on other clauses. Quotation marks remain wherever the reader would otherwise recover different boundaries.

In the second reading, replace the target of the recipient's conduct with another person. Leave the judgment about Yael intact. The special permission no longer follows. Change the date of delivery in the last reading from yesterday to tomorrow. The delivery no longer counts as prior performance.

## Meaning and limits

[Actions](../../Law/Actions.lean) distinguish the actor, verb, optional target, matter and optional time. Status is part of the relation key. Changing a target changes the binding. Changing the status changes which relation is queried. There is no inference from intention to permission, from permission to performance, or from lack of permission to prohibition. A rule can detect simultaneous permission and prohibition without selecting a winner. `must` and `must not` do not automatically enforce compliance.

The phrase `had already performed … at … before …` requires an actual event and a strict comparison. Endpoints at the same clock value tie. A prior event alone says nothing about persistence. The reference time must be bound to the same matter. To ask whether no earlier event occurred, derive a positive helper with an event witness and exclude that helper under appropriate completeness assumptions. Negating a single candidate event would answer a different question.

The focused §5 example assumes the statute applies, one giver and recipient per promise, a single relevant incident per affected person and complete findings. The written, still-outstanding promise is an explicit modeling assumption. The scenario asks about the instant just before the decision. Performance at that same clock value is excluded by convention. The query records a reported withdrawal separately from the circumstances supporting permission. It does not decide the legal validity or consequences of that act. Whether reliance occurred, conduct was disgraceful or the circumstances justified withdrawal remains a judgment supplied in evidence.

## Checks

[Controls](Controls.lean) re-read four documents in six forms each, comparing the recovered source and trace in both languages. They cover the full Gift Law, the focused example and two small status tests, including an action name containing grammar words. The controls also swap actor and target, separate two matters, vary time and exercise, and check conflicting explicit rules. These are designed regression cases. They do not measure human comprehension or constitute a new blind trial.

The article printer returns the same `Surface.Printed` type as the other forms. Construction checks recovery. The existing injectivity theorem therefore covers successful article projections. This guarantees structural recovery for the same language edition. It cannot establish legal fidelity or the meaning of user-supplied vocabulary.
