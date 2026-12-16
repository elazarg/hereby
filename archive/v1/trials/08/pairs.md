# Withdrawal notices

Apply each rule on its own. The desk accepts the withdrawal exactly when the rule is satisfied.

There is one withdrawal notice. At time 3, Tal, Noa, both of them, or neither of them receive it. Nobody receives the notice at any other time. A separate letter has one or more recorded receipts. All receipt times are known and use the same clock as the notice. A letter receipt can occur at time 3.

## Rules

1. At least one of Tal and Noa must receive the notice strictly before every recorded receipt of the letter.

2. Noa must receive the notice, and at least one receipt of the letter must occur strictly afterward.

3. Tal must receive the notice before the first recorded receipt of the letter.

4. The notice must reach Noa no later than the earliest receipt of the letter.

5. The notice must reach Tal by the time of the last letter receipt. A tie counts.

6. Both Tal and Noa must receive the notice. At least one receipt of the letter must occur at or after the time they receive the notice.

## Printed drafts

Each numbered draft is a separate rule under the same assumptions. In a draft, one assignment satisfying every condition in a block is sufficient. An instruction to keep the earliest receipt applies before testing the conditions. Only required findings have to hold. A declaration of a finding alone puts no condition on it.

### Draft 1

```text
In "receipt of the separate letter" keep earliest "receipt" per "withdrawal"
Take "withdrawal" from "notices"
Take "receipt" from "receipts"
Finding "Tal received the withdrawal" for "withdrawal"
Finding "Noa received the withdrawal" for "withdrawal"
Finding "receipt of the separate letter" for "withdrawal", "receipt"
Result "withdrawal succeeds" for "withdrawal"
Under "Condition 1"
  require "Tal received the withdrawal" for "withdrawal"
  require "receipt of the separate letter" for "withdrawal", "receipt"
  "withdrawal" precedes "receipt"
  conclude "withdrawal succeeds" for "withdrawal"
```

### Draft 2

```text
Take "withdrawal" from "notices"
Take "receipt" from "receipts"
Finding "Tal received the withdrawal" for "withdrawal"
Finding "Noa received the withdrawal" for "withdrawal"
Finding "receipt of the separate letter" for "withdrawal", "receipt"
Result "withdrawal succeeds" for "withdrawal"
Under "Condition 1"
  require "Noa received the withdrawal" for "withdrawal"
  require "receipt of the separate letter" for "withdrawal", "receipt"
  "withdrawal" precedes "receipt"
  conclude "withdrawal succeeds" for "withdrawal"
```

### Draft 3

```text
In "receipt of the separate letter" keep earliest "receipt" per "withdrawal"
Take "withdrawal" from "notices"
Take "receipt" from "receipts"
Finding "Tal received the withdrawal" for "withdrawal"
Finding "Noa received the withdrawal" for "withdrawal"
Finding "receipt of the separate letter" for "withdrawal", "receipt"
Result "withdrawal succeeds" for "withdrawal"
Under "Condition 1"
  require "Tal received the withdrawal" for "withdrawal"
  require "receipt of the separate letter" for "withdrawal", "receipt"
  "withdrawal" precedes "receipt"
  conclude "withdrawal succeeds" for "withdrawal"
```

### Draft 4

```text
In "receipt of the separate letter" keep earliest "receipt" per "withdrawal"
Take "withdrawal" from "notices"
Take "receipt" from "receipts"
Finding "Tal received the withdrawal" for "withdrawal"
Finding "Noa received the withdrawal" for "withdrawal"
Finding "receipt of the separate letter" for "withdrawal", "receipt"
Result "withdrawal succeeds" for "withdrawal"
Under "Condition 1"
  require "Tal received the withdrawal" for "withdrawal"
  require "receipt of the separate letter" for "withdrawal", "receipt"
  "withdrawal" is no later than "receipt"
  conclude "withdrawal succeeds" for "withdrawal"
```

### Draft 5

```text
In "receipt of the separate letter" keep earliest "receipt" per "withdrawal"
Take "withdrawal" from "notices"
Take "receipt" from "receipts"
Finding "Tal received the withdrawal" for "withdrawal"
Finding "Noa received the withdrawal" for "withdrawal"
Finding "receipt of the separate letter" for "withdrawal", "receipt"
Result "withdrawal succeeds" for "withdrawal"
Under "Condition 1"
  require "Tal received the withdrawal" for "withdrawal"
  require "receipt of the separate letter" for "withdrawal", "receipt"
  "withdrawal" is no later than "receipt"
  conclude "withdrawal succeeds" for "withdrawal"
```

### Draft 6

```text
Take "withdrawal" from "notices"
Take "receipt" from "receipts"
Finding "Tal received the withdrawal" for "withdrawal"
Finding "Noa received the withdrawal" for "withdrawal"
Finding "receipt of the separate letter" for "withdrawal", "receipt"
Result "withdrawal succeeds" for "withdrawal"
Under "Condition 1"
  require "Tal received the withdrawal" for "withdrawal"
  require "receipt of the separate letter" for "withdrawal", "receipt"
  "withdrawal" is no later than "receipt"
  conclude "withdrawal succeeds" for "withdrawal"
```
