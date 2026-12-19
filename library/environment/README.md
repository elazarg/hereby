# References to other law

**“Other” is relative to the provision asking the question.** An enactment can exclude itself, look for a different provision of the same instrument, or recognize just a few source classes. Which sources count and what counts as a qualifying provision belong to the interpretation. Loading more files never changes the legal scope by itself.

[The examples](../../examples/environment/README.md) supply the rules and records for five clients. Include [environment.parts](environment.parts) to use the shared catalogue and search in another book.

## Two parts

[law.search@1](search.lib) is an ordinary, parameterized Law library. It needs a reference, a version and a matter. Each **reference** identifies a particular occurrence of a cross-reference under one reading, including the substantive question it asks. Each **version** identifies a specific wording of a provision. Each **matter** identifies a situation with all relevant parties, issue, purpose and time. For example, two uses of a statement in one hearing can be different matters. A change of time or reading that must be compared within the same record needs a distinct key.

[environment.parts](environment.parts) binds the library to a [finite catalogue](catalogue.law). It also declares the [sources of outside answers](coverage.law). A different client can use the search library alone with a different test for eligibility.

| Relation | What its positive answer means |
| --- | --- |
| `eligible(q,v,m)` | This reference accepts the source and selects this version for this matter. |
| `implemented(q,v,m)` | An executable test for this particular question is supplied. It can still depend on unsettled facts. |
| `responds(q,v,m)` | The version passes the substantive test. This result is used only where implemented. |
| `external_answer(q,v,m)` | An outside assessment answers that same question about a listed version without a test. |
| `exhaustive(q,m)` | The register accounts for every candidate source under this reading for this matter. This is a supplied certificate. |
| `match_if_incomplete(q,m)` | In the absence of certification, a qualifying source outside the register is assumed or found. A certified search ignores this conditional fallback. |

The two outside answers, `external_answer` and `match_if_incomplete`, are open. Omitting either leaves a named question. Certification is closed. Omission of a certificate says only that we lack one.

For each eligible version, use the implemented test if available, otherwise its external assessment. That gives `ref.witness(q,v,m)`. The disjunction over versions is `ref.indexed(q,m)`. The condition for a qualifying source outside the register is `ref.beyond(q,m)`. The public results are

```text
ref.found(q,m) = ref.indexed(q,m) or ref.beyond(q,m)
ref.clear(q,m) = not ref.found(q,m)
```

A known match suffices even in an incomplete search. Without a listed match, the outcome can depend on one particular unimplemented text, on unlisted sources, or on both. An explicit negative external determination about the unlisted portion also suffices to rule out that portion. An implementation replacing an external answer should preserve its verdict wherever the two agree. Its grounds change. Enacting or repealing a provision instead changes which versions can qualify.

Use `why` on `ref.indexed` to see the version witnesses. Follow `eligible` to audit the source and date selection. Follow `ref.witness` to distinguish a computed finding from an outside assessment, and `ref.beyond` to audit residual uncertainty. The [contract](search.contract) checks each witness independently, even when another version would give the same aggregate result. It also checks the positive and negative answers over all admitted records. It cannot establish the truth of a certificate or the legal correctness of a classification.

## Writing a client

1. Include `environment.parts` and supply the domains in the [history example](../../examples/environment/history.law). A record supplies the catalogue, dated facts and explicit assessments. Keep concrete parties and dates out of reusable provisions.
2. Describe each instrument's identity, issue date and jurisdiction/source-class pair. Link each provision to one instrument and each version to one provision. The referencing provision itself need not have a target version. The caller decides when its own rule applies.
3. Fix the anchor (`cites`), relation to the anchor (`reach`), permitted pairs (`accepts`) and date policy. When the enactment fixes these choices, enforce them in the interpretation. A record must not be able to make a reference succeed by omitting a required source class. Check the admissibility of proposed records before relying on a negative answer.
4. Define `implemented` and `responds` in a client fragment. For a special threshold, ask whether the threshold applies **before** asking whether it was reached. A failed special vote does not activate the default.
5. Choose the legal consequence. An exception can remove one ground. A priority rule can displace another provision in a particular dispute. A saving clause can preserve another right. A search result alone establishes none of these effects. Test an unrelated matter, a missing assessment and the opposite result under a change of date or source.

## Date and identity conventions of this catalogue

- Every reference has one citing provision. `other_provision` excludes that provision, including all its wordings. `other_instrument` also excludes every provision of the same enactment.
- A source must match a recognized **pair** of jurisdiction and class. The example catalogue assigns one pair to each instrument. It does not infer authority from a hierarchy or geographical proximity.
- `as_of(q,m,date)` selects a wording by its inclusive start and exclusive end. An omitted end means ongoing. Supply a complete history for any provision claimed to be covered, including genuine gaps. The catalogue rejects overlapping intervals for one provision and reversed or empty intervals.
- `issued_before(q,date)` optionally restricts the original instrument to issue dates strictly before the cutoff. It does not freeze its wording. To freeze the text, select a fixed `as_of` date. A rule about the date of an amendment needs its own selection test. The client supplies legal effective dates, including any retrospective effect.
- Dates share a day axis. The catalogue needs the comparison points and endpoints, without a row for every intervening day. It assumes a single legal timeline. The state of knowledge at a separate research date would need another dimension.

## Boundary for evaluation

This is a finite search over identified legal materials. The register is data. Law still compiles the applicable tests ahead of time. The rules do not read arbitrary newly enacted text. The catalogue does not discover sources, decide conflicts of laws, establish that a special provision prevails, or resolve circular priority. Reference policies and choices such as which date controls remain auditable client decisions. Negative cycles are subject to the engine's normal stratification checks.

No new evaluator, cut or global closed-world default is involved. The enumeration limits still apply to each question. Use a narrower search only when its scope is independently justified. A certificate applies to the particular question recorded in that edition. Reassess it when changing the scope, time or sources.
