# Source cases

Nineteen real normative texts, each chosen because it is the plainest instance of something a rule language must get right. The expected answers are read off the cited text, never off the engine. The differential suite in `checks/` asks whether the new engine agrees with the old one on the old books. These cases ask whether it agrees with the law.

```sh
python3 -B cases/check.py                 # build, then run everything
python3 -B cases/check.py uk-nullity --verbose
```

All 290 executable checks pass. Another 16 expectations remain pending.

## What each source is here for

| Case | Source | The aspect it alone covers |
| --- | --- | --- |
| `il-gift` | Gift Law 1968 (Israel), in Hebrew | Another language end to end, with a round trip. A presumption. A residual clause that makes the Law silent where another law governs. |
| `il-agency` | Agency Law 1965 (Israel) | Powers: authority, ratification, termination. A third party's election as someone else's variable, and what the principal can secure whatever that choice is. |
| `eu-flight` | Regulation (EC) 261/2004 arts 5 to 7; *Sturgeon* | Brackets and boundary words ("at least", "less than", "not exceed"). A required fact that is missing. A court's reading as a clause that can be switched. |
| `cisg-formation` | CISG arts 15 to 23 | Order of events where dispatch and receipt of one message matter to different rules. Ties. A period that rolls over holidays. |
| `uk-subsidiary` | Companies Act 2006 s. 1159 | Recursion written in the statute, once positively and once under "no members except". |
| `uk-nullity` | Matrimonial Causes Act 1973 ss. 11 to 13, 16 | Void against voidable. An order that changes the status only from its own date. Several grounds with different bars. |
| `uk-land-charges` | Land Charges Act 1972 s. 4(5), (6) | An effect relative to a person: void against one purchaser, binding on another. |
| `survivorship` | Law of Property Act 1925 s. 184; Mass. G.L. c. 190B s. 2-702 | Deeming where the fact cannot be known. Two laws on one question, and exactly where they part. |
| `us-contingent-election` | U.S. Const. amend. XII, with the votes of 1825 and 1837 | Majorities and quorums over three different wholes. An exact half. The highest three. Real tallies. |
| `us-amendment` | U.S. Const. art. V, amends. XVIII, XXI | Rules about rules: repeal, delayed commencement, a lapse clause, an entrenched subject. |
| `us-recusal` | 28 U.S.C. § 455 | A duty that turns on what the duty-bearer knows. A waiver allowed for one ground and not another. Cure by a later act. |
| `us-hearsay` | Federal Rules of Evidence 801(c), 802, 105 | A result relative to a purpose: the same statement is hearsay for one use and not for another. |
| `us-preemption` | *Wyeth v. Levine*; *PLIVA v. Mensing* | Two sources of duty and one actor. Whether compliance is possible by the actor's own act, whatever others do. |
| `us-tidewater` | *National Mutual Insurance v. Tidewater* | Votes of a named panel. A majority for the result with no majority for any reason. |
| `me-overtime` | *O'Connor v. Oakhurst Dairy*; 26 M.R.S.A. § 664(3)(F) | Two readings of one sentence as an open question, and a canon that chooses between them. |
| `colregs` | Collision Regulations, Rules 7, 13 to 18 | Duties owed by one party to another. "Notwithstanding". Doubt resolved by rule. A duty to hold that becomes a permission and then a duty to act. |
| `http-preconditions` | RFC 9110 § 13.2.2 | A fixed order of evaluation in which an earlier field makes a later one irrelevant. Exactly one outcome in every world. |
| `chess-castling` | FIDE Laws 3.8.2, 9.2 | A right lost for good against a right suspended. When two states that look alike are not the same. |
| `de-appropriation` | BGB § 366 | A cascade of criteria, each applied only among equals on the earlier ones, ending in proportion. |

Aspects that recur everywhere are tested once on purpose and otherwise ride along. A disputed fact that turns the answer into a condition appears in every case. Alternative grounds and the listing of the ground that decides are checked in `uk-nullity`, exceptions to exceptions in `il-gift` and `eu-flight`, correlated unknowns in `cisg-formation` and `chess-castling`.

## Left out

