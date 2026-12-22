# Say what a declaration asserts

You get a few rules from a statute, every declaration they call and the
sections they cite. Write one `say` line per declaration. The program
builds the sentences. You never write a whole provision.

**Read the cited section first.** A name like "annual publication" may
stand for a duty, a deadline or a finding. The section decides.

```text
role מועסק_אצל 1 | he העובד; עובד; עובד; m | en the employee; an employee; employee
noun אדם | he האדם; אדם; אדם; m | en the person; a person; person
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
  Choose a word that fits **every** use of the sort in these rules. If
  nothing better fits a sort like מקרה, use "המקרה" / "the case".
* `role DECLARATION FIELD` gives a better noun for whoever holds that
  field, such as "the employee" for field 1 of מועסק_אצל. The program
  uses it only in rules that require that declaration, so the noun never
  claims more than the rule. Add one if two participants share a sort.
* `unit SORT` is appended to numbers. `date SORT` marks days written as
  20170427. `value SORT VALUE` names a constant that occurs.
* `{1}`, `{2}` are the declared fields in order. `subject N` says which
  field is the grammatical subject. **Every field is mentioned once**,
  as the subject or in braces. `subject 0` means there is none.
* In Hebrew write a one-letter prefix with a maqaf, `ב־{2}`, `ל־{2}`. The
  program joins it. Agree verbs with the gender of the subject noun.
* For `event`, `state`, `condition`, `validity`, `applicability` and
  `breach` give the positive; the negative. Start after the subject.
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

`| defect hidden participant - whose consent?` or `bundled tests` (an "or"
or "and" inside one input), `bundled assertions`, `quantity in head`,
`missing condition`, `extra condition` (the rule and the section differ).

Check with the command you were given until it prints no complaints. Then
read the sentences it prints against the section once and correct them.
