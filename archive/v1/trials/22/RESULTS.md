# Trial 22 · Can a calendar exporter satisfy two clients?

[One VEVENT book](../../examples/calendar/event.book) · [Independent oracle](Check.lean) · [RFC 5545 §3.6.1](https://www.rfc-editor.org/rfc/rfc5545.html#section-3.6.1)

The language and planner were frozen at `5aeff49`. I chose iCalendar as a new application after that freeze and found no earlier model in the repository. I selected a narrow fragment involving presence and exclusion. The same author wrote both the translation and the reference test. This is a transfer exercise with a known source, without independent validation.

For one event, a writer selects a subset of five property names. DTSTAMP and UID are mandatory. The modeled DTSTART requirement depends on whether the containing calendar specifies METHOD. DTEND and DURATION can each appear, but a conforming selection cannot contain both. A separate fictional client profile can require either, both or neither.

| Client requires | No METHOD | METHOD present |
|---|---:|---:|
| Neither end property required | 3 | 6 |
| DTEND | 1 | 2 |
| DURATION | 1 | 2 |
| Both | 0 | 0 |

All 256 individual plans matched the reference predicate. All eight profiles survived translation through expanded Hebrew and back. In the last row the planner isolated three requirements. The client requires DTEND and DURATION. The model forbids DURATION when DTEND is selected. The standard alone admits solutions.

The exclusion is symmetric on compliant sets. Expressing it as a conditional prohibition introduces a direction into the explanation. A primitive exclusion or general constraint over selections could express the symmetry more directly. The duty to include properties uses one writer and one event per book. An exporter handling several events would need to retain the event identity. Sets cannot express duplicate occurrences. Values, recurrence, scheduling methods and other calendar constraints are outside this experiment.

```sh
./lawbook plans examples/calendar/event.book
lake env lean --run trials/22/Check.lean
```

To reproduce the incompatible case, add both lines immediately before the field declaration.

```text
Yes "client requires property" for "exporter", "DTEND"
Yes "client requires property" for "exporter", "DURATION"
```

The first report chose witnesses that met the remainder of the minimal group but omitted mandatory properties outside it. That is sufficient to certify minimality. It also illustrates why a useful explanation should prefer witnesses that satisfy more of the surrounding rules.

After this observation, the report now prefers witnesses with the fewest total failed requirements. It lists any remaining failures outside the group. In this experiment every displayed witness keeps the timestamp, identifier and any required start. The test checks both the selections and the explanations. The solver and its certificate are unchanged.
