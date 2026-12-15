Reading is finished; here is the review.

# Independent review: law language research codebase

**Basis.** This is a static reading only: I ran no build, test or script. Every counterexample below is a prediction from the code that you should confirm by running it. Counts and axiom lists I cite come from the repository's own saved outputs. Nothing here is a legal conclusion.

## 1. Verdict

The checking discipline is strong, and so is the honesty of the recorded misses. The language itself is the weak part: it is four successive cores plus about a dozen wrapper dialects that do not compose, not one language. Three things undercut the stated goals:

- The relational core admits variables that no finding binds, which silently changes quantification.
- The "injective readable surface" is injective on code points, not on what a reader sees.
- The freeze mechanism pins live library files, which makes fixing the core more expensive than wrapping it.

The experiments are careful about separating first scores from revisions, but they are not yet held-out in a sense an outsider must accept.

## 2. Material defects

### F1. Unbound variables are silently quantified over their whole domain (soundness bug)

- **Where.** `Law/Relations.lean:120` (`Rule.vars` collects variables from all guards), `:137-156` (`validate` only checks that result roles are in `vars`), `:198-207` (`bind` enumerates the full domain product).
- **Failure.** A role that appears only in a comparison, `equals`/`differs from`, or `exclude` is never bound by a positive `require`. It is then read as "there exists some domain element", and the conclusion does not show which one.
- **Counterexample on a shipped fixture.** `trials/04/desk.rules:13` has `"notice" is no later than "closing"`, and no finding in that rule binds `closing`. Use a record whose deadline domain holds `end` at time 3 and `appeal` at time 9, with a letter at time 5. By my reading, "delivery credited" is supported through `closing = appeal`, although the letter is after `end`.
- **Why it matters.** This is the same class as the 06b "unguarded requester" failure. That was patched only for trigger roles in `Handoff.legacy`, not in the core.
- **Fix.** Add a range-restriction check to `Rel.validate`: every variable in a negative or comparison guard must occur in a positive `require` of the same rule. If the existential reading is wanted, require an explicit line such as `for some "closing" in "deadlines"`.
- **Test.** Run the two-deadline record through `./relate trace`. Then lint every shipped `.rules` file and report how many rules fail and whether any recorded outcome changes.

### F2. The surface is not injective to a reader

- **Where.** `Law/Draft.lean:41-45` (`validName`), `Law/English.lean:37-41`. The stricter filter already exists at `Law/Transcript.lean:6-10` (`printable`).
- **Failure.** `validName` rejects only controls below 32, 127, `"`, and two bidi ranges. It accepts zero-width characters (U+200B–200F, U+FEFF), U+061C, NBSP, C1 controls, unnormalised forms and cross-script homoglyphs.
- **Counterexample.** Two roles `"recipient"` and `"recipient<U+200B>"` in one `.rules` file are distinct and pass uniqueness, yet print identically. The same works with Latin `a` versus Cyrillic `а`. `decode (text x) = x` still holds, so every `injective` theorem stays true while the reader cannot tell the documents apart.
- **Fix.** Use one name predicate everywhere, at least as strict as `Transcript.printable`. Require NFC, and reject two names in one document that share a confusable skeleton. State the theorem as injectivity up to that skeleton.
- **Test.** A fixture pair differing only by U+200B must be rejected by every loader.

### F3. Freeze manifests pin the live library

- **Where.** `check.sh:5-25` verifies each trial's `frozen.sha256` against the working tree. The same hash of `Law/Relations.lean` appears in the 04, 08 and 09 manifests, and `Law/Draft.lean` is pinned likewise.
- **Failure.** Any fix to a pinned file, including F1 and F2, makes every earlier trial fail verification.
- **Evidence of the effect.** Fixes are layered as wrappers: `Earliest` over `Relations`, `Handoff.legacy` over `Register`, `Transcript` over `Transfer`, `Archive` over `Statements`. The freeze is steering the architecture.
- **Fix.** Snapshot frozen sources per trial (a `trials/NN/frozen/` copy or a tag) and replay each trial against its snapshot. Add a separate differential check that reports where the current library disagrees with frozen behaviour.

### F4. The extensions do not compose, and the document does not carry its own meaning

