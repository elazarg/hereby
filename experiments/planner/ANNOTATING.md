# Say what a declaration asserts

You get a few rules from a statute, every declaration they call and the
sections they cite. Write one `say` line per declaration. The program
builds the sentences. You never write a whole provision.

**The first rule: a sentence may not tell the reader anything that its
rule could not answer.** Who, to whom, what, when, how much and under
what condition have to come from the rule. If a sentence reads badly
without them, report what the rule lacks (`defect hidden participant`).
Do not repair it in the phrase. The section helps you understand a
name. It is not a source of details to add.

* A phrase states one relation between its fields: “bought {2}”, “holds
  {2}”, “keep {2} for {3} from {4}”.
* A thing that two phrases mention must be a field. “The vehicle” in two
  phrases is one vehicle to the reader, and the rule does not know that.
* A conclusion has no amount or condition of its own.
* Say for whom and for which thing. “May take the action” leaves out what
  the action protects. If a rule uses that result about a particular
  thing, `node identities.mjs BOOK.law` reports it.
* A name must not claim more than the rule tests. “A third party” is
  neither the keeper nor the owner, so the rule has to say so, or
  somebody has to record why it need not. `node presumed.mjs BOOK.law
  BOOK.txt` lists such pairs.
* What the book assumes is printed as an assumption beside the sentences
  that rest on it. It is a decision of whoever modelled the law, and a
  reader must not take it for the law.
* Do not name somebody after the relation they stand in: “the holder
  holds it”. Use the statute's word for one of the two. If the statute
  has no name for them, the rule may have merged people whom it lists
  separately.
* An input is a question for somebody outside. It may be long if the
  question really is: “indicates the condition and working order of {2}”.
  Split it only if this law, or a rule that uses it, depends on a part.

`node screen.mjs WORDS STRUCTURE.json --list` finds suspects. Clear them
before you work on style. Compare styles only among sentences that pass.

**Read the cited section first.** A name like "annual publication" may
stand for a duty, a deadline or a finding. The section decides.

```text
role מועסק_אצל 1 | he העובד; עובד; עובד; m | en the employee; an employee; employee
noun אדם | he האדם; אדם; אדם; m | en the person; a person; person
noun עניין in ביטול_מינוי | he המינוי; מינוי; מינוי; m | en the appointment; an appointment; appointment
noun מסמך | he הדוח; דוח; דוח; m | en the report; a report; report
unit ימים | he ימים | en days
date יום
value תפקיד שופט_עמית | he שופט עמית | en associate judge
say הגיש | event | subject 1 | he הגיש את {2}; לא הגיש את {2} | en filed {2}; did not file {2}
say חובת_דיווח | obligation | subject 1 | he למסור את {2} | en submit {2} | quote ימסור לשר דין וחשבון
say התקנת_תקנות | power | he (by שר האוצר) להתקין את {1} | en (by the Minister of Finance) make {1} | quote שר האוצר רשאי להתקין תקנות
say נעילה | prohibition | he (subject 0) להעביר את {1} | en be transferred | quote לא יועבר
```

* `noun SORT` gives definite; indefinite; bare; gender (Hebrew m or f).
  Choose a word that fits **every** use of the sort in these rules.
* `noun SORT in RULE` gives a better noun in one rule. **Vague sorts
  (עניין, פריט, אירוע, פעולה, מסמך, מקרה) need one in each rule**, taken
  from a word in the cited section. If the section offers no word, keep
  the vague noun and record `hidden participant`. This was the most
  common mistake in the first trial.
* `role DECLARATION FIELD` gives a better noun for whoever holds that
  field, such as "the employee" for field 1 of מועסק_אצל. The program
  uses it only in rules that require that declaration, so the noun never
  claims more than the rule. Add one if two participants share a sort.
* `unit SORT` is appended to numbers. `date SORT` marks days written as
  20170427. `value SORT VALUE` names a constant that occurs.
* `{1}`, `{2}` are the declared fields in order. `subject N` says which
  field is the grammatical subject. **Every field is mentioned once**,
  as the subject or in braces. Avoid ב־ before המקרה (it reads as "by chance"). `subject 0` means there is none.
* `context N` marks a field that only says which case, transaction or
  piece of information is being discussed. Leave it out of the words.
  The program names the case only when a rule compares two. If every phrase would start with
  the same "in this case", use `context` in all of them, and the words then describe the facts:
  `say רכש | event | context 1 | he הקונה רכש את הרכב; הקונה לא רכש את הרכב`.
