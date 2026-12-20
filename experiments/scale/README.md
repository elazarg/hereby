# Finding a record without listing the records

This is a research client of Law. Run from the repository root with the pinned toolchain. The first command runs the checks. The others search a single tuple in a default-notation book or assembly.

```sh
bash experiments/scale/check.sh
bash experiments/scale/check.sh experiments/scale/handover.parts 'sender_matters()'
bash experiments/scale/check.sh experiments/scale/board.law 'separate()'
bash experiments/scale/check.sh experiments/scale/board.law 'impossible()'
```

Read the two rows as “is there an admitted record making this true?” and “is there one making this false?” Each successful search prints one complete assignment to the focused parameters. An assignment is an example. A proposed value for an awaiting fact says nothing about what actually happened. The order and choice of witness can vary.

## What ran

[Search.lean](Search.lean) reads the same book, calls the existing builder and focuses the scheduled writes. It gives each varying parameter one input to an AND-inverter graph. Each write reads the previous values of its operands. Negative weights become an offset and a positive contribution selected by the opposite bit. Binary adders use enough bits for the sum of absolute weights. Each search conjoins admissibility with one polarity of the requested port.

Lean converts the graph to clauses. The toolchain's CaDiCaL gets ten seconds of solver time per call. A positive result must satisfy the clauses and replay in the original model, including admission. A negative result must carry an LRAT proof accepted against the actual clauses. The tests also present that proof to the checker with a satisfiable empty formula. Any inconclusive exit or failed check aborts. The limit on the solver does not bound grounding, memory, proof size or checking time.

The theorem `Search.checked` connects certificate acceptance to graph unsatisfiability. The experimental translation **from Law to the graph** has differential tests only. The executable runs the checker and discards the temporary proof. It does not produce a theorem about the book.

## Reproduction targets

On the pinned toolchain these are structural sizes for one polarity. Writes count the selected schedule, graph declarations include constants and parameters, and clauses count the solver input. Shared gates and unreachable declarations make the last two columns differ.

| Question | Free bits | Writes | Graph declarations | Clauses | Result |
| --- | ---: | ---: | ---: | ---: | --- |
| [Third-party handover](handover.parts) | 45 | 244 | 93 | 88 | Both outcomes replay |
| [Board](board.law), no objection succeeds while unanimous support from the five fails | 20 | 28 | 194 | 387 | Replayed |
| Board, reverse disagreement | 20 | 28 | 194 | 387 | Ruled out on the graph |
| Exactly one signer, filing exists | 100 | 201 | 2,228 | 4,762 | Replayed, opposite ruled out on the graph |

- The [handover test](handover.law) imports the existing lost-property rules. A separate pair of records differs in who handed the watch to Reuven. The test compares every row of `owner_received` and checks that `finder_returned_to` differs.
- The board has 15 support bits and five objection bits. Five pairwise exclusions constrain ten bits. Adding the redundant general exclusion makes today's builder inspect all 20. Adding an outer `across some record` to the original question hits a different limit while linking. The experiment searches the body directly.
- The 100-signature test first confirms that the open book fails admission. It builds a valid settled sample with one signer, asks the editor for its adjustable model and explicitly varies the 100 signature cells together. This tests the real constraint and the filing rule after linking. The ordinary book builder still has its admission limit.
- On 11 configurations of smaller books the test checks both polarities of 28 outputs and clause applications. It compares graph evaluation on **every** setting with `Model.run`, then compares existence with `Model.answer` and `Model.why` on the admitted domain. These include shared evidence, provider answers, matching reports, a varied clause and a repeal. Separate tests cover all five signed comparisons, including repeated inputs, zero and weights beyond 64 bits.

The last three lines measure the cost of expanding alternatives before search. See the [design and proposed stages](../../docs/scale.md) for what would have to change to support wider books in normal use.