- **Where.** `Law/Earliest.lean`, the Review wrapper, `Law/Register.lean`/`Law/Window.lean`, `Law/Fields.lean`, `Law/Office.lean` and others each have their own decoder or call `Rel.load` directly.
- **Counterexample.** `trials/04/revised.rules` begins with the `In … keep earliest` header. By reading, `./fields`, `./decide`, `./process`, `./register` and `./office` reject it at line 1 because they do not go through the Earliest decoder. You cannot ask "earliest view plus absence window plus fields" of one text.
- **Related problems.**
  - Checking policy (`--sorts`, roles) is a CLI flag, so the same bytes mean different things per invocation.
  - A substantive default rule lives in the `.window` sidecar, not in the rules.
  - `Earliest.lookup` (`Law/Earliest.lean:103-117`) changes what `exclude` means on the viewed relation, because filtered-out atoms read as false.
  - `Rel` forbids chaining (inputs and outputs are disjoint, `Relations.lean:139`), so reuse is by copying. `trials/05/will.rules:19-60` has three rules differing in one line, and `trials/06b/default.rules:30-69` has four near-identical rules.
- **Fix.** Define one intermediate representation with stratified chaining. Make each extension a declaration inside the document, lowered to that representation, with one decoder and one round-trip theorem. Put policy in a header line.
- **Test.** One document using earliest, a window and fields together must load in every entry point and give the same trace.

### F5. The draws are not held-out against the author

- **Where.** Each `draw.py`/`freeze.py`, and the `trials/*/frozen.sha256` and `first.sha256` manifests.
- **Failure.** The seed is the sha256 of author-controlled files, including the script and protocol. Pools are hand-chosen and small (5–16 items). Editing whitespace re-rolls the draw, and nothing external timestamps the commitment. The repository admits the missing timestamps but not the grindability.
- **Related.** The "independent" authors and readers in trials 07–09 are same-model agents in a shared workspace, with `secret.json` in the tree. This is acknowledged, but the scores are still labelled independent.
- **Fix.** Publish the manifest hash externally before the draw. Mix in a public randomness value fixed after publication. Draw from a pool someone else assembled.
- **Test.** A third party given only the published hash and the beacon value reproduces the draw.

### F6. Records and evidence files have no canonical form

