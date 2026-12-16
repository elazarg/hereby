# Trial 07 · Which account survives?

[Protocol](PROTOCOL.md) · [Independent test](CHECKLIST.md) · [Reading](READING.md) · [First score](FIRST_SCORE.md) · [Guide](../08/GUIDE.md)

Suppose a grant requires timely filing and residence. The office says Ada filed on time but was not resident. Ada says she was resident but filed late. Both accounts are on file. Does any possible record support a grant?

| Treatment of the two statements | Records retained | Grants supported |
|---|---:|---:|
| Require both accounts | 0 | Review blocked |
| Keep compatible whole accounts | 2 | 0 |
| Consider each finding separately | 4 | 1 |
| Require the office's account | 1 | 0 |

**The unit of disagreement changes the answer.** Requiring all statements can block a review. Splitting them creates a record that neither speaker would endorse. Both may be defensible policies in different settings. The author should have to choose.

The [evaluator](../../Law/Testimony.lean) starts from the permissible alternatives in an ordinary relational record. It keeps the alternatives that meet all mandatory statements and whose sets of accepted statements cannot be enlarged by switching to another eligible record. A duplicate supporting the same side cannot break a tie by sheer weight. Lean proves equivalence with inclusion-maximal jointly tenable sets. This applies to the eligible records supplied. It cannot guarantee that every plausible reconstruction has been supplied.

The reviewer also lists minimal incompatible sets of whole statements under the record constraints. Two statements can conflict without mentioning the same proposition. Reversing the inputs and separately searching through subsets agreed with the evaluator over 1,920 combinations in [development](Control.lean). [Saved checks](development.txt).

## A test I did not select

A separate agent chose [Ontario's Declarations of Death Act, section 5](https://www.ontario.ca/laws/statute/02d14), wrote six contrasts with expected outcomes and returned only a digest. I froze the evaluator and controls before reading the file, checked the text against the official source, and recorded the interpretation before writing the client. [The freeze script](freeze.py) checks both digests. The agents use the same model and shared machine. The digests support replay. They do not prove independence or chronology.

In the fixture Ren has been declared dead. Mira represents the estate. Jo and Pat disagree about who was seen at the pier. Whether Mira has reasonable grounds to believe Ren alive is supplied separately. In one reading she must stop administering the estate. An applicable confirmation order removes the section 5 bar even if those grounds remain and neither witness changes their account. Other conditions for distribution are outside this test.

[The rule](estate.rules) uses a declaration about the right person, an appropriate scope, the grounds of the representative and the absence of an applicable confirmation. [The record](estate.record) gives each judgment a specific subject. [The testimony](estate.statements) keeps both witness accounts and the two readings of Mira's grounds independent. Requiring docket findings reflects what the problem stipulates.

## A correct outcome with the wrong witness

All requested Stop, Clear and Open outcomes agreed with the checklist in [the frozen run](first.txt). The agent that supplied the test independently reproduced that run and scored **four full, two partial**. Its critique changed my assessment. A fixed finding made the twin's confirmation apply before its date. More seriously, a clerk who had incorrectly reported an order on day 4 was counted as right on day 6 when the order was finally made.

The bad translation conflated “the court had already confirmed the death on day 4” with “the court has confirmed it by the review date.” Both sides of the error survived document round trips and all tests on outcomes alone. The first command also hit an eight-statement bound. Shortening the history to handle the specified dates cost us an earlier answer.

## Three dates can matter

A statement has a filing time, a first day it describes and sometimes a last day it describes. The day the reviewer is asking about and the cutoff on available filings are separate inputs. The [archive revision](../../Law/Archive.lean) can express

```text
Statement "first clerk" by "Clerk 1" recorded 4 effective from 4
  Yes "Ren confirmed"
```

and, at the end of the file,

```text
Limit "first clerk" through day 4
```

The limit gives the intrinsic scope of the report. Changing that scope later requires a dated retraction and a replacement. The act of reaching the end of a statement's scope records no retraction.

| Docket supplied on day 6 | Day 4 as known on day 4 | Day 4 as known on day 6 | Day 6 as known on day 6 |
|---|---|---|---|
| No order through day 6, clerk corrects the report | Open | Stop | Stop |
| First order on day 6 | Open | Stop | Clear |
| Earlier order on day 4 verified | Open | Clear | Clear |

The [repaired checks](Revision.lean) verify the attributed statement, surviving grounds and scope on each date. Neither clerk supplies the day 6 conclusion. The ten-statement archive fits because the exponential conflict search now counts only active statements. A later reviewer caught an additional overreach. The docket's negative finding had been allowed to last forever. With a day 6 limit, a query about day 7 at that cutoff is open. [Revision run](revision.txt).

The repair remains a sequence of snapshots. It assumes the supplied record constraints at each date and does not infer all possible cross-date dependencies. A declaration's effectiveness, authentication and credibility remain external judgments. These repaired cases are now development material.
