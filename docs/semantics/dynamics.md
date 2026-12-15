# Dynamics · Can someone comply?

Consider a fictional club. A member must register a claim before closing. The member can visit exactly one of two desks. Exactly one desk is staffed. A visit there always results in a stamp before closing. An empowered clerk's stamp registers the claim. Initially the member cannot see the staffing assignment.

| Desk chosen | East staffed | West staffed |
|---|---|---|
| East | Registered | Missed |
| West | Missed | Registered |

**Compliance is possible in each staffing arrangement. The member has no guaranteed way to comply.** Posting the assignment before the visit changes the second answer while leaving all four outcomes intact. A rule conflict, an infeasible outcome and a lack of information call for different explanations.

## Five questions about the same rule

1. **Did this run comply?** Evaluate an ordered, completed record against a temporal condition. A visit followed by closing with no stamp fails. A log ending at the visit could still be incomplete. [De Giacomo and Vardi](https://www.cs.rice.edu/~vardi/papers/ijcai13.pdf) give finite traces a definite endpoint. Deciding when a log covers the relevant interval is a separate problem, illustrated by [Window.absent_iff](../../Law/Window.lean).

2. **Could the process comply?** Give states and physically available moves. From the initial state, some paths reach registration before closing and others miss it. After visiting the empty desk, no successful continuation remains. This is branching reachability in the sense of [Clarke, Emerson and Sistla](https://www.cs.cmu.edu/~emc/15-820A/reading/p244-clarke.pdf). An eventual response guarantee alone gives no deadline bound.

3. **Who can ensure compliance?** Assign control of moves and specify observations. An actor's strategy must give the same choice after indistinguishable histories. With a hidden roster, `∀ roster ∃ visit` succeeds and `∃ strategy ∀ roster` fails. With the roster visible, the strategy “choose the staffed desk” succeeds. [Alur, Henzinger and Kupferman](https://www.cis.upenn.edu/~alur/Jacm02.pdf) quantify over strategies and their possible outcomes. Restricting choices to observed information is an additional assumption here. Compare [trial 6](../../trials/06/Memory.lean).

4. **Which order is established?** Relax the timing guarantee. Independent records show a stamp and closing but leave their relative order unknown. If both linear extensions are possible, only one satisfies strict precedence. A causal precedence requirement would instead ask whether the order itself contains a path from stamp to closing. [Lamport](https://research.cs.wisc.edu/areas/os/Qual/papers/lamport-clocks.pdf) distinguishes causal order from its total extensions. Missing evidence of order and established concurrency also differ.

5. **What does the act accomplish?** Add a rule forbidding clerks to stamp without review. An unreviewed stamp could register the claim while breaching the clerk's duty. If review is instead a condition of institutional power, the same stamp could have no effect. [Jones and Sergot](https://www.doc.ic.ac.uk/~mjs/publications/InstitPower.pdf) separate institutional power, permission and practical possibility. [Sergot and Craven](https://www.doc.ic.ac.uk/~mjs/publications/deon06.pdf) assess transitions and states separately.

## A test for competing designs

Keep the claim, visit and deadline fixed. Vary only roster visibility, then only evidence of order, then only the legal effect of an unreviewed stamp. Ask for a successful path, a strategy or its counterexample, and the institutional result with any breach. Record whose obligations count and which histories are admissible. If the histories are empty, report that before claiming a universal guarantee. These are proposed comparisons, independent of any choice of interpreter.
