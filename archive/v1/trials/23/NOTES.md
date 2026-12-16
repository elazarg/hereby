# Coordinator’s source and assessment notes

I fixed the baseline and scoring protocol in commit `5afa9d5`. I assigned three other agents the regional and religious groups. We increased the initial selections to cover additional countries and traditions. The request for fictional systems came after modeling had begun. The additional stratum was recorded in `a329715`. The same four agents wrote it. The protocol did not lock a list of titles in advance.

I wrote the books under `oceania`, `treaties`, `texts`, `standards`, `games` and `fiction-robots`. I used a temporary formatting script to serialize separately specified rules, facts and expected tuples. I checked each cited passage against the displayed source or its indexed text. The keys were written before I inspected the evaluations. These 16 books passed their original case sets without changing any expected answers. I corrected a heading and removed a print page reference in the source notes. Each metadata file records the assumptions of that particular model. The source links in the [catalog](CATALOG.md) are for checking those readings.

* New Zealand statutes, the Australian parliamentary publication and the sale convention were available in part through indexed text. The [UNCITRAL digest](https://uncitral.un.org/sites/default/files/media-documents/uncitral/en/08-51939_ebook.pdf#page=81) also reproduces the sale revocation article. The domestic and treaty models use only the cited provisions. The Australian model counts approving States. It takes the majorities within each State and nationally as inputs.
* For the three Quranic provisions I used the English rendering attributed to Mustafa Khattab on Quran.com. The two Buddhist questions follow the particular account in the Food chapter of The Buddhist Monastic Code. The text distinguishes several interpretations. These examples address the selected formulations only.
* For chess the decision point follows a single draw offer. A touch and its associated intent are recorded for that response. Multiple touches with different intentions would need separate event keys. In Go the ordinary or resumed phase and the two consecutive turns are supplied. The additional blocked test follows stone connectivity, a different part of play.
* For Asimov I used the statement from “Runaround” in the [Cambridge excerpt](https://assets.cambridge.org/97811084/98470/excerpt/9781108498470_excerpt.pdf#page=1). I treated harm and orders as indexed to the robot and task. The intervention and omission are exhaustive alternatives in this model. This does not model all the choices in the narrative.
* The HTTP books work on already parsed requests or cache records. They separate required responses from recommendations.

## Review trail

The agents could read each other’s published models. Each reviewer checked the cited sources again. The files contain added evidence, expected tuples and reasons. No rule text changes during a review run.

| Reviewer | First sample | Fiction addition |
|---|---|---|
| Coordinator | [Wills, finding property and succession](oceania/challenge.txt) | [Swift, Shakespeare and Carroll](fiction-robots/challenge.txt) |
| Europe, Africa and Middle East author | [Wages, lost property and baptismal sponsorship](emea/challenge.txt) | [Asimov](fiction-classics/challenge.txt) |
| Asia and Americas author | [Spousal fractions and two games](pacific/challenge.txt) | [Kipling and Grimm](fiction-speculative/challenge.txt) |
| Jewish and Catholic author | [Display, donations and recounts](traditions/challenge.txt) | [Orwell, Collins and Verne](fiction-tales/challenge.txt) |

The original challenges and corresponding books were committed in `084c65b` before scoring them. The reviewer predicted a failure on the wage book. I checked the text in English and Hebrew, saved the first version and repaired the missing employer–substitute distinction in `705a2d8`. The additional fictional books and challenges were saved in `34263fe` before the fiction comparison. The separately generated grids and the two blocked extensions are follow-up probes. The grids use the frozen books with generated records and independently coded checks within the same interpretation.

## What the experiment cannot decide

The authored tests reward agreement with a reading of the source. A mistaken reading can influence both the rule and the answer key. Review may also share that mistake. No source documents are redistributed. Only executable paraphrases, locators and links are included. Online editions may change and some jurisdictions publish several versions.
