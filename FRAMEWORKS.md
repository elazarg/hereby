# Formal frameworks for law

**Research notes · 14 December 2026**

Companion to [What does “the law in Lean” prove?](SURVEY.md)

Two lawyers can agree that a worker’s financial losses qualify for compensation while disagreeing about whether distress counts too. A program asked to choose the right definition of “loss” may get stuck. A program asked whether the financial claim depends on that choice can give a definite answer.

[Giovanni Sartor uses this example in §5.1 of his 2023 paper](https://cris.unibo.it/retrieve/40f45f2f-a3e9-43a7-9f2b-e2447c5662f3/Ratio%20Juris%20-%202023%20-%20Sartor%20-%20Interpretation%20%20Argumentation%20%20and%20the%20Determinacy%20of%20Law.pdf). I tried a small version in Lean. The two readings each support the financial claim when evaluated separately. Put their competing premises into one argument graph, and the same claim comes back open. Both computations make sense. **They answer different questions.**

**An application to the original survey.** In §7 I extend the Israeli pension comparison in Lean. One disputed assumption changes a household's modeled payment by ₪895 a month. The ranking of the three bills survives every combination of the two assumptions tested, provided each is applied consistently.

The literature suggests at least four different subjects for a proof.

| Object | A useful theorem | What could still be wrong? |
|---|---|---|
| A body of rules | Every case in a specified domain has an answer and none has incompatible answers | The domain omits a relevant distinction |
| An implementation | The evaluator agrees with a specification for every input | Both could encode the same mistaken reading |
| An argument | A conclusion survives the permitted attacks under a stated procedure | The model omits an exception, source or challenge |
| A family of readings | Every admissible reading gives the same answer on this issue | The family could be too narrow, incoherent or empty |

**A short reading route.** Start with [Prakken and Sartor's 2015 survey](https://ggp.stanford.edu/complaw/readings/law_and_logic.pdf) for the field. Then read [Sartor §5.1](https://cris.unibo.it/retrieve/40f45f2f-a3e9-43a7-9f2b-e2447c5662f3/Ratio%20Juris%20-%202023%20-%20Sartor%20-%20Interpretation%20%20Argumentation%20%20and%20the%20Determinacy%20of%20Law.pdf) alongside [Horty on floating conclusions](https://www.horty.umiacs.io/articles/2001-floating-pub.pdf) for two treatments of agreement across arguments. [Odekerken et al., Definitions 10–15 and Example 8](https://www.uu.nl/sites/default/files/Odekerken-etal_ASPICIncomplete.pdf) turn missing information into a precise research question. For executable legislation, start with [the British Nationality Act project](https://logic.stanford.edu/logicprogramming/readings/british_nationality.pdf) and [Catala](https://arxiv.org/abs/2103.03198).

## 1. When is a legal system complete?

In [*Normative Systems* (1971)](https://books.google.com/books/about/Normative_Systems.html?id=ylRtPwAACAAJ), Carlos Alchourrón and Eugenio Bulygin fix the legally relevant features of a problem, the resulting classes of cases and the possible solutions. [Bulygin's account, §§2–4](https://sa-logic.org/sajl-v1-i2/02-Bulygin-SAJL.pdf), explains why completeness and consistency are relative to those choices. A model can be complete for deciding whether any benefit is due while leaving the amount entirely undetermined.

Consider a fictional rule requiring an office to pay a grant to residents who apply on time and forbidding payment on late applications. Here are four reasons a system might fail to return a single clear answer.

| What happened | Diagnosis | What would help? |
|---|---|---|
| The filing date is missing for a resident | Gap in knowledge | Obtain the timestamp |
| We know when a message arrived but disagree whether it counts as filing | Gap in recognition | Resolve the classification or evaluate both readings |
| The modeled rules prescribe no outcome for a timely nonresident | Normative gap, relative to the chosen question | Find a residual rule or report the gap |
| A second rule requires payment in a case where the first forbids it | Conflict | Examine scope, exceptions and priority |

A further possibility is deliberate discretion. If an official may choose either outcome, a set of permitted decisions can be a complete answer. Modeling every issue as a function returning a single decision would conceal that distinction. Similarly, a grant rule's silence about nonresidents does not by itself amount to a denial.

**A concrete test.** Exhibit a case for each class said to be possible. Prove that every such case has a solution. Separately prove that no case receives incompatible solutions. A total function that defaults to denial already returns a value everywhere, so its totality tells us very little about the underlying rules.

## 2. What kind of legal relation is this?

[Hohfeld's analysis of rights](https://plato.stanford.edu/entries/rights/) separates four relations. [Sergot's computational treatment of Kanger and Lindahl](https://www.doc.ic.ac.uk/~mjs/publications/TOCLNormPos.pdf) shows how reasoning about who acts and what ought to happen (deontic logic) can organize possible positions. [Jones and Sergot (1996)](https://www.doc.ic.ac.uk/~mjs/publications/InstitPower.pdf) explain why the capacity to create a legal effect deserves its own treatment.

| Relation | Correlative position | Example in the fictional grant system |
|---|---|---|
| Claim | Duty | The applicant can demand a decision from the office |
| Privilege | No claim to the contrary | The applicant is free to withdraw |
| Power | Liability to a change in legal position | An authorized officer can confer entitlement |
| Immunity | Disability, meaning lack of power | An unrelated office cannot revoke the grant |

It is coherent to model an official as forbidden to issue a decision without consultation yet able to issue a decision that takes effect. Distinguishing breach from lack of legal effect lets a reviewer challenge either premise independently.

An influential tradition in [deontic logic, from von Wright (1951) to Standard Deontic Logic](https://plato.stanford.edu/entries/logic-deontic/), starts with a different primitive. Write `O p` for “it is obligatory that p.” The standard system includes `O p → ¬O ¬p`. If two statutes seem to demand opposite actions in identical circumstances, treating both as unconditional obligations makes the theory inconsistent. For a project intended to **find** conflicts, it helps to represent “source A requires payment” and “source B forbids payment” separately before asking about the duty after resolving priorities.

Three other distinctions recur.

- **An obligation and a fact.** [Makinson and van der Torre's input/output logics](https://icr.uni.lu/leonvandertorre/papers/deon00a.pdf) map factual inputs to normative outputs. Choosing whether outputs can feed further rules is explicit. A duty to notify supplies no evidence that notice occurred.
- **Weak and strong permission.** [Governatori and colleagues](https://research-repository.griffith.edu.au/bitstream/10072/58552/1/92572_1.pdf) distinguish the absence of a derivable prohibition from affirmative permission. The latter can matter when a competing prohibition is introduced.
- **Breach and remedy.** A duty triggered by violating an earlier duty is called a *contrary-to-duty* obligation. [Chisholm's puzzle](https://plato.stanford.edu/entries/logic-deontic/) shows why seemingly straightforward encodings misbehave. [L4](https://journals.sagepub.com/doi/pdf/10.3233/FAIA230954) gives a timed, operational treatment of performance and deadlines in contracts. [Symboleo](https://conferences.computer.org/re/pdfs/RE2020-5WQ8UqP6D8uiEHLBag4wuX/743800a364/743800a364.pdf) models the life cycles of obligations and powers.

**In Lean.** [Hohfeld–McCarthy Calculus](https://github.com/titusng0110/Hohfeld-McCarthy-Calculus/blob/39319d7a97a79ce0ceb27b53036d7c119a52e41a/proof/README.md#L37-L65) evaluates a snapshot. Its [four statuses](https://github.com/titusng0110/Hohfeld-McCarthy-Calculus/blob/39319d7a97a79ce0ceb27b53036d7c119a52e41a/proof/HMCProof/Logic.lean#L5-L26) combine differently for joint conditions and independent sources of support. [Flecart/deontic](https://github.com/Flecart/deontic/blob/6172fd69245faf1f40370bcf06fafcbb0969f49a/docs/architecture.md#L30-L45) implements defeasible obligations, permissions and remedies. Its [conflict check](https://github.com/Flecart/deontic/blob/6172fd69245faf1f40370bcf06fafcbb0969f49a/Deontic/Conflict.lean#L7-L38) groups duties by their bearer. Opposite requirements on different parties need not conflict. The [evaluation loop](https://github.com/Flecart/deontic/blob/6172fd69245faf1f40370bcf06fafcbb0969f49a/Deontic/Extension.lean#L52-L66) has a step limit. An additional verification target would be a general proof that this bound always suffices.

## 3. When can we rely on a conclusion without settling every dispute?

### Same answer, different reasons

In [Sartor’s example](https://cris.unibo.it/retrieve/40f45f2f-a3e9-43a7-9f2b-e2447c5662f3/Ratio%20Juris%20-%202023%20-%20Sartor%20-%20Interpretation%20%20Argumentation%20%20and%20the%20Determinacy%20of%20Law.pdf), one reading of “loss” covers only financial harm. The other also covers injury to feelings. Hold the other prerequisites fixed. Lost wages qualify under both readings, while a claim for distress alone separates them. Sartor treats a claim as justified if, in every correct assignment of accepted and rejected arguments and attacks, some accepted argument supports it. Neither interpretation needs to win to settle the first question.

There is a difference between these claims, even when the sets of readings and arguments are finite.

- **Every reading has a supporting argument.** The supporting argument may change with the reading. Formally, `∀ r, ∃ a, supports a r q`.
- **One argument works under every reading.** The same argument must survive throughout. Formally, `∃ a, ∀ r, supports a r q`.

The second implies the first. The converse fails. In the nonmonotonic reasoning literature, a conclusion supported throughout the alternative extensions by different arguments, with no single argument common to all of them is called a *floating conclusion*. [Horty (2002)](https://www.horty.umiacs.io/articles/2001-floating-pub.pdf) challenges automatic acceptance of these conclusions. That objection matters when the alternatives represent conflicting reports. Both witnesses might be unreliable. Treating their accounts as exhaustive possible worlds would already decide a substantive issue.

This changes my earlier suggestion to prove robustness across readings. **First justify what is allowed to vary, which combinations are possible, and why at least one is admissible.** A uniform legal justification, a shared outcome and an accepted argument in one unresolved proceeding should be reported separately.

### Missing information and the next question

[Odekerken et al., KR 2023](https://proceedings.kr.org/2023/52/) study how conclusions behave as observations arrive. In their [definitions 10–15](https://www.uu.nl/sites/default/files/Odekerken-etal_ASPICIncomplete.pdf) a statement can have no argument, have a defended argument, have only defeated arguments, or be blocked by unresolved conflict. They specify which facts can be learned and require future sets of observations to remain consistent.

- **Stability** means the current status persists in every permitted future information state, including intermediate states. A conclusion can even be stably blocked.
- **Relevance** asks whether a new observation belongs to some inclusion-minimal set of additions that secures a specified stable status. An observation may matter only in combination with another.

This is more specific than asking whether fully completed case files agree. Suppose a grant requires residence and timely filing. If the question is whether both requirements are satisfied, a finding of nonresidence settles it. The office can stop asking for proof of filing. A finding of residence alone leaves the filing question relevant. Change the question to whether payment is forbidden, and even a nonresident’s filing date can matter under the fictional rule in §1.

### What Austria's three-valued model establishes

The [Austrian refinement theorem](https://github.com/haraldschilly/austrian-law-lean/blob/92b048b5e810f54aa7b5f0c1bc8c9abdbec9cd00/AustrianLawLean/Grundlagen/WertungSchnittstelle.lean#L132-L151) is a useful comparison. Under its stated hypotheses, a decided result survives refinement, and an open result admits two refinements with different decided outcomes. Refinement here preserves settled input judgments. A later successful challenge to a settled judgment is a different operation.

The authors also [prove a counterexample](https://github.com/haraldschilly/austrian-law-lean/blob/92b048b5e810f54aa7b5f0c1bc8c9abdbec9cd00/AustrianLawLean/Grundlagen/WertungSchnittstelle.lean#L1005-L1029). Let `p` be unknown. Strong Kleene evaluation returns unknown for `p ∨ ¬p`. Every consistent Boolean completion makes it true. [Supervaluation](https://plato.stanford.edu/entries/vagueness/) checks complete ways of settling a vague term, preserving the identity of repeated occurrences. In this case that shared identity is decisive. The Austrian [read-once theorem](https://github.com/haraldschilly/austrian-law-lean/blob/92b048b5e810f54aa7b5f0c1bc8c9abdbec9cd00/AustrianLawLean/Grundlagen/WertungSchnittstelle.lean#L980-L1003) gives a sufficient condition for exactness for a restricted expression language. A three-valued return type alone supplies no such guarantee.

## 4. What if there is an objection?

[Dung's abstract argumentation framework (1995)](https://cse-robotics.engr.tamu.edu/dshell/cs631/papers/dung95acceptability.pdf) starts with arguments and directed attacks. Under grounded semantics, begin with an empty set and repeatedly admit arguments whose attackers the current set defeats. The least fixed point gives a conservative set of accepted arguments. A pair of equally strong mutual attackers can stay undecided.

[Modgil and Prakken's ASPIC+ tutorial](https://webspace.science.uu.nl/~prakk101/pubs/ASPICtutorial.pdf) looks inside the arguments. An objection can challenge a premise, rebut a conclusion, or undercut the inference from premise to conclusion. Preferences help determine which attacks succeed. Section 4.2 gives rationality requirements, including consistency of accepted conclusions. **A graph can contain no attack between accepted arguments and still endorse contradictory conclusions if the graph was built incorrectly.**

### A reproducible comparison with lawn

I checked these small theories against [leonagel/lawn](https://github.com/leonagel/lawn/tree/3966a03e5ce2042b13fdb831dd491ea172583912) in Lean 4.36.0. The exact code is in the appendix. Here `A` supports an award and `B` supports its negation. Both are unconditional defeasible rules from the same fictional authority.

| Input | Award | No award |
|---|---|---|
| Neither rule preferred | Open | Open |
| A preferred over B | Accepted | Rejected |
| A preferred over B **and** B preferred over A | Accepted | Accepted |

The third input passes [`Theory.WellFormed`](https://github.com/leonagel/lawn/blob/3966a03e5ce2042b13fdb831dd491ea172583912/Lawn/Rule.lean#L66-L101). Each call to `prefers` finds an explicit priority in the direction queried. Consequently [each rebuttal is suppressed](https://github.com/leonagel/lawn/blob/3966a03e5ce2042b13fdb831dd491ea172583912/Lawn/Defeat.lean#L37-L52) and [grounded evaluation](https://github.com/leonagel/lawn/blob/3966a03e5ce2042b13fdb831dd491ea172583912/Lawn/Semantics.lean#L41-L84) accepts both arguments. Lean verifies exactly this behavior. The defect is in what the input validator lets through for a relation described as strict. This example uses deliberately inconsistent priority data.

[Lewis, Zueco and Yi (2026), Appendix B.2 and Algorithm 5](https://proceedings.mlr.press/v356/lewis26a.html), give a useful comparison. Their checker requires a source for a preference and retains the attacks in a component with a strict cycle. They test synthetic customary international law scenarios. It is worth testing how the checker turns priorities into attacks separately from how it finds the fixed point.

### The same two rules in three frameworks

Take the rules `x ⇒ award` and `¬x ⇒ award`. This time the conclusions agree. In [Odekerken et al., Example 8](https://www.uu.nl/sites/default/files/Odekerken-etal_ASPICIncomplete.pdf), neither premise is initially known. There is no argument for the conclusion. Learning either premise suffices to defend it. Both observations are relevant by their definition. Their consistency condition rules out adding both observations as facts.

I used `x` and its negation as **contestable assumptions** in `lawn`, representing the two readings in Sartor's example.

| Assumptions supplied | Verdict on award | What happened |
|---|---|---|
| Neither | Rejected | There is no argument at all. The negation of award is also rejected. |
| Only the broad reading | Accepted | The first rule supports it. |
| Only the narrow reading | Accepted | The second rule supports it. |
| Both, in dispute | Open | The assumptions undermine each other. Neither argument for the award survives grounded evaluation. |

The first row reflects a [specific choice of verdicts](https://github.com/leonagel/lawn/blob/3966a03e5ce2042b13fdb831dd491ea172583912/Lawn/Semantics.lean#L94-L120). Absence of support and defeat of all arguments share one label. The last row can coexist with Sartor's conclusion that the award is justified across the alternatives. The two computations quantify over different things. A reviewer needs to know whether the program asks about support in the unresolved dispute, or agreement after resolving it each permitted way.

### Who loses when evidence runs out?

[Gordon, Prakken and Walton's Carneades model (2007)](https://tfgordon.github.io/publications/GordonPrakkenWalton2007b.pdf) assigns proof standards by issue. An assumption, an ordinary premise and an exception can place different demands on the parties. [Prakken and Sartor](https://pure.rug.nl/ws/files/14457655/icail07bop.pdf) distinguish bringing an issue into play from ultimately persuading the decision maker. [Satoh and colleagues' PROLEG](https://research.nii.ac.jp/~ksatoh/juris-informatics-papers/jurisin2010-ksatoh.pdf) organizes rules and exceptions around the allocation of facts to be established in Japanese civil litigation.

In `lawn`, [premises record three standards](https://github.com/leonagel/lawn/blob/3966a03e5ce2042b13fdb831dd491ea172583912/Lawn/Premise.lean#L22-L43). The [burden pass](https://github.com/leonagel/lawn/blob/3966a03e5ce2042b13fdb831dd491ea172583912/Lawn/Burden.lean#L22-L39) removes unresolved burden-bearing allegations once and reevaluates the theory. In my two-allegation example the result was identical under all three standards. The label documents a standard, but this pass does no weighing of evidence. Losing an issue on the burden of proof must also be distinguished from establishing what happened in the world.

## 5. What does a precedent constrain?

[Aleven and Ashley's CATO](https://www.horty.umiacs.io/courses/readings/aleven-ashley-1997-evaluating.pdf) helped students make and challenge analogies using factors from trade-secret cases. [Horty and Bench-Capon (2012)](https://www.umiacs.umd.edu/~horty/articles/2012-ail-tbc.pdf) make a more precise claim. A decision can establish that a particular set of reasons for the winner outweighed the reasons on the other side. Future decisions should preserve the resulting constraints. A new factor can justify distinguishing the case.

[SeldenLean](https://github.com/vinicius-pi/SeldenLean/tree/48aa3b7ace80d4b694e550725241b12dc288f566) asks how much a single rationale must say to work under several readings of the record. In its [sharp-bound construction](https://github.com/vinicius-pi/SeldenLean/blob/48aa3b7ace80d4b694e550725241b12dc288f566/PrecedentLean/RestorationSharp.lean#L168-L184), disagreement about which factors are present can increase the number required. This is the stronger, single-witness question from §3.

Two projects using **Isabelle/HOL** offer complementary precedents for proof-assistant work.

- [Steen and Fuenmayor](https://orbilu.uni.lu/bitstream/10993/48438/1/2110.09174.pdf) embed abstract argumentation and reason about the semantics themselves. This is the right level for proving that a checker implements a mathematical definition.
- [Benzmüller and Fuenmayor (2021)](https://drops.dagstuhl.de/storage/00lipics/lipics-vol193-itp2021/LIPIcs.ITP.2021.7/LIPIcs.ITP.2021.7.pdf) reconstruct rival arguments in *Pierson v. Post*. Reclassifying the animal's status and changing the priority of competing values changes which case they can make. Their use of a model finder alongside the prover tests whether a chosen collection of premises can be satisfied. This guards against winning every argument by contradiction.

A related modeling risk is how much detail to put into a factor. In [van Leeuwen, Zbiegień and Steging's 2025 co-design study](https://www.steging.nl/wp-content/uploads/2025/12/NLL2FR_2025_long_paper-1.pdf), formalizing Japanese Civil Code provisions with a legal expert exposed a tradeoff. Breaking an evaluative concept into many conditions can make a model harder to read and quietly introduce judgments absent from the text. Keep those choices visible for review.

## 6. Can the statute be executed and revised?

### From provisions to computations

[Layman Allen (1957)](https://repository.law.umich.edu/facarticles/1694/) studied logical structure in drafting. [Sergot and colleagues (1986)](https://logic.stanford.edu/logicprogramming/readings/british_nationality.pdf) encoded much of the British Nationality Act in Prolog. They discussed leaving vague terms for the user and handling exceptions through failure to prove a condition. That last choice is consequential whenever the record is incomplete.

[Prakken and Schrickx (1991)](https://jurix.nl/pdf/j91-02.pdf) and [Bench-Capon and Coenen (1992)](https://intranet.csc.liv.ac.uk/~tbc/publications/AILawIsomorphism.pdf) pursued *isomorphism*, a maintainable correspondence between source provisions and formal rules. For example, keep an exception attached to its own source so that repealing it has an identifiable effect. Source correspondence helps audit a translation even though it cannot certify its meaning. [Lawsky (2024)](https://lawreview.uchicago.edu/sites/default/files/2024-11/Lawsky_Tax%20Law%20and%20Flexible%20Formalizations.pdf) asks who gains interpretive discretion when legislation is formalized during drafting.

| System | Contribution | Useful comparison |
|---|---|---|
| [Catala (2021)](https://arxiv.org/abs/2103.03198) | Statutory computations with prioritized defaults and exceptions. The paper's calculus reports a conflict when multiple sibling exceptions yield results. | The [F\* proof](https://github.com/CatalaLang/catala/blob/master/doc/formalization/README.md) covers the translation from the default calculus to a lambda calculus. Choosing faithful exceptions remains a separate task. |
| [CUTECat (2025)](https://pierregoutagny.fr/static/cutecat_paper.pdf) | Combines concrete runs and symbolic constraints to generate tests for Catala programs | Search for inputs that expose untested branches, then ask a reviewer what those cases should do. |
| [Blawx](https://ceur-ws.org/Vol-3193/paper4GDE.pdf) | A visual editor over goal-directed answer set programming | The person reading the statute can inspect the rules and query consequences. |
| [L4](https://journals.sagepub.com/doi/pdf/10.3233/FAIA230954) | A state-transition semantics for contract actions, time and deadlines | Test histories of performance and violation, including events just before and after a deadline. |

### Version, applicability and change

[Governatori and Rotolo](https://deon2008.uni.lu/Governatori_Rotolo.pdf) distinguish prospective removal of rules from changes that also remove prior effects. A provision's appearance in a current collection cannot answer which rule applies to an older event. Useful infrastructure includes [Akoma Ntoso](https://docs.oasis-open.org/legaldocml/akn-nc/v1.0/akn-nc-v1.0.html) for identifying a work, a version and a concrete publication, [LKIF Core](https://ceur-ws.org/Vol-321/paper3.pdf) for shared legal concepts, and [LegalRuleML](https://www.oasis-open.org/standard/legalruleml-core-specification-version-1-0-oasis-standard/) for exchanging structured normative rules.

Recent projects make different pieces explicit. [VLRS](https://github.com/checkablelaw/vlrs/blob/a664f912e219673c08d59594661263f28ecefe85/README.md#L20-L37) distinguishes the date being asked about from the date of the register available to the researcher. [Intensional.Law](https://github.com/anosatsuk124/intensional-law/blob/63215ae68524da862b8cf68b1b588833589279f2/IntensionalLaw.lean#L5-L23) keeps the selected interpretation and facts with a judgment and requires a reason to transfer it. [Australia's commencement example](https://github.com/45ck/lean-australian-law/blob/4d92d3108b9c41ad4ee7f3fefd2210c75d06af01/docs/tutorial.md#L19-L54) withholds a candidate date unless the caller asserts that the provision is an original unit.

### A change report that misses a loss

[LawDiff](https://github.com/hhr2449/LawDiff/tree/3cbf5af80f3e3ff55642ab511a5b22e5061baba8) takes two interpreted decision trees over integer inputs. Its [general theorem](https://github.com/hhr2449/LawDiff/blob/3cbf5af80f3e3ff55642ab511a5b22e5061baba8/LawDiff/Diff/Paired.lean#L191-L213) says that an input satisfies a change report exactly when the trees evaluate differently. For each matching entry it also verifies both outcomes and the optional difference. This lets a reviewer ask who changes under a proposed amendment instead of testing a few households.

Its [French disability benefit case](https://github.com/hhr2449/LawDiff/blob/3cbf5af80f3e3ff55642ab511a5b22e5061baba8/LawDiff/Cases/FrAAH2023Transition.lean#L141-L202) illustrates why the choice of baseline matters. [Article 2 of decree 2022-1694](https://www.legifrance.gouv.fr/jorf/article_jo/JORFARTI000046830064) compares October 2023 amounts under two calculation regimes for existing recipients. The project models parts of two historical versions of OpenFisca and separately checks a modeled protection for prior recipients. I checked the [older calculation](https://github.com/openfisca/openfisca-france/blob/c3ddd91f011a7739ce6a736506217d70d9ebc5da/openfisca_france/model/prestations/minima_sociaux/aah.py#L481-L532) and the [newer flag and selection](https://github.com/openfisca/openfisca-france/blob/c29e88ec7b1878fe09342c73fc7652f3e6ee50d0/openfisca_france/model/prestations/minima_sociaux/aah.py#L546-L603). The newer code takes a Boolean flag whose default is false.

In this restricted model of one member of a childless couple, a loss relative to the protected amount occurs exactly when the person had prior rights, the caller leaves the protection flag false, and the individual amount is lower than the couple amount. The authors construct inputs on which **both software models give zero**, while the independent protection calculation gives **€971.37**. A comparison between software versions alone misses this example entirely.

The [audit notes](https://github.com/hhr2449/LawDiff/blob/3cbf5af80f3e3ff55642ab511a5b22e5061baba8/cases/real/fr_aah_2023_transition/audit_notes.md) leave open whether both resource figures can come from one real household. This counterexample establishes a discrepancy at the input interface. Evidence of an actual underpayment would require a reachable household and a record of how the system was used. A useful follow-up theorem would characterize which interface values are reachable from consistent source records.

## 7. Which disputes actually change the answer?

I took the question at the end of the [original survey](SURVEY.md) and tested it. The [Israeli pension project](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/README.md#L53-L56) already proves a comparison between current law and one proposal [under several readings](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/IlLaw/OldAge.lean#L146-L157). Its [three-bill theorem](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/IlLaw/PensionClaims.lean#L8-L18) fixes a reading. I extended **the three-bill comparison** in a separate Lean experiment. The proof is in Appendix A.

The [simulator](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/IlLaw/PensionImpact.lean#L15-L41) rounds components before applying increases. It applies a seniority increase to both the spouse supplement and child supplements. [The project's own notes](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/blocks/old-age-pension.md#L9-L25) point out that the evidence for the two is different. I let each vary independently, leaving the rest of the calculation unchanged.

**Which proposal pays at least as much as the other two?** Bill 381 still does, for every household and every choice of base and wage in the model. The proof covers all four combinations of the two switches. The same treatment of spouse, children and the age-80 supplement must be used across proposals. The reason is simple. Bill 381's personal, spouse and child components are each at least as large as the corresponding amounts in the other two proposals. Rounding, multiplying each component by its shared nonnegative factor, and adding preserve the inequalities. Ties remain possible.

**How much would a particular household get?** The same dispute now matters. Take an eligible person under 80 with a dependent spouse, no children, 25 credited years and no deferral. Use the project's [higher wage setting](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/IlLaw/OldAge.lean#L232-L241). Figures are monthly modeled amounts in shekels before final display rounding.

| Apply seniority to the spouse supplement? | Bill 380 | Bill 381 | Difference in favor of 381 |
|---|---:|---:|---:|
| No | 6,388.00 | 6,953.00 | 565.00 |
| Yes | 7,000.50 | 7,848.00 | 847.50 |

For bill 381 the difference between readings is **₪895**. Mixing rows would even reverse the ranking. Bill 380 with the increase beats bill 381 without it by ₪47.50. That is a counterexample to an unrestricted comparison. It gives no reason to apply the readings asymmetrically. A proof about alternative interpretations needs to say which choices travel together.

**What would help decide the reading?** Israel's National Insurance Institute [lists the component rates](https://www.btl.gov.il/english%20homepage/benefits/old%20age%20insurance/pages/pensionrates.aspx) and [gives ₪4,143 for a couple with maximum seniority](https://www.btl.gov.il/Publications/booklet/hebrew_booklet/Documents/EzrahVatik.pdf#page=2). For that example under the existing scheme, including the spouse supplement yields `(1,838 + 924) × 1.5 = 4,143`. Excluding it yields `1,838 × 1.5 + 924 = 3,681`. This is independent evidence about the spouse calculation. A couple with no children cannot discriminate between the two treatments of children. Nor does a worked example for an existing scheme resolve the meaning of proposed text.

**Which further example should we seek?** I proved an exact criterion. Changing the child switch changes the modeled amount if and only if the child count, rounded per-child component, credited years and seniority cap are all positive. Give the example couple one eligible child. With seniority on the spouse supplement, bill 381 gives **₪9,500 or ₪10,326** depending on the child switch. An independently worked example with those four features would be informative. Another example with zero credited years would settle nothing about this point.

### What I would take forward

The useful unit of work is a particular question with a record of how it was answered. These are the checks I would start with.

1. Identify the source versions, question, effective date, domain of facts and possible outcomes. Decide whether the appropriate answer is an amount, a duty, a permission or a range of lawful choices.
2. Record each competing reading and its support. Specify which decisions must be shared across scenarios. Exhibit an admissible case and check the consistency of priorities and background assumptions.
3. For each question, prove agreement across the allowed cases or produce a pair that disagrees. Where feasible, isolate the smallest set of changes that makes the difference and check that the inputs are jointly possible.
4. Report the reason for uncertainty. Missing facts, a vague term, unanswered objections, silence and discretion call for different responses. If a single argument has to justify the result throughout, require that explicitly.
5. Seek independent evidence that would discriminate between the readings. Use the result to revise the admissible cases and rerun the comparisons.

In the pension example, the ranking has a common proof, the amount is sensitive, and the official example rules out one calculation for a benchmark while leaving another issue open. All three are useful results for the same small body of rules.

## Scope and reproducibility

This is a selective reading of work in legal theory, AI and law, logic, and programming languages. Similarities across projects are comparisons, without assuming direct influence. The legal examples concern the supplied models. Independent review would still be needed to establish fidelity to legislation, eligibility or a real payment.

I used Lean 4.36.0 in isolated copies. I checked the dependencies through `Lawn.Burden` and `IlLaw.PensionClaims`, the Austrian modules `Wertung` and `WertungSchnittstelle`, and the path through `LawDiff.Cases.FrAAH2023Transition`. Their repositories pin 4.36.0, 4.23.0, 4.37.0-rc1 and 4.24.0 respectively. Only LawDiff needed local proof-script changes, in `Diff/Simplify.lean` and `Cases/FrAAH2023Transition.lean`. I adjusted simplification of Boolean decisions and integer arithmetic, leaving the definitions and theorem statements unchanged.

I inspected `#print axioms` for the probes below and selected results including `offen_gdw`, `tertium_nicht_exakt`, `einmalig_exakt`, `pairedDiff_exact`, `loss_iff_flags` and `interface_reports`. They used at most the standard Lean axioms of propositional extensionality, choice and quotient soundness. These were module checks, short of full builds at the pinned versions. Source links to the Lean projects identify the revisions reviewed.

## Appendix A. Comparing the pension proposals

This is an independent extension of the [published calculation and monotonicity argument](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/IlLaw/PensionImpact.lean#L30-L78). For reproduction, use [this revision](https://github.com/matanpaul/lean-israel-law/tree/cb7112ee6cb369fef24ffc7ab5467bc3281cd791). Save the block as `PensionProbe.lean` alongside the `IlLaw` directory. The three dependencies use only the Lean distribution. In a fresh copy with Elan and Lean 4.36.0 installed, the following commands reproduce my checks. The source names `pr359`, `pr402` and `pr601` correspond to bills 380, 381 and 743. The unit is one ten-millionth of a shekel.

```sh
export LEAN_PATH=.
lean +leanprover/lean4:v4.36.0 -o IlLaw/OldAge.olean IlLaw/OldAge.lean
lean +leanprover/lean4:v4.36.0 -o IlLaw/PensionImpact.olean IlLaw/PensionImpact.lean
lean +leanprover/lean4:v4.36.0 -o IlLaw/PensionClaims.olean IlLaw/PensionClaims.lean
lean +leanprover/lean4:v4.36.0 PensionProbe.lean
```

```lean
import IlLaw.PensionClaims
open IlLaw.OldAge IlLaw.OldAge.Impact
namespace PensionProbe

def dependants (q : Policy) (f : Facts) : Nat :=
  (if f.spouse then roundBase (q.spouse * q.base) else 0) +
    min f.children 2 * roundBase (q.child * q.base)

def monthlyWith (onDeps : Bool) (q : Policy) (f : Facts) : Nat :=
  let senior := 100 + min (2 * f.insuredYears) q.cap
  let personal := roundBase (q.own * q.base + (if f.age80 then q.extra else 0))
  personal * (senior * deferral f) +
    dependants q f * ((if onDeps then senior else 100) * 100)

theorem original (q : Policy) (f : Facts) :
    monthlyWith true q f = monthly q f := by rfl

theorem difference (q : Policy) (f : Facts) :
    monthlyWith true q f = monthlyWith false q f +
      dependants q f * (min (2 * f.insuredYears) q.cap * 100) := by
  simp only [monthlyWith, ite_true, Bool.false_eq_true, ite_false]
  rw [Nat.add_mul 100 _ 100, Nat.mul_add (dependants q f), Nat.add_assoc]

theorem sameAmount (q : Policy) (f : Facts) :
    monthlyWith true q f = monthlyWith false q f ↔
      dependants q f = 0 ∨ f.insuredYears = 0 ∨ q.cap = 0 := by
  rw [difference, Nat.add_eq_left]
  simp only [Nat.mul_eq_zero]
  omega

private theorem roundMono {x y : Nat} (h : x ≤ y) : roundBase x ≤ roundBase y := by
  unfold roundBase
  omega

theorem monotone (s : Bool) (a b : Policy) (h : Covers a b) (f : Facts) :
    monthlyWith s a f ≤ monthlyWith s b f := by
  obtain ⟨own, older, spouse, child, cap⟩ := h
  have senior : 100 + min (2 * f.insuredYears) a.cap ≤
      100 + min (2 * f.insuredYears) b.cap := by omega
  apply Nat.add_le_add
  · apply Nat.mul_le_mul _ (Nat.mul_le_mul_right _ senior)
    apply roundMono
    cases f.age80 <;> simp [own, older]
  · apply Nat.mul_le_mul
    · apply Nat.add_le_add
      · cases f.spouse <;> simp [roundMono spouse]
      · exact Nat.mul_le_mul_left _ (roundMono child)
    · apply Nat.mul_le_mul_right
      cases s <;> simp [senior]

theorem ranking (p : Params) (keep s : Bool) (f : Facts) :
    monthlyWith s (pr359 p keep) f ≤ monthlyWith s (pr402 p keep) f ∧
    monthlyWith s (pr601 p keep) f ≤ monthlyWith s (pr402 p keep) f := by
  constructor <;> apply monotone <;>
    simp [Covers, pr359, pr402, pr601] <;> omega

-- Evidence for spouses and children can differ.
def selected (sp ch : Bool) (q : Policy) (f : Facts) : Nat :=
  (if sp then (if f.spouse then roundBase (q.spouse * q.base) else 0) else 0) +
  (if ch then min f.children 2 * roundBase (q.child * q.base) else 0)

def splitAmount (sp ch : Bool) (q : Policy) (f : Facts) : Nat :=
  monthlyWith false q f + selected sp ch q f * (min (2 * f.insuredYears) q.cap * 100)

theorem recovers (s : Bool) (q : Policy) (f : Facts) :
    splitAmount s s q f = monthlyWith s q f := by
  cases s
  · simp [splitAmount, selected]
  · exact (difference q f).symm

theorem childMatters (sp : Bool) (q : Policy) (f : Facts) :
    splitAmount sp false q f ≠ splitAmount sp true q f ↔
      f.children ≠ 0 ∧ roundBase (q.child * q.base) ≠ 0 ∧
      f.insuredYears ≠ 0 ∧ q.cap ≠ 0 := by
  simp only [splitAmount, selected, Bool.false_eq_true, ite_false, ite_true,
    Nat.add_zero, ne_eq, Nat.add_right_inj]
  rw [Nat.add_mul _ (min f.children 2 * roundBase (q.child * q.base))]
  simp only [Nat.left_eq_add, Nat.mul_eq_zero]
  omega

theorem splitMonotone (sp ch : Bool) (a b : Policy) (h : Covers a b) (f : Facts) :
    splitAmount sp ch a f ≤ splitAmount sp ch b f := by
  apply Nat.add_le_add (monotone false a b h f)
  obtain ⟨_, _, spouse, child, cap⟩ := h
  apply Nat.mul_le_mul
  · apply Nat.add_le_add
    · cases sp <;> cases f.spouse <;> simp [roundMono spouse]
    · cases ch
      · exact Nat.le_refl 0
      · exact Nat.mul_le_mul_left _ (roundMono child)
  · omega

theorem splitRanking (p : Params) (keep sp ch : Bool) (f : Facts) :
    splitAmount sp ch (pr359 p keep) f ≤ splitAmount sp ch (pr402 p keep) f ∧
    splitAmount sp ch (pr601 p keep) f ≤ splitAmount sp ch (pr402 p keep) f := by
  constructor <;> apply splitMonotone <;>
    simp [Covers, pr359, pr402, pr601] <;> omega

def couple : Facts := ⟨false, true, 0, 25, 0⟩

theorem amounts :
    monthlyWith false (pr359 high2026 false) couple = 63880000000 ∧
    monthlyWith true  (pr359 high2026 false) couple = 70005000000 ∧
    monthlyWith false (pr402 high2026 false) couple = 69530000000 ∧
    monthlyWith true  (pr402 high2026 false) couple = 78480000000 ∧
    monthlyWith false (pr402 high2026 false) couple <
      monthlyWith true (pr359 high2026 false) couple := by decide +kernel

theorem benchmarks :
    monthlyWith true (today high2026) couple = 41430000000 ∧
    monthlyWith false (today high2026) couple = 36810000000 ∧
    splitAmount true false (pr402 high2026 false) { couple with children := 1 } = 95000000000 ∧
    splitAmount true true (pr402 high2026 false) { couple with children := 1 } = 103260000000 := by
  decide +kernel

end PensionProbe
```

## Appendix B. Disputed premises and priorities

Use [this revision of lawn](https://github.com/leonagel/lawn/tree/3966a03e5ce2042b13fdb831dd491ea172583912). Save the block as `LawnProbe.lean` in the repository root, run `lake build Lawn.Burden`, then `lake env lean LawnProbe.lean`. The six small theorems reproduce the cases from §4.

```lean
import Lawn.Burden
open Lawn
namespace Check

def p := Lit.pos (atom "award")
def a : Authority := { cite := "toy", level := .statute }
def t (pairs : List (String × String)) : Theory :=
  { premises := [], priorities := pairs
    rules := [{ id := "A", authority := a, antecedents := [], conclusion := p },
              { id := "B", authority := a, antecedents := [], conclusion := p.negate }] }

theorem no_order : (t []).verdicts [p, p.negate] = [.open, .open] := by decide +kernel

theorem one_way :
    (t [("A","B")]).verdicts [p, p.negate] = [.accepted, .rejected] := by decide +kernel

theorem both_ways :
    let u := t [("A","B"), ("B","A")]
    u.WellFormed ∧ u.Accepted p ∧ u.Accepted p.negate := by decide +kernel

def issue (s : Standard) : Theory :=
  { premises := [{ id := "x", claim := p, kind := .fact .alleged .plaintiff s },
                 { id := "y", claim := p.negate, kind := .fact .alleged }]
    rules := [] }

theorem burdens (s : Standard) :
    (issue s).verdicts [p,p.negate] = [.open,.open] ∧
    (issue s).onBurden.verdicts [p,p.negate] = [.rejected, .accepted] := by
  cases s <;> decide +kernel

def x := Lit.pos (atom "broadReading")
def readings (xs : List Lit) : Theory :=
  { premises := xs.map (fun q =>
      { id := if q == x then "broad" else "narrow", claim := q, kind := .assumption })
    rules := [{ id := "viaBroad", authority := a, antecedents := [x], conclusion := p },
              { id := "viaNarrow", authority := a, antecedents := [x.negate], conclusion := p }] }

theorem no_reading :
    (readings []).arguments = [] ∧
    (readings []).verdicts [p, p.negate] = [.rejected, .rejected] := by
  constructor
  · rfl
  · decide +kernel

theorem common_result :
    (readings [x]).Accepted p ∧ (readings [x.negate]).Accepted p ∧
    (readings [x, x.negate]).verdicts [p] = [.open] := by decide +kernel

end Check
```
