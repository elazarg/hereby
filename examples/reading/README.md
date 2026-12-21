# Can a reader apply the generated rule?

Give someone **one** sheet in their preferred language. Each rule on the sheet is complete for this exercise. Each row describes a separate case. Ask which result follows and where the wording left room for doubt. Keep the other sheets, the code and the answer key out of sight until the reader finishes.

| Form | English | Hebrew |
| --- | --- | --- |
| A | [Open](https://elazarg.github.io/hereby/reading/A-en.html) | [פתיחה](https://elazarg.github.io/hereby/reading/A-he.html) |
| B | [Open](https://elazarg.github.io/hereby/reading/B-en.html) | [פתיחה](https://elazarg.github.io/hereby/reading/B-he.html) |
| C | [Open](https://elazarg.github.io/hereby/reading/C-en.html) | [פתיחה](https://elazarg.github.io/hereby/reading/C-he.html) |
| D | [Open](https://elazarg.github.io/hereby/reading/D-en.html) | [פתיחה](https://elazarg.github.io/hereby/reading/D-he.html) |

## Generate the material

Use the [reader test environment](../../checks/README.md) with Playwright and Chromium. From the repository root run

```sh
lake build law
python3 -B views/audit.py
folder=$(mktemp -d)
node examples/reading/trial.cjs --out "$folder/trial"
echo "$folder/trial"
```

Choose a new directory for each run. Open one of the eight files under `sheets/`, for example `B-he.html`. Each is self-contained and can be printed. The response code records the form, then the choices in case order for each rule. Y means yes, N means no, ? means unclear and · means unanswered. There is no submission or storage service. Only distribute the sheets. The separate `answers.tsv` records the targets, facts and decisions. Keep this key with the original files, since a change of book or case order can change the meaning of a form letter.

For a comparison, assign one of A through D before the reader sees any rule. Use different readers for the alternatives. Compare A with C and B with D **within the same language and rule**. Where both settings give identical wording the key marks the pair as shared. Treat it as a control. Record wrong answers, uncertainty and the phrases readers identify separately. Use new material to test a revision after seeing the answers. These small exercises can expose a defect. They cannot establish comprehension across people, languages or legal systems.

## What comes from the book

| Topic | What changes between cases | What an incorrect reading can miss |
| --- | --- | --- |
| [Inspection payments](inspection.law) | Which examiners visited and which signed | A witness shared by two predicates versus two separately scoped tests |
| [Ownership](drive.law) and [exemption](wider.law) | Sole owner, registration and exemption | The extent of an exception |
| [Survival](../../Law/Examples/Survivorship.lean) | Direction of proof, absence of proof and relative age | A presumption can operate even when neither claim is established |

The [builder](trial.cjs) takes the words and nested lists from the actual page. The people designing the exercise choose the question, the sampling frame, the language of the question and the labels of the facts. The sole-owner restriction is a sampling choice. Both owners remain possible in the driving book. The survival exercise exchanges the two people in the question and the evidence columns while leaving the book's ages fixed. The book supplies only evidence about the order of death, so the sheet makes no assertion about the actual order.

For each sampled record, the builder checks the named finding cells, admissibility and result against both the page circuit and a fresh evaluation of the published formal source. The [selector](probes.cjs) keeps a smallest subset covering every attainable answer vector and a pair differing in just one feature for each feature that can change each answer. Owner identity counts as one feature. This small exact search is limited to sixteen **candidate cases** per table, independently of the evaluator's parameter limit. The current sheets use seven inspection, five driving and four survival cases. Passing every case still leaves room for an untested interpretation.

Run `node examples/reading/trial.cjs` without a destination for the automated checks. They include narrow screens, list hierarchy and agreement of the keys across languages and wordings. A human reading trial is separate.
