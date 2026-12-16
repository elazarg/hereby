# Trial 18 · Calling for help

[Hebrew rules](../../examples/il/rescue/rescue.ruleset#L26) · [Cases](../../examples/il/rescue/cases.evidence) · [Knesset enactment, p. 245](https://fs.knesset.gov.il/14/law/14_lsr_211515.PDF)

The language was frozen at `b06471e` before selecting §1 of Israel’s 1998 *לא תעמוד על דם רעך*. I found no earlier model in this repository. I chose it for its alternative forms of assistance. I wrote the cases and expectations after reading the law and refined the two split-witness cases after the first run. There was no independent answer key. This tests transfer of the grammar, with no claim of independent legal validation.

## What the distinction buys us

Section 1(b) treats certain actions as aid for purposes of the law. Putting them only inside a fulfillment block would lose that conclusion when the rescuer had no duty. A separate rule names the legal effect and the duty reuses it. The same person, victim and incident must match.

| Evidence | Duty | Deemed aid under §1(b) | Duty fulfilled |
|---|---|---|---|
| Direct assistance alone | Yes | — | Yes |
| Notice to any one of the three listed services | Yes | Yes | Yes |
| Notice only to the municipality | Yes | — | — |
| Dan calls Tal, who can help | Yes | Yes | Yes |
| Dan calls Tal, only Dan can help | Yes | — | — |
| Dan calls capable Tal without seeing Gil | — | Yes | — |

A dash means the rules did not derive that conclusion. The model infers no breach or penalty. The cases also cover calling oneself, helping another victim or at another event, and each protected interest. A single danger must be both severe and immediate. A single available method must be safe for the actor and others.

All 45 queries over 15 readings passed. Expanding to English and printing Hebrew articles again reproduced the entire source byte for byte.

```sh
python3 -B trials/18/show.py /tmp/rescue
```

Open `/tmp/rescue/rescue.html` for the offline reader. Run `./lawbook run /tmp/rescue/rescue.book` to inspect the traces.

## Interpretive choices and friction

I treat one listed service as sufficient, distinguish bystander and victim, and tie every call to a victim and incident. Severity, immediacy, causation, capability, safety and actual direct assistance are supplied judgments. The model leaves open whether making a phone call itself establishes safe capacity to assist. It covers §1 as enacted. Reimbursement, sanctions and commencement are outside this test.

The Hebrew still exposes the implementation. A literal comparison reads `הגוף ערכו משטרת ישראל`. A directed duty uses `כלפי הנפגע` where Hebrew would prefer `לנפגע`. The three services are strings in a statutory list. A useful next test would reuse institution identities across statutes while preserving different local definitions of which bodies qualify. The same distinction between an act and its statutory effect already works with ordinary derived relations.