- The 73 cases of trial 23 in `archive/v1`. They already run in the differential suite. By their own tags most are single lookups with an exception or a date.
- *Summers v. Tice* (two hunters, one shot, burden on each to exculpate himself). Wanted for a burden of proof over correlated unknowns. No permitted source served the opinion, so no text is included and no case was written.
- Bankruptcy priorities, inheritance shares, tax schedules. One allocation by arithmetic is enough while arithmetic is missing (`de-appropriation`).
- Nomic, Go's ko, en passant, the Three Laws. Real texts already cover self-amendment, history and priority.
- Criminal defences and data protection. Long, and no aspect of their own.

## What the cases found

**Repeal and recursion.** The two general repeal checks in [the amendment case](us-amendment/amendment.cases) are permanent regressions. In [general.law](us-amendment/general.law), the operative status of XVIII depends on XXI. The condition `a = @XVIII` rules out the reverse dependency. Scheduling each article at each moment separately also allows [state-dependent powers](../books/title.law).

**Correlated findings.** The [survivorship](survivorship/survivorship.cases) and [voting](us-tidewater/tidewater.cases) cases use assumptions. Each states independently which combinations of findings must remain possible. The checks cover mutual exclusion, exactly one vote, inconsistent evidence, and quantification over the admitted records.

**Pending expectations (`~`, 12 lines).**

| Missing | Lines | Examples |
| --- | --- | --- |
| A product of two quantities | 1 | `de-appropriation`, a share in proportion to each debt |
| Expressible now and not yet encoded | 4 | The remainder of a payment, a period counted from dispatch, fifteen working days with a table of open days, a count over a dated list that the source does not give |
| A clause that quantifies over a finding or a reading | 2 | `us-preemption` (impossible whatever the agency does), `me-overtime` (exempt only if exempt on every reading) |
| A burden of proof as a rule for facts left open | 1 | `eu-flight` |
| Priority between clauses as part of the book | 1 | `colregs` |
| An open standard that waits for whoever applies it | 1 | `cisg-formation` |
| What an agent may learn before acting | 1 | `us-recusal` |
| The text itself is silent | 1 | `us-contingent-election`, a tie for third place |

**Friction in the notation.** Dates are written as yyyymmdd numbers, so a period of years is an offset and needs no table (`uk-nullity`, `us-amendment`); days and months still need a calendar supplied as facts. A number that a rule computes must already be listed in its type, and if it is not, the result is silently `never`. Some older encodings use a sum over one row for a numeric comparison. Quoted labels preserve keywords and citations such as `"5(1)(c) Packing for shipment"`, and most cases do not use them yet. Labels must be unique, so one provision that needs two clauses cannot be repealed in one step.

## Format

Each case is a directory.

- `SOURCE.md` holds the provisions verbatim, with citation, URL and retrieval date. `us-contingent-election/DATA.md` holds the historical figures.
- `rules.law` is the encoding. Each clause label starts with the provision it comes from.
- `*.cases` files hold scenarios.

A scenario starts at `== title`. The lines that follow are facts in the book's own notation, added to `rules.law`. Facts above the first title are shared by every scenario in the file.

| Line | Meaning |
| --- | --- |
| `? ask r(a) [--all f] [--without label] [--vary label] = always` | The answer is exactly `always`, or `never`. |
| `? admissible = not (f and g)` | Check every complete record against this expected domain. Place this before conditional checks in the same scenario. |
| `? ask r(a) = f and not g` | The answer is this condition on the scenario's findings. The runner closes the free findings every admissible way and compares each closed answer. A varied clause is written `[label]`. |
| `? ask r(a) = awaiting key(a)` | The book is silent until the key is settled. |
| `? ask r(a) = error text` | The book is rejected with this text. |
| `? why r(a) = label [x=v]!; label` | Exactly these grounds can apply. `!` marks one that applies in every world. |
| `? plan actions [report ...] = policy` | One action is acceptable in every world that looks the same through the reports. `none` otherwise. |
| `? distinguish other.law r(a) = f and g` | The two books differ in exactly these worlds. |
| `? roundtrip = same` | Transcribing to the default vocabulary and back changes nothing, and both give the same answers. |
| `book file.law`, `lexicon path` | Use another book or vocabulary from here on in the file. |
| `! ...` | A check the engine is known to fail. The runner reports the day it passes. |
| `~ ...` | An expectation that cannot be written yet. Counted, never run. |

A condition is compared world by world, so a correct answer printed in another form still passes, and an answer of the right form that is wrong in one world fails.
