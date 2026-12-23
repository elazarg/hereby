# Agency Contract (Commercial Agent and Supplier) Law, 2012: notes to rules.law

## Before you write a record

Put your record in its own file and join the two with a manifest (`book rules.law`, `book yours.law`).

* **Rosters you must supply**, even if unused (use a dummy member): `Person` (suppliers, agents and customers alike), `Goods`,
  `Contract`, `Notice`, `Term` (a term the parties agreed), `Length`, `Day`, `Span`, `Money`, `Earning`.
* `type Length = two_weeks, one_month, two_months, three_months, four_months, five_months, six_months, three_years, sixty_days`
  are all needed. Add names of your own for other agreed lengths (`eight_months`, `days45`).
* `Money`: every sum you ask about **and the monthly average behind it**. The average is an answer in `Money` first; without it in the
  roster no sum is found. `Earning`: the amounts of single profit rows. `Span`: the numbers in your `span` rows.
* **A day the contract "ends" is the first day on which it is no longer in force.** A contract that ran from 1 January to
  31 December 2020 inclusive ends on 20210101.
* **Calendar rows are yours to supply.** For each contract: the six-month mark (`after(six_months, begin, mark)`) and the anniversaries before *and
  after* each day on which you ask about notice, or on which the contract ends. The marks must be in `Day`, even if they lie in the future.
  For each notice: `after(length, day given, day)` for every length that applies.
  `calendar_gap(n)` and `calendar_gap_at_end(c)` hold if a needed row is missing. Check them first.
* The engine has limits. About 55 days with 5 persons and 2 contracts is near the top. Several profits may be put in one row on any day of
  the period that matters. Use small records.
* All inputs are closed (not recorded = did not happen), except `notice_in_reasonable_time` and `term_favours_agent`, which are open: the
  answer waits for them. Give each one a `yes` or a `no`.

## Questions (arguments in order)

| Question | Meaning |
| --- | --- |
| `goods(g)` | g is "goods" (s. 1) |
| `supplier(s,g)` | s is a "supplier" of g (s. 1) |
| `commercial_agent(k)` | k is a "commercial agent" (s. 1) |
| `agency_contract(c,s,k)` | c is an agency contract between supplier s and agent k (s. 2) |
| `in_force(c,t)` | contract c has begun and has not ended by day t |
| `indefinite(c,t)` | on day t, c counts as a contract without an end day (4(a), 4(d)) |
| `must_be_loyal(p,q,c,t)` | on day t, p owes q loyalty under c (s. 3) |
| `breach_of_loyalty(p,q,c,t)` | p broke that duty by an act on day t |
| `may_give_notice(p,c,t)` | on day t, party p may give notice to end c (4(a)) |
| `required_notice(p,c,t,l)` | a notice by p given on day t must be at least l long. If several l hold, the longest governs (4(a), 4(b), 4(d), 6) |
| `statutory_notice(c,l,t)` | the step of 4(a)(1)-(7) for day t, whatever was agreed |
| `proper_notice(n)` | notice n meets 4(a): party to party, in writing, reasonable, long enough, while c was in force |
| `ended_by(c,p,d)` | c ended on day d by an act of party p |
| `wrongly_ended(c,p,d)` | p ended a contract without an end day on d, without proper notice or lawful cancellation for breach |
| `may_order_stop(s,n,t)` | on day t supplier s may tell the agent to stop at once, following notice n (4(c)(1)) |
| `must_stop_acting(k,n,t)` | agent k was so ordered and the notice period still runs on day t |
| `owes_notice_pay(s,k,n,t)` | on day t, s owes k notice pay because of notice n, not yet paid (4(c)(1)) |
| `average_for_notice_pay(n,a)` | the monthly average used for it |
| `notice_pay_amount(n,a,t)` | the notice pay as it stands on day t is a (4(c)(2)); also after it was paid |
| `court_may_set_notice_pay(n,t)` | the court may set another sum |
| `entitled_to_compensation(k,c,t)` | on day t, agent k is entitled to compensation for the end of c (5(a), (c), (d)) |
| `owes_compensation(s,k,c,t)` | s owes it to k and has not paid |
| `average_monthly_excess(c,a)` | "the average monthly profit" of 5(b) |
| `compensation_amount(c,a,t)` | the compensation as it stands on day t is a (5(b), 5(d)); also after it was paid |
| `barred_by_breach(c)` | 5(c) applies |
| `court_may_reduce(c,t)` | the court may reduce or refuse (5(d)) |
| `void_term(x)` | agreed term x does not bind (s. 6) |
| `before_commencement(t)` | day t is before the Law began (s. 9) |

Sums: also `law value BOOK 'sum q:Person, d:Day, a:Earning (counted_excess(c1,q,d,a))'` (or `notice_pay_profit(n1,q,d,a)`) for the total
before averaging. If an average is not a whole number, count in agorot.

