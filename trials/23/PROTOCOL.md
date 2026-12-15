# Trial 23 · Transfer across rule systems

The experiment freezes the Lean implementation, catalog, CLI, package configuration and toolchain at the revision in [baseline](baseline). [language.sha256](language.sha256) lists the exact files. Check these before scoring. No changes to the language, library or checker during the experiment. New assessment code may read, run and compare books. It may not supply any missing inference to the evaluator.

## Sampling and scoring fixed before modeling

Use a purposive sample. Aim for at least 40 distinct source questions. Cover five inhabited continents, several fields of secular law, multiple Jewish halachic provisions, at least two other religious traditions and two games. Additional technical rules are welcome. Assign separate authors to regional and religious groups. Select sources with identifiable provisions. Retain attempted questions that cannot be modeled in a group's NOTES.md. No claims about random sampling, doctrinal consensus or current applicability.

One unit is one identified source question with one reusable rule text. Several cases, paragraphs, exceptions, derived predicates or language renderings do not multiply the unit count. Record the source and expected answers before inspecting execution. Author and test designer can be the same agent. Preserve substantive disagreements and repairs in notes. Label any follow-up tests added after inspection separately.

* Use an ordinary .book with named readings as separate situations. Report the exact set of tuples for each declared query predicate in every case. Test at least four situations including a positive, a negative and a challenging change of facts. Distinguish an empty set from an explicit contrary result. All ordinary readings must settle.
* Record a paired .json with title, jurisdiction, citation, url, question, scope, limits, fit, features, queries and cases. Classify as direct if the book derives the answer from stated facts within the selected question. Use conditional if material classification, computation or state evolution is delegated to input. Mark a genuine failure as blocked in NOTES.md with the source and reason. Never supply the target answer as a finding.
* Compare exact result sets using the frozen checker. Count build, execution, incorrect answer and recovery failures separately. Test re-reading through the other language using the existing printer. Report limits of coverage independently of agreement with the authored cases.
* After authorship, challenge a subset with cases devised by another agent. State who saw the models, which sources were checked and what remains unaudited. Preserve the original cases. This is a test of expressibility and error discovery, not a professional legal or religious opinion.
