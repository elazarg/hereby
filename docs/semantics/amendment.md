# One amendment, three kinds of answer

[Article 8 of the UN Convention on Independent Guarantees and Stand-by Letters of Credit](https://uncitral.un.org/sites/uncitral.un.org/files/media-documents/uncitral/en/guarantees.pdf#page=8) supplies a useful challenge. An independent reviewer selected it after the initial questions were developed. We found no corresponding model in this repository. We read the provision before constructing the machines. This is an illustrative transfer exercise with no independent legal validation.

## The two questions

Assume the Convention applies. A valid amendment is issued Monday. The beneficiary did not authorize it in advance. The beneficiary sends valid acceptance Tuesday. The issuer receives it Thursday. The applicant consents and the confirmer does not. Assume those positions are fixed and no alternative agreement or stipulation displaces the defaults.

1. Is the undertaking amended Wednesday? No under this reading. Receipt Thursday changes that answer under paragraph 3. Prior authorization would have made issuance the relevant point under paragraph 2.
2. Can we infer that the amendment changed the confirmer's obligations by Friday? Paragraph 4 blocks that effect given nonconsent. The applicant's consent removes that particular barrier for the applicant. It establishes no specific revised obligation.

The model presumes proper form, a single undertaking, a single amendment, one applicant and one confirmer. It excludes instructing parties, timing or withdrawal of party consent, conflicting evidence, validity of an alternative procedure, the contents of the amended terms and subsequent amendments. The calendar days illustrate order only. The three legal questions are whether the undertaking changed, which of two parties paragraph 4 protects, and which acceptance route applied.

## Three competing representations

**Facts and declarative rules.** [The ordinary rulebook](../../experiments/semantics/amendment.ruleset) gets prior authorization, valid receipt and each consent as findings. It derives the amendment, support and individual protection. It needs no send event, messages in transit, scheduler or strategy. We supply complete observations. Waiting and in transit intentionally have identical inputs here.

**Whole histories.** [The log model](../../experiments/semantics/Amendment.lean) starts at issuance. Without prior authorization the criterion is existence of a send followed by a delivery opportunity. An opportunity with nothing sent has no effect. Duplicate sends and deliveries do not create another amendment. These are experimental protocol assumptions. Whether the issuer actually received notice is a factual input to the legal rule.

**Incremental state.** The machine keeps a phase and two consent bits. The four phases are unsent, in transit, received, or effective by prior authorization. The prior phase absorbs all later actions. Theorem `Amendment.agrees` proves by induction that the phase from replaying the transition function equals the phase computed from the whole log for every finite script, under the transport assumptions. The proof does not use sample bounds. The 16-state cross-check against Law is executable testing at a snapshot. It is separate from that theorem.

## How much state is needed?

Fix the public outputs and the allowed future inputs. Merge two starting states exactly when no finite future script can distinguish the public reports. Inputs have no separately visible acknowledgments. The experiment uses [Law.Continuations](../../Law/Continuations.lean), including its simulation check and `Certificate.exact`. The [explorer generator](../../experiments/semantics/explorer.py) independently reconstructs the partitions by refining public-report classes with the classes reached by each input.

| Public query | Distinct answers now | Future classes with transport | Future classes at intake |
|---|---:|---:|---:|
| Has it been amended? | 2 | 3 | 2 |
| Also identify protected parties | 5 | 12 | 8 |
| Also distinguish §8(2) from §8(3) | 9 | 16 | 12 |

**Why 5 becomes 12.** Today, eight pending configurations all show the same answer. The two effective phases give four different protection patterns, one for each pair of consent bits. Tomorrow, a delivery opportunity can separate unsent from in transit. Sending and then delivering can expose every pending consent pattern. Retain four unsent, four in transit and four effective classes. Asking for the legal basis also splits the four effective classes into eight.

**Why 12 becomes 8.** Move the boundary. An intake service now receives a certification of actual receipt, even when the service has no dispatch record of its own. It need not distinguish the two pending phases. Four pending consent patterns and four effective classes remain. The input called delivery now means something different. The two machines have the same reports at each starting configuration, but represent different environments. The same legal provisions were used in both.

The counts concern these deterministic interfaces and these particular observations. They are neither a general lower bound for Article 8 nor a count of fields that legislation should declare. An auditor asking for a copy of the message, an adjudicator weighing evidence of service, or a beneficiary choosing an optimal communication strategy would require different experiments.

## Which model won?

For the retrospective questions, the declarative rules suffice given the stipulated observations. A log and a machine both work for the chosen protocol. The full log retains more detail for unanticipated audit queries. The checked quotient gives an exact replacement for a fixed menu of future observations. The intake comparison shows that a question about legal semantics can depend on an unstated choice about who models the world outside the law.
