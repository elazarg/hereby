# Who knows enough to act?

Run from the root with `bash experiments/interaction/check.sh`. The script builds the existing library and checks the Lean proofs and three protocols. Neither the parser nor the planner imports the experiment.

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

Lean proves the knowledge update (`knows_after_iff`), the reachability criterion for common knowledge (`common_iff`), and the equivalence of locally safe choices with one response function of the role's view (`policy_iff`, using `Law.Choice.uniform_iff`). Agreement with the book is tested on the permit example.

The protocol and time horizon are explicit Lean definitions. Histories grow with branching. There is no GDL reader, search over arbitrary protocols or synthesis of joint strategies. The ordinary book language continues to specify exactly which facts a decision may use. The history layer answers a different question about what participants actually learn.
