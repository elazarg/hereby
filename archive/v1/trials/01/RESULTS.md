# Trial 01 · Can a clause survive a change of subject?

[Protocol](PROTOCOL.md) · [Draw](draw.txt) · [Source readings and criteria](CHECKLIST.md) · [First encodings](First.lean) · [Run output](first.txt)

## First score

| Branch | CISG 17 | UDHR 20(1) | Where the work happened |
|---|---|---|---|
| Direct Lean | Full in scope | Full in scope | A search for the first matching event and a typed relation over an arbitrary person and an activity |
| Frozen conditional clauses | Partial | Partial | A single-message classification at day resolution and two indicative permissions |
| Event interpretation in Lean | Full in scope | Full only by reusing the direct relation | New state and a transition function for offers. For rights the history parameter is unused. |

Scores use the selected scope in the checklist. The designs have very different extension costs. The event approach is a way to write ordinary Lean programs. The frozen voucher interpreter cannot execute offer law. The UDHR result for events gives no independent evidence for transitions. Only the conditional language had a checked English reader in this comparison.

I predicted a full clause encoding on at least one passage. Both first attempts fell short. I predicted that history would help on at least one. The offer interpreter can answer incrementally with a count and the first matching position. The direct search already answers the same question. The test establishes a working alternative, without evidence of a performance advantage. The third prediction was too vague. Both cases have straightforward direct encodings. I would replace “comfortably” with specific limits on host code and on the operations a client must provide.

## Observations

- **Termination.** [CISG Article 17](https://uncitral.un.org/sites/uncitral.un.org/files/media-documents/uncitral/en/v1056997-cisg-e-book.pdf#page=16) prompted a search for the first qualifying occurrence. The direct and event programs agreed on 1,562 histories. Five messages, lengths zero through four, two irrevocability settings. A proof shows termination persists in the event program. The static client passed 30 date tests on single messages. A review immediately before and immediately after receipt on the same day has the same day inputs. The client would need to supply the eligible prefix or a finer order. That is an omitted operation in this encoding, not a proof that no encoding exists.
- **Standing rights.** Under [UDHR Article 20(1)](https://www.ohchr.org/en/UDHR/Documents/UDHR_Translations/eng.pdf#page=5), a person need never appear in a file to be within the declaration's scope. The direct relation is proved for arbitrary people. An empty history works. All four activity tests passed even for the clause approximation. Reading the printed head exposes why its score is still partial. A generic label for a person does not bind a person, and permission to perform an act does not represent a right to a freedom. The model makes no claims about remedies, enforceability or limits.
- **Different forms of time.** The amendment example uses days measured from a stipulated service date. The offer example uses order of events. Substituting sequence numbers into calendar-day fields would recover the desired computation at the cost of false English.
- **Limits on independence.** The finite comparison shares input classifications. The direct and event programs were written by one author. The frozen conditional language had to keep its grammar. The host-language approaches could use arbitrary new code. No human reader was tested, no legal expert scored the translations and no random draw makes these two excerpts representative of law.

The first compile of the held-out client needed two mechanical corrections before it ran. A proof with an arbitrary person needed simplification instead of a decision procedure, and the trace generator needed structural recursion on depth. The frozen files were unchanged. The first executable output and the held-out source are preserved in [the first manifest](first.sha256). This local record documents the order of work. It is not independent preregistration.
