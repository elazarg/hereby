# Reading Israel’s Penal Law in executable Hebrew

This language experiment covers one continuous span, §§1–40טו, including the definitions in §34כד. The [consolidated Hebrew text, revision 3088518](https://he.wikisource.org/w/index.php?oldid=3088518#סעיף_1) contains about 5,600 words of operative text in these 81 sections. That is roughly 15 pages at 375 words per page. The formalization has its own pagination. Compare the [Knesset legislative record](https://main.knesset.gov.il/Activity/Legislation/Laws/pages/lawprimary.aspx?lawitemid=2000479&st=lawlaws&t=lawlaws) for amendments. The reader uses a specific edition and makes no claim to be current or authoritative.

## Run and inspect

From the project root, with Lean and Python 3, run

```sh
python3 -B examples/il/penal/build.py /tmp/penal.html
./lawbook run examples/il/penal/penal.ruleset examples/il/penal/cases.evidence
```

The first command runs the second, checks the result and writes a standalone HTML reader. Omit the output path to run only the checks. The reader needs a connection only for external links. Use the print command to save the visible selection as a PDF. The download link combines the exact rules and evidence into a single runnable book.

* Compare **צורך** with **חובה לעמוד בסכנה** and select **הבדלים בלבד**. A duty attached to the role changes the result at §34טו, blocks necessity at §34יא and changes the ordinary responsibility check at §34כב. The other findings are identical.
* Compare **שיקום** with **חומרה יתרה** at §40ד. A real prospect of rehabilitation suffices in the first example. The second requires additional exceptional findings. Neither result chooses a sentence.
* Select **גזירה במתחם** and show only fired rules to follow the model from domestic jurisdiction and proof through the sentencing range. Conviction and evidence about sentencing remain independent inputs. Rules marked **חיבור שערי המודל** combine provisions for this experiment.
* Click a term to pin its declaration, inspect both readings and follow references. Click a rule label for its trace, including recorded witnesses or failed single-argument conditions. The number after the dot identifies an alternative within the cited provision.

## What the reader computes

[penal.ruleset](penal.ruleset) is ordinary Hebrew lawbook source. Its definitions are in dependency order. [sections.txt](sections.txt) supplies only editorial headings and statutory order. [build.py](build.py) indexes the checked short form, [cases.evidence](cases.evidence) and the actual output of `lawbook run`. The [reader](reader.html) tokenizes quoted names separately from the [language phrase table](../../../Law/Book/Translation.lean). It classifies tokens from their declarations and constructs reverse references, counts, case values and witness tooltips. No per-term glosses, model service or second legal evaluator are used. The indexer targets this single-key short form with one clause per line.

The checks require a Lean trace for every case, at least one activated clause per section and 11 specific contrasts. The 45 synthetic cases activate 201 of 473 clauses. An activated clause can be an intermediate definition. Neither the coverage test nor the checked text round trip establishes legal equivalence. The examples and expected contrasts were written with the model.

Eight clauses now use [quantity bounds](../../../Law/README.md#quantity-bounds). The rule supplies the threshold and its domain. A case supplies the value being compared. The [structured comparison](../../../experiments/structure/README.md) goes further for selected questions in §§2, 15 and 37. Its assumptions and input schemas are separate from this book.

## Boundaries of the translation

* A reading fixes one case key, one person or entity, one relevant offense and one assessment context. A new party, offense, circumstance or proposed sanction needs another assessment. Some examples isolate just one provision. Input tables are explicitly complete, so omissions count as negative. This would be unsafe for incomplete real records.
* The source separates 448 findings from 259 results. Age in whole years, maximum imprisonment in whole months and minute of day use finite numerical domains. Extend the domains for other values. Night uses the half-open interval from 18:30 to 06:30. Other comparisons, such as dates of enactment, the foreign limit and relative leniency, use supplied findings.
* Several lists are grouped into a single input. Legal characterizations, the identity of the relevant parties, causal links, reasonable doubt, possible alternative facts and the effect of other legislation require external findings. The model flags competing caps, hypothetical liability limits and the need for a favorable interpretation. It does not rank legal systems, simulate a counterfactual trial or search possible interpretations.
* Permissions, duties and limits are named results. The rules report the applicable fraction, cap or sentencing consideration. They do not compute monetary indexation, combine sentences, choose a sentence or enforce compliance. The ordinary responsibility check is for a completed offense with a principal actor. Corporate attribution, participation, attempt and their exceptions have separate outputs. No single result decides guilt.
