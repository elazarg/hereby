# Trial 12 · Which roles stay the same?

**Keep the short clauses and the expanded review copy.** The best simplification was to let each result say exactly which roles a later clause may keep. This makes an amendment about *who has to stay the same* visible in one place. A second change, removing repeated argument lists, saved space but has weaker evidence in its favor.

[Run the example](GUIDE.md) · [Read the challenge](CHECKLIST.md) · [Inspect the answer key](KEY.md) · [See the original predictions](READING.md)

## A new case after the language was frozen

The [protocol](PROTOCOL.md) specified the comparisons before the new case was opened. A fresh agent supplied a fictional radio station rule and a separate key. The generator knew the intended shape of the problem, including multiple accounts and an amendment. The key was held back until the rules, evidence, predictions and full first output had been saved. This is a targeted test with agents on one platform. It gives limited evidence about independent drafting and none about actual law or human comprehension.

The station has to choose whether to schedule opening music. A listener can vouch for a clip with the support of another editor. The original requires one listener for one clip across all accounts. The amendment requires one clip across all accounts and lets the listener vary. The editor can change either way.

| Case | Original qualifying choices | Amended qualifying choices | What it tests |
|---|---|---|---|
| 1 | Bell with Ada | Bell | Ada can be a co-editor. A different person can support her in each account. |
| 2 | None | Bell | Every pair of accounts agrees on a listener. No listener works in all three. |
| 3 | None | Bell and Rain | The same two listeners and two clips occur throughout. The pairings change. |
| 4 | None | None | Ada works throughout, on different clips. |
| 5 | None | None | In one account the only listener is that clip's only editor. |

The [first score](FIRST_SCORE.md) matches every supporting triple and readiness value in 11 accounts, and every qualifying choice and decision on five cases, under each version. The amendment changes 2 and 3. The two presentations recover identical traces. [Four deliberate mistakes](first.txt) each changed a decision. Prohibiting co-editors and requiring the same supporting editor both lose case 1, for different reasons. Only the former loses a local ground.

A useful short test of the semantics is to read these three formulae aloud. Let V(r,c,l) mean that in reading r listener l can vouch for clip c. The existence of a different editor has already been checked inside V.

| Requirement | Formula | Cases that pass |
|---|---|---|
| One persistent pair | ∃c ∃l ∀r V(r,c,l) | 1 |
| One persistent clip | ∃c ∀r ∃l V(r,c,l) | 1, 2, 3 |
| Each account ready | ∀r ∃c ∃l V(r,c,l) | 1, 2, 3, 4 |

Each change is achieved by calling a result with fewer retained roles. The [rule text](radio.ruleset) names the editor in the vouching clause and the listener in the backing clause. Those witnesses remain inspectable even after they cease to be part of a result.

## Development comparisons

The market and watch supplied the design examples. The following [measurements](size.txt) count nonblank lines in the rules, excluding evidence. The expanded form repeats the actual roles on every call. The previous form also used separate declarations, explicit imports and some aliases. The decrease therefore reflects several changes together.

| Case | Form | Lines | Characters | Longest line | Quoted role mentions |
|---|---|---:|---:|---:|---:|
| Market | Earlier | 99 | 4,101 | 74 | 108 |
| Market | Short | 47 | 2,195 | 89 | 47 |
| Market | Expanded | 59 | 2,799 | 96 | 82 |
| Watch | Earlier | 90 | 3,524 | 82 | 137 |
| Watch | Short | 58 | 2,524 | 96 | 79 |
| Watch | Expanded | 67 | 3,261 | 95 | 135 |

Individual lines grew. An edit to a declaration can change a short call that appears unchanged on a diff. This is a real cost. Compare the expanded pages when reviewing a change in roles.

[Two fresh readers](READERS.md) saw the same market case in different layouts. Both predicted the three requested outcomes, wrote one-clause amendments and spotted the unspecified beneficiary of the refund. Their edits agreed across the 64 development files. The edits changed outcomes in three files. In two more they changed how many witnesses supported an unchanged effect. These results leave the question of which presentation is easier to read open.

[Executable controls](Control.lean) compare 64 market files with 88 readings, 11 watch files with 19 readings, and eight earliest-receipt subsets at three cutoffs. The market compares retained local matches, the final decisions and their bindings, common grounds, deductions and returns. Two identity clauses were eliminated by allowing direct use of fixed facts. The watch compares the full register checks and later matches, dropping a redundant alias for the same entry. The original decision concerned keeper K only. These checks would miss an error shared with the prior evaluator. [Additional checks](Boundary.lean) compare all 48 nonempty families in the earlier follow-up, including the majority amendment and the repeated account.

## What review broke

All the following repairs came **after** the first score. The revised implementation still reproduces the original radio output byte for byte.

1. **Extracting a helper could evade a check.** A letter arrived at 3. The applicable deadline was 2. Another deadline of 5 was in the same domain. Inlining the comparison and dropping the deadline failed the check. Returning it from a helper first let the second clause treat the comparison as evidence and use the unrelated 5. [The new analysis](../../Law/Anchors.lean) follows the positions supplied by positive findings and literals through named substitutions and reading summaries. An alternative guarantees a role only if every way to derive the result supplies it. The register also checks the date role it consumes. Inline and extracted forms now both fail until the writer supplies a basis for the deadline. Giving each version the value 2 denies both, giving it 5 credits both.
2. **Open questions could become negative decisions.** At time 8 the earlier book listed two candidate matches for a flash at 9 and refused the claim. With coverage through 8 at time 9 the case was unresolved. With coverage through 9 it yielded Hold. In the repair, candidates go to the register and only the assessed effect crosses to the next block. The first two answers are now unresolved. An explicit test for absence *so far* at 8 instead yields Pay. A check that already has a matching event can settle before expiry. Older positive observation reports can still show partial progress. [One gate](../../Law/Register.lean) now blocks final decisions if a question is unsettled. Legacy negative calls on a pending absence are also withheld.
3. **An invalid witness could escape checking until expiry.** Every block now undergoes the same origin check at load time even when the register would prevent execution. A grouped report names the original trigger for each status, so an answer to one question cannot look like an answer to its neighbor.
4. **A reviewer had to choose a parser.** Both displays now share [a checked inverse](../../Law/Projection.lean). On the 60 pages from the first run the same reader recovers the source automatically. The proof of injectivity no longer needs the display mode as a premise. It concerns successfully constructed pages and equality of structured sources. It does not prove that every imaginable source prints, that the prose is natural, or that it captures the intended law.

## Where to draw the boundary

A role can have a positive source and still be legally irrelevant. A table of all deadlines, for instance, would supply values without connecting a deadline to this notice. The analysis is deliberately conservative in the other direction too. It can reject a role whose value follows by equality alone. Earlier interfaces retain their own scope checks. A cutoff applies to one register, with no guarantee about when every other input became known.

Keep the shared clause form for this finite, acyclic fragment. Preserve separate typed operations for time coverage, choice of accounts and fund conservation. The next informative comparison would ask independent drafters to change **who receives a refund, and when**. Can that be expressed as a relation and a payment instruction without counting a disputed beneficiary twice? A model that returns the right number while directing it to the wrong person should fail that test.
