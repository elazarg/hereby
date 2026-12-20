# Who knows enough to act?

Run from the root with `bash experiments/interaction/check.sh`. The script builds the existing library and checks the Lean proofs and five procedures. It also runs in `bash checks/stability.sh --research`. Neither the parser nor the planner imports the experiment. See [how this relates to GDL](../../docs/gdl.md).

## Can a receipt change what the courier can guarantee?

The [book](receipt.law) gives the office and the courier simultaneous choices. The office assigns east or west while the courier requests a receipt or skips it. A sealing step gives no new information. The courier then chooses a desk.

| Edition | Guaranteed filing | Guaranteed compliance |
| --- | --- | --- |
| Without `Name the desk` | Either initial choice | No initial choice works |
| With `Name the desk` | Either initial choice | Request the receipt, then follow the stamp |

[Receipt.lean](Receipt.lean) compares both editions on all seven positions and ten joint transitions. It checks all eight complete plays against the expected private replies and the filing and breach rules. It then works backwards using [`secures`](Policy.lean). When a receipt is requested, the courier's view after sealing includes the earlier stamp. The same ready position can be reached without having learned the assignment. Replacing histories with positions would erase that distinction.

[`hasReport_iff`](StateReport.lean) proves an executable test for when a report of the current record can reproduce the role's knowledge of every Boolean record question. The test passes for the desk in the plain edition. The stamped edition needs more information. Keeping whether the courier requested a receipt suffices here. See [the two histories that explain why](../../docs/gdl.md#when-can-the-current-record-stand-in-for-a-history).

## Does the applicant know the hearing ended?

In [the hearing](hearing.law), the panel can grant, dismiss or reserve the petition. Only a reserved petition continues to a second sitting. A grant notice goes out on a grant. A closing notice goes out on either final decision. The applicant always has the same standing instruction to wait.

| Notices enabled | Can tell if proceedings ended | Can tell if a grant has already issued |
| --- | --- | --- |
| Neither | No | No |
| Closing only | Yes | No |
| Grant only | No | Yes |
| Both | Yes | Yes |

[Hearing.lean](Hearing.lean) checks the first sitting before advancing to the second. Silence about a grant can mean either dismissal or reservation. The test compares the panel's actual choice and both roles' signals too. Reversing the meaning of a signal can preserve exactly which histories a person can distinguish.

## Running a procedure from a book

[Protocol.lean](Protocol.lean) checks a small convention local to these two examples. Every name below is an ordinary relation. Running `law check` validates the book. Running `law ask` alone leaves the open cells independent. Only the adapter supplies exactly one position and one available action per role.

| Port | Interpretation |
| --- | --- |
| `current(Position) open`, `does(Role,Action) open` | Inputs supplied by the runner. The book cannot pre-fill them. |
| `initial(Position)` | Exactly one starting position, fixed before play |
| `available(Role,Action)`, `terminal()`, `outcome(Result)` | A menu, end flag and set of answers read from the current position before anyone moves |
| `successor(Position)`, `sees(Role,Signal)` | Exactly one next position and a possibly empty set of percepts per role, read from the old position and whole joint move |

The runner checks the linked dependencies of initial and pre-move questions, including indirect reads. It checks every declared position, even an unreachable one. At each live position every role needs a nonempty menu. The runner takes their full product, checking an explicit edge budget before allocating it. At a terminal position the declared menu is still observable by the reviewer and no transition is taken. Participants receive just their own actions and signals.

This pilot requires settled external data. It rejects assumptions, coverage guards, `across` and `applies`. That restriction belongs to this adapter. The remaining three examples below use Lean to describe the protocol and can consult ordinary books that use these features. The adapter has no built-in persistence, clock, chance, interpretation of scores or strategy search. The tests supply the time horizon and the questions.

## Compare with an independent GDL engine

