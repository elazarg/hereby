# Agency Contract Law 2012: notes to rules.law

## Before writing facts

- Put `book rules.law` and `book your.law` in a `.parts` file. Your book must declare all eight types, each with at least one name (invent an unused one if need be): `Person, Item, Contract, Customer, Notice, Term, Day, Amount`.
- `Day`: numbers yyyymmdd. List every day you mention or ask about, and every day used in `after`.
- `Amount`: whole numbers. An amount is only found if it is in the list, so include every expected sum and 0. For a sum outside the list use `law value` (last section).
- **"Ends on E" means E is the first day the contract is no longer in force.** A contract from 20200101 that ran one full year ends on 20210101. If someone says "31 December was the last day", write 20210101.
- Years are counted by the rules. All other periods are looked up in `after`; there is no calendar in the program.
- Fixed names, already declared (a second file cannot `extend` them):
  - `Side`: supplier, agent.
  - `Period`: no_notice, two_weeks, one_month, two_months, three_months, four_months, five_months, six_months, sixty_days, and three free names other_a, other_b, other_c.
  - `Measure`: day, week, month.
  - `Age` of the contract: any_age, first_half_year, second_half_year, second_year, third_year, fourth_year, fifth_year, sixth_year_on.
  - `Window`: last_half_year, second_half_of_term, last_three_years, whole_term.
  - `Count`: 0-12, 14, 21, 28, 30, 45, 60, 90, 120, 180.
- Size: about 35 days, 5 contracts, 8 persons and 20 amounts work with `ask`/`why`. Larger records may be refused with a grounding limit; split them. `check` grounds everything at once and is refused earlier.
- Inputs marked *open*: if you say nothing, the answer comes back as "awaiting ...". Write `yes` or `no`. All other inputs are false when omitted.

## Inputs (arguments in order)

Calendar
- `after(from, period, to)`: counting the period from day `from` arrives at day `to`; `after(20220601,four_months,20221001)`. Needed rows:
  1. contract start, six_months - if any question touches the contract's first year;
  2. day of each notice, with the least period that applies to it;
  3. day of the stop order, with the period left until the notice runs out (only one row between those two days);
  4. any other day about which you ask `earliest_end`.
- `length_of(period, measure, number)`: meaning of other_a/b/c only; eight months is `length_of(other_a,month,8)`.
- `published(day)`: publication of the Law. Leave out when all events are after commencement. If given, also give `after(day,sixty_days,commencement)`.

Definitions and the contract
- `tangible(item)`; `land(item)`.
- `manufactures(supplier, item)`; `markets(supplier, item)`.
- `may_use_goodwill(supplier, item)`: has a right to use the goodwill connected with the item.
- `may_use_registered_mark(supplier, item)`, `may_use_unregistered_mark(supplier, item)`: right to use the trade marks.
- `locates_customers(agent, supplier, item)`: the agent's occupation is finding customers, so that customers contract with that supplier to buy the item.
- `promotes_sales(agent, supplier, item)`: the occupation is another activity with that aim.
- `made(contract, supplier, agent)`: who made it, in which role.
- `covers(contract, item)`: purchases of this item are what the authority is for.
- `for_consideration(contract)`; `continuing_authority(contract)`: the supplier gave continuing authority.
- `to_find_new_customers(contract)`; `to_deal_again_with_existing(contract)`: what the authority is for; one is enough.
- `employs(employer, employee)`; `partners(one, other)`: relations between the two parties; order does not matter for the result.

Life of the contract
- `starts(contract, day)`: one day per contract (a second one makes the record invalid).
- `fixed_term(contract, end)`: only if an end was set. Without it the contract is for an unlimited period.
- `extended_to(contract, old_end, new_end)`: extended with a new end.
- `extended_without_end(contract, old_end)`: extended, no end set.
- `ended_otherwise(contract, by, day)`: a party in fact brought it to an end on that day, not by a lawful section 4 notice and not by cancellation for breach. Also use it for an unlawful immediate ending. Lawful notices and expired terms end the contract by themselves; do not repeat them here.
- `cancelled_for_breach(contract, by, day)`: `by` cancelled because the other side broke the contract. Ends the contract whether lawful or not.
- `lawful_cancellation(contract, by)` *open*: that cancellation was lawful.
- `ended_by_no_party(contract, day)`: ended by agreement, death and so on.
- `acted_disloyally(who, contract, day)`: towards the other side.

