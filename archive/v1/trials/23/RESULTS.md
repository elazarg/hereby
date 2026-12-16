# Trial 23 · How far can the frozen language travel?

[All 73 books and sources](CATALOG.md) · [Original protocol](PROTOCOL.md) · [Fiction addition](FICTION.md) · [Replay](#replay)

**The clearest error was a legally significant equality.** The first wage book let Jo avoid a late-payment violation by referring the worker to Jo. All nine of its author's tests had passed. A different agent tried that case and caught it. The language already had an inequality test. A separate problem needed more than a missing comparison. The same obstacle appeared in a line of descent and a string of Go stones.

## What ran

Four agents, including the coordinator, wrote ordinary books against [a single frozen revision](baseline). Each unit asks one question about a specific passage or provision. Several predicates, languages or test situations still count as one book. Fiction was added after the initial protocol, under the same checker.

| Material | Books | Direct | Conditional | Authored cases | Exact sets checked |
|---|---:|---:|---:|---:|---:|
| Domestic and regional law, 34 jurisdictions or systems | 35 | 17 | 18 | 265 | 448 |
| Treaties | 3 | 1 | 2 | 21 | 27 |
| Religious sources | 20 | 11 | 9 | 140 | 226 |
| Chess and Go | 2 | 1 | 1 | 18 | 54 |
| HTTP semantics and caching | 2 | 1 | 1 | 12 | 36 |
| Fiction | 11 | 6 | 5 | 93 | 242 |
| **Total** | **73** | **37** | **36** | **549** | **1,033** |

**Direct** means that the model derives the chosen conclusion from the stated facts within its scope. **Conditional** means a material judgment, calculation or stage of the process was supplied. The authors assigned these labels. Even a direct model can assume a fixed number of electors or a complete family tree. The total measures the assembled sample. It cannot estimate what proportion of law is formalizable.

The religious sample comprises [ten Jewish law questions](CATALOG.md#jewish-law) with 70 readings, [five Catholic canons or combinations of canons](CATALOG.md#catholic-canon-law) with 39, [three Quranic passages](CATALOG.md#quranic-provisions) with 18, and [two Theravada monastic rules](CATALOG.md#theravada-monastic-discipline) with 13. These are readings of the cited texts and translations. Schools, later interpretations and contemporary practice can differ.

The authors chose provisions and wrote their own expected results before inspecting execution. The samples are purposive, with no expert panel, blind draw or independently sealed legal answer key. Some texts were accessed through indexed excerpts. See [Asia and the Americas](pacific/NOTES.md), [Europe, Africa and the Middle East](emea/NOTES.md), [Jewish and Catholic texts](traditions/NOTES.md), [classics](fiction-classics/NOTES.md), [tales](fiction-tales/NOTES.md), [novels](fiction-speculative/NOTES.md) and [coordinator notes](NOTES.md).

## Which results survived review?

The [Lean driver](Run.lean) sees only the books. It checks each source, runs it, expands it in Hebrew, reads and runs it again, then does the same with compact English. It compares the entire recovered source and trace. Quoted identifiers retain their spelling. This measures recovery of structured documents. Natural-language translation quality is outside the test.

The [scorer](check.py) compares complete sets of ordered tuples, including role values, for each of 136 named queries across its cases. Repeated grounds do not multiply a tuple. An empty set indicates no result for that query. A contrary result must be expressed separately.

* **Author checks.** Two early executions failed on missing clocks in [asset disclosure](traditions/alienation.json) and [wages](traditions/wages.json). The author supplied the ordering without changing the answers. On the assembled 73 books there were zero build, execution, answer or recovery failures. Each of the 396 compiled clauses fired at least once. This is weaker than testing every condition both ways.
* **Cross-review.** Each agent inspected another author's books and sources, then supplied fresh cases without running them. Reviewers could see the models. Across 12 original books, 23 of 24 cases initially agreed. After the repair all 24 agreed. All 22 additional cases for the 11 fictional books agreed. Fifty books received no such challenge. All reviewers were AI agents.
* **Finite comparisons.** [Separate Python calculations](grids.py) agreed with the checker in 1,088 generated cases across six books. These are post-authorship tests of specified dimensions. They may overlap the authored cases. They do not furnish independent interpretations of the sources.

| Book | What varied | Cases |
|---|---|---:|
| [Witnesses](emea/ew-witnesses.book) | All subsets of three people at two distinct testamentary acts and all subsets completing a witness act | 512 |
| [Jewish inheritance](traditions/inheritance.book) | Survival of eight people on one fixed pedigree | 256 |
| [French intestacy](emea/fr-orders.book) | Six categories of kin and presence of an eligible spouse | 128 |
| [Saudi arbitration](emea/sa-arbitration.book) | Three tribunal approvals, two written authorizations and a contrary agreement | 64 |
| [Three Laws](fiction-robots/three-laws.book) | Two human risks, two commands and two survival risks | 64 |
| [Chess](games/chess.book) | Offeror, timing, attempted withdrawal and eight possible response records | 64 |

### The failed case

The wage model follows [Mishneh Torah, Hiring 11:2 and 11:4](https://www.chabad.org/library/article_cdo/aid/1368675/jewish/Sechirut-Chapter-11.htm). In the review case the worker demanded payment, the employer had the money, the period ended at dawn and the worker was unpaid. The exception involves someone else taking responsibility. The [first version](first/traditions-wages.original) checked that referral and acceptance concerned the same job and person. Distinct role names can denote the same individual. The [repair](traditions/wages.book) adds `"employer" differs from "alternate"`. Jo accepting Jo’s referral now leaves the violation in place. Ben accepting it removes this ground. The replay reproduces the [original discrepancy](first/result.json) before testing the repair.

## Why fiction was useful

| Example | What it forces the author to decide |
|---|---|
| [Asimov](fiction-robots/three-laws.json) | The hierarchy orders obligations. A binary intervention can still create competing human harms. The experiment preserves the clash. The text alone supplies no general optimizer. |
| [Swift](fiction-classics/luggnagg.json) | One immortal spouse can already be civilly dead while the marriage continues. The younger spouse's eightieth birthday supplies a different event. The existing history module handles it. |
| [Shakespeare](fiction-classics/venice.json) | The Duke can spare the defendant without undoing the division of the property. The shares module carries out the specified transfer. Two grounds for proof still produce one division. |
| [Orwell](fiction-speculative/wall.json) | The wording observed on the wall changes. Taking the inscription as operative is an explicit assumption. The recording mechanism cannot establish the authority to amend. |
| [Carroll](fiction-classics/looking-glass.json) | A promise about Tuesday on Monday can coexist with a denial about Tuesday on Tuesday. A fixed target date and a changing reference date must both survive. |
| [Kipling](fiction-tales/council.json) | Eligibility to speak, to offer a price and to secure admission are separate. The example stops short of inventing a general admission rule. |

The index includes the [other fictional systems](CATALOG.md#fiction). No claim is made about law in historical Venice or the legal enforceability of the imagined contracts.

## Where the language stopped

Two **additional probes** deliberately remove a bound. Both attempted recursive definitions fail to build. They are kept outside the 73 accepted books. [Replay the counterexamples](limits.py).

1. [Inheritance](limits/descent.attempt). Extend the decedent’s son’s line with a living great-grandchild, Li, through two deceased men. The finite book still awards the estate to the living daughter Leah. Under the descendant priority in [Inheritances 1:3](https://www.chabad.org/library/article_cdo/aid/1170530/jewish/Nachalot-Chapter-1.htm), the deeper branch takes precedence. This input exceeds the declared two-generation scope. Nothing in that book rejects the overlong pedigree.
2. [Go](limits/liberty.attempt). A connected string shares its [liberties](https://www.britgo.org/intro/intro2.html). If only C touches an empty point, one propagation step reaches B and C. Two reach A, B and C. With no empty point, neither version invents one. Supplying the whole string as input would hand the author the missing computation.

[Layer checking](../../Law/Layers.lean) requires a relation to be complete before later rules use it. Both attempts ask the current relation to supply another fact about itself. These failures concern the attempted representation. Other encodings remain open, and a fixed-size board permits a finite bound.

## Implications for the design

1. **Test role identity as aggressively as role types.** Generate same-person and swapped-person cases at every consequential join. Some roles legitimately coincide. A global distinctness rule would introduce new errors.
2. **Make bounds checkable.** Reject or flag an out-of-scope pedigree. Test a reusable finite reachability operation on both pedigrees and strings, checking what licenses negative answers after closure. The evidence supports this narrower experiment before allowing general recursion.
3. **Audit what is assumed.** Explicit status matters. A numerical comparison of a supplied vote gap does less work than deriving that gap from the ballots. A rule about a displayed enactment leaves its authority open. The 36 conditional models identify concrete places to investigate.
4. **Keep agency tests separate.** The experiment primarily asks what follows on a settled record. A strategy under partial observation asks a different question. These results alone cannot establish the need for more modal syntax. The [handoff experiment](../../experiments/handoff/README.md) tests that distinction directly.

## Replay

Use Python 3.10 or newer and the pinned Lean toolchain. No live web access is required for case evaluation. The first command runs the complete frozen experiment and builds an offline explorer. The second and third restore the same edition in a new directory and run just the Jewish and Catholic books. The last command uses the live reader.

```sh
bash trials/23/check.sh /tmp/law-23
python3 -B history/replay.py 23 --restore /tmp/law-23-source
(cd /tmp/law-23-source && python3 -B trials/23/check.py traditions)
./lawbook run trials/23/fiction-classics/luggnagg.book
```

Open `/tmp/law-23/law-trial-23.html` to compare cases. [Language hashes](language.sha256) and [corpus hashes](corpus.sha256) protect the tested files. The launcher reconstructs the original reader in an ordinary temporary directory. The [live follow-up](../../experiments/induction/README.md) runs the two rejected attempts unchanged and checks the original answers against the current language.
