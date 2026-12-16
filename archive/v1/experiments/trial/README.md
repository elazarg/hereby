# Comparing two representations on a fresh source

Each author first froze a small Python engine, knowing the general subject but without the chosen provision. One derives directed positions with source support over possible assignments of facts. The other folds events into a state under a reading shared across cases. The authors work independently from the same source brief and public questions. The coordinator supplies the common input and answer format. The authors can add domain code after the freeze.

A third reader chooses the provision and commits to a further question by digest before the domain implementations. After both implementations freeze, reveal the question. Classify the smallest change needed in each.

1. Read an answer already present in the public output.
2. Query existing internal values, with no new legal inference.
3. Add a substantive rule or reconstruct information from the original input.
4. Require additional input or change the generic engine.

Compare answers on the public cases and a generated finite domain. Seek pairs with identical outputs that need different answers. Record what the input already settles by assumption. Agreement between programs is evidence of consistency given those assumptions. A shared mistake in the brief can survive every comparison.

The authors and reader are distinct sessions of the same model. This is an exploratory test of specific designs. It cannot rank entire paradigms or establish legal correctness.

## Result

The [public brief](brief.md) adapted [New York UCC §2-209(5)](https://www.nysenate.gov/legislation/laws/UCC/2-209) to one buyer, one seller, one executory term and one attempted retraction. The two engines were frozen in `9a323b9`, the question digest registered in `b1decd7`, and the public implementations frozen in `5155fdc`. The digest checks the reader's [reserved question](reserved.txt). The reader knew the provision when selecting that question. The authors saw a paraphrase and an explicit list of possible obstacles, which substantially constrained the answers.

Both implementations agree with that brief on all 24 combinations at two instants. There are three verdict profiles across the two instants and 18 profiles when we preserve every combination of obstacles. An absent obstacle counts as cleared only under our complete checklist for this one legal route. Unknown judgments range over both Boolean values.

### Which term did the notice cover?

The reserved case changes one assumption. The buyer waived strict performance of A and B. The buyer sends a reasonable demand for strict performance of A, and the seller receives it. Neither term has a reliance objection.

We read the provision as permitting separate retraction for independently waived terms. We assume the terms remain executory, the other contractual conditions hold, and an effective retraction restores strict performance prospectively. We have no independent legal validation of that reading. An indivisible waiver or a notice whose meaning depends on the whole agreement would need a different test.

| First qualifying notice covers | Strict performance restored | Additional effect of a later qualifying notice covering both |
|---|---|---|
| A | A | B |
| B | B | A |
| Both | A and B | None |

**Both models score 4 under our protocol.** Both need a new input relating notices to terms. Neither generic engine needs to change. Without that relation, the first and third rows give the same original input. A single unqualified conclusion about the waiver cannot answer the reserved question.

[scope.py](scope.py) uses the same extension for each frozen implementation. Apply the route to each covered term and accumulate successful retractions. The difference after a further qualifying notice measures the change this intervention can produce. This captures a conditional power in the experiment. It supplies no general permission to send notices or guarantee of receipt.

### What the existing Law language buys us

[waiver.ruleset](waiver.ruleset) is a third implementation in Law. Its `for some "notice"` keeps the sender, recipient, demand and reasonableness attached to **one witness**. Consider a reasonable notice that never arrives and an unreasonable notice that arrives. Combining separate existential tests would allow retraction. All three implementations reject it.

There is a dual error. One notice covers both terms and its reasonableness is unknown. In our model the judgment concerns the entire notice. Choosing a value once gives either both terms or neither. Resolving the same unknown separately for each term invents A alone and B alone. If reasonableness legitimately varies by term, give the judgment a term argument and reconsider those possibilities. A domain author must decide what the judgment is about.

### What a future query adds

We compared 196 inputs before and after a further qualifying notice. For each of four fixed sets of terms barred by reliance, we tested 32 single notices, 16 pairs varying only coverage and one pair of defective notices. Empty coverage is a negative control. The Law adapter sees snapshots, and the event wrapper replays each individual notice. These tests do not model changing reliance, competing waivers, or arbitrary delivery order.

There are four possible sets of restored terms. Adding the future answer splits them into nine profiles. For example, no term is restored when nothing has arrived. A later qualifying notice can restore both terms if reliance bars neither, and only A if reliance bars B. This observation is exact on our finite cases. It gives no minimum for arbitrary future interactions.

The shared extension does much of the work. This trial gives us no basis to prefer a rule engine or an event interpreter. It does give a concrete criterion for future language designs. Can authors state which facts must share a witness, which judgments vary together, and which objects an act affects? The existing role and quantifier machinery handles this example. We did not add a new primitive.

## Replay

From the repository root, with the project's Lean toolchain and Python 3.10 or newer, run with Python assertions enabled.

```sh
lake build Law.Hebrew
python3 experiments/trial/check.py
python3 experiments/trial/scope.py
```

The second Python script verifies the digest, generates a temporary Law book, executes the current interpreter on 392 readings and checks both frozen implementations with the extension. The tests check this encoding by execution. They provide no theorem about all legal systems.

[Follow-up experiment](information.md) — how much evidence does a buyer need to choose a successful intervention?