* `definition`, `term` and `requirements` print a rule as a list of terms
  prints it, not as “X is a Y if”. Use `definition` when the statute
  defines the term (quote it) and `term` for a term these rules made up.
  Write the term, what kind of thing it is, and who or what is tested
  when that is not a field:
  `say רכב_משומש | definition | en a used vehicle; a vehicle; the vehicle`
  gives “used vehicle” means a vehicle that …, and “the vehicle is a used
  vehicle” in other rules. Leave the kind empty if the conditions are
  things themselves (`information`; ; the item concerned).
  `requirements` is for a list of conditions that another provision
  imposes: `en the conditions in section 4(a)`.
* A third form after the words and their denial is the condition said of
  a thing just named: `en a licence was issued for the vehicle; no licence
  was issued for the vehicle; for which a licence was issued`. Definitions
  use it. Without it the program writes “that …” when it can.
* `(about הקונה)` before the words names a subject that is not a field:
  `he (about הקונה) רכש את הרכב; לא רכש את הרכב`. Two conditions in a row
  about the same person then name that person once.
* `names DECLARATION FIELD | he המועד הנבדק; m | en the date in question`
  gives a value its own name, so a rule can say "the date in question is
  6 December 2008 or later". It works only if the book assumes that each
  case has exactly one such value.
* Put a date or an amount **last** in the words, "was set for {2}". The
  program can then write "was set for 1 December 2026 or later". With
  words after it, the date and its limit become two separate items.
* An `applicability` phrase such as "this Law applies" tells the reader
  nothing they can check. If its rule is one test of a named value, the
  program adds the test in brackets. In a whole law it says the test once
  and lists the rules that depend on it, so use this kind for every
  condition about when a law or a part of it applies.
* In Hebrew write a one-letter prefix with a maqaf, `ב־{2}`, `ל־{2}`. The
  program joins it. Agree verbs with the gender of the subject noun.
* For `event`, `state`, `condition`, `validity`, `applicability` and
  `breach` give the positive; the negative. Start after the subject.
  Leave the negative out if it is hard to say. The program then writes
  "it is not the case that". "Most members are not X" is **not** the
  denial of "most members are X".
* For `obligation`, `prohibition`, `permission`, `power`, `entitlement`
  give only what comes after "must", "may", "has power to", "is entitled
  to" (Hebrew an infinitive with ל). For `classification` give what
  comes after "counts as" (Hebrew "כ…", as in כילד של {2}).

| Kind | Use it if |
| --- | --- |
| event | "When did it happen?" has an answer. |
| state | It describes how something is, or a judgment about it. |
| classification | The law says X means, includes or is treated as Y. |
| applicability | It says whether a provision or edition applies. |
| validity | An act has or lacks legal effect. |
| obligation, prohibition | Not complying would be a breach. |
| permission | It is allowed despite a ban or duty, including exemptions. |
| power | Without it the act would have no legal effect. Regulations, orders, appointments. |
| entitlement | Someone else has to provide it. |
| breach | A past act is an offence or a violation. |
| condition | None of these is clear from the section. Say "the requirement of … is met". Prefer this to guessing. |

All kinds from obligation to breach, and validity and classification,
need `quote` with a few consecutive words copied exactly from the section.

**Never say more than the rule tests.** If the power belongs to a
minister whom no field mentions, but the statute fixes who it is, name
the minister with `(by …)`, followed by f if feminine in Hebrew. If the person varies and no field holds them,
do not invent one. Record a defect at the end of the line.

**Do not summarize a defined term.** Write "is a fallen soldier as
defined in section 1", not a paraphrase that loses its limits. If the
rule tests only part of the definition, say which part. Do not write
"the average" or "the rate" without saying which. Say whose age it is.
A rule with many fields is often called by another. Repeat its wording
there in full instead of shortening it.

**An exemption is a permission.** Without an actor, use Hebrew
`(subject 0) שלא להקים מקלט ב־{1}` and English `(subject 1) be left without a shelter`.

`quantity in head` means that the conclusion carries a number (an age, a
period) that the rule only bounds, as in "within the number of days".

`| defect hidden participant - whose consent?` or `bundled tests` (an "or"
or "and" inside one input), `bundled assertions`, `quantity in head`,
`missing condition`, `extra condition` (the rule and the section differ).

If the book declares a category for the rule, such as `Permission`, the
kind must agree with it.

Check with the command you were given until it prints no complaints. Then
read the sentences it prints against the section once and correct them.
