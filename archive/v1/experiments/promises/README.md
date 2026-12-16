# When is jam promised?

On Monday the Queen says Tuesday qualifies. On Tuesday she refuses access. Which additional fact would make that refusal concern something owed?

[Carroll's offer in chapter V](https://www.gutenberg.org/files/12/12-h/12-h.htm) motivates the example. The [archived book](../../trials/23/fiction-classics/looking-glass.book) uses one predicate for answers about both yesterday and tomorrow. It can detect a shift in the reference day. Calling that predicate `jam promised` suggests a commitment that its rules never establish.

The [new book](jam.book) keeps the shifting reference date and adds two independent [library definitions](../../Law/Library/Promises.lean). Use the [tour](../play/README.md) at `#8/2/320/0`. Compare the first two readings. The only added fact is that the provider undertook to perform on the stated terms. That fact is a hypothetical variation. The story itself supplies no such finding here.

* `Promises — dated delivery` requires an assurance, its force as an undertaking, and a statement strictly before the due instant. All five arguments must match. The resulting duty carries provider, recipient, item and due time. Its fulfillment requires the matching directed act. An answer about yesterday can be an assurance in this story but cannot create a forward promise. This use of directed commitments draws on [Baldoni, Baroglio, Chopra and Singh](https://www.lancaster.ac.uk/staff/chopraak/pdfs/contexts-ijcai-2015.pdf).
* `Access — availability` takes a grant and a denial independently for the same four arguments. A sole grant establishes availability. A sole denial establishes unavailability. With neither, access is unknown. With both, the book reports a conflict and leaves the question unresolved. Follow the coverage guard in reading 8.
* `promised but unavailable` joins the two. It says nothing about physical stock, breach or remedies. Delivery remains a separate question. Compare readings 5–7.

The client decides which utterances are assurances, when they count as undertakings and why access is denied. This policy treats identical obligations as a single performance with possibly several grounds. It assumes no cancellation, quantity, grace period, substitution or early performance. Two separately enforceable promises for otherwise identical goods require distinct item identifiers or another key.

```sh
lake build Law.AuditReport
lake env lean --run experiments/promises/Check.lean
./lawbook query experiments/promises/jam.book '"promised but unavailable" for "Queen", "Ada", "jam", "Tuesday"'
```
