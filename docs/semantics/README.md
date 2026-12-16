# What does a law denote?

Start with [what follows from a checked book](limits.md) for the current audit of counts, evidence, query scope, transitions and remaining gaps.

The [execution proposal](steps.md) applies these distinctions to the filing office and a complete board game. It includes the design for repetition, draws and observation-dependent choices.

Should we interpret possible histories? **Keep that as a candidate. First specify which questions two interpretations must agree on.** A chronological record works well for a notice taking effect on receipt. Reading the record cannot by itself tell us who could have acted differently, what they knew, or which reading of a disputed term must persist across hypothetical cases.

The [assessment of semantic gaps](gaps.md) tests where the implementations agree, where they lose information and which differences need an explicit policy. The [operator guide](operators.md) describes the resulting Lean library for knowledge and sequential choice.

Can a reading carry a weight? [What a weight can decide](weights.md) reviews two experiments on shares of weighted readings, the earlier work they repeat and the objections courts have raised to numbers.

## Start with a separating question

Suppose two enactments forbid Ada to sell to Ben. In one she promised Cy, in the other Di. Suppose only the promisee can release her, and even a prohibited sale transfers title. The enactments agree on compliant conduct before release and on the buyer's title. Ask whether Cy can release Ada and they differ. A history model can capture this by including attempted releases and their consequences. A directed claim and a rule about release can capture it without enumerating histories. Both need a reason to associate the power with Cy.

[Rules, positions and argument](rules.md) develops this example. [Rights](rights.md) asks when the resulting positions give a system-wide guarantee.

## Competing starting points

| Candidate meaning | Natural question | Test that demands more information |
|---|---|---|
| Set of acceptable worlds or traces | Can two requirements both be met? | What effect does a forbidden sale have? |
| Function from case facts to a calculation | How much is due? | Which premise can be challenged to change it? |
| Rules deriving supported conclusions | Which grounds support or oppose a claim? | Which conflicts survive a priority or a ruling? |
| Relations among people, acts and institutions | Who owes whom what? | Who can extinguish the position, by which act? |
| Interpretation of each possible history | What holds after these events? | Which answers across cases share one interpretation? |
| State transitions, possibly with partially ordered events | What can change next? | Do two orders at the same timestamp have different effects? |
| Game with information and control | Can the applicant secure a hearing? | Does a hidden choice belong to an adversary, a chance process or an interpreter? |
| Contract between a component and its environment | What does the office guarantee given reliable delivery? | Who must establish that the delivery assumption holds? |

These choices can coexist. A rule may define a transition, a game may generate histories, and a contract may constrain the game. Cost matters. Adding the entire source and a universal evaluator to every answer defeats any comparison of representations.

The [dynamics review](dynamics.md) considers order, agency and effects. The [composition review](composition.md) revisits legal formalizations, logic and software verification. [Sibling projects](siblings.md) traces specific ideas to v, las, vegas, vegasCore and related code.

## What survived testing?

[Distinguish.lean](../../experiments/semantics/Distinguish.lean) proves a simple criterion. A query can be recovered from a summary on its image exactly when equal summaries always give equal answers. This is an existence result. For a negative result we only need two cases and one question. For a positive result we also want an executable way to recover the answer.

### A full record and a small machine can agree

In the [Article 8 experiment](amendment.md), a notice in transit and an unsent notice give the same answer today. Try delivering it. Only one record contains a message to deliver. If the office accepts a certified receipt as input, the delivery service handles that distinction.

| Question | Distinct answers today | States needed for all future scripts with dispatch and delivery | States needed with certified intake |
|---|---:|---:|---:|
| Has the amendment taken effect? | 2 | 3 | 2 |
| Also identify protected parties | 5 | 12 | 8 |
| Also give the legal basis | 9 | 16 | 12 |

