# Writing a book

Start with one question and two situations in which the answer should differ. Decide which facts are settled, which remain open, and which would have to come from someone else. Use a new relation for each distinction the rule actually makes.

```text
type Keeper = Ada, Bo
input assigned(Keeper)
vary assigned(Ada) = shift
vary assigned(Bo) = not shift

define staffed()
  under Night duty if count k:Keeper (assigned(k)) = 1
```

This is [watch.law](../books/watch.law). It always has one keeper. Giving Bo an independent variable changes the answer. The following Bash command finds a separating assignment.

```sh
law=.lake/build/bin/law
"$law" distinguish books/watch.law <(sed 's/not shift/backup/' books/watch.law) 'staffed()'
```

## Names and evidence

Each declaration or clause occupies one line. A `#` starts a comment. Whitespace separates words. The punctuation `() , : = < > + *` delimits tokens. Identifiers can use Unicode. Use a leading backslash to escape a word that would be read as a keyword at that position. Reserve `@` at the start of a term for a literal value. Clause labels can contain spaces and must be unique within a book. Double quotes preserve exact spelling, punctuation, a literal `#` and keywords. Write a quote inside the label twice. For example, `under "5(1)(c) Packing for shipment" if packed()` has the label `5(1)(c) Packing for shipment`.

| Form | Meaning |
| --- | --- |
| `type Person = Jo, Cy, Di` | Declare a finite, nonempty set of distinct values. |
| `extend Person = Bo` | Add a fresh member. Every rule and quantifier sees the full domain. |
| `input delivered(sender:Person,receiver:Person,item:Thing) closed` | Name distinct roles even when two arguments have the same type. Calls still use position. |
| `input paid(Person)` | Supply every tuple read by a grounded rule. An omission is an error. |
| `input paid(Person) open` | Each omitted tuple awaits its own answer. Reading it twice refers to the same uncertainty. |
| `input paid(Person) closed` | Omitted tuples are false. |
| `yes paid(Jo)`, `no paid(Cy)` | Fix the tuple's value. |
| `vary paid(Di) = transfer` | Leave a Boolean finding open. Reuse the same name to share it. |
| `vary paid(Cy) = not transfer` | Use the complement of that same finding. |
| `assume not (paid(@Cy) and paid(@Di))` | Exclude records in which both paid. |
| `define due(p:Person)` | Define all the tuples of a relation. The following clauses give alternative grounds. |
| `under Charge if not paid(p)` | Identify a provision and its condition. |
| `under Receipt for i:Item if paidFor(p,i)` | Keep a separate application for each witness `i`. |

Argument positions belong to a relation's signature. Role names belong to the clause and its enclosing definition. Reusing `p` in several calls joins them on that value. Reordering the arguments of a call changes the correspondence. Use [role types](types.md#objects-and-positions) when a reversal should be rejected. Two roles on the same domain can still be compared for identity.

Inside a clause, `paid(p)` reads a role and `paid(@Jo)` reads a constant. Evidence and command-line questions are ground, so use `paid(Jo)` there. Zero-argument predicates use `()`. All role bindings are explicit and a nested binder cannot shadow one already in scope. A `for` witness ranges over its entire declared domain, including members with no positive evidence. Include a positive membership test if the rule needs one.

## Inspecting the record

