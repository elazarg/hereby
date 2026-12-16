# Trial 02 · A right and a restriction in one paragraph

[Protocol](PROTOCOL.md) · [Draw](draw.txt) · [Source checklist](CHECKLIST.md) · [First encodings](First.lean) · [Score](first.txt) · [Later recombination](Combine.lean)

I expected another universal right that the new standing form could handle on its own. [ECHR Article 5(1)](https://www.echr.coe.int/documents/604084/839313/Convention_ENG.pdf#page=6) defeated that prediction. It names a right, prohibits a deprivation outside a set of conditions, and distinguishes six groups of grounds. The list and the shared procedural requirement matter independently.

## Frozen forms and controls

| Competitor | Result | What happened |
|---|---|---|
| Standing attribution | Partial | The generic relation and English inverse work for the first sentence. The proof covers any person, with either protected interest and no event required. The relation says nothing about the prohibition. |
| First qualifying event | Partial for locating a deprivation, miss on the prohibition | The same person can be affected at the same position in two streams. One record fails the procedural test, the other passes the modeled gates. The locator returns index zero for both. |
| Direct Lean comparison | Full for the scoped structural check, no English inverse | A separate right relation and a case analysis on the record express the target. The case analysis places the common procedure check outside 24 alternative conjunctions. This count describes our expansion, not the number of legal grounds. |

The direct comparator is the executable reference for the restriction. For the first sentence we rely on the unrestricted mathematical claim proved for the standing form, so that portion has no independent second encoding. The direct comparator does not meet the publication requirement. The universal attribution and first-event forms both lack the complete paragraph.

The order prediction also needs revising. A search for the **first deprivation** adds nothing to the conditional test on one selected deprivation, but sequencing still matters. In (a), moving a conviction from before to after detention changes the answer in our synthetic case. In the experiment those events are on separate days. The coarse calendar representation does not decide their order on the same day.

I did not put a question like “is this deprivation unjustified?” into the first-event vocabulary. It would have hidden the operation under test in the vocabulary. The counterexample is specific to the first encoding. It does not establish a general impossibility of using a richer event logic.

## Controls

The [test program](Score.lean) exercises each of the 24 minimal positive paths. It removes the common procedure and the fact of deprivation separately, then makes 85 deletions of individual route prerequisites. It checks another person's record, a case with overlapping grounds, and the effect of order. In (c), the purpose of appearance qualifies all three alternatives in the encoding. The [Court registry guide, paragraph 80](https://ks.echr.coe.int/documents/37821/7237693/Guide_Art_5_ENG.pdf/2035ed60-a47f-b12f-db77-a839dfc3d879?download=true&t=1776172172877&version=7.0#page=21) was useful here.

The program assumes a complete set of findings for each synthetic record. Some are highly substantive judgments. For example, the separate lawfulness input abstracts from relevant tests outside the modeled conjunctions. The category flags in (e) stand for distinct textual classifications, with no people classified by this project. The program does not decide whether anyone can be detained. Possible results distinguish an out-of-scope record, a missing procedure, no matching ground and no defect detected by these tests. The latter gives no authorization. Full compliance would require further analysis, including safeguards against arbitrariness. See [the guide, paragraphs 23–26](https://ks.echr.coe.int/documents/37821/7237693/Guide_Art_5_ENG.pdf/2035ed60-a47f-b12f-db77-a839dfc3d879?download=true&t=1776172172877&version=7.0).

## Recombination after scoring

I returned to [the first trial's conditional syntax](../../Law/Rules.lean). A second, factored expression keeps the structure of (a)–(f) and names their shared subconditions in Lean. It asks a narrower Boolean question about a record already matched to the bearer. Does the record activate this prohibition? The direct comparator's two defect results count as yes. Scope and absence of a detected defect both map to no. This comparison does not check that the explanations agree.

All [161 comparisons on 139 distinct files](combined.txt) passed, including negative controls. The fixtures and both encodings share one author's reading. The checks can detect different combinations of the same facts. They cannot discover a common misreading or a missing legal distinction.

The printed restriction round-trips. It takes **84 lines** and reaches **14 levels of indentation**. The original helper names and paragraph labels disappear during elaboration. A reviewer has to recover the six main groups by reading nested binary alternatives. This is evidence to try a document with named subclauses and references. It is no evidence yet about how humans will read it. The first score stands.
