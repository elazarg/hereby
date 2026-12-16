# Trial 09 · What must the next office remember?

Hana has four days of leave left. One agreed payout is still due. Yesterday the employer paid for B. Today the employer transfers money for A. Does Hana still have four days?

| The agreement that was still open | Transfer for A | Leave after the transfer |
|---|---|---|
| A | Settles the outstanding duty | 3 days |
| C | An admitted error for an unrequested payment. C is still open. | 4 days |

Both files start with exactly the same balances, amount paid and number of open duties. You cannot implement the next step from those totals. You also do not have to send the entire file.

[Run the comparison](GUIDE.md) · [Read the sealed cases](CHECKLIST.md) · [Inspect the first score](FIRST_SCORE.md)

## The unexpected result

The answer depends on what the receiving office can **try** and what it **hears back**. We gave each reader a fixed table and one starting state. The reader can simulate any finite sequence of the listed actions. These are minimum numbers of states for that promise, over the stated complete files.

| Reader and available actions | Files | Different reports now | States if refusals are visible | States with identical receipts |
|---|---:|---:|---:|---:|
| Payroll with duties, protected transfers and both balances | 80 | 64 | 80 | Untested |
| Both balances | 80 | 3 | 30 | 8 |
| Does Hana still have at least four days? | 80 | 2 | 16 | 5 |
| Fictional queue with step and inspect | 16 | 1 | 8 | 1 |

All three leave readers can try HA, HB or MA. Each names the employee and the day within that employee's file. Payments for C are outside the menu. In the first interface a repeated payment and an attempt following refusal of that request receive an explicit refusal. These are boundaries of the exercise. In the second interface every attempt gets the same acknowledgement. **Every private successor and every displayed report stayed fixed.** The [paired test](explorer.py) checks this on each edge, then independently rebuilds all the partitions. The [predictions for this comparison](CHANNEL.md) came after the first score.

Here is a concrete interpretation of the sixteen states. Four yes/no answers suffice.

1. Would the office accept HA?
2. Would it accept HB?
3. Would it accept MA?
4. Did the employer agree to both HA and HB?

An attempted payment clears its own acceptance flag. Agreement history stays fixed. The four-day test fails exactly when the last answer is yes and the first two are both no. This works because there is no action for HC, every modeled portion is one day, and both agreements imply neither was refused. The [revision](Revision.lean) compares all 6,400 ordered file pairs and checks all 240 updates. All sixteen patterns occur. It can take two actions to expose the fourth answer.

With identical receipts the desk can instead remember **always yes**, **already no**, or **which of A, B, or both must still be paid to change yes to no**. Nothing Mo does can affect this particular answer, and now the reader cannot hear whether a second MA attempt was refused. Five possibilities suffice. A different contract has genuinely changed what the office must retain. Declaring two contracts interchangeable would be a mistake.

## How the case was chosen and scored

A separate agent selected an unfamiliar provision and deposited a [checklist](CHECKLIST.md) with expected contrasts. The [protocol](PROTOCOL.md), development examples, language and checker were hashed before the checklist was opened. Then the [reading](READING.md) was recorded before the first client. This is one model-selected case, with shared model knowledge and no outside lawyer. The same source is development material from here on.