An omitted row in a closed input can decide a case. A missing measurement can also produce a zero through an empty sum. The [flight book](../cases/eu-flight/rules.law) requires an actual time reading before using a bound on it. See the [input inventory](book-review.md#reproduce-the-input-inventory) for a way to audit declarations.

```sh
law=.lake/build/bin/law
book=examples/parts/gift.parts
"$law" audit "$book" דחה
"$law" reopen "$book" 'דחה(טבעת)' 'response(Noa,Ari,טבעת,reject,3)' 'reasonable(טבעת,1,3)'
```

`audit BOOK [RELATION]` typechecks the declarations and inventories every tuple in the selected input tables before applying defaults. It separates explicit yes, explicit no, varying and unlisted cells. It lists rosters, assumptions and uses such as negation, summation and quantification. A relation restricts the review to its dependencies plus the assumptions. This works on drafts and includes inactive clauses. The size of the inventory depends on the products of the declared domains. A flagged default is a place to investigate.

`reopen BOOK 'result(args)' 'input(args)' ...` tests the effect on one result. It rebuilds the original and a copy where each selected cell awaits an answer, then compares the admissible records, answers and grounds. Repeated uses of a cell share one key. The gift example has two unlisted cells. Reopening either one alone changes nothing. Reopening both allows a timely rejection at time 3 even when the first response fails. The report gives a record that demonstrates the change.

Select distinct fixed cells, including implicit negatives in closed tables. The original must build. A missing required fact remains an error, and existing unsettled or computed evidence cannot be split by this command. The ordinary enumeration limit applies. Append `--json` to either command for structured results.

## Admissible records

An `assume` line is a condition on input rows. It can bind roles, compare quantities and refer to shared findings through those rows. Several assumptions must hold together. An undeclared or missing input still fails validation. Derived conclusions, provision switches and provider answers cannot decide whether a record is admitted. A book admitting no record is rejected.

```text
type Depot = North, East, West
input called(Depot)
vary called(North) = north
vary called(East) = east
vary called(West) = west
assume count d:Depot (called(d)) = 1
```

In [this book](../books/dispatch.law), `deliver(West)` gives `?west`. With `--all west` it gives `(¬?east ∧ ¬?north)`. Once East and North are both ruled out, the only permitted completion has West calling. No conclusion is offered about settings with no permitted completion. These answers can be simplified in different ways on the same domain. For example, a finding can be replaced by a correlated one. A name appearing in a reduced condition need not be the only way to establish the result.

## Conditions

Use parentheses to group conditions. `not` binds more tightly than `and`, which binds more tightly than `or`. Equality between named values requires a role on at least one side. Negative tests and aggregates read already settled tuples. Positive recursion takes the least solution, including for mutually recursive definitions. Source order is immaterial except for associating clauses with definitions.

| Condition | What is counted or chosen |
| --- | --- |
| `some h:Holder (released(h))` | At least one domain value. Use a clause witness if its identity should appear in `why`. |
| `every h:Holder (released(h) or filed(h))` | Each value must satisfy the body. |
| `count h:Holder (released(h)) = 1` | Each satisfying holder counts once, regardless of how many grounds support it. |
| `sum i:Item, a:Amount (payable(i,a)) > 8` | Each satisfying pair contributes its amount once. Two distinct amounts for an item both contribute. |
| `count e:Expense (charged(b,e)) <= limit` | For a threshold role such as `limit:Limit`, declare `unit Limit = 1` to match the count. |

## Alternatives inside a rule

`some a:Action (...)` chooses a member of a domain. `across every (response()) (...)` varies the open findings behind an input cell. Their order decides which information can affect the choice.

```text
some a:Action (across every (response()) (lawful(a)))
across every (response()) (some a:Action (lawful(a)))
```

The first line asks for one action that works in every admissible response. The second allows the action to depend on the response. The [market](../books/market.law) illustrates the difference. When both grounds are named, some ground works in each reading, yet neither particular ground works in both.

- `across some (response()) (lawful(a))` asks whether at least one admissible setting works. Negation can go inside or outside either quantifier.
- Sources are input calls, including calls on bound roles. A supplied `yes` or `no` stays fixed. A `vary` name moves everywhere it occurs, including complements. A missing `open` input moves independently. A missing required input is still an error. Provider answers and provision switches stay fixed across the alternatives.
- List cells together to vary them jointly. In [dispatch](../books/dispatch.law) exactly one depot calls. From a record with East calling, `across some (called(@East), called(@West)) (deliver(@West))` can move the call to West. Changing either cell on its own would break the assumption. Nesting two single-cell choices cannot make that move.
- Each quantifier keeps the other findings fixed and filters its alternatives through all the assumptions. Use these questions in rules or quantities. Assumptions themselves describe the input record.

The [overtime example](../cases/me-overtime/rules.law) tests `not across every (...) (exempt(w))`. A single non-exempt reading suffices. Requiring `across every (...) (not exempt(w))` would demand that all readings agree on non-exemption.

### What may a decision depend on?

`across every record (Q)` varies all unsettled answers together, including open inputs and provider answers outside coverage. Settled evidence and the current provision switches stay fixed. Add `matching` to compare only records giving the same yes or no answers to a list of calls. Inputs and derived relations can both serve as reports. A report can hide the facts that produced it.

```text
across some record matching (district()) (eligible())
across every record matching (district(), extract(d)) (correct(a))
across every (cleared(@East), cleared(@West)) matching (extract(d)) (correct(a))
```

The first asks whether eligibility is still possible given the address report. The second asks whether a particular decision is safe after both reports. The third varies only the two entries, leaving the address fixed even though it is absent from the report list. Use whole records when the listed answers should be the only information available about unsettled facts.

In the [permit book](../books/inquiry.law), work backwards from the second line above, which defines `safe(d,a)`. Earlier in the procedure, the clerk knows the district but has yet to see the chosen extract.

```text
define request(d:District)
  under "After the address" if across every record matching (district()) (some a:Decision (safe(d,a)))
define adaptive()
  under "Choose after asking" if across every record (some d:District (request(d)))
define fixed()
  under "Choose in advance" if some d:District (across every record (request(d)))
```

The local answer for `request(East)` is `?livesEast`. Each district has a suitable request, so `adaptive()` is always true. No single register serves both districts, so `fixed()` is never true. In longer procedures, list every answer the decision-maker can still use at each step. An earlier observation is remembered only if the later test includes it or can infer it.

A report here is a yes or no test. To model a withheld answer separately from a negative answer, include a test for availability as well as a test for the disclosed value. [Independent review](../books/review.law) uses both. Its `authorized` rule separately describes the power to depart from an incorrect entry. The [recusal example](../cases/us-recusal/inquiry.law) checks whether observations about interests suffice even when an appearance question remains unsettled.

### Comparing different questions

`matching (passed(p) with passed(q), district())` compares the answer about `p` here with the answer about `q` in the alternative record. The district report must also agree in the two records. Without `with`, a question is paired with itself. Both calls are checked against their own signatures. They need only return yes or no, so they may refer to different relations.

The current record need not match itself when the calls differ. With no matching record, `across every` succeeds and `across some` fails. To ask whether a match exists, use `across some record matching (...) (1 = 1)`. To find a violation, ask for a matching record with a different outcome. See the [grant charter](properties.md#may-only-specified-facts-matter).

### Which provision applies?

`applies "13.a Overtaking vessel" give_way(y,x)` tests a particular ground for the named head and arguments. The provision must be enabled, the head covered and at least one witness successful. The [collision rules](../cases/colregs/rules.law) use its negation to give a specific clause priority. Disabling that clause can restore the ordinary duty even though the overtaking fact remains true. A different ground for the same head cannot block the ordinary duty through this test. Cycles through `applies` or `across` are rejected.

## Exact arithmetic

Either side of `<`, `<=`, `=`, `>=` or `>` may add quantities with `+` or multiply them with `*`. Multiplication binds more tightly than addition. Quantities include numeric roles, constants, `count`, `sum` and the number of values in a domain (`size`). Write amounts as canonical nonnegative decimal integers. The [unit checker](types.md#quantities) treats distinct numeric domains as different units by default. Declare shared units, rates and time axes explicitly. A spaced `-` subtracts quantities. Use `x = @3` for a typed domain literal and `x = 3` for a numeric comparison.

| Expression | Question |
| --- | --- |
| `3 * count s:Seat (present(s)) >= 2 * size Seat` | Are two thirds present, including equality? |
| `2 * amount = full` | Is the amount exactly half of the full value? |
| `share * total = paid * debt` | Is this an exact proportional share? |
| `day < start + 10` | Is the numeric day earlier than a fixed offset? |
| `2 * w > sum i:Line, v:Votes (tally(i,v))` | Does the candidate have strictly more than half? |

To compute an amount, ask for the quantity directly. The ledger declares amounts 2 and 5. Its possible totals are 5 and 9.

```sh
.lake/build/bin/law value books/ledger.law 'sum i:Item, a:Amount (payable(i,a))'
```

```text
5  ¬?journey
9  ?journey
```

The last role of a sum supplies the amount. Each satisfying tuple contributes once. Include an item or other index when two rows with the same amount should count separately.

```sh
.lake/build/bin/law value books/ledger.law 'sum a:Amount (payable(rent,a))'
.lake/build/bin/law value books/ledger.law 'sum a:Amount (some i:Item (payable(i,a)))'
```

The rent is always 5. The second query adds the distinct amounts, so it returns 7 on a journey even though the total bill is 9. For a ledger by day and item, use `sum d:Day, i:Item, a:Amount (charge(d,i,a))`.

In a `value` query a call argument that is outside the scope of any binder names a constant. Use `@rent` to refer to the item even inside a binding named `rent`. The type of the argument is still checked. In a book, keep the explicit `@` on constants in calls.

A relation such as `total(n:Amount)` still filters candidates in `Amount`. Its extension can be empty when the actual sum lies outside that type. Use `value` for an unrestricted result. If later rules need a role for the result, supply a sufficient domain and check coverage. The [telegram example](../cases/cisg-formation/rules.law) requires the end of the specified period to occur on the supplied calendar. The [payment tests](../cases/de-appropriation/payment.cases) sum the computed shares to check that all the money is accounted for.

```sh
.lake/build/bin/law value books/ledger.law 'sum i:Item, a:Amount (payable(i,a))' --into Amount
```

The optional final `--into TYPE` checks units and prints every attainable value with its condition. Here 5 fits and 9 falls outside `Amount` when `?journey` holds. The command exits with status 2 if any value is outside and 1 for an invalid query, including incompatible units. It leaves the type unchanged. To check the actual relation for missing or duplicate results, use a [contract](../cases/de-appropriation/allocation.contract) over its outputs.

The engine compares integers directly. A date calendar, rounding rule or allocation convention must be supplied separately. See the [quorum book](../books/quorum.law) and the [corresponding Lean example](../Law/Examples/Quorum.lean).

See [ledger](../books/ledger.law) and [filing](../books/filing.law). For a majority over accounts, give accounts their own identities and count them explicitly. The number of Boolean assignments is irrelevant to that vote.

## State and recursion

A dependency belongs to a particular tuple. In [title](../books/title.law), ownership at noon depends on the absence of a transfer at opening. That transfer requires ownership at opening. The fixed `next` facts determine which steps can connect. The same definition works at every time.

```sh
.lake/build/bin/law ask books/title.law 'owns(Cy,close)'
.lake/build/bin/law why books/title.law 'transfers(Bo,Cy,noon)'
```

Both depend on `?first`. If the first transfer never occurred, Bo's later filing cannot convey title. Adding a return edge from closing back to opening introduces a dependency cycle through negation and the book is rejected. The linker also rejects cycles that could arise under an open finding. It checks dependencies after simplifying fixed facts, without trying every possible assignment to break a cycle.

## Coverage

```text
define effective(d:Day) when covered(d)
  under Valid if live(d)
```

When the key is true the definition applies as usual. When false, the tuple depends on a provider answer identified by the key **and** the subject. Repeated references to the same tuple share that answer. Two different subjects guarded by the same key may have different answers. An omitted mandatory input still fails validation, even behind a false guard.

In [mandate](../books/mandate.law) either Route A or Route B supports review on Wednesday. Thursday lies beyond certification. The provider has made no promise that the two answers are complementary there. To model that stronger promise, define `inactive(d)` directly as `not effective(d)` without a separate guard.

## Asking questions

For reading alone, [`law structure BOOK`](../views/interface.md#read-a-fragment-without-a-case) exposes the parsed conditions, roles and clause labels even when the record or supporting definitions are missing. Use a linked book with an explicit record for the queries below.

Run `lake build` and set `law=.lake/build/bin/law`. All names in a question refer to the book's own vocabulary. A book can be a single file or a [manifest of definitions and evidence](definitions.md) ending in `.parts`. For `transcribe`, expand the manifest with `source` first.

```sh
"$law" check books/registry.law
"$law" run books/watch.law
"$law" ask books/market.law 'covered()' --all pass
"$law" why books/market.law 'incurred(S)'
"$law" why books/mandate.law 'review(Wed)' --without 'Route A'
"$law" ask books/mandate.law 'review(Thu)'
"$law" ask books/mandate.law 'review(Wed)' --vary 'Route B'
"$law" plan books/triple.law safe
"$law" reports books/triple.law safe isA isB isC
"$law" inquire books/inquiry.law correct east west district
```

- `forget BOOK RESULT INPUT.ROLE ...` checks whether projection loses any answers to RESULT, returning an example pair when it does. Use a one-based position for an unnamed argument, such as `delivered.2`. Use `--json` last for structured output. The reference calculation enumerates up to 16 Boolean parameters after factoring out independent visible inputs. See [context and projection](definitions.md#can-a-record-discard-a-role).
- `preserve BOOK QUESTION ... --from REPORT ... [--grounds]` tests whether the named output tables alone determine every tuple of the promised relations. Use `--from -` for no reports. Add `--grounds` to require that their direct grounds can also be recovered. See [what a library can forget](../experiments/observations/README.md).
- [`readings BOOK`](readings.md) lists attributed interpretations. Add `--on 'result(args)'` to compare them at the same facts and `--issue ID` to select a question.
- `trace BOOK RELATION` follows structural dependencies from a relation name, including all alternative clauses. In an assembly it also shows where each definition and its input rows come from.
- `estimate BOOK ['quantity']` counts potential rows and expression sizes from the declarations. It can explain [grounding limits](scale.md#before-grounding) without allocating the rows.
- `check` validates and builds the book. `run` lists conditions for all derived tuples.
- `ask` gives `always`, `never`, or a condition. `?x` is an open finding. `§L` is the switch for clause L. A subject awaiting a coverage key names a provider dependency.
- Provisions are enabled by default. `--without` disables a clause and `--vary` keeps its switch free. `--all` requires every admissible completion and `--some` requires at least one. Repeat either flag to choose several names together. For mixed quantifiers, write the nesting in a rule.
- `ask ... --json` returns a Boolean or a decision tree. Each internal node identifies a `finding`, `pending` input, `provision` or `provider` and has `no` and `yes` branches. Reading a leaf preserves the alternatives available to the rules. Replacing open evidence with fixed facts before building the book can change the answer.
- Use `ask ... --full-json` in new clients. The [JavaScript reader](../views/README.md#reading-a-complete-answer) accepts this format. The result includes the target, free parameters, switches, quantifiers, `domain` and `condition`. Only use the condition where the domain is true. After either quantifier a free setting is in the domain if it has at least one admissible completion.
- `why ... --json` adds each direct ground with its label, named witnesses and condition, including inactive grounds. Use it before quantifying. `possible BOOK --json` returns the original record domain as a tree. `reports ... --json` returns a decision tree over `report` names.
- `concepts BOOK [BOOK ...]` compares [library identities and bindings](../library/README.md). `verify BOOK` checks their attached contracts. Use `@` as the terms argument to publish with the assembled dictionaries.
- `types BOOK` emits the checked interface. An optional quantity requests its inferred unit. `verify BOOK CONTRACT` checks [only the named contract](types.md#checks-inherited-through-composition). Both forms of `verify` support [`--json` and `--expect FILE`](types.md#keep-a-reviewed-list-of-obligations) for auditing coverage.
- `value BOOK 'quantity'` returns each attainable integer and its condition. Use the compact quantity grammar. The same `--vary` and `--without` switches apply. The evaluator checks the whole book but expands only the components the expression reads, including direct input cells, `applies` and `across`. An unrelated alternative no longer exhausts the enumeration budget for a constant.
- `possible BOOK` prints the condition defining the admitted records. Read `ask` and `why` relative to that domain.
- `source BOOK` reconstructs compact notation. `publish BOOK LANGUAGE TERMS` writes an editable page. Use `--prose LANGUAGE TERMS` before any query to read pages. See the [worked amendments](../views/README.md).
- `why` shows direct, potentially live applications before quantification. Look up an intermediate tuple to follow the chain. In a recursive definition, an application can hold at convergence because its own conclusion already holds. The list alone cannot tell you which evidence was sufficient to derive it. A provider answer alone has no clause application.
- `plan BOOK ACTION REPORT...` treats every tuple of ACTION as a candidate. Each report reveals the set of true tuples in that relation. The result lists every safe action per observation or an inclusion-minimal group of cases with no common action.
- `reports BOOK ACTION REPORT...` returns a condition on which of the listed reports suffice. It does not decide who may lawfully release a report. Supply the permitted menu.
- `inquire BOOK ACTION REPORT...` searches for a sequence of requests with the fewest reports in the worst case. Each request returns a relation’s entire set of true tuples, possibly empty. Each costs one and leaves the record unchanged. A later request can use all previous replies. A leaf lists all safe actions. The supplied order breaks ties. With `--json` the result is `null` for no policy, otherwise an object with `maxRequests` and a `tree`. A node has either `actions` or an `ask` name and `branches` with `signal` and `then`.
- `distinguish BOOK OTHER 'tuple(...)'` requires the same [output signature and library checks as review](amendments.md#what-is-being-compared), shares equally named findings, enables all clauses and gives a condition for disagreement plus one example when possible. Every completion of the example path is admitted by both books. Agreement concerns only shared records. An empty intersection gives an error.
- `domains BOOK OTHER RELATION` [compares admission and tuple rosters](amendments.md#comparing-admission-alone). It omits outcomes and grounds.
- `review BOOK OTHER RELATION` compares matching output signatures. It reports changed rosters, gained or lost records and changes in answers or direct grounds. Use `--json` with these comparisons to get both domains, their intersection, parameter alignment and replayable examples. See [reviewing amendments](amendments.md).
- `transcribe BOOK DICTIONARY` emits the book in another vocabulary. Use `--lexicon DICTIONARY` before the command to set the input vocabulary. Each dictionary line maps one default keyword to one token. Unmapped keywords retain their spelling. Duplicates and ambiguous spellings are rejected.

For example, a dispatch rule can return `true` for `needed()` in compact JSON. The full answer can also say that exactly one depot called. When using `--all` or `--some`, take the domain from that same question. The original `possible` tree may still refer to findings hidden by the question.

For a new example, keep the source and interpretation separate. Record which clauses you selected, which alternatives are open, and one expected answer or distinguishing pair. To model different laws of effect, separate the filed act, permission, release, violation and resulting state. The [registry example](../books/registry.law) gives a small fictional instance.

### Choosing a backend for checks

`verify`, `forget` and `preserve` accept `--backend reference|sat|diagram` **before** the command and after any reader options. Omitting the flag selects `reference`. The same manifests, inherited contracts, language dictionaries, omission policies and record assumptions apply. There is no automatic fallback.

```sh
"$law" --backend sat verify examples/challenges/dispatch.parts
"$law" --backend diagram forget experiments/scale/register.parts required published.topic --json
"$law" --backend sat --scopes diagram preserve experiments/scale/board.parts possible --from -
```

For SAT, `--solver cadical` selects the default toolchain binary. Supply a [compatible executable](../experiments/scale/README.md#choosing-a-sat-solver) to select another. SAT normally expands each `across` by explicit replay. Use `--scopes diagram` for symbolic alternatives, including nested scopes. The diagram backend uses symbolic alternatives directly. The [proofs](scale.md#admission-and-trust) cover different parts of these paths.

`verify` and `preserve` exit 2 on a counterexample and 0 on success. `forget` is exploratory and exits 0 for either completed result. All three exit 1 on invalid input or resource failure. Symbolic `forget --json` returns `backend` and `difference` with the same example fields as the enumerator. A null difference means no pair was found. Only enumeration gives `records` and `summaries`.

## A pattern for priority in time

Give an event its own identity and a clock value. State the ordering explicitly. Use a strict relation if ties should fail. A rule can then refer to a particular person's position at an earlier point.

```text
type Person = Jo, Ali
type Time = 1, 2, 3
input registered(Person,Time) closed
input decision(Time) closed
yes registered(Jo,1)
yes registered(Ali,3)
yes decision(3)
assume count t:Time (decision(t)) = 1

define prior(p:Person)
  under "Prior entry" for a:Time, b:Time if registered(p,a) and decision(b) and a < b
```

Here Jo has a prior entry and Ali does not. The order of the `yes` lines never determines priority. Use an explicit order relation when events can be incomparable.