- **Where.** `Alternatives.readRecord`/`add` and `Inquiry.parse` have no renderer and no round-trip check.
- **Failure.** These files carry content that decides outcomes: domain sizes (the opening stock of five leave days in `trials/09/units.record` is a domain's cardinality), `Complete` closures and constraints. The injectivity guarantee stops at the rules, so the half of the input that differs between cases is unprotected.
- **Fix.** Give records the same render-and-compare loader as rules.
- **Test.** A record with reordered or duplicated lines must be rejected or normalised with a diagnostic.

### F7. HTML injection in two explorers

- **Where.** `trials/06/explorer.template.html:53-87` and `trials/08/explorer.template.html:78-84` build the UI with `innerHTML` from Lean-exported names. The templates for 03, 04, 05 and 09 use `textContent`.
- **Counterexample.** `validName` allows `<`, `>` and `&`. A step or reply named `<img src=x onerror=alert(1)>` passes the loader and executes in the offline explorer. A name such as `a<b` merely garbles it. The `\u003c` escaping in `explorer.py` protects only the embedded JSON literal.
- **Fix.** Use `textContent`, or escape at insertion.

### F8. Residual loss of parties after the 06b repair

- **Where.** `trials/06b/default.rules:27-28, 80, 85`.
- **Failure.** `Result "conclusive as admitted" for "action","matter"` and `"may permit change"` still project away requester and respondent. `Handoff.projection_iff` is applied to the derived fact only.
- **Counterexample.** Two requesters in one action, with only one unanswered, yield a result tuple that does not say against whom.
- **Status.** The last paragraph of `06b/RESULTS.md` partly concedes this.
- **Fix.** Warn whenever a result's roles are a strict subset of the roles its rule binds. Require an explicit `for any` to project.

### F9. Theorems cover helpers, not the executed path; two are vacuous

- **Helper-only theorems.**
  - `Earliest.onTime_iff` is about list filtering; the evaluator runs `Earliest.lookup`.
  - `Window.absent_iff` is not connected to `Register.inspect`.
  - `Units.partition` is proved; the runtime `valid` check is separate.
  - Completeness of `Reasons` is unproved.
- **Vacuous theorems.** `trials/03/First.lean:134-138` `missing_communication` is a tautology of the form `¬∃ f, f x = true ∧ f x = false`. `equalTreatment` in `trials/01/First.lean` is `rfl` on an unused field.
- **Why it matters.** The helper gaps are mostly acknowledged. The vacuous theorems are not, and the docs count them as results.
- **Fix.** State each theorem about the entry-point function, or delete it.
- **Test.** Mutate the definition a theorem claims to constrain. If nothing breaks, the theorem constrains nothing.

### Smaller items

- `Handoff.run` and `Register.run` withhold all downstream results when any single check is `.gap`. One unrelated gap blanks the output.
- When the authority has no active statement at the queried time, `requireSource` degrades to maximal consistent sets, and the output does not say so.
- Errors such as "use canonical order and spacing" give no line or expected text. The loader already has the canonical rendering and could print the first differing line.
- `Fields.decode` rejects a file with zero fields.
- Hard caps: 8 disputes or statements, 5 questions, 32 records, 512 readings. The cap already caused a recorded failure: `trials/07/FIRST_SCORE.md` reports the complete ten-statement file was rejected.
- CLI numeric arguments use bare `toNat?`.

## 3. Acknowledged scope boundaries (not bugs, but central)

- **Resources are not in the language.** `trials/09/FIRST_SCORE.md` says a line of host Lean performs the `≥ 4` threshold, that balances need two rules per named employee, and that sixteen appearances of a fact count as one tuple. `Law/Office.lean` models state as flipped dispute bits. "Order" exists (`precedes`, `is no later than`), but "resources" is currently an encoding.
- **No test for failure of a derivation.** `trials/05/FIRST_SCORE.md` records six of 64 wrong sets of supporting provisions on California §6110(c), because the second route presupposes failure of the first. This is the standard rule-and-exception shape, and the fallback wrapper added later does not compose (F4).
- **Statements have no end time.** Noted in the 07 first score.
- **Other.** Synthetic data, single-author interpretations, and `experiments/Review.lean` depending on a `PensionProbe` module outside the default build.

## 4. Strengths worth preserving

- **Render-and-compare loaders.** Every loader checks `decode (text x) = .ok x` and stores the proof, so a parser bug becomes a rejection, not a misreading. `Draft.read_print` and `Schemas.read_render` are genuine general theorems.
- **Certificates with independent re-derivation.** I found these proofs sound on reading:
  - `Continuations` minimisation (`exact`, `least`, and the fuel argument);
  - the `Questions`/`Procedure` optimality and impossibility proofs;
  - `Testimony.frontier_iff`;
  - `Window.absent_iff` with coverage;
  - `Certification.sufficient/necessary`.

  The Python re-implementations for 05, 06, 08 and 09 are real second derivations, not ports.
- **Clean axiom footprint in the saved outputs.** The recorded `#print axioms` lists show only `propext`, `Classical.choice` and `Quot.sound`.
- **Eager missing-input errors.** A missing input is an error, not a silent false.
- **Honest scoring.** First score and revision are kept separate, and misses are recorded: the 03 agency miss, 12/48 in 04, the 05 grounds, the 06 miss, the 07 clerk error, the 08 missing readings, and the 09 mutant that survives all 80 files. The 09 first score naming its own surviving mutant is exemplary.
- **The questions the trials ask.** Same answer for different reasons, who loses when evidence runs out, and what a reader can distinguish are better research questions than "can we encode statute X".

## 5. What I would change about the research direction

1. **Stop adding dialects and consolidate.** Nine trials each produced a new grammar. The reusable finding is the list of needs: earliest-of, bounded absence, fallback on failure, source-attributed statements, state, counts. Build one core with range restriction, stratified negation, chaining, and explicit `some`/`every`/`no`, then re-express the wrappers as declarations in it. A trial result should be "expressible in the core, yes or no", not "expressible after a new wrapper".
2. **Give resources real semantics or drop the claim.** Add counting aggregates with stratification, or a linear or multiset judgment for consumable entitlements. Trial 09 is the regression target: no host-Lean threshold and no per-employee rules.
3. **Make derivation failure a judgment.** `supported`, `refuted` and `unsettled` per rule instance, referable from other rules, would address the §6110(c) miss inside the language.
4. **Redefine the injectivity claim around readers.** Byte-level round-trip is necessary and cheap. The research claim is that two documents a reader takes as the same are the same, and that needs F2 fixed plus a reader study.
5. **Decouple evidence from architecture.** Snapshot the freezes (F3) so the core can change.
6. **Use real independence.** Have at least one human who did not write the language author a provision, and one legally trained reader score it. Same-model agents share the author's blind spots.
7. **Prove less, about the right function.** A handful of theorems about `Rel.run` (range restriction implies results independent of unused domain elements; monotonicity without `exclude`) would be worth more than the per-trial helper lemmas.

## 6. Best next experiment

A composition trial with an external commitment.

- **Step 0 (hours).** Implement the F1 lint and run it over every shipped `.rules` file. Report rules affected and recorded outcomes changed. This alone tells you how much of trials 04–09 rests on accidental existentials.
- **Design.**
  1. Have someone other than the language author assemble a pool of at least 40 provisions, each needing two or more of: earliest-of, bounded absence, exception or fallback, attributed statements, a count.
  2. Publish the manifest hash externally, then draw three provisions using a public randomness value fixed after publication.
  3. Encode each provision in two arms: (A) a single document in the consolidated core with no new grammar and no host Lean; (B) a rival baseline, described in section 7.
  4. Before encoding, pre-register boundary contrasts for each provision: paired records differing in one fact, with expected outcome and expected supporting provisions.
- **Pre-registered measures.**
  - grammar or library changes needed (target zero);
  - contrasts with the right outcome, and separately with the right grounds;
  - lint violations;
  - a non-author human's accuracy at predicting outcomes from the text alone;
  - mutants killed out of a fixed mutation set (delete one guard, swap one role, widen one projection).

The grounds and mutation scores are where 05 and 09 showed a perfect behavioural score can hide a wrong encoding.

## 7. A rival approach, and what would prove me wrong

**Rival.** Stratified Datalog with range restriction and counting aggregates, with why-provenance supplying the "reasons". Add a default-and-exception layer in the style of Catala, and a single printer/parser with one proved round-trip as the surface. This gets chaining, safety, counts and fallback from existing theory. Lean's role would shrink to certifying the evaluator and the printer.

`FRAMEWORKS.md` appears to survey such systems, but I only sampled its headings, so I do not know whether it already compares against this.

**I would be wrong if:**

- the lint finds unbound variables in many shipped rules and authors, shown the two-deadline case, confirm the existential reading is intended and legible;
- the consolidated core needs as many per-provision patches as the wrappers did, which would mean the dialects reflect real heterogeneity in legal text;
- non-author readers predict outcomes and grounds better from the specialised wrapper texts than from the unified core or the Datalog arm;
- the rival misses the same grounds and mutation cases, which would mean the bottleneck is interpretation, not language design;
- confusable names never arise in externally authored documents, making F2 a hygiene matter only.

## 8. Coverage ledger

| Area | Coverage |
|---|---|
| `Law/*.lean` (32 modules) | Read in full via `_reading/library-1..5` |
| Root entry points, bash wrappers, `check.sh`, `examples/*`, lakefile, manifest, toolchain | Read in full via `_reading/entrypoints-1..2` |
| `experiments/Review.lean`, `experiments/Schemas.lean` | Read in full; `Review.lean` imports `PensionProbe`, which is outside the default build |
| Trial Lean files 01–09 and 06b | Read in full via `_reading/trials-1..4` |
| Python, JS/HTML and shell tools (`draw.py`, `freeze.py`, explorers and templates for 03/04/05/06/08/09, 08 `paired.py`/`score.py`, 01 `check.sh`) | Read in full via `_reading/tools-1..3` |
| `README.md`, `DESIGN.md`, `INDEX.txt` | Read in full |
| `RESULTS.md` for 01–04, 06, 06b, 07, 08, 09 | Read in full |
| `05/RESULTS.md` | Not read |
| `FIRST_SCORE.md` | Read for 05, 07, 08, 09; others not read |
| `PROTOCOL.md` | Read for 01 and 08; others not read |
| `CHECKLIST`, `GUIDE`, `READING`, `CHANNEL` docs | Not read |
| `FRAMEWORKS.md`, `SURVEY.md`, `CONNECTIONS.md` | Headings and a keyword count only |
| Fixtures | Read directly: 04 desk rules and record; 05 will rules and fields; 06 fees rules and fields; 06b default rules and window, competing fields; 07 estate rules and record, new-order archive; 09 units rules and record, three `.office` files. Other fixtures seen only through the code that loads them, plus one grep across `trials/**/*.rules` |
| Manifests | Read: 04, 08, 09 `frozen.sha256` and 09 `first.sha256`; others not read; no hash recomputed |
| Saved outputs | Read: 04 and 06 `development.txt`, 09 `development.txt` and `revision.txt`; others not read |
| Execution | None |