The historical source is the [New Zealand Holidays Act 2003 in its 20 December 2023 edition, §§28A–B](https://www.legislation.govt.nz/act/public/2003/129/en/2023-12-20.pdf#page=24). We adopt the checklist's portion-by-portion reading of [§16(4)](https://www.legislation.govt.nz/act/public/2003/129/en/2023-12-20.pdf#page=19). A payment duty follows agreement. The protection for a mistaken payout under [§28B(2)](https://www.legislation.govt.nz/act/public/2003/129/en/latest/sections/DLM3635924/) depends on both error and no employee request for that payment. Appropriate rate and timing, complete files, one employer, no policy bar, equal one-day units and no other leave changes are stipulated. The four-day question is the reader's own inquiry. This exercise does not compute real entitlements.

The first version [matched all five pairs](first.txt), including continuing from saved leave states. The checklist author replayed it independently. Direct language coverage was partial on every pair because a host Lean comparison read the printed count. The first draft also duplicated rules for Hana and Mo. Investigation after scoring found two ways to get perfect results for weak reasons.

- In the initial files no payment followed refusal. Removing the explicit refusal check from the protection rule left the entire 80-file machine unchanged. Error was stipulated on unmatched payments. A [separate diagnostic](protection.rules) varies the error and request findings independently for a completed payment. Both omitted conditions now fail. Only one of four combinations produces this particular protection. Some combinations are logical probes outside the sample. Absence of this protection says nothing by itself about loss of leave. The main transition model still relies on the original assumptions.
- Mo's balance was always five. Adding the possibility of an agreed MA doubles the files to 160 and exposes a constant answer. We checked how each action changes the actual units for **each** employee in both populations. The results in the table above concern the original 80.

## A small language change worth keeping

The revised [rules](units.rules) derive one relation for remaining days. No employee names appear in those rules. Two clauses can support the same day. Counting matches would give six for Hana in case 3 right. Pooling both employees' remaining tuples would give eight. The correct count is three. The [new reader](four.view) says exactly which thing to count and fixes every other role.

```text
At least 4 distinct "portion" in "days left" with "employee" set to "Hana"
```

[Groups](../../Law/Groups.lean) filters the declared domain by existence of a matching result. Membership and the absence of double counting for a duplicate-free domain have Lean proofs. An empty group has count zero. Missing, repeated and wrongly typed bindings fail. Reusing the same operation on [trial 05's recipient lists](../05/gdpr.fields) gives 2, 1 and 1 even with duplicate derivations. This operator is an output question. Making it a general premise with nesting, recursion and changing evidence would require further work.

[Units](../../Law/Units.lean) checks a different property. A named charge must remove exactly that unit, an unchanged account must keep every unit, and a refusal cannot debit anything. Given the edge check, the original stock is a permutation of the units spent along an arbitrary listed path followed by the units still present. With unique initial units, none can be spent twice along that path. The [test](revision.txt) checks the concrete accounts against an independent matching-payment calculation. This covers fixed stock without issuance, substitution or fractional amounts. Two offline copies can still replay the same payment.

## Why these minima are meaningful

This is an application of classical sequential machine equivalence. [Moore's 1956 paper](https://www.cs.cmu.edu/~cdm/resources/Moore1956-gedanken-experiments.pdf#page=9) discusses distinguishing states with input sequences and branching experiments. The design question here is which observations belong to a particular legal interface.

- [Continuations](../../Law/Continuations.lean) searches for distinguishing scripts and constructs a smaller table. It accepts only after checking all reports, replies and successor codes on every admitted row. A Lean proof extends this check to arbitrary finite paths, including clients that choose their next action after seeing earlier answers. Conversely, different codes have a distinguishing test. Any deterministic summary that suffices for the same behavior must separate those files. An inconclusive search returns an error. No general search completeness or efficiency claim is needed.
- [Routes](../../Law/Routes.lean) checks that one existing state always gives one destination state, that the variable facts and their domains correspond, and that converting before or after an action agrees. The commutation proof covers every listed path. Payroll states 66 and 42 convert to balance states 24 and 14, then threshold states 10 and 6. The direct route agrees. Neither reverse route exists. The CLI shares one fixed context. The separate comparison with the original payroll program relies on the documented correspondence of the varying inputs and deliberately different fixed rules.
- [The independent checker](explorer.py) starts with equal current reports, then repeatedly distinguishes files by their replies and destination classes. For the threshold it finds 2, 14, 16. For the queue it finds 1, 2, 4, 8. One pair first separates at step, step, inspect. The [development log](development.txt) also reproduces lost distinctions in two old trials. Grant files that can share a state with only a filing action must split if the office can also recognize residence.

The minimum concerns the information needed for deterministic offline simulation with the exact table and menu. It does not minimize storage bytes, establish confidentiality, or give the reader authority. State numbers themselves reveal future distinctions and can change with file order. An offline recipient can explore other states. Knowledge about a set of possible files, unbounded parties, and issuing or transferring units remain open.

## Review changed the implementation

A reviewer supplied two valid tables whose different replies printed identically when a free report looked like an action line. The [revised reader](../../Law/Transcript.lean) tags the lines and rejects problematic control characters. Use `./cli/run groups use` to read tables. The frozen `./cli/run office use` remains a reproduction of the first interface. Another counterexample changed which facts two slot names denoted while keeping their Boolean assignments. The routing check now compares the variable facts as well as their values. [Regression checks](Revision.lean) reproduce both risks.

**Design decision.** Keep the unit account and state minimization as library checks. Give rule authors the smaller operation of counting distinct values with explicit grouping, alongside a way to say which actions and replies are observable. The evidence gives little reason to require a universal ledger or a universal identifier scheme. The next hard case is a receiving office that must explain a later correction while learning only a permitted subset of the evidence.