## Inputs (arguments in order)

| Input | Meaning |
| --- | --- |
| `after(l,from,to)` | the period l, counted from `from`, has run on `to` (15 January + one month = 15 February). Also needed backwards: `after(six_months,f,d)` with d the day of a stop order, `after(three_years,f,e)` with e the day c ended |
| `anniversary(c,y,x)` | y full years since the beginning of c have run on day x (y = 1..12) |
| `span(from,to,n)` | time between two days: 30 for each full month, 1 for each remaining day. Needed from the stop order to the end of the notice period; from the beginning of c to the stop order if that is under a year; from the beginning to the end of c if that is under three years |
| `middle(c,to,mid)` | half of the time from the beginning of c to `to` has run on `mid`. Needed with `to` = the stop order, if c is under a year old |
| `law_published(d)` | the Law was published on d. If absent, the Law is taken to be in force |
| `tangible(g)`, `land(g)` | g is a tangible asset; g is land |
| `makes(p,g)`, `markets(p,g)` | p manufactures g; p markets g |
| `may_use_goodwill(p,g)`, `may_use_trademark(p,g)` | p has a right to use goodwill / trade marks connected with g, registered or not |
| `works_locating_customers(k,s,g)` | k's occupation is finding customers, so that they contract to buy g from s |
| `works_promoting_sales(k,s,g)` | k's occupation is some other activity with that aim |
| `contract_supplier(c,p)`, `contract_agent(c,p)` | the side p takes in contract c. One each; two agents = two contracts |
| `for_consideration(c)` | c is for consideration |
| `authority_is_continuing(c)` | the authority given in c is a continuing one |
| `authority_to_find_new_customers(c,g)`, `authority_for_existing_customers(c,g)` | c empowers the agent to find new customers for g / for further dealings in g with existing ones |
| `employer_of(p,q)`, `partners(p,q)` | p employs q; p and q are partners |
| `began(c,d)` | the first day of c, also if it was extended later |
| `disloyal_act(c,p,q,d)` | on d, p, a party to c, acted disloyally toward q (a judgement) |
| `term_of(x,c)`, `term_agreed(x,d)` | x is a term of contract c; it was agreed (applies) from day d. The last term on a matter replaces earlier ones |
| `term_sets_end(x,e)` | x fixes that the contract ends on e (original period, or an extension to a new date) |
| `term_extends_without_end(x)` | by x (or by simply going on) the parties extended the contract and fixed no end day |
| `term_sets_notice(x,p,l)` | x fixes l as the length of a notice given by p. For stages, record one term for each stage, `term_agreed` on its first day |
| `term_departs_from_law(x)`, `term_favours_agent(x)` | x departs from this Law; it does so in the agent's favour (open) |
| `notice_of(n,c)`, `notice_by(n,p)`, `notice_to(n,q)` | n is a notice ending c, by p, to q |
| `notice_given(n,d)`, `notice_ends(n,e)` | day it was given; day from which, according to it, c is over. "At once" = the same day |
| `notice_in_writing(n)`, `notice_in_reasonable_time(n)` | in writing; a reasonable time ahead, apart from the fixed minimum (open) |
| `stop_ordered(n,p,d)` | on d, after notice n, p told the agent to stop acting at once |
| `notice_pay_paid(n,d)` | the notice pay was paid in full on d |
| `finds_special_reasons(n,d)`, `finds_other_notice_pay_just(n,d)` | on d the court found special reasons; found another sum just and right in view of changes in the market or branch |
| `court_sets_notice_pay(n,a,d)` | on d the court set the notice pay at a. Only the decision that stands |
| `profit(c,q,d,a)` | the agent's profit under c from dealings with customer q, on d, of a. Same customer, day and amount twice counts once: add them up |
| `growth_profit(c,q,d,a)` | the part of the profit from an existing customer q that comes from the growth. Record it beside `profit` |
| `ended_by_act(c,p,d)` | c in fact ended on d by an act of party p other than a proper notice or a cancellation for breach, e.g. walking out, or a short notice that was put into effect |
| `ended_otherwise(c,d)` | c ended on d in a way that is not one party's act (agreement, death). Expiry of a fixed period follows from the terms: do not record it |
| `cancelled_for_breach(c,p,q,d)` | p cancelled c with effect from d because of a breach by q. This ends the contract |
| `cancellation_lawful(c,p,d)` | that cancellation was lawful (under contract law) |
| `new_customer_engaged(s,q,d)` | on d supplier s contracted with q, a new customer |
| `business_grew_significantly(s,q,d)` | by d, business of s with existing customer q had grown significantly |
| `effective_cause_of_engagement(c,q,d)`, `effective_cause_of_growth(c,q,d)` | on d the agent under c acted so as to be the effective cause of it |
| `yields_fruit(s,q,d)` | on d that engagement or growth bears fruit for s. For s. 5 give a day on or after the end of c |
| `finds_reduction_just(c,d)`, `court_sets_compensation(c,a,d)`, `court_denies_compensation(c,d)` | on d the court found it just and right to reduce or refuse; set the sum a; refused any |
| `compensation_paid(c,d)` | the compensation was paid in full on d |

