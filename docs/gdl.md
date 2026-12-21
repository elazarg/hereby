# Hereby and the Game Description Language

Can two versions of a procedure allow exactly the same actions, with exactly the same consequences, yet give someone different powers?

In the [registry example](../experiments/interaction/receipt.law), an office assigns a desk at the same time as a courier decides whether to ask for a receipt. The packet is then sealed. Either desk accepts the filing. Only delivery to the assigned desk discharges the courier's duty.

| Rule for receipts | Can always file | Can always comply | What to do |
| --- | --- | --- | --- |
| Acknowledge the request | Yes | No | Either desk might be the wrong one |
| Also name the assigned desk | Yes | Yes | Request the receipt and remember the stamp through sealing |

Both editions have the same ten state updates and the same effects for all eight complete plays. The amendment changes only what the courier learns. Comparing the outcomes of matching plays would miss the change in what the courier can guarantee.

## How close is the relationship?

Hereby is an independent finite relational language. It shares a logic programming foundation with [GDL](https://ijcai.org/proceedings/2011/189). The two differ in syntax and execution. The [interaction experiment](../experiments/interaction/README.md) gives selected ordinary books a **GDL-II-style execution model** and tests the resulting histories against a GDL-III interpreter.

| Question | GDL family | Hereby |
| --- | --- | --- |
| What does a description supply? | Roles, an initial position, available moves, updates, termination and scores | Typed relations, evidence, admissibility conditions and labelled rules. The ordinary evaluator needs no clock, player or objective. |
| What happens next? | A complete joint move determines the next state. GDL-II can give a move to a special random role. | A book can relate times or states explicitly. The experimental runner supplies one move per role and advances the position. Open findings have no default probability. |
| What can a participant tell apart? | GDL-II gives each role a sequence of its own actions and observations | A rule can compare records on selected reports. The runner can instead derive the participant's view from the history of play. |
| Can knowledge affect a rule? | GDL-III allows individual, nested and common knowledge in game rules | Ordinary rules can quantify over matching records. Experimental Lean protocols can consult history-based knowledge. The table adapter below evaluates its menus from the position alone. |
| What can a reviewer inspect? | A game description specifies how play proceeds | The evaluator returns conditions for tuples and individual grounds. [Review](amendments.md) can expose a change in reasons even when the outcome stays fixed. |

The sources for the information model are [Thielscher's GDL-II paper, pp. 996–998](https://cdn.aaai.org/ojs/7647/7647-13-11177-1-2-20201228.pdf#page=3) and [GDL-III, §§2–3](https://ijcai.org/Proceedings/2017/0177.pdf#page=2). In particular, GDL-II's Kriegspiel example already separates an attempted move from a valid move. In a legal procedure, bind GDL's `legal` to **available attempts**. Specify permission, authority, effect and breach separately. In [the release book](../books/registry.law) a prohibited filing clears a debt if the signature is genuine. Filtering out prohibited filings would erase that case.

## Which distinctions belong to the language?

Consider [castling](../cases/chess-castling/rules.law). An attack can
temporarily prevent a move. Moving the king costs the right to castle
even after the attack passes. A chess author chooses how to represent
that right. One GDL description could use `true(right(white,kingside))`
to consult a remembered right and a derived `prevented` predicate to
check the current obstruction. The game defines both terms.

The [GDL semantics](https://cdn.aaai.org/ojs/7647/7647-13-11177-1-2-20201228.pdf#page=4)
give selected predicates a further job. The engine supplies `true` for
the current state, reads `legal` to build the menu, supplies `does` for
the chosen moves and takes the derived `next` facts as the next state.
Both `legal` and `next` can occur as rule heads. Their different uses by
the engine explain why it needs to distinguish them. A rule can establish
a new fact that another turn takes as given.

Try the corresponding information test in Hereby. The book takes a
short history as evidence. This example varies a king move and fixes
the attack on the crossing square at time 4 only.

```sh
law=.lake/build/bin/law
probe=$(mktemp --suffix=.law)
cat cases/chess-castling/rules.law - > "$probe" <<'END'
vary moved(king,2) = stepped
yes attacked(f1,4)
define available_now()
  under "Current move" if may_castle(@kingside,@4)
define retained()
  under "Current right" if right(@kingside,@4)
define available_later()
  under "After the attack" if may_castle(@kingside,@5)
END
"$law" preserve "$probe" available_later --from retained
"$law" preserve "$probe" available_later --from available_now || test "$?" -eq 2
rm "$probe"
```

The right suffices for these two histories. The second check exits 2
and exhibits the separating pair. Both deny castling at time 4. At
time 5 only the history without the king move allows it. This tests the
selected observations of a supplied history. Generating legal chess
histories would require a much larger book.

## Knowing a menu and choosing from it

Let `A(h)` be the set of available moves at history `h`. Fix a role and an instant. Group histories by the role's view, including its own actions and all percepts, even blank replies.

- **Recovery** asks whether every pair in a group has identical sets `A(h)`.
- **Choice** asks whether the intersection of those sets in each group contains an action.
- **A guarantee** adds a test of the consequences. At every history in the group the chosen move must have a reply, and every possible reply must meet the objective.

[GDL-II, Proposition 2](https://cdn.aaai.org/ojs/7647/7647-13-11177-1-2-20201228.pdf#page=5) tests whether players know their moves. For a supplied layer and role, [`knows_moves_iff`](../experiments/interaction/KnowMoves.lean) proves that knowing each available move at every history is equivalent to recovering the full availability predicate from the view. The proof uses the same [factorization criterion](../Law/Projection.lean) as `preserve`. Apply the test to each role at **every reached layer**, including terminal positions, for the game-wide question. Use the declared menu there. The absence of outgoing transitions says only that play has ended.

If recovery holds, a policy choosing from a fixed candidate list exists exactly when each history has an available candidate. [The second theorem](../experiments/interaction/KnowMoves.lean) uses [uniform choice](../Law/Choice.lean). [The registrar](../examples/decision/REPORT.md) gives both separating examples. A perfectly informative list can reveal an empty menu. A referral can be safe even though the list leaves other options unsettled.

## When can the current record stand in for a history?

For identical report calls, [`across every record matching (...)`](books.md#what-may-a-decision-depend-on) tests the body in all admitted records giving the same answers. Knowledge tests the body at all histories with the same remembered view. If we retain only a current record from each history, can we still ask what someone knows?

Fix one participant and one instant. For each history, list the records still possible according to that participant's view. [StateReport.lean](../experiments/interaction/StateReport.lean) proves an exact criterion.

> Some report computed from the record alone reproduces knowledge of **every yes or no question about the record** if and only if histories with the same record leave the same set of records possible.

If the test passes, use that set as the report. If it fails, pick a record that is possible after one history and ruled out after the other. Asking whether that record can be ruled out separates the histories. Every report of the retained record gives the same answer in both.

For the courier, keep just the assigned desk after sealing. Compare two histories where the office assigned east.

| Courier's earlier action | Desks still possible with a plain receipt | Desks still possible with a stamped receipt |
| --- | --- | --- |
| Request | East or west | East |
| Skip | East or west | East or west |

The plain edition passes even though the courier remembers different actions. The stamped edition fails. Keeping the desk **and whether a receipt was requested** repairs the record. That extra bit is stored by the model. It says nothing about which desk the courier should see.

The [executable check](../experiments/interaction/Receipt.lean) considers records reached at this layer and allows an unrestricted report vocabulary. Its mathematical counterpart is a [bounded morphism of modal models](https://www2.mathematik.tu-darmstadt.de/~otto/papers/Chapter5_21_04_06.pdf#page=11) onto the realized records, with facts restricted to questions about those records. The theorem concerns the universal test above. Applying it to a book also requires the book's admissible records to match the intended domain. It guarantees neither expressibility in the book, availability to the official, nor preservation after future events.

Permitted evidence can differ from everything an official remembers. A reliable private tip in [the permit experiment](../experiments/interaction/Inquiry.lean) settles eight decisions beyond what the official reports justify. Keeping the two views separate makes that discrepancy testable.

## What crosses the boundary

The [adapter](../experiments/interaction/Protocol.lean) uses one known starting position, the full product of simultaneous choices and exactly one successor per joint move. The book supplies private signal sets. The [optional comparison](../experiments/interaction/README.md#compare-with-an-independent-gdl-engine) writes that finite table as ground GDL rules, adds knowledge queries, and compares every reachable prefix with an independent engine.

| Procedure | Editions | Prefixes per edition including the start | What the Hereby test varies |
| --- | ---: | ---: | --- |
| [Receipt](../experiments/interaction/Receipt.lean) | 2 | 17 | Whether the receipt names the assigned desk |
| [Hearing](../experiments/interaction/Hearing.lean) | 4 | 5 | Separate notices of closure and of a grant |

The engines agree on the 54 prefixes, their positions, menus, terminal flags, outcomes, each participant's action and percept history, and individual and common knowledge of the current position. Both receive the same transition table. This checks execution and observation **after** table construction. Separate fixture tests check the book's effects and notices. Only the Lean side checks the courier's policy. There is no GDL reader, certified translator or language containment theorem.

## What to borrow and how to test it

1. **Check the end of proceedings before advancing time.** [Haufe and Thielscher](https://cdn.aaai.org/ocs/4486/4486-21822-1-PB.pdf#page=4) give a counterexample with indistinguishable terminal and live histories. The hearing now tests this. Dropping the finished cases first would tell the applicant which case continued.
2. **Compare histories across amendments.** [Engesser et al., Theorem 1](https://ijcai.org/proceedings/2018/0248.pdf#page=6) compare a particular GDL fragment with dynamic epistemic logic by matching executable sequences, valuations and indistinguishability. For an amendment, name the corresponding moves, observations and outcomes. Check both directions at each depth. Retain a missing play, or two prefixes one edition distinguishes and the other merges. A different observation need not change any strategy, so test a specific guarantee separately.
3. **Separate the office from its holder.** [Montes, Osman and Sierra](https://ijcai.org/proceedings/2023/786) distinguish participants, positions, actions and effects. Try replacing the clerk between receipt and filing. A personal memory follows the clerk. A filed copy can follow the office. Require a model to say which one is available to the successor before using the same role across a handover.

### Grounding with sparse evidence

Game players also [compile rules into propositional networks](https://dke.maastrichtuniversity.nl/m.winands/documents/CGW_2016_Sironi-Winands-OptimizingPropNets.pdf#page=5). Hereby already has [slicing and constant propagation](../Law/Program.lean). The promising earlier step is to [separate static facts from possible bindings](https://jnv.up8.site/publication/vittaut-2014-b/vittaut-2014-b.pdf#page=3) before [expanding every witness](../Law/Book.lean).

Try `why` on `handed(I1)` with this book. Then replace `closed` with `open`.

```text
type Person = P1, P2, P3, P4
type Item = I1, I2, I3, I4, I5, I6, I7, I8
input returned(Person,Item,Person) closed
vary returned(P1,I1,P2) = proof
define handed(i:Item)
  under Returned for s:Person, r:Person if returned(s,i,r) and not s = r
```

Both versions name 16 grounds for one item. One can succeed in the closed book, twelve in the open one. Extending the roster to 32 people yields 1,024 grounds per item. Only one can succeed with closed evidence. The open question reaches 992 independent parameters, beyond the reference enumerator. These are structural counts. They measure no speedup.

A first trial could index immutable positive facts and skip constructing impossible bodies. Keep the same complete list of grounds for `why`, including false ones. Compare all four-person answers and grounds with and without the provision. Check missing required facts, adjustable evidence, uncovered answers and cycles separately. Time grounding and explanation export independently before changing any default.
