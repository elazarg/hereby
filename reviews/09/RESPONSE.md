# What survived the Fable review?

[Claude Fable 5.2's unedited report](FABLE.md) concerns the edition after trial 09. The reviewer ran in a new Claude Code session with read, search and file listing only, isolated from this conversation. It received a [review brief](BRIEF.txt) and a plain snapshot. All 14 source bundles were opened. Those covered 87 Lean files, including 34 library files, plus the scripts, launchers and browser templates. The report's count of 32 library modules is a miscount. The reviewer sampled fixtures and documentation. See its coverage ledger. A read log establishes access, not comprehension.

The baseline passed all nine trials before changes. The following findings refer to our own reproductions, separate from the static review. [The tests](../../trials/10/Control.lean) and [their output](../../trials/10/development.txt) use the reviewed inputs. The example counts include repeated variants of rules across trials.

## F1 · Confirmed, with a narrower repair

A letter at 5 failed against a closing at 3. Adding an unrelated appeal deadline at 9 made **both** candidate deliveries pass. In the reviewed edition the trace names the chosen closing as appeal. No legal fact connected the letter to that date.

The old evaluator explicitly enumerated a finite domain for every role, so the variable did have a mathematical binding. What the printed rule concealed was the choice of a convenient witness. Fable proposed requiring a positive finding for every comparison or exclusion variable. We measured the cost first.

| Test on 21 documents and 80 clauses | Flagged |
|---|---:|
| Any bound role omitted from the result | 53 clauses |
| A role occurs only in tests other than positive findings | 13 clauses in 7 files |
| Such a role is also omitted from the result | 2 clauses in 2 files |

Eleven of the thirteen enumerate visible values such as every remaining portion, including portions with no payment. Forcing an additional positive finding there merely restates the roster. Both hidden roles were a closing time. [The evaluator](../../Law/Relations.lean) now insists on a singleton domain for each hidden role with no positive finding. Declare a positive relation linking the applicable date or return the witness in the result to admit multiple values. A theorem about successful calls to the actual evaluator proves this restriction. A weak or irrelevant positive finding can still pass. Equality-only aliases can be rejected conservatively.

No unchanged example acquired a different supported result. The [German edit experiment](../../trials/10/live-edits.txt) now rejects eleven additional variants at execution, nine relation edits and two comparison edits. Five previously changed the answer and six happened to agree on that record. The older measurement is [preserved](../../trials/04/edits.txt). In trial 06b the missing requester guard now fails in the core before it can produce the four spurious grounds expected by the old regression.

## F2, F6 and F7 · Readers and evidence

- A zero-width space really did distinguish two accepted names. The [shared display filter](../../Law/English.lean) now blocks common invisible characters, directional controls and nonstandard spaces. Six examples fail in each of six input paths. Ordinary Hebrew and German identifiers still work. We do not guarantee Unicode normalization, visual uniqueness or identical interpretation by people. A change of script can still yield a convincing lookalike.
- [Records](../../Law/Alternatives.lean) and [earlier cases](../../Law/Inquiry.lean) now have checked printers. Sixteen earlier evidence files round-trip as structured values. Category order is normalized. Order within a category stays meaningful. Duplicate constraints fail validation. This does not settle whether a supplied completeness assertion is true.
- Both older browser templates interpreted markup. The trial 06 path includes step labels. In trial 08 the direct path we verified was supplied source prose. Some other labels the report mentioned actually come from fixed dictionaries. The [browser check](../../trials/10/display.py) injects harmless bold tags into test data and compares the original and current rendering. Both current pages show literal text. This was a local display test. The released fixtures contain no such markup.

## F3 and F5 · Reproducibility and independence

[Replay](../../history/replay.py) reconstructs the 347-file reviewed tree and the separate pre-revision language for trial 10 in new ordinary temporary directories. Identical bytes are shared from the live tree. Earlier bytes for changed files live under the edition's sources directory. The earlier checks and their original inputs run together. The current implementation also runs the earlier examples. An old source hash no longer prevents an edit to the core.

The reviewer is right that an author can change an author-controlled draw by editing even whitespace. A local hash documents reproducibility and detects later drift against the saved manifest. It cannot prove the selection was impartial or the time of commitment. The new trial uses a different author with a sealed fictional case, no external publication, human review or random sample. We have no basis to estimate performance on an unseen jurisdiction.

## F4 and F8 · Composition and loss of parties

Earliest selection used to live outside the common parser. [The same rules](../../trials/04/revised.rules) now give the same hits through relational evaluation, fields, review, procedure and office. [One checked document](../../trials/10/desk.framework) combines selection, fields and a window. It also declares the checking policy. Selection happens before other guards on the viewed relation, including exclusion. The register rejects views on its anchor or derived fact. [The test](../../trials/10/RESULTS.md) also exposed where this composition remains too weak.

We reproduced the final loss of requester identity by swapping the requester served on a timely response. The old conclusion tuple stayed fixed, even though the underlying issuer changed. Retaining the requester and respondent in its signature and conclusion recovers the distinction. The new lint lists projections. A two-column outcome can be appropriate for a reader asking only about the action and matter. A blanket ban on projection would reject 53 clauses.

## F9 · What the proofs buy

The old communication impossibility proof is a contradiction about two identical inputs. It cannot validate the mapping from two real situations to that input. The offer proof by reflexivity does establish intentional insensitivity to one field of the supplied event program. It will break if the field is used to change behavior. Neither supplies outside legal validation.

We added [a theorem about the actual evaluator](../../Law/Relations.lean) and [a theorem about the executed cross-reading test](../../Law/Framework.lean). The controls exercise front ends and compare independent computations. Existing helper theorems still have specific premises. For example, unit conservation assumes a successful edge check. No general theorem shows that a user chose the right charge function.

Two of the report's scope observations refer to first attempts. The [archive](../../Law/Archive.lean) already supports a last effective day and [groups](../../Law/Groups.lean) already supports distinct thresholds after the respective revisions. More general resource effects, rule chaining and failure as a premise across libraries remain open.

**Recommendation.** Consolidate one operation at a time, with a second consumer and a regression that would fail if it used different semantics. Trial 10 tests this idea directly. A new universal rule engine would need to outperform the shared finite evaluator against matching case and ground comparisons.
