# What belongs in the language?

For the current proposal, see [What should the language remember?](NEXT.md). It connects these early questions to new tests of identity, execution, history and evaluation cost.

## The question I would start with

Suppose a representative files a correction. The office pays the right amount. Later the claimant disputes the representative's authority. What facts, decisions and opportunities for review must the office have preserved?

A calculator can get the amount right with no representation of authority. A workflow can enforce a filing rule by deleting the possibility of a defective filing. Either choice can lose the very distinction the reviewer needs. This suggests measuring a representation by the **next questions** it lets another person ask.

The goal I infer is an inspectable language in which different authors can build and challenge institutional rules. Lean is useful for testing whether the pieces fit. The case for one syntax covering all institutional phenomena is still open.

## Atoms, judgments and oracles

These words describe three different responsibilities.

| Responsibility | Example | Consequence for design |
|---|---|---|
| Name a proposition | The message rejects offer 7 | Give the predicate typed arguments. Distinguish two offers and two recipients. |
| Record a judgment | A particular reviewer classifies this message as a rejection on this record | Preserve its source, scope and the alternatives in dispute. Make it replaceable. |
| Supply a method of answering | An external service, a human finding, another rule, a fixed example | Treat the supplier as an implementation. A strict interface can be used before choosing it. |

I would start with judgments as inputs. Calling them oracles too early encourages hiding the question in the supplier. In the offer experiment, classifying the message can be left open. Asking the supplier whether the offer has already ended would outsource the point of the exercise. A rule is valuable when changing the supplied judgment changes precisely the consequences a reviewer can trace to it.

The original conditional implementation starts this separation. `World` exposes partial lookups by name. Missing facts cause an input error. Disagreement is modeled by supplying distinct complete alternatives for the relevant lookups. `inquire` refuses an empty list. It tests support in all, some or none and permits different rules to support the result. The fourth trial adds declared counts and implications over disputed facts. The caller is responsible for coherence and coverage of the alternatives. There is no inference of all possible worlds, independent evidence scoring, or automatic resolution of conflicting conclusions.

## Six designs worth trying

| Candidate | Example it should make easy | A test that could count against it |
|---|---|---|
| Ordinary typed relations, the baseline | A freedom attributed to every person | An independent author cannot translate the result back into reviewable source clauses. |
| Guarded clauses with named exceptions | A prohibition with six groups of grounds | Choosing priority requires an arbitrary rule order. An amendment to one exception forces edits elsewhere. |
| An institution as a sequence of events | A filing, a correction, a withdrawal and a review | A trace invents an event that supposedly grants a right held from the start. |
| Owned powers and outstanding duties | A single-use authorization delegated without transferring the proceeds | Shared or concurrent authority forces artificial transfers. A valid breach becomes impossible to describe. |
| Arguments and objections | An initial finding, a rebuttal and a later ruling on evidence | Simple calculations become needlessly procedural. Two acceptable arguments for a shared outcome disappear in the combined dispute. |
| A controlled text as the primary artifact | Two editors amend and compare named paragraphs | The text can be parsed but silently relies on aliases, hidden defaults or unreviewed computations. |

