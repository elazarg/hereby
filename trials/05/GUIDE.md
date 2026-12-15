# Ask only what can still matter

From the project root, with the pinned Lean toolchain, Lake, Bash and Python 3 installed, run

```sh
d=trials/05
python3 "$d/explorer.py" > law-05.html
./cli/run decide --sorts ask "$d/revised.rules" "$d/will.fields" member grounds
```

Open the HTML file locally. The browser includes all seven example studies and uses [tables exported by Lean](Export.lean). It makes no network requests for calculations. The answers are hypothetical. No personal information is needed.

On the command line the first question in the example is whether C was one of the observers. Choose the numbered answer for no. Both remaining records support the ordinary witness basis. The reviewer can stop even though they disagree about intent. Replace `revised.rules` with `will.rules` and the original draft will ask a second question.

## Commands

```sh
d=trials/05
./cli/run fields check "$d/gdpr.rules" "$d/gdpr.fields"
./cli/run fields trace "$d/gdpr.rules" "$d/gdpr.fields"
./cli/run fields review "$d/gdpr.rules" "$d/gdpr.fields"
./cli/run fields plan "$d/gdpr.rules" "$d/gdpr.fields" member tuples
./cli/run decide --sorts trace "$d/revised.rules" "$d/will.fields"
./cli/run decide --sorts review "$d/revised.rules" "$d/settled.fields"
./cli/run decide review trials/04/desk.rules "$d/shared.fields"
./cli/run decide ask trials/04/bgb.rules "$d/german.fields" field grounds
```

[The frozen commands](../../cli/Fields.lean) read the original field grammar. `check` prints the admitted evidence file. `trace` lists matches for each possible record. `review` summarizes worst-case costs and optimal first questions. `plan` prints one adaptive strategy per result relation, breaking ties by declaration order.

[The extended commands](../../cli/Decide.lean) support sharing and a fallback. `check` prints the rule text followed by the evidence text. Keep them as separate files. `trace` distinguishes raw matches from operative grounds. `ask` follows one optimal strategy interactively. If the language declares several result relations, select one first. This selection defines the goal and costs no evidence question.

The access mode is `member` for yes-or-no membership questions or `field` for reading an entire field. The goal is `some` for existence, `tuples` for all supported tuples, or `grounds` for the exact set of tuples with their supporting rule labels. The last goal ignores duplicate hits from different bindings of the same rule. The `--sorts` flag permits applying a relation to another role in the same domain. The witness example needs it because both witnesses use the same predicate. See [trial 04](../04/GUIDE.md) for rule declarations and binding.

## Make an uncertain record

Start from [the desk file](desk.fields). Copy it outside the frozen directory.

```sh
work=$(mktemp -d)
cp trials/05/desk.fields "$work/desk.fields"
./cli/run fields trace trials/04/desk.rules "$work/desk.fields"
```

The base contains domains, times, closures and fixed positive or negative findings in trial 04 syntax. Use no `Open` statements or constraints in this file. Add one or more pairs of lines after the base.

```text
Field "delivery" fills "recipient" in "delivered to" fixing "letter"
  choose one of "Ada", "Ben"
```

A field varies one argument of a declared finding. The argument name must occur exactly once in its signature. Supply values for all remaining arguments after `fixing`, in signature order. Omit `fixing` for a unary relation. The field provides a positive or negative finding for **every listed candidate**. Unlisted tuples still require ordinary evidence or an explicit `Complete` declaration. Domain names, role names and field labels are distinct.

| Replace the second line with | Alternatives on this file |
|---|---|
| `  choose one of "Ada", "Ben"` | Ada alone or Ben alone |
| `  choose at most one of "Ada", "Ben"` | Also neither |
| `  choose exactly 2 of "Ada", "Ben"` | Both together |
| `  choose any subset of "Ada", "Ben"` | All four combinations |

Keep two leading spaces, one line per statement and LF endings. The reader rejects overlapping fields, duplicate candidates and impossible sizes. Distinct fields vary independently. To share the value across an original letter and its copy, see [shared.fields](shared.fields). Place a directive like the following **before the record** and use `decide`.

```text
Repeat "first" as "recipient" in "delivered to" fixing "copy"
```

The field named `first` determines the selection on both messages. The two uses must have the same argument sort. If the intended dependence is more complex, keep the [Boolean constraint version](linked.record) and use `./cli/run relate` with the desk rules.

## When a fallback applies

One optional `Use` directive before the role declarations names a secondary route and its primary rules. See [revised.rules](revised.rules). Selection is by the full result tuple. If the named primary matches that tuple, the secondary stays in the raw matches and drops out of the operative grounds. This limited construct cannot defeat a different result, prioritize statutes or resolve contradictory outcomes.

## Limits

Each record has at most 16 candidates per field and at most 512 combinations. The planner supports up to five available questions and 32 combinations. It uses exhaustive finite search. Exact rule and evidence texts are recoverable for admitted documents at the fixed parser version. The checking policy, supplied judgments and meaning of a relation still need explicit review.

Questions return exact answers and each costs one. A whole list can carry much more information than a yes or no. The comparison models two ways an office could obtain an answer. It makes no empirical claim about effort, price or permission. The worst-case objective alone can tie strategies that ask different questions on particular records. [Results and limitations](RESULTS.md) discuss the examples.
