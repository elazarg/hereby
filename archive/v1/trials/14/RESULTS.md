# Trial 14 · When does an effect survive?

An acquisition on Monday answers who acquired something on Monday. To ask whether that person still holds it on Thursday, we need to know which later events count, whose right they affect and how much of the history we have.

## Survey and priorities

| Need | Evidence | Within reach |
|---|---|---|
| Derive an event from local rules, then reuse the result elsewhere | The [sale](../../examples/transfer.book) derives acquisition. A filing can terminate an earlier effect. | Implemented local inputs to imported rules in this trial. |
| Carry an effect across time | A mandate may be revoked and granted again. A financing statement may end. | Implemented for a single independent state per record. |
| Keep the affected parties distinct | The [Gift Law](../../examples/il/gift/gift.ruleset) needs the same affected person. A notice may reach one counterparty alone. | Existing joins work. The author must choose the right key. |
| Keep an unanswered question open | Register coverage in [trial 12](../12/GUIDE.md) and gaps in an event history | Positive status predicates work within certified coverage. General negation can still mistake silence for a negative. |
| Compute a deadline | The [UK Sale of Goods Act 1979 as enacted, §18 rule 4](https://www.legislation.gov.uk/ukpga/1979/54/section/18/made?view=plain+extent) distinguishes a fixed return time from a reasonable one. | Ordered times, bounded comparisons and interval judgments exist. Calendar arithmetic and identifying the operative clock need separate tests. |
| Extend, suspend or undo an effect | [Washington RCW 62A.9A-515](https://app.leg.wa.gov/RCW/default.aspx?cite=62A.9A-515) distinguishes expiration and timely continuation, with additional consequences on lapse. | A supplied end date works. Calculating extensions and reconstructing the effect of a later correction remain open. |
| Decide between competing transfers | A proposed transfer, possession, ownership and priority can diverge. | Defer. Independent histories have no built-in exclusivity, ordering of simultaneous claims or priority rules. |

The first two rows allow a small experiment without adding a new temporal evaluator. [Vlassopoulos and Artikis on Event Calculus](https://ceur-ws.org/Vol-2052/paper20.pdf) describe how events initiate and terminate states. The [library](../../Law/Library/History.lean) expresses a finite version with ordinary clauses and explicit queries. Its boundary conventions are choices for this experiment.

## Three clients

Run each with `./lawbook run examples/NAME.book`.

1. [mandate](../../examples/mandate.book) is fictional. A grant on Monday is revoked Tuesday. Only one reading reinstates it Wednesday. Both histories are certified through Wednesday. Neither supplies a Thursday status.
2. [filing](../../examples/filing.book) tests a narrow reading of [RCW 62A.9A-513(d)](https://app.leg.wa.gov/RCW/default.aspx?cite=62A.9A-513) subject to [510(a)–(b)](https://app.leg.wa.gov/RCW/default.aspx?cite=62A.9A-510). Assume two initially effective statements, one secured party each, one possible termination filing per statement and time, no lapse and no other defects. Treat filing authority as supplied. F ends only when the filing and authority concern F. G remains effective. This example motivated the local provider syntax.
3. [authority](../../examples/authority.book) was tried after the library and provider mechanism worked. The [German Civil Code §§170 and 173](https://www.gesetze-im-internet.de/englisch_bgb/englisch_bgb.html) distinguish a notice to a particular third party from knowledge or negligent ignorance at the transaction. Assume the underlying authority has already expired, two grants by direct declaration and one transaction time. Only A received the principal's notice by then. B gets the modeled continuation only in the reading without independent knowledge or a duty to know. The imported `effective` result tracks the notice history alone. The local `continued effect toward` result incorporates the exception. No conclusion about overall transaction validity follows.

The German example reused the module unchanged. It is a transfer probe by the same author, with no independently sealed answer key. These are narrow models of selected relationships.

## Semantics and checks

The history starts inactive. At a requested time within coverage, an effect survives if at least one start occurred by then with no end between that start and the query, including both endpoints. An end wins a tie. A later start can restore the effect. Different starts may give separate explanations for the same positive status.

A complete list describes the supplied event log. Certification asserts that the log includes every relevant change from inception through a specified time. The engine cannot verify that external assertion. After coverage, neither `effective` nor `inactive` follows. Use `inactive` for a negative status. Writing `not "effective"` would also match an uncovered query.

[The test](check.py) compares the actual CLI to a separate forward simulation. At each of three instants it chooses neither event, start, end or both. All 64 sequences run at three coverage limits. The fourth query always lies outside coverage. It also checks the three clients in English and Hebrew, including short and expanded recovery, and eight malformed clients. Run from the root with

```sh
lake build Law.Hebrew
lake env python3 -B trials/14/check.py lean
```

The next experiment should try two concurrent holders of the same asset, followed by a partial transfer. Test whether independent records can explain the remaining shares and detect over-allocation before proposing a general ownership library.