All six now have at least a narrow experiment. The [third trial](../trials/03/RESULTS.md) challenged exclusive authority, source labels as explanations and named clauses as an authoring format. The earlier [argumentation probes](FRAMEWORKS.md#appendix-b-disputed-premises-and-priorities) go further on objections and priorities. We still lack a reader study. A language of independent relations over legally possible scenarios is another useful baseline where no actor controls how uncertainty is resolved.

## What the evidence supports so far

**Quantification.** Distinguish a finite roster from an arbitrary bearer. Quorum is computed over a supplied roster, with duplicate identities rejected. A right of any person should be expressible without enumerating humanity. In Lean this is a parameter and a theorem for every value of that type. An obligation addressed to a particular counterparty may need two or more bound roles.

**Order.** The first matching event works for a rejection reaching an offeror and for consuming the modeled amendment opportunity. A counted-day window still does separate work. Keep sequence, elapsed time and legally effective date distinct until a client supplies a relation between them. In the trace experiment the input fixes order. Concurrent, partially ordered or disputed histories would need additional treatment.

**Resources.** The one-use opportunity is attached to a pleading, while voucher stock belongs to a pool. A cross-check on total stock cannot by itself prevent paying voucher A twice while losing B. Track identity where the client needs it. Retain rejected attempts. Test transferable and shared exercise explicitly before imposing linear use on all powers.

**Consequences.** Separate what an event changes, whether it was permitted, and which response follows a breach. An express permission can coexist in the database with an opposing prohibition. A conflict policy is a separate design decision. A right to a freedom also has more structure than a generic permission. The experiments leave the full content of such a right open.

## English is part of the design

The requirement I would defend is recovery of the authored legal document in a fixed, named vocabulary. Two programs with the same outcome on every case may cite different authorities or preserve different routes to challenge. Those differences belong in the document.

The first prototype proves `read? (text p) = some p.val` for every admitted book. The publisher checks the equation on each book. It can reject a name, such as one containing an embedded quotation mark. This is a real but limited guarantee. The second prototype proves `readBody w (render w b) = some b` for **every** nonempty body in a fixed vocabulary satisfying its line and inverse obligations. Reordering, duplication and arbitrary body length are covered. Neither proof recovers a hidden host function, the source of a factual finding, or private helper names lost in elaboration. Changing an interpreter under unchanged words could change meaning. Neither model is a certificate of comprehension.

The [long printed restriction](../trials/02/combined.txt) is the strongest argument for preserving named subclauses at authoring time. [The named document](../examples/grounds.law) now keeps the six groups and the common procedure test visible. It agrees on all 161 previous checks. The [third inverse](../Law/Draft.lean) proves recovery for a list of individually admitted lines, including names and references. The printed form determines the compiled book. The converse fails because a helper can be renamed consistently without changing the expansion. That grammar leaves “this third party” as untyped text. In [the fourth design](../Law/Relations/Validation.lean) a signature and a finite domain constrain the recipient at each use. Its inverse covers the published rules at a fixed checking policy. A consistent wrong signature can still survive.

## Three things a review should preserve

1. **The authored provision.** A route can cite a different authority even if it supports an identical effect. Source names and scope belong in the document.
2. **The sufficient findings.** In [the split experiment](../trials/03/RESULTS.md), a qualification survives the loss of its common supporting label. Its two minimal sufficient sets remain unchanged. The answer depends on the available vocabulary and which combinations are admitted. An atom that packages an entire defense could create a superficially simple one-finding explanation.
3. **The relation under review.** The [single-use ledger](../Law/Delegation.lean) is exact for future replies, yet insufficient for an audit of earlier holders. Even complete actual mandates fail to determine the [agency exercise](../trials/03/Agency.lean). Preserve the principal, agent, third party and act as separate roles when asking what that principal can invoke against that party.

This changes my preference for the next abstraction. A typed question with explicit role arguments is a better candidate than another kind of transferable token. The authority case and the earlier offer case both depend on getting a recipient right. The fourth trial tested this idea against two further clients.

## Libraries should follow demonstrated reuse

| Layer to try | What earns a place there | Current evidence |
|---|---|---|
| Small common language | Identity, typed parameters, named references, conjunction, alternatives and explicit negative findings | Finite typed relations work on two clients. Pinning a predicate to one set of role names blocks legitimate reuse. |
| Helpers | A first match, counted window, finite threshold, or single-use ledger with declared laws | First match also arose as a grouped minimum in the withdrawal exercise. An exclusive ledger preserved future filing responses but missed recipient-specific effects. |
| Domain libraries | Things that have their own legal lifecycle, like an offer, an application and a delegated power | The sale and pleading clients share ordering but have different effects. |
| Authorities and editions | Sourced provisions, applicability, amendments and interpretive alternatives | The experiments have source labels and written assumptions. Version selection and priority are open. |

I would treat jurisdiction, subject matter, issuing body, date and kind of authority as independent dimensions. For example, two jurisdictions could share the same notice machinery and disagree over when receipt takes effect. A convention can govern parties in more than one place. A professional code and a moral position might evaluate the same action without either automatically overriding a statute. Require a stated reason before combining sources. A folder hierarchy cannot decide applicability.

## What the fourth trial changed

**A role, a type and a person play different parts.** Binding both sender and recipient over people allows a notice to oneself. Giving them different types could make equality awkward. Checking the role name in every use caught a switched recipient but rejected asking whether a sender also had an account. I would distinguish the sort of an argument from the expected purpose of that argument at a site of use. Keep literal role checks available to reviewers. A signature needs an independent example that could show it to be wrong. See [the translation test](../trials/04/RESULTS.md).

**The record can constrain the legal question.** One uncertain recipient represented as two Boolean disputes admits four possibilities before constraint. Exactly one recipient leaves two possibilities. Single changes can all be impossible even though the answer varies. The [reviewer](../Law/Alternatives.lean) supplies the nearest contrasting record pair and checks its distance. That distance counts bits, which depends on how the uncertainty was expressed. A signed finding and its negation would be a poor unit for measuring how much evidence must be reconsidered.

**There are two independent choices of quantifier order.** A decision can hold through different rules, and a single rule can apply to different people across records. Ask which of a legal effect, the role assignment and a supporting provision must remain common. Projecting away parties too early makes this distinction hard to recover.

**Order alone does not tell which event governs.** We need a declared group and a choice of first, last or another event. In the [revision](../trials/04/revised.rules) an earlier receipt by a different person, or for a different acceptance, must not affect this one. Keep the choice explicit enough that a reviewer can change the key and inspect the counterexample.

## What trial 05 changed

**Represent the possible records and the allowed observations separately.** A single recipient chosen among five can be recorded as one field or five membership facts with exactly one positive. [The field theorem](../Law/Fields.lean) shows the correspondence for any permitted count on distinct candidates. To learn who received the notice, a register returning the name can answer in one step. Individual yes-or-no queries take up to four. That difference depends on the available questions even if the stored record stays unchanged.

**Share a choice where the evidence warrants it.** Two independent recipient fields for a letter and its copy admit four assignments where the record may support only two. The [repeat directive](../trials/05/shared.fields) makes both uses depend on the same observation. Equality is one useful dependency. The older constraint language can also describe implications.

**Ask which result matters.** The [planner](../Law/Questions.lean) takes a collection of records, permitted queries and an agreement test. For a particular reviewer the target might be any supported result, every recipient, or every named operative ground. [The witness experiment](../trials/05/RESULTS.md) shows that changing the treatment of a fallback can preserve every conclusion and still eliminate a question about sensitive evidence.

**A worst-case tie can hide important differences.** In the revised witness model two questions both guarantee resolution within two steps. Asking about one witness first can also resolve some records in one step. The alternative always requires both steps to establish the grounds. A definition of cost should say whether such differences matter. Assuming all records equally likely would add a new assumption.

The [fallback proof](../Law/Review.lean) only covers suppression of a secondary justification where a named primary supplies the same result. Many objections concern incompatible results. Extending this construct to general legal priority would require a separate experiment.

## What trial 06 changed

**Evidence and institutional history carry different information.** A refusal and a missing response can preserve exactly the same records and unused steps while changing the reviewer's powers. A condition on what has been established also differs from a requirement that a particular person supplied the answer. [Changing just that condition](../trials/06/Memory.lean) restored a strategy for the witness case.

**Keep an audit trail separate from the state needed for reasoning.** The [memory theorem](../Law/Memory.lean) shows how to retain only the events still tested by the procedure. It works because these conditions can inspect occurrence and nonoccurrence. A future rule that inspects order, counts repetitions or creates new questions needs a fresh argument.

**An oracle for absence needs a scope.** A supplier can certify which entries are reliable and how far the register is complete for a given question. Then [the language](../Law/Window.lean) can compute whether an absence is established. An oracle for the legal default itself would hide the inconsistency found in the [first translation](../trials/06/FIRST_SCORE.md). Keep calendar choices and substantive judgments visible as inputs. Try to derive every consequence that already follows from those inputs.

## What the independent reviews changed

**A library needs a public account of what crosses its boundary.** A reader given the printed results of the register's first stage could not reproduce its second stage. Another rule combined two requesters. [The proof about shortened keys](../Law/Handoff.lean) quantifies over candidates a consumer can select. Uniqueness within the producer's current data can be insufficient.

**A statement can have an end date without anyone withdrawing it.** A witness can speak about a particular day. Later the situation may change or the account may be corrected. [Trial 07](../trials/07/RESULTS.md) needs both the period described and the time by which evidence was recorded. More subtly, the choice of whether to accept a statement as a unit can create or remove a possible legal result.

**A reversible projection and a test of interpretation answer different questions.** A program can recover its exact text and disagree with an intended rule on a tie. The [boundary theorem](../Law/Certification.lean) lets a library identify indispensable cases for a particular proposed translation. It relies on an explicit description of what observations matter and how outcomes vary. The [exercise](../trials/08/RESULTS.md) gives those assumptions a reader can challenge. A new observable such as a receipt count requires revisiting the certificate.

## What needs to cross a library boundary?

[Trial 09](../trials/09/RESULTS.md) replaced a proposed list of exported fields with a test. Specify the report a reader receives, the actions it can try, and the replies it hears. Two files may share a code if every permitted interaction yields the same observations. A code can summarize a much larger private file. In the example, it can also tell the recipient which future payments would be accepted, even if the only explicit report is a yes or no. I would require an explicit decision on which replies can be disclosed before using this approach for a real handoff.

Three distinct equalities now matter. The readable draft must recover the same checked syntax. A report can intentionally identify different derivations of the same tuple. A saved state can identify different files only if their entire future behavior matches. The first operation preserves authorship choices. The others deliberately discard information according to the reader's task.

A grouped count over named roles has two uses in the current corpus. It can count leave portions for one employee and recipients of a particular change. [The account proof](../Law/Units.lean) tests a stronger assertion about the identity of units over time. Keep this proof available to domain libraries. Requiring every rule to treat its subjects as consumable units would lose the simplicity of ordinary matching.

## Checking hidden roles

An unrelated deadline could rescue a late filing. [The regression tests](../trials/12/Boundary.lean) check the fix across helper clauses and role substitutions. Two hidden deadline roles need a restriction, while eleven other clauses range over visible roster members. This is why the core checks both where a role gets its candidates and whether it is visible in the result.

[Trial 10](../trials/10/RESULTS.md) puts one operation into the common evaluator and tests another on the far side of that evaluator. Earliest selection belongs inside each alternative. Deciding whether a particular claim holds on all readings belongs after the rule has found its witnesses. A different witness may support the claim each time. Incomplete coverage keeps a result unresolved even when a complete record with no support would count against it.

One useful objection survives. The first translation needed duplicate role-specific predicates, two queries per candidate and a finite clock table. Try declaring an entry once, with its typed attributes, then binding the same entry in two positions. Compare grounds, sensitivity to wrong edits and the length a reader must follow against the current program. The evidence for a wholesale shift to a general logic programming language is still limited.

## What trial 11 changed

**Quantification belongs at the point where the legal question is asked.** The [market](../trials/11/RESULTS.md) can transfer a reservation for grounds that vary between readings while retaining money only for a particular allegation established throughout. A general uncertainty flag on a finding would throw away which allegations coexist. So would two columns of independent counts. The experiment found files with equal counts for every individual observation and every ground, yet opposite transfer decisions.

**A downstream rule needs a relation it can use.** A final label sufficed for the watch but forced two extra invocations in the market. [The revised evaluator](../Law/Across.lean) carries selected result tables across a family of readings. The next program receives these summaries together with the declared domains and dates. An independent reviewer changed a date while keeping every summary fixed and changed a later conclusion. The [sufficiency theorem](../Law/Across.lean) fixes that public context explicitly. Only the operating decision is covered. An audit of the original proof can still distinguish two otherwise equivalent records.

**Choosing the unit of counting is a substantive decision.** The [replication result](../Law/Replication.lean) covers cases in which every table of local consequences in either file occurs in the other. Every-reading and at-least-one-reading summaries are then interchangeable between the files, whatever the number of supporting accounts. A strict majority breaks that invariance. Card 13 has two distinct accounts reaching the same outcome. Combining those accounts changes the deduction. Repeating a different account also changes it. Use a source-defined membership rule before counting. In particular I would leave a bare list of possibilities unweighted.

**The price of composition is measurable.** We added an order on result definitions, a schema for exactly one value in specified columns, a transfer operation and a small balance library. [The market program](../trials/11/market.rules) has 101 lines before evidence. Its separate statement of which findings may vary helped catch a notice that changed with the evidence. Some other lines carry names unchanged across stages. A useful next comparison is an abbreviated surface that generates those identity rules and still recovers the author’s original choices. Measure how many wrong edits a reader detects before judging the extra vocabulary justified.

## What trial 12 changed

**Use one clause form wherever the question is the same.** For a proposed result, which roles does a reader get to keep, which witnesses must exist, and what must hold for this assignment? In the [radio example](../trials/12/RESULTS.md), those three questions suffice both inside an account and when deciding whether the same listener can vouch for the same clip in every account. Pulling a witness inside the account changes which assignments have to agree. A smaller result can be an important substantive amendment.

The [short form](../Law/Book/Syntax.lean) leaves out an argument list only when it can be recovered from the declaration and explicit changes of role. That is an editorial convenience with a cost. A change in a signature might have effects far away. [Expanding the text](../Law/Projection.lean) gives the reviewer a way to see them. A single decoder checks both forms. For checked printed pages the injectivity theorem holds even across the two forms. Equality of formal sources is a different question from whether readers agree about the source law.

Two tests of uniformity seem stronger than counting words.

- Can an author extract a definition without giving an irrelevant variable new evidentiary force? The [origin check](../Law/Anchors.lean) follows guaranteed positive positions through earlier results and scoped references in a book. It closes one concrete loophole. An author can still choose irrelevant positive facts or use a wrong domain. This is a partial check on extraction.
- Does an unfinished observation mean the same thing to every decision procedure? A single unresolved question now [blocks](../Law/Register.lean) a final judgment in all three aggregation paths. Earlier observation reports may expose positive progress. In the new book the continuation waits for each question to settle. This can delay an unrelated conclusion. A finer treatment needs a reason to track dependencies among questions.

Keep distinctive operations visible where the obligations differ. Declaring a record complete licenses certain negative tests. Certifying a dated interval licenses a bounded absence. Listing voting accounts supplies a denominator. Committing a fund limits total deductions. Translating all four to ordinary true or false findings would remove the very obligations a reviewer should be able to examine.

## What would change my mind next?

1. **Composition under disputed evidence.** Two files can give the same answers to every permitted payment action while relying on different witnesses. Can a recipient explain a later correction to a particular statement? Try adding a right to correct or to see a named reason and measure which previously merged states split. Check whether the reader has authority to learn those distinctions.
2. **Different meanings of cost.** Compare maximum question count, what each path reveals and actual restrictions on who may see an answer. Include two strategies with equal maximum length but different disclosure on particular records. Avoid assigning probabilities without a source.
3. **Human readers and uncertain interpretations.** The agent exercise cannot establish readability for people. Ask a reader to edit a clause and then predict a case that the draft author did not choose. Include a case the source leaves genuinely unsettled. Record abstentions separately.

I favor keeping the baseline small until an unfamiliar example breaks it. If direct Lean plus a checked document vocabulary continues to outperform a bespoke syntax for independent authors, that is a reason to keep the language embedded. If the missing structure repeatedly appears in otherwise unrelated clients, that is evidence for a new primitive.

## Shared relationships

A useful test for a proposed abstraction is to change one circumstance and ask which conclusions should survive.

| Change | What must remain distinguishable | Current home |
|---|---|---|
| Move payment from the last allowed period to the next one | A mechanical deadline and a judgment about reasonable delay | [Time comparisons](../Law/Relations.lean) and a separate case finding |
| Replace the seller with another person | The actual owner and the proposed transferor | [Property and transaction interfaces](../Law/Library/Property.lean) |
| Transfer the asset again | An acquisition event and ownership at a later time | [Fictional sale](../examples/transfer.book) derives only the event |
| Change whom the conduct affected | The giver, a family member and a different person | [Social interface](../Law/Library/Social.lean) and [Gift Law](../examples/il/gift/gift.ruleset#L156-L162) |

The language compares times using a common numerical scale. “Within N periods from” includes both endpoints. Add a strict precedence test to exclude the start. Missing timestamps are errors. Calendar conventions such as business days would need an explicit calendar. A bounded comparison alone cannot establish that no event occurred before a deadline. The [register](../Law/Window.lean) checks coverage for that question.

The property and family interfaces describe inputs. [Trial 14](../trials/14/RESULTS.md) adds executable imports for histories. A rule can express a condition by requiring several findings about the same transaction. The sale assumes one proposal per identifier and one full payment. It says nothing about earlier partial payments, later cancellation, or competing transfers. The Gift Law example still treats the effect of a suspensive condition as a finding. A general library for conditional acts would need examples that distinguish activation, expiration and reversal.

The family relation is evaluated under one applicable standard per reading. Its first argument identifies whose family is in question. The model provides no automatic symmetry, transitivity or list of qualifying relatives. It assumes one assessment of conduct per gift and affected person. Multiple incidents involving the same pair would need an incident identifier.

These examples are design probes. Before treating an interface as stable, try it unchanged on an independent rule. A useful follow-up would be a transaction with multiple assets and a family relationship that changes between proposal and performance.