Notice
- `notice(notice, contract, by, to)`; `given_on(notice, day)`; `in_writing(notice)`.
- `states_end(notice, day)`: the day it names. Omit if it names none.
- `reasonable_time(notice)` *open*: given in reasonable time ahead.
- `agreed_notice(contract, side, age, period)`: the contract's own period for a notice **given by** that side. Age `any_age` for a flat period; a row for a particular age prevails over it.
- `stop_order(contract, supplier, day)`: told the agent to stop at once.
- `average_profit(contract, window, measure, amount)`: the agent's average profit per week, month or day in the window. The measure must match the paid period: `week` for two_weeks, `month` for months. Windows: last_half_year (before the notice runs out) or second_half_of_term. You may give both; the rules choose.
- `special_reasons_found(contract)`; `different_notice_pay_just(contract)`: findings of the court, the second one considering market or branch changes.
- `court_notice_pay_sum(contract, amount)`; `court_notice_pay_day(contract, day)`: the decision that finally stands.

Compensation
- `new_customer(contract, customer)`: the supplier contracted with this new customer.
- `existing_customer(contract, customer)`; `significant_growth(contract, customer)` *open*: read only for existing customers.
- `effective_cause(contract, customer)` *open*: during the contract the agent was the effective cause of that contract or growth.
- `fruits_after_end(contract, customer)` *open*: it still yields fruits to the supplier after the end.
- `excess_profit(contract, customer, window, amount)`: the agent's average **monthly** profit from this new customer, or from the growth with this existing one. Windows: last_three_years or whole_term.
- `reduction_just(contract)`; `court_compensation_sum(contract, amount)` (0 = refused); `court_compensation_day(contract, day)`.

Terms
- `term_of(term, contract)`; `departs_from_law(term)`; `favours_agent(term)` *open*.

## Questions (arguments in order)

- `goods(item)`, `supplier_of(person, item)`, `commercial_agent(person)`.
- `agency_contract(contract, supplier, agent)`: section 2 is met.
- `law_applies(day)`: the Law is in force.
- `owes_loyalty(who, to_whom, contract, day)`; `breach_of_loyalty(who, contract, day)`.
- `unlimited(contract, day)`: unlimited period, including section 4(d).
- `in_force(contract, day)`; `ends(contract, day)`; `ended_by(contract, person, day)`.
- `may_end_by_notice(person, contract, day)`.
- `statutory_notice(contract, day_of_notice, period)`: section 4(a) alone.
- `minimum_notice(contract, side, day_of_notice, period)`: with agreed periods and 4(b).
- `earliest_end(contract, side, day_of_notice, end)`.
- `lawful_notice(notice)`: written, reasonable, long enough, contract unlimited and in force.
- `too_short(notice)`: the named day is too early.
- `notice_until(notice, day)`: when its period runs out. A notice naming no day or too early a day is counted to the earliest lawful day.
- `may_order_stop(supplier, contract, day)`; `must_stop(agent, contract, day)`.
- `owes_notice_pay(supplier, contract, day)`; `notice_pay(contract, amount, day)`: the sum as things stand on that day.
- `court_may_change_notice_pay(contract)`.
- `compensation_right(agent, contract, day)`: right under 5(a)-(c), before any reduction by the court.
- `compensation(contract, amount, day)`: sum as things stand on that day, after a court decision given by then.
- `compensation_barred(contract)`: section 5(c).
- `term_void(term)`, `term_stands(term)`.
- `calendar_missing(contract, side, day_of_notice)`: check on your facts; `always` means a row of `after` is missing. A missing row otherwise shows up as `never`.

Sums outside `Amount`: `law value X.parts 'count k:YearNo (compensated_year(main,k)) * sum u:Customer, m:Amount (counted_profit(main,u,m))'` and `law value X.parts 'sum k:Count (paid_length(main,month,k)) * sum m:Amount (pay_rate(main,month,m))'`.

## Sentence by sentence

