# How much recursion does the library need?

**Keep positive induction within one relation.** The strongest evidence comes from an inheritance decision that changed when a single generation was added. Two civil statutes also require following links through a chain of unspecified length. The same mechanism handles all three questions, plus the original Go probe. These cases give no reason to allow mutually recursive definitions, recursive negation or a new modal operator.

This is development work following [trial 23](../../trials/23/RESULTS.md). Its original reader, 73 books, answer keys and two failed attempts are preserved. This follow-up uses the failures to design the changes. It supplies regression tests, with no new blind evaluation or expert legal review.

## Where the extra step matters

**Inheritance.** [Mishneh Torah, Inheritances 1:3](https://www.chabad.org/library/article_cdo/aid/1170530/jewish/Nachalot-Chapter-1.htm) continues the search through descendants and gives precedence to the represented son's branch. The [frozen book](../../trials/23/traditions/inheritance.book) was scoped to grandchildren. When given the longer line David → Ari → Gad → Li alongside David's daughter Leah, it silently chose Leah. The [live book](../../examples/inheritance.book) separates three questions.

1. Which children have a living person in their branch, including themselves? The shared path library establishes ancestry.
2. At each deceased parent, which branches qualify? Retain every surviving son line when one exists. Otherwise retain the surviving daughter lines. Stop at a living person.
3. Who takes? Follow qualifying branches to their living representatives. Consider the father only if there are no surviving descendants.

| Living people in that part of the family | Live result | Reason |
|---|---|---|
| Leah and Li | Li | The deeper son line has a living representative |
| Leah, Gad and Li | Gad | Gad is alive, so his own child cannot represent him |
| Leah, Gad, Ora, Ruth and Ezra | Gad and Ruth | Two branches qualify. Gad has local priority over Ora |
| Ezra alone | Ezra | The father follows surviving descendants |
| None | Further inquiry | Collaterals and earlier generations lie outside this book |

This is an eligibility model for the supplied male decedent and complete classified lines. It does not divide property or decide legal parentage, adoption, firstborn status, wills or the remaining collateral succession. Contradictions such as a cycle or two recorded fathers trigger review and suppress the award. These checks cannot detect an omitted relative in a record declared complete.

**Kinship.** [Argentina's Civil and Commercial Code, original article 403(a)–(d)](https://www.argentina.gob.ar/normativa/nacional/235975/texto) includes direct kinship at every degree. The [frozen model](../../trials/23/pacific/impediments.json) took lineal kinship as input. The [live book](../../examples/impediments.book) derives it in both directions from recognized parentage. Two people with a shared parent still qualify as siblings. Lineal affinity remains an input. A cycle in the shared parentage record flags both proposals for review. Listing the same person twice flags that proposal. These are data checks. An absence of listed impediments supplies no general permission to marry.

**Company law.** [UK Companies Act 2006, section 1159(1)](https://www.legislation.gov.uk/ukpga/2006/46/section/1159) adds indirect subsidiaries to three direct tests. The [company example](../../examples/subsidiaries.book) accepts the three statutory grounds as already assessed, including sole majority control by agreement with other members. It follows chains containing different grounds. It omits rights attribution under Schedule 6 and the separate wholly owned test. The path relation retains cycles, while the client restricts its question to two different companies. Synthetic cyclic graphs test computation only.

## Design and verification

The same [path template](../../Law/Library/Paths.lean) supplies both imports as ordinary book clauses. Use raw findings for links, or declare `providing` and derive the links locally. Both [rejected texts](../../trials/23/limits/) run verbatim on the live reader. The inheritance book needs more than ancestry, so it also uses the same induction rule directly on its selected branches.

The [language guide](../../Law/README.md#positive-induction) gives the exact restrictions. Every successful step moves one ground instance from the pending list to the finished list. Only finitely many instances exist. A cycle can propagate a fact but cannot start one. The [Lean theorem](../../Law/Induction.lean) relates each reported hit to a ground whose premises have finite support. The [optional certificate](../../Law/BookSupport.lean) replays the complete positive fragment against the ordinary trace, retaining labels and witnesses. Neither theorem verifies translation from legal prose. The interpreter enumerates finite bindings, which can grow quickly with domain size and role count. The tests use small records.

| Check | Observed result |
|---|---|
| Frozen replay | Original score and both rejections reproduced on the hash-checked edition |
| Live corpus | All 549 original cases, 46 challenges and 1,088 generated cases matched their expected query sets |
| Inheritance | All 512 survival patterns on nine people agreed with a separate priority calculation for this pedigree |
| Reachability | All 512 directed graphs on three nodes agreed with independent enumeration of walks of length one through three |
| Depth and witnesses | A ten-link chain yielded all 55 ordered pairs. Two paths to the same company gave two witnesses and one downstream relationship |
| Boundaries | Nine unsafe programs or records failed at the expected stage. Examples include conditional coverage, a missing input, recursive negation and a lost witness |
| Presentation | Successful batch checks recovered both source and trace through expanded Hebrew and compact English |

The graph and family grids exhaust the stated dimensions only. Tests can overlap. In particular, half the family grid keeps Li out of the surviving set. The old and new scores are kept separate.

## Identity and remaining gaps

**Follow-up.** [Applicability checks](../applicability/README.md) now cover the finder, election, adoption and recount examples below. The archived case files retain the original behavior.

[Identity.lean](Identity.lean) enumerated all 60 pairs of positions sharing a domain within a single input signature across 27 of the 73 books. All 60 had a positive example with different values. Just five also had an equal pair. For each pair the audit took the first distinct positive example, changed only that tuple, rechecked the book and compared the declared query sets against the unchanged control.

| Edit | Answer changed | Unchanged | Input rejected |
|---|---:|---:|---:|
| Both positions take the left value | 41 | 17 | 2 |
| Both positions take the right value | 42 | 17 | 1 |
| Exchange the two values | 39 | 19 | 2 |

Of 180 changes, 122 affected an answer and five produced duplicate facts or invalid movements. These are sensitivity counts. Some changes break a join, contradict the source's assumptions or make the record implausible. This audit cannot see a pair that meets only across separate findings. The [wage challenge](../../trials/23/RESULTS.md#the-failed-case) remains valuable because it also changes the acceptance fact to preserve the join.

A specific review question survives in the [Spanish lost-property model](../../trials/23/emea/es-finding.book). Make Inez the known previous possessor and the finder, and the model orders her to return the bag to herself. Whether recovery of one's own possession fits the premise of [Civil Code article 615](https://www.boe.es/buscar/act.php?id=BOE-A-1889-4763#a615) needs an interpretation. Silently dropping that finding would risk sending her to the mayor as if the possessor were unknown. In another book, [two equal dates](../../trials/23/fiction-classics/looking-glass.book) are essential. Keep equality, distinctness and scope explicit in the client.

**Assessment.** The two original depth failures now have one general treatment. Some of the 36 originally conditional books ask different questions. For example, an [assessed vote gap](../../trials/23/pacific/recount.json), a [court's judgment](../../trials/23/emea/ug-adoption.json) and a [fixed three-person electorate](../../trials/23/traditions/election.json) respectively call for a calculation, a supplied judgment and a population assumption. Positive induction cannot supply those. The useful remaining work is to make assumptions visible at those boundaries, including cases where a model should decline to answer. The original classifications stand.

## Reproduce

Run from the repository root. The family and corpus sweeps can take several minutes.

```sh
./lawbook run examples/inheritance.book
./lawbook run examples/impediments.book
./lawbook run examples/subsidiaries.book
bash experiments/check.sh
python3 -B experiments/induction/regression.py grid
python3 -B experiments/induction/regression.py graphs
python3 -B experiments/induction/regression.py corpus
python3 -B experiments/induction/identity.py --detail /tmp/law-identity.jsonl
bash trials/23/check.sh /tmp/law-23
```

The final command restores the frozen edition in an ordinary temporary directory. It still expects the language to reject both attempts.
