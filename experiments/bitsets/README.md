# Do any records separate these two books?

When the question needs one counterexample, we can stop at the first batch that contains one. Try this from the repository root.

```sh
bash experiments/bitsets/check.sh
bash experiments/bitsets/check.sh examples/parts/survival.parts examples/parts/alternative.parts 'survived(wife,husband)'
```

The second invocation gives a disagreement when the letter is admitted. Use two ordinary books or assemblies in the default notation. The result includes values for all parameters in the comparison. The program replays the witness in both original models and checks both admissibility conditions before printing it. If no common assignment exists it reports an error.

## One bit per assignment

[Compare.lean](Compare.lean) uses the same grounded circuits as the CLI. Each wire receives a natural number whose bits are its truth values in up to 16,384 simultaneous assignments. The first 14 varying parameters select positions in a batch. Additional parameters select batches. Both books see the same assignment to equally named parameters. Provisions stay enabled.

Conjunction and disjunction operate directly on the bitsets. For a signed sum, rewrite a negative contribution as a constant plus a positive contribution on the complemented condition. Each digit of the running total then has its own bitset. Carrying to the next digit keeps the assignment fixed. If the sum is below 2^k and the target is positive and in range, adding 2^k minus the target sets digit k precisely when the target is reached or exceeded.

Only disagreement on a record admitted by both books counts. The search needs space for one batch of the selected wires. The number of batches still grows exponentially. Interrupting the search leaves the question unanswered.

## Checks and limits

- Compare each signed comparison with `Test.accepts`, including negative, repeated, zero and large contributions.
- Check every output and clause application, plus admissibility, against ordinary execution in eight small books.
- Reject a disjoint comparison and ignore a disagreement outside the common domain.
- With 20 open findings, compare unanimity expressed by a count with a universal test across 1,048,576 assignments. Compare each of two single-ballot conditions with an impossible condition. One requires the last assignment and the other requires a mixture of values across the batch boundary.

Agreement uses exhaustive evaluation by the experimental interpreter. There is no Lean proof of its correctness yet. The regular `law distinguish` returns the full condition as well as a witness and retains its enumeration bound. Both paths still use the existing book builder, including the separate bounds on checking assumptions and grounding scoped questions.