| Law | Rule, or why left out |
| --- | --- |
| 1 goods | `goods` |
| 1 commercial agent | `commercial_agent` |
| 1 supplier; trade mark registered or not | `supplier_of`, `may_use_trademark` |
| 2 | `agency_contract` with `authority`, `sells_goods`, `excluded_tie` |
| 3 | `owes_loyalty`, `breach_of_loyalty`. The Law states no consequence |
| 4(a) opening | `may_end_by_notice`, `sufficient_notice`, `lawful_notice` |
| 4(a)(1)-(7) | `age_on`, `period_by_law`, `statutory_notice` |
| 4(b) | `agent_period`, `must_reach`, `least_period`, `minimum_notice` |
| 4(c)(1) | `may_order_stop`, `must_stop`, `owes_notice_pay`, `paid_period` |
| 4(c)(2) formula | `notice_pay_window`, `notice_pay_by_law` |
| 4(c)(2) court | `court_may_change_notice_pay`, `notice_pay` |
| 4(d) | `unlimited`, second clause; `full_years` counts from the first day |
| 5(a), (1)-(3) | `compensation_from`, `gain`, `agent_gain`, `lasting_gain` |
| 5(b) | `compensated_year` (at most 12), `compensation_window`, `counted_profit`, `compensation_by_law` |
| 5(c) | `compensation_barred` |
| 5(d) | `reduction_valid`, `compensation` |
| 6 | `term_void`, `term_stands`; for notice periods inside `agent_period` |
| 7 other law is kept | No rule: refers to law outside this text. `never` here does not exclude a claim under other law |
| 8 Minister of Justice in charge | No rule: decides nothing between the parties |
| 9 | `commencement`, `law_applies` |

## Readings chosen

1. **Which paragraph of 4(a)** depends on the day the notice is given, not the day it ends. The day exactly six months (or a year) after the start belongs to the next paragraph.
2. **Too short a notice** is not lawful and does not end the contract by itself, but its period is counted to the least lawful day for 4(c). Otherwise a supplier could cut notice pay by giving short notice. The other reading: the notice is void and 4(c) does not start.
3. **Notice naming no day**: treated as running for the least period.
4. **4(b)**: when the agent's agreed period is longer than the supplier's, the supplier's is raised. The other reading lowers the agent's.
5. **Shorter agreed period for the agent's own notice** is valid, as favouring the agent (section 6). For the supplier a shorter one is ignored.
6. **Period paid for** is from the stop order until the notice runs out (4(c)(1)). Paragraph (2) says "the notice period", which could mean the whole. They agree when the order is given with the notice. For the other reading, the full-period sum is the named period times `pay_rate`.
7. **Unit of the average** in 4(c)(2) is not stated. The rules use the unit of the period: weekly for two weeks, monthly for months.
8. **"End of the contract"** for the half-year average is the day the notice runs out, not the day the agent was stopped.
9. **Several notices on one contract**: 4(c) uses the first to run out. The contract ends at the first event that ends it.
10. **5(a) "ended by one of the parties"**: notice, cancellation or other act of either party, the agent included. Expiry of a fixed term and agreement do not count. If a refusal to renew is thought to be an ending by a party, add `ended_otherwise`.
11. **5(a) does not demand a lawful ending**; an unlawful one also gives the right. Only 5(c) excludes it.
12. **5(b) "each year"**: completed years only. The other reading gives a proportional part.
13. **Excess profit** includes customers whose business does not last after the end, because its definition asks only for effective cause. At least one lasting gain is needed for the right.
14. **Growth** is judged per customer. If it should be judged for all existing customers together, enter them as one customer.
15. **5(d)**: the court can only lower the sum. A higher `court_compensation_sum` is ignored.
16. **Section 9**: applies to notices given, and contracts ended, from commencement on, also for contracts made earlier. The text has no transitional rule.

## Not expressed

- Whether a person's occupation, goods, or the ties between the parties changed over time: these facts have no dates.
- Fractions: amounts are whole numbers.
- A remaining paid period made of months and days together: state it in days with other_a and a daily average.
- Changes in the agreed periods over time, except by age of the contract.
- A term favourable in one respect and unfavourable in another: split it into two terms.
- What a more favourable term gives the agent, apart from notice periods; the sums here are those of the Law.
- Damages for ending without notice, or for disloyalty: other law.
- "Certainly shorter" for periods of different measure uses 28-31 days a month. Thirty days and one month are not ranked: `minimum_notice` returns both, `earliest_end` may return two days, and a notice must reach the later.
