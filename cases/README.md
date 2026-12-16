# Source cases

Nineteen real normative texts, each chosen because it is the plainest instance of something a rule language must get right. The expected answers are read off the cited text, never off the engine. The differential suite in `checks/` asks whether the new engine agrees with the old one on the old books. These cases ask whether it agrees with the law.

```sh
python3 -B cases/check.py                 # build, then run everything
python3 -B cases/check.py uk-nullity --verbose
```

Current state: 268 checks pass, 2 known gaps, 21 expectations the notation cannot state yet. The whole run takes a little over a minute.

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

**Known gaps (`!`, executed and expected to fail today).**

- `us-amendment/general.law`. An article repeals another while it is itself operative, and operative includes not having been repealed. The engine rejects this as a cycle through negation between relations, although no article at any moment depends on itself. The same shape blocks any state in which a power depends on that state, for example title that only the current holder can pass.

**Expectations the notation cannot state (`~`, 21 lines).**

| Missing | Lines | Examples |
| --- | --- | --- |
| Arithmetic and dates | 11 | Half of an amount, two thirds of a whole, three years from a date, fifteen working days, a share of a payment |
| An assumption that restricts the worlds, such as "exactly one of these" | 2 | `survivorship`, `us-tidewater` |
| A clause that quantifies over a finding or a reading | 2 | `us-preemption` (impossible whatever the agency does), `me-overtime` (exempt only if exempt on every reading) |
| A burden of proof as a rule for facts left open | 1 | `eu-flight` |
| Priority between clauses as part of the book | 1 | `colregs` |
| An effect relative to a person that depends on the order of two events | 1 | `il-agency` |
| An open standard that waits for whoever applies it | 1 | `cisg-formation` |
| What an agent may learn before acting | 1 | `us-recusal` |
| The text itself is silent | 1 | `us-contingent-election`, a tie for third place |

**Friction in the notation.** Order and arithmetic are written as tables of pairs or as sums over one row. A clause label that contains `for` or `if` is cut at that word, and statutory phrases often do ("packing for shipment"). A citation such as `5(1)(c)` is split at its brackets, so the label must be typed back as `5 ( 1 ) ( c )`. Labels must be unique, so one provision that needs two clauses cannot be repealed in one step.

## Format

Each case is a directory.

- `SOURCE.md` holds the provisions verbatim, with citation, URL and retrieval date. `us-contingent-election/DATA.md` holds the historical figures.
- `rules.law` is the encoding. Each clause label starts with the provision it comes from.
- `*.cases` files hold scenarios.

A scenario starts at `== title`. The lines that follow are facts in the book's own notation, added to `rules.law`. Facts above the first title are shared by every scenario in the file.

| Line | Meaning |
| --- | --- |
| `? ask r(a) [--all f] [--without label] [--vary label] = always` | The answer is exactly `always`, or `never`. |
| `? ask r(a) = f and not g` | The answer is this condition on the scenario's findings. The runner closes the findings every possible way and compares each closed answer. A varied clause is written `[label]`. |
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