These are exact counts for the specified inputs and observations in a restricted model. Lean proves agreement between a record-based test and an incremental machine for every finite transport script. Law's existing rules agree on all 16 current cases. The source was selected independently, then read before modeling. This tests transfer to fresh material. It does not validate the legal interpretation independently.

### Separate possible answers can invent a reading

Let F be a family of readings, each assigning an answer to every case. Publishing just the possible answers for each case lets a client choose a different reading each time. Lean proves that this recovers F exactly if and only if F permits every such recombination. In the [pension comparison](../FRAMEWORKS.md#7-which-disputes-actually-change-the-answer), mixing readings can reverse a ranking that holds under either reading applied consistently.

For three yes/no cases, only 27 of 255 nonempty families are recovered exactly this way. Even retaining every pair of answers misses 90 families. For example, if the number of yes answers must be even, every pair is possible but three yeses together are impossible. These are exhaustive toy counts, with no claim about frequency in law.

A shared reading parameter is one remedy. Giving every choice global scope would introduce the opposite error when an official may exercise discretion separately in each case. A language needs some way to express the scope of a choice if clients make such comparisons.

### A path can exist without a usable strategy

For each possible staffing roster there may be a desk where filing succeeds. An applicant who cannot see the roster must choose the same desk in indistinguishable situations. In [Rights.lean](../../experiments/semantics/Rights.lean), two environments with the same charter differ on guaranteed access. An access test over the charter alone cannot distinguish them. Quantifying over a stated class of environments gives a different, meaningful test. Whether guaranteed access is the right legal standard remains open.

The [venue experiment](../../experiments/semantics/compare.py) also separates ability from obligation. At five credits a deposit of four and fee of three can both be paid if the deposit returns first. Reversing the two operations at the same instant defeats payment. This checks the arithmetic and replay independently of Law's planner.

### A private observation can change another person's options

In the [handoff](../../experiments/handoff/README.md), the registrar can use an acknowledgment to avoid a prohibited duplicate report. Jo can even infer which claim was released from silence under an agreed selective resend policy. Allow messages to be lost and that inference fails. The [library](operators.md) keeps all possible outcomes of the registrar's policy together when checking Jo's next choice.

## Consequences for incompatibility tests

Keep the evidence for each answer distinct.

- Opposed grounds can coexist. Show both derivations and any rule resolving them.
- No coherent reading survives. Show which constraints on readings conflict.
- No feasible compliant execution exists. State the budget, time horizon and permitted moves.
- No policy guarantees success. Identify choices that must be made with the same information.
- The record is incomplete. Exhibit completions that change the answer where possible.

Check that the assumed environments and eligible cases exist before reporting universal success. A missing report can leave a deadline question open even when the actual event already happened.

## Original proposal for the waiver experiment

Freeze two independent implementations before selecting another source. Give one team directed rules with explicit grounds, the other an event model with shared interpretation parameters. Ask a third reader to prepare paired cases involving a waiver, a conflicting amendment and incomplete evidence. Reserve one intervention until after both teams publish their answers. Compare agreement, the facts each implementation delegated to judgment, and what had to change to answer the reserved question. If a simpler representation handles the intervention using its original vocabulary, that is evidence for keeping the extra machinery local to a library.

## Replay

Run from the repository root with the project's Lean toolchain and Python 3.

```sh
bash experiments/semantics/check.sh /tmp/law-semantics
```

Open `/tmp/law-semantics/meaning.html` locally. Choose an observation and an input protocol, then compare two states and try the shortest distinguishing sequence. The script also runs the Lean proofs, cross-checks the machine partitions in Python and compares the finite experiments with [recorded results](../../experiments/semantics/results.txt).

## Follow-up

The [blinded waiver trial](../../experiments/trial/README.md) tested two frozen engines on an independently selected provision. Both lost the same distinction when a notice covered only one of two terms. The existing Law language handled the extension.

[Conflicting evidence and norms](../../experiments/support/README.md) compares four treatments of testimony and two priority policies using one verified ground evaluator.
