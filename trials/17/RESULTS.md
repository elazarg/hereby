# Trial 17 · The found watch

[Executable Hebrew articles](../../examples/il/lost/lost.ruleset#L25-L82) · [Four readings](../../examples/il/lost/watch.evidence) · [Original Knesset text](https://fs.knesset.gov.il/7/law/7_lsr_209702.pdf)

The language was frozen at `7f408b2` before selecting §§1–3 of the 1973 Israeli Return of Lost Property Law as enacted. The repository had no model of this statute. The cases and checks were written after reading it. This is a transfer test on a new statute, with no blind answer key or legal review.

Run from the repository root.

```sh
./lawbook run examples/il/lost/lost.ruleset examples/il/lost/watch.evidence
python3 -B trials/17/show.py /tmp/lost
```

Open `/tmp/lost/lost.html` for the rules and traces. The script also writes the executable `lost.book`. With no output directory the script just runs the checks.

## What transferred

The same action can be permitted and required. Notification supports permission. A matching police demand also supports a duty. Changing only the addressee removes the duty. A late report can still support the delivery rule while failing the prompt-report route to compliance. Return to someone entitled to possession counts in this model. Entitlement belonging to someone else does not.

Four readings and five targeted edits passed, along with recovery of the Hebrew articles from expanded English. The first draft failed to parse because the word ערכו in the low-value exception is also a comparison keyword. Rewording that phrase resolved it. No language code changed.

## Where the model stops

- Section 2(a) imposes one alternative duty. The word או is inside the action name. Two clauses separately test compliance by return or prompt notification. The interpreter cannot derive those alternatives from the duty itself.
- The facts supply the relevant judgments about loss of control, abandonment because of low value and promptness. One finding and one relevant notice per person and object are assumed.
- Section 3 uses the taking requirement from §2(a). It assumes one premises holder per object. The holder is a witness to the two duties. On receipt, the holder also qualifies as a finder. The model keeps the original finder in the record and cannot determine whether any outstanding duties survive handover. The two explicit role substitutions are particularly awkward to read.
- Sections 4 onward, including acquisition of title, are outside this trial. This example does not advise on current legal obligations.

## After the trial

The original translation is in commit `31d91a6`. The live example now uses a shared article topic, simultaneous named role substitutions and a fulfillment block. The original findings above describe the first attempt.

In each reading a duty can introduce one result with `fulfilled as "name"` (Hebrew `קיום החובה`). Its subsequent clauses are independent sufficient routes. Each inherits the entire duty tuple and has its own existential witnesses. The compiler conjoins the applicable duty to every route before ordinary rule checking. Two routes can both succeed. Silence proves neither breach nor an exclusive choice. The result is available to later rules. Permissions and prohibitions cannot take this block.

A topic such as `בעניין "החפץ"` supplies the omitted matter of actions in the articles. Explicit matters still work. In a call, `[formal := actual, …]` changes all named arguments simultaneously. A comparison or action needs a declared role on its left. Use quotes for identifiers that really do resemble an expression. The renderer checks the inverse before dropping quotes.
