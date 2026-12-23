# Which cases should we ask a reviewer to decide?

A finder hands a wallet to Reuven. It belongs to Reuven and Shimon. The low-value presumption holds for Shimon alone. No police report was made. **Did the finder leave the duty unmet?**

In the [existing example](../../examples/parts/lost.parts) three readings say no. They disagree about whether a duty arose and whether the finder did anything that qualifies. Even an accurate answer to the final question can leave the author's interpretation unidentified.

Two experiments use the same book. One varies the questions on a single case. The other varies the cases for a single question. The [catalogues](../../docs/readings.md) give hypotheses for comparison. None of these experiments selects an authoritative reading of the statute.

Try the [four readings](https://formal-law.github.io/hereby/#lost?interview=readings) or [seven alternatives](https://formal-law.github.io/hereby/#lost?interview=challenge) in the bilingual reader. The [review guide](../../views/README.md#test-a-reading) explains the case menu, challenges and saved answers.

## Can three individually consistent readers produce an impossible answer?

Yes. Set `joint` to true in the original [wallet record](../../examples/parts/lost-record.law). Each reviewer accepts a different pair of interpretations. “One” and “all” describe how many owners must receive the item or qualify for the presumption.

| Return test | Presumption test | Duty arose | Qualifying act | Duty unmet |
| --- | --- | --- | --- | --- |
| One | All | Yes | Yes | No |
| All | One | No | No | No |
| All | All | Yes | No | Yes |
| **Separate majorities** | | **Yes** | **No** | **No** |

Every pair of majority answers occurs together in one row. All three contradict the [shared rule](../../library/performance.law) that an unmet duty is a duty without qualifying conduct.

There are two distinct procedures. Voting on the final question alone yields **no**. Voting on the two premises and then applying the rule yields **yes**. This is the [doctrinal paradox](https://personal.lse.ac.uk/list/pdf-files/listpuppereview.pdf) on an executable example. The book itself remains consistent.

```sh
lake build law
j=experiments/judgments
python3 -B "$j/questions.py" panel examples/parts/lost.parts \
  'finder_duty(לוי,ארנק)' 'qualifying_act(לוי,ארנק)' 'finder.unmet(לוי,ארנק)'
```

The experiment checks whether **some panel** can produce an impossible answer vector. It never takes the number of listed readings as votes or probabilities. The search holds the ordinary findings fixed and lets each voter choose an admitted profile. It reports a witness and shrinks its conflicting answers until dropping any one restores compatibility. A missing explanation is relative to the family searched. Here the performance formula also shows why the combination is impossible.

### What if people disagree on the facts?

```sh
python3 -B "$j/questions.py" panel --records examples/decision/pair.parts \
  'vote.passed(East)' 'vote.passed(West)' 'approval()'
python3 -B "$j/questions.py" panel --records books/dispatch.law \
  'deliver(North)' 'deliver(East)' 'deliver(West)'
```

Here each panel member may describe a different admitted record. In the [trust](../../examples/decision/README.md) the majority can report that neither plan passed and that some plan passed. Remove the last question from the vote and the two answers always extend to a possible record. The last question could instead be calculated from the first two. These reviewers are reconstructing the vote. They are separate from the trustees who cast it.

In [dispatch](../../books/dispatch.law) each reviewer identifies one caller. A three-way disagreement yields majority rejection of all three destinations. A single required choice can be lost even when the interface never asks for a separate summary.

## Which hypothetical facts would reveal the reading?

The [two-owner trial](wallet.parts) imports the existing definitions and both interpretation catalogues. Its [record](wallet.law) varies which owner received the wallet from Levi and which owners satisfy the presumption. We allow at most one handover, so there are 3 × 4 = 12 settings. In each, ask only whether Levi left the duty unmet.

Two [controls](controls.law) test whether the review would catch a modeling mistake outside the catalogue.

- **Per person** uses the book's existing diagnostic. For each owner, require either a return to that person or a presumption for that person.
- **Tally** deliberately adds the two counts. A return to Shimon and a presumption for Shimon can count twice while Reuven gets neither.

The [larger roster](third.parts) adds Yehuda as a third owner, with neither entry. All definitions stay fixed. Finally include **panel**, the final-question majority of the three named reviewers above, as a possible procedure.

```sh
python3 -B "$j/questions.py" design "$j/wallet.parts" 'finder.unmet(לוי,ארנק)'
python3 -B "$j/questions.py" design "$j/wallet.parts" 'finder.unmet(לוי,ארנק)' \
  --control 'by_person()' --control 'by_tally()'
python3 -B "$j/wallet.py"
```

| Candidates and cases | Distinct patterns | Fewest fixed questions | Fewest questions with follow-up, worst case |
| --- | ---: | ---: | ---: |
| Four readings on the original wallet with joint title allowed to vary | 2 | 1 | 1 |
| Four readings on the controlled two-owner trial | 4 | 2 | 2 |
| Add the per-person control | 5 | 3 | 3 |
| Add the tally | 6 | 4 | 3 |
| Add the panel procedure | 6 | 4 | 3 |
| All seven candidates, both roster sizes | 7 | 5 | 3 |

**The panel and the counting bug agree on every two-owner case.** With no police notice and two owners, both say unmet exactly when there are fewer than two entries. With three owners, give Shimon both entries. Two reviewers say the duty is either discharged or absent. The tally still falls short of three. The procedures diverge in four of the twelve larger cases. In that larger trial alone the per-person control and the all/all reading coincide, since Yehuda has neither entry. Keep both rosters.

Here is one shortest fixed interview. In A–D there are two owners. E adds Yehuda. Only the stated facts hold.

| Case | Handover | Presumption |
| --- | --- | --- |
| A | Shimon | Nobody |
| B | Nobody | Shimon |
| C | Shimon | Shimon |
| D | Reuven | Shimon |
| E | Shimon | Shimon |

Each column below is a separate question about an unmet duty.

| Candidate (return / presumption) | A | B | C | D | E |
| --- | --- | --- | --- | --- | --- |
| One / one | No | No | No | No | No |
| One / all | No | Yes | No | No | No |
| All / one | Yes | No | No | No | No |
| All / all | Yes | Yes | Yes | Yes | Yes |
| Per person | Yes | Yes | Yes | No | Yes |
| Tally | Yes | Yes | No | No | Yes |
| Panel | Yes | Yes | No | No | No |

An adaptive interview starts with **E**. On no, ask A and B. On yes, ask C. A no on C identifies the tally. Otherwise D separates per person from all/all. Seven possibilities require at least three binary questions in the worst case. The program searches the full case menu to establish the fixed minimum.

For a real review, record the reasons as well as the verdict. The interview assumes stable answers from one of the candidates. An unlisted interpretation could reach the same leaf. Deliberately ask an extra case predicted by the inferred reading before adopting it.

## Proof and test boundary

[Majority.lean](Majority.lean) proves the [median property](https://pure.uva.nl/ws/files/163401714/judgment-aggregation.pdf#page=17) for a nonempty family of Boolean answer functions. On finite lists of questions these three guarantees are equivalent.

1. Every partial answer whose pairs are possible has a common explanation. A question can be paired with itself.
2. Every three-person majority has an explanation.
3. Every set of strict majorities from one fixed finite panel has an explanation, even if tied questions are omitted.

Two strict majorities overlap. Conversely, to explain a long list with compatible pairs, omit each of three questions in turn. By induction each shorter list has a witness. Every question survived at least twice, so a majority of those witnesses explains the original list. The [registry proofs](../realization/Quotas.lean) give a more general quota result using the existing audit definition.

[questions.py](questions.py) reads `law readings --json` or `law ask --full-json`. It joins trees by named finding and profile, checks admission separately and omits settings outside the common domain for interview design. Each additional control must give the same answer across profiles at a fixed admitted case. In `panel` the possible rows are computed separately at each setting. With `--records` a single family includes every admitted setting.

The implementation targets small books with named findings. It rejects other open parameter kinds and combined tables exceeding 65,536 settings. Panel search tries triples of distinct answer vectors. Interview design groups identical candidates, tries fixed subsets in increasing size and minimizes the larger branch recursively for adaptive interviews. This search can be exponential. It charges one unit per binary reply. It does not optimize plausibility, user effort or expected length.

```sh
lake env lean -DautoImplicit=false -DwarningAsError=true experiments/judgments/Majority.lean
python3 -B experiments/judgments/check.py
```

[The checks](check.py) cover all 255 nonempty families of Boolean triples, both wallet rosters, two trust editions, dispatch and overtime. They independently calculate the wallet outcomes and replay each synthesized interview. The Lean results concern abstract answer families. The alignment of the CLI data, searches and application to these books are tested.
