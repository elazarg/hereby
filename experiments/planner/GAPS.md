# Suspected gaps in the rules

While writing words for 18 Israeli laws, annotators and a reviewer (all
language models) noted 17 places where a rule seemed to omit or add a
condition. Each was then compared with the whole rule book and the
enacted text. A lawyer has not checked these verdicts, and the books
have not been changed.

Four hold, eight are false alarms and five can be argued either way.

| Section | What seemed wrong | Verdict |
| --- | --- | --- |
| Civil Defence Law 24(b) | The longer sentence depends on when the offence was committed. The rule has no time in it. | **Holds** |
| Banking Ordinance 11C(a) | Electing a director: no test for a public company, and no room for articles that count abstentions. | **Holds** |
| Civil Defence Law 22C | A court order: no test that the person is on trial. Closing the plant is left out. | **Holds** |
| Bailees Law 2(d) | Liability runs only as far as notice would have helped. The rule can say only yes or no. | **Holds** |
| Used Vehicle Sale Law 4(b) | The particulars must be accurate. The rule tests that they are stated. | Arguable |
| Criminal Procedure Law 187 | The report needs a conviction. | Arguable |
| Bailees Law 1, 12(b) | The hotel section is used but not cited. | Arguable |
| Bailees Law 1 | “Another law” can make a bailee a paid one. The section does not say so. | Arguable |
| Conditional Release Law 9(11), 19B | The victim's position counts only from 1 December 2026. No statute in the register gives that date. A web search found a court procedure that starts that day. | Arguable |
| Electronic Signature Law 7 | Notice seemed due even if control was never lost. Another rule requires knowledge of the loss. | False alarm |
| Soldiers' injury benefits 2(a)(3) | A paragraph seemed missing. The rule's title limits it to the others. | False alarm |
| Recreation pay 2025 | A total seemed short. A second rule adds the rest. | False alarm |
| Soldiers' injury benefits 3 | A date and an exclusion are not in the section. They come from section 53 of the amending law. | False alarm |
| Party Financing Law 20 | The date is not in the section. It comes from section 21. | False alarm |
| Used Vehicle Sale Law 9(a) | The rule fixes 6 December 2008. The law was published on 6 August 2008 and took effect four months later. | False alarm |
| Used Vehicle Sale Law 9(b) | The rule tests the date of the inspection. The duty in section 6 arises at the inspection. | False alarm |
| Telegraphic Press Messages Ordinance 2, 3 | Two numbers of hours in the heading. The rule limits both, to 72 and 84. | False alarm |

Most false alarms came from reading one rule alone. Show an annotator
the definitions a rule calls, and the amending law if its title cites one.

## What a fuller model showed

Sections 1 to 3 of the used-car law were rewritten with people, vehicles,
items and dates in the rules (`model/`). A reader without our notes then
compared the copy with the statute. These points are the same in the
published rules, where one “case” hid them. We have not settled them.

* A garage must keep information for seven years “from the day of the
  repair”. The rules do not say that the information is about that repair,
  or that the garage ever had it.
* If both a repair and a later receipt start the seven years, each starts
  a period of its own. The statute says “or”.
* The rules do not ask whether the vehicle was a used vehicle when it was
  bought.
* The meaning of “information” for an insurer replaces the general one.
  The statute could also be read as adding to it.

The same was done for the Bailees Law. Open in both versions:

* Section 14 gives way to other law “on the matter”. The rules drop the
  whole Law if any special provision or different agreement exists.
* Section 4 (wear, an earlier defect, ordinary use) also cancels
  liability under section 2(d) for not warning the owner. The section can
  be read that way, but then 2(d) loses much of its use.
* Section 2(d) makes the keeper liable only as far as notice would have
  helped. In the copy the loss can be the part that notice would have
  prevented. Nothing forces whoever states the facts to split it.
* Section 8(a) names a holder of a pledge beside an unpaid keeper. The
  rules require the holder to be a keeper under this Law.

Cases written from the statutes alone (`model/cases/`) raised these. The
model has to give some answer, and nothing here says it is the right one.

| Cases | Question | The model says |
| --- | --- | --- |
| `b05`, `b23` | A thing is kept for two owners and one was not warned. Is the keeper liable to the other as well? | No. Liability under section 2(d) is to the owner who was not warned. |
| `b08` | The keeper took reasonable steps, and no warning arrived in time. Is that enough? | No. Either failure makes the keeper liable. |
| `u09` | Must an insurer hand over information that is not about a payment? | No |
| `u11` | Does a purchase before commencement count? | Yes |
| `u15` | Does another repair by the same garage start the seven years again for the record of the first? | Yes |
| `u16` | A report arrives after the repair it is about. Which date counts? | Either |
| `b54` | The owner already knew from somebody else. Must the keeper still warn them? | Yes |
| `b78` | The insurer has already paid the keeper. Can the owner still claim out of it? | No, because nothing is due to the keeper any more |
| `b111`, `b112` | A keeper handed the thing over and was also negligent. Does the limit on a borrower's liability help them? | Yes |
| `b116` | The keeper knew that ordinary use would do damage and did not warn. Does section 4 excuse them? | Yes |
| `u20` | The vehicle was registered only after the sale. Is it a used vehicle? | Yes |
| `u32` | Is a report on condition, but not on working order, information? | No |
| `u37` | Must an insurer hand over details of a claim that it refused? | No |
| `u48` | Does a repair start the seven years for an unrelated item? | Yes |
| `u49` | The garage writes its record years after the repair. Do the years start then? | No |
| `u55` | An insurer's own item comes back to it. Do the years start again? | Yes |
| `u60` | A repair before commencement. Must the record be kept? | Yes |

Three cases the model gets wrong, because it has no words for them: an
indemnity smaller than the loss (`b77`), a debt smaller than the lien
claimed (`b103`), and another law on a different matter (`b105`).

A charge for handing over information depends on the information being in
the hands of the garage or insurer. The rules have no time for that, so
after it is handed over somebody has to say that it still counts.

What the models assume is not in the statutes. A loss is of one thing.
Nobody holds a thing for themself. Whoever gave notice took reasonable
steps to do so. Each assumption is printed with the sentences that rest
on it.

The copy differs from the published rules where those have no words for
the case. Returning a thing to its owner is not handing it to another
person (section 3). The owner pays for an action only if the keeper took
it (section 8(b)). A lien secures a debt (section 9).