The optional `--gdl` test uses [GDL-III on ProbLog](https://github.com/GumbleDorf/GDL-III-engine/tree/9bf76a908d6ab0777c229a00e59c520fc2b7a8c5). The experiment reads the engine's internal history and state as well as its public moves. The command below pins the tested version. It needs Git, Python 3.10 or later with `venv`, and network access for setup. Run from the root.

```sh
(
  set -eu
  scratch=$(mktemp -d)
  trap 'rm -r "$scratch"' EXIT
  git clone -q https://github.com/GumbleDorf/GDL-III-engine.git "$scratch/engine"
  git -C "$scratch/engine" checkout -q --detach 9bf76a908d6ab0777c229a00e59c520fc2b7a8c5
  python3 -m venv "$scratch/env"
  "$scratch/env/bin/python" -m pip install --only-binary=:all: problog==2.3.0
  PATH="$scratch/env/bin:$PATH" PYTHONPATH="$scratch/engine" bash experiments/interaction/check.sh --gdl
)
```

[Trace.lean](Trace.lean) exports the machine alongside a separate list of expected histories. Only the machine supplies rules to [gdl.py](gdl.py). Each position becomes a single fluent. Each edge supplies a `next` rule and its `sees` rules guarded by the position and the entire joint move. Each result stays a separate predicate. All roles get a constant zero score. Two extra GDL-III queries ask who knows the current position and whether it is common knowledge.

The other engine generates plays from its own menus, including the empty prefix and all terminal prefixes. The comparison keys prefixes by the complete sequence of joint moves. At each prefix it checks position, menus, end flag, results, both remembered views and both knowledge queries. The inventory requires 17 prefixes for each of two receipt editions and five for each of four hearing editions. No probabilities enter the comparison.

Both engines share the book's compiled table. A wrong notice in that table could produce identical wrong signals in both engines. The direct tests above supply an independent expectation about each notice. The comparison covers only these fixtures, their simple identifiers and the interpreter's prefix syntax. The external engine does not check the policy calculation.

## Two private checks and a public certificate

In [the registry](../../books/registry.law), Ada filed a release without leave. The filing violates the rule in either record. It clears the debt exactly when the signature is authentic. Removing the prohibited act from the possible histories would lose the case.

In [Registry.lean](Registry.lean) a clerk and an auditor each choose privately between checking the signature and getting a receipt. Both can receive “yes”. A receipt confirms only that the filing was recorded. After resealing the file everyone receives the same blank observation. Remembering which question they asked still matters.

Consider a genuine signature checked by both officials. Each knows the release took effect. The clerk cannot tell whether the auditor checked the signature or merely obtained a receipt. In the latter history the auditor cannot rule out a forgery. Following those two links explains why the release is **not yet common knowledge**.

The clerk issues a public certificate exactly when they know the release took effect. In two of the eight histories the certificate appears and the release becomes common knowledge. Silence can also mean the clerk chose a receipt. The inspection and publication protocol is an experimental addition to the book.

## What can the clerk guarantee?

[Inquiry.lean](Inquiry.lean) obtains the [permit book](../../books/inquiry.law)'s eight records in a single call to `Model.enumerate`. The clerk receives an address report and chooses a register. Can they then correctly grant or refuse? A fixed request must be chosen in advance. An adaptive request may depend on the address.

| Service | Histories after the request | Adaptive | Fixed |
| --- | ---: | --- | --- |
| Both registers always reply | 16 | Yes | No |
| The reply includes a reliable private tip about eligibility | 16 | Yes | Yes |
| Either register can withhold its reply | 32 | No | No |
| A request is possible only for a positive entry | 8 | No | No |

For ordinary service the experiment checks every request and every decision against the book's own `request` and `safe` rules, plus `adaptive` and `fixed`. The protocol uses only the district, the requested extract and the test for a correct decision. It gets no answer key when computing knowledge.

The private tip separates knowledge from justified reliance. The tip settles eight decisions after the wrong register was consulted. Those decisions still fail the book's test using only official reports. The last two rows distinguish a possible bad reply from a missing move. In the last row some address-compatible records have no such move. Examining only successful requests would hide that failure.

## Which law governs its own amendment?

[Amendment.lean](Amendment.lean) takes a motion as a document. Its text supplies `endorsement()` to the [standing procedure](assembly/procedure.law) and can introduce auxiliary definitions. The experiment compiles the document for all eight ballots. The assembly carries the current document and its decision table as state. At each sitting the **old text** decides whether the submitted text takes effect. The original has no list of possible replacements.

Try submitting a different rule by passing a file with definitions in ordinary book syntax.

```sh
bash experiments/interaction/check.sh experiments/interaction/assembly/majority.law
```

The assembly starts with [unanimity](assembly/unanimity.law). Ada and Bo vote to replace it with [majority](assembly/majority.law). Cy's vote is unknown. The chair privately records the result. At the second sitting Ada and Bo alone vote to restore unanimity.

| Cy at the first sitting | First result | Rule governing the second vote | Second result | Final rule |
| --- | --- | --- | --- | --- |
| Yes | Adopted | Majority | Adopted | Unanimity |
| No | Rejected | Unanimity | Rejected | Unanimity |

An observer who knows the roll call constraints and sees neither result nevertheless knows which text is in force at the end. They still cannot tell whether either motion passed.

The procedure also illustrates how one particular kind of indeterminacy can be a legal ground. A candidate announcement is a Boolean input. For the same ballot, test both announcements for agreement with what the rule endorses. Only a unique yes changes the law. The [reversal](assembly/reversal.law) leaves no consistent announcement. The [confirmation](assembly/confirmation.law) leaves two. In each trial these outcomes arise only on the history where the amendment passed. The other history still gives an ordinary rejection.

The procedure explicitly chooses the question to test for consistency. It supplies no general interpretation of recursive negation. A missing definition or a direct negative cycle still fails validation. The host loads finite documents and changes the active module. Books themselves have no general facility to read or execute text stored in a cell.

## Semantics and limits

[Interaction.lean](Interaction.lean) takes inspiration from [GDL-III](https://ijcai.org/Proceedings/2017/0177.pdf). A layer contains the possible histories at a single instant. Start with a list of states. A protocol step lists all joint moves from each history, each with a new state, an action per role and a percept per role. A step can use knowledge computed on the previous layer. An empty list ends that history. To keep an ended history observable at later instants, give it an explicit idle transition.

Roles start with empty views. Put initial disclosures in a first step. A view records one's own actions and percepts in order, including blank observations. A query takes a point belonging to the queried layer. Knowledge holds if the proposition holds at every point with the same view. Common knowledge uses every finite chain of such matches, allowing a different group member at each link.

[Policy.lean](Policy.lean) checks a proposed action against every history with the same view. Each must admit at least one reply and all replies must achieve the goal. Evaluate knowledge at the next instant against the entire next layer. Narrowing that layer to the chosen branch could silently tell another participant which hidden move occurred.

Lean proves the knowledge update (`knows_after_iff`), the reachability criterion for common knowledge (`common_iff`), and the equivalence of locally safe choices with one response function of the role's view (`policy_iff`, using `Law.Choice.uniform_iff`). [KnowMoves.lean](KnowMoves.lean) connects knowledge of the menu to recovery as a function of the view. Its examples separate knowing a menu from choosing a member safely. Agreement with the book is tested on the permit example.

Histories grow with branching. There is no GDL reader, search over arbitrary protocols or synthesis of joint strategies. The ordinary book language continues to specify exactly which facts a decision may use. The history layer answers a different question about what participants actually learn.