## The Law, sentence by sentence

| Text | Rule |
| --- | --- |
| 1 goods; commercial agent; supplier | `goods`, `commercial_agent`, `supplier`. "Trade mark, registered or not": no condition, said in the meaning of the input |
| 2 | `agency_contract`, `related_otherwise`, `authorised_for` |
| 3 | `must_be_loyal`, `breach_of_loyalty`. What loyalty demands is a judgement |
| 4(a) opening | `may_give_notice`, `meets_4a`, `proper_notice`; its effect in `ending_act`, `ended_by`, `in_force` |
| 4(a)(1)-(7) | `statutory_notice`, `required_notice` |
| 4(b) | `required_notice`, last clause |
| 4(c)(1) | `may_order_stop`, `must_stop_acting`, `owes_notice_pay` |
| 4(c)(2) formula; court | `notice_pay_by_law`, `average_for_notice_pay`; `court_may_set_notice_pay`, `notice_pay_amount` |
| 4(d) | `indefinite`, `expired`; the count always starts at `began` |
| 5(a), (1), (2), (3) | `compensation_right`; `compensable`; `brought_new`, `brought_growth`; `fruit_after_end` |
| 5(b) and its two definitions | `compensation_by_law`, `full_years`; `average_monthly_excess`, `average_from`; `counted_excess` |
| 5(c) | `barred_by_breach` |
| 5(d) | `court_may_reduce`, `compensation_denied`, `compensation_reduced` |
| 6 | `void_term`; for notice lengths directly in `required_notice` |
| 7 other laws are preserved | No rule. A "never" here means "not under this Law" |
| 8 the Minister of Justice is in charge | Left out: decides nothing about the parties |
| 9 | `before_commencement`, used in each conclusion about notice, loyalty and compensation |

## Readings chosen (the other one, and where they differ)

1. The step of 4(a) goes by the day the notice is **given**; not the day it takes effect.
2. The anniversary day belongs to the later step; a contract ending on its first anniversary lasted a year.
3. A notice is long enough if its end day is the day the length has run, or later.
4. An agreed notice shorter than the Law's binds in the **agent's** favour only (s. 6). A longer one for the agent is valid, and lifts the supplier's.
5. A notice that fails 4(a) does not by itself end the contract. The Law is silent. Record `ended_by_act` if it ended in fact.
6. An early extension without an end day counts from the day the fixed period has run.
7. The power to order a stop needs a notice about a contract without an end day, but not one in writing or long enough.
8. Notice pay covers the time **from the stop order** to the end of the period, not the whole period. If the supplier's own notice is too short, it runs to the
   shortest lawful end. If the agent's is, to the day the agent named.
9. The average for notice pay looks back from the **stop order**, not from the end of the notice period, in which the agent could not earn.
   The average for compensation looks back from the end of the contract, as the text says, so an ordered stop lowers it. This is doubtful.
10. The averages are monthly; a month is 30, so two weeks are 14/30. For notice pay the text gives no unit.
11. Changes in the market are weighed by the court; they are not a separate condition of 4(c)(2).
12. 5(b) counts **full** years. 18 months give one average month; other readings give one and a half, or two.
13. Compensation is due also if the agent ended the contract, even wrongly. The text says "by one of the parties". Expiry gives none.
14. 5(c) needs a cancellation *because of* the breach. A supplier who gave ordinary notice owes compensation. An unlawful cancellation ends the contract and does not bar.
15. The agent's causing must fall within the contract. The customer's engagement may come after its end.
16. Excess profit counts all customers the agent brought, not only those who still bear fruit.
17. The Law covers acts and endings from the sixtieth day after publication on, also under older contracts.
18. An occupation as commercial agent may be shown by work for any supplier.

## What the model cannot say

* Employment, partnership, occupation and the qualities of goods have no dates.
* Part payments and interest. Several court decisions on one sum: record the one that stands.
* A withdrawn notice: leave it out. A contract that revives after a party ended it is a new contract.
* A court sum counts only as a reduction if it is lower than the sum by the Law. If that sum is not in `Money`, any court sum is accepted.
* Averages that are not whole numbers. Contractual improvements of s. 5 in the agent's favour are valid (not `void_term`) but do not change the computed sums.
* Damages for a wrong ending or for disloyalty (other laws).
