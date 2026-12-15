# What survives combining, amending or replacing a rule?

## Revisit the first projects at the level of actual definitions

These are specific checked-in fragments, even where their repositories contain several different approaches. See the [original survey](../SURVEY.md) for scope.

| Artifact inspected | What the fragment keeps | Test to apply to a proposed Law model |
|---|---|---|
| [US kernel, Norm and Coverage](https://github.com/lexifina/lean-us-law/blob/07d1dc154aefdea4e156a0fdb794ed8ac71d43cc/UsLaw/Kernel/Norm.lean#L17-L63) | A rule category, text fields, references, and coverage over indexed items | Keep every citation fixed and reverse the duty. Which observations change? Coverage can remain identical. |
| [German court fee computation](https://github.com/Sy-D/lean-german-law/blob/6c7212ce2852ee532f9b8ea44a1acbccd8e6ab03/lean/GermanLaw/GKG/Section34AndAnlage2.lean#L134-L160) | Monotonicity plus the value at each endpoint can establish an entire constant interval | Can a user prove agreement at every integer input without generating histories? An extensional function is a strong candidate here. |
| [Israeli pension comparison](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/IlLaw/PensionClaims.lean#L8-L18) | One household and the same parameters flow into all three computations | Can we compare proposals without silently choosing a different reading for each? |
| [Flecart's unresolved conflicts](https://github.com/Flecart/deontic/blob/6172fd69245faf1f40370bcf06fafcbb0969f49a/Deontic/Conflict.lean#L7-L38) | Applicable rules on opposite sides can block each other, scoped by bearer | Would an audit looking only at derived obligations detect this? It can miss both blocked sides. [Our audit](../../Law/Audit.lean) deliberately uses a different criterion. |
| [Catala](https://arxiv.org/abs/2103.03198) | Statutory computations with defaults and an account of compilation | Can we explain two exceptions applying at once, and test a compiler independently of the legal reading? |
| [L4, constitutive and regulative rules](https://l4-documentation.readthedocs.io/en/latest/docs/quickstart-why-use-L4.html) | Computable conditions and contractual performance over time | Can the same fact affect both a formula and an outstanding obligation without duplicating its meaning? |

The negative result for the US fragment is local to coverage. The German and Israeli examples show situations where useful proofs need no notion of an agent or strategy. A game model could encode them, but would need an account of why arbitrary sequencing and control choices do not affect the result.

## The problem with a set of answers per history

Suppose a legal reading fixes a response to every question. For the moment ignore discretion within a reading. A family of possible readings is a set of functions. A simpler interface returns a set of possible answers to each question. The conversion is easy.

```text
family       F ⊆ (X → Y)
point        R(x,y)  iff  some f ∈ F gives f(x) = y
reconstruct  F* = {g | for every x, R(x, g(x))}
```

Every original reading belongs to the reconstruction. The reconstruction has exactly the original pointwise answers. Yet it may contain combinations that no one reading permits. [Lean proofs](../../experiments/semantics/Distinguish.lean) give an exact condition for lossless reconstruction. The family has to allow *every* independent mixture of its answers. This is a condition on the family, even with complete knowledge of each separate answer.

Take the two columns for bills 380 and 381 in [the earlier pension experiment, §7](../FRAMEWORKS.md#7-which-disputes-actually-change-the-answer). In both modeled rows, 381 pays at least as much. Looking only at the possible payments for each proposal admits pairing 7,000.50 from one reading with 6,953 from the other. The apparent reversal is 47.50. The new proof uses those four model outputs as constants. It does not recalculate pensions or claim a real entitlement.

A relation remains a contender. It can be indexed by a **shared** reading, or return a whole response function, or evaluate several questions together. Each cure changes its interface. Keeping the full global theory inside a field called “interpretation” makes representability trivial and leaves open what the theory means. There can also be genuine case-specific discretion. Sharing every choice globally creates spurious dependencies. A model must say which choices travel together.

### How big is the loss in one tiny universe?

[Enumeration](../../experiments/semantics/compare.py) takes three labeled yes/no questions. There are eight possible answer vectors and 255 nonempty sets of vectors. Each family has equal weight for enumeration only.

| Stored answers | Distinct summaries | Families reconstructed exactly | Families admitting extra combinations |
|---|---:|---:|---:|
| Every single question | 27 | 27 | 228 |
| Every pair | 165 | 165 | 90 |
| All three together | 255 | 255 | 0 |

For example, the four vectors with an even number of yes answers allow all four assignments on each pair. All three yes is impossible. Pairwise reports cannot distinguish this family from the unrestricted one. This says nothing about the frequency of the issue in statutes.

The same idea appears in [variant-rel's marginal tables](https://github.com/elazarg/variant-rel/blob/c8ff782fd0575159e37c7f736dfbb7cfb5864edb/VariantRel/Marginal.lean#L23-L60). An optimal table for a choice of observations can still forget dependencies. Its exact normalization result takes a state set already described by such a table. [Clarkson and Schneider](https://www.cs.cornell.edu/fbs/publications/1813-9480.pdf) motivate a different but related move in verification, checking properties of collections of traces. Here a family of legal readings need not be temporal.

## Editing as an observation

Imagine three independently sufficient named sources for a license. A framework contains any subset. If we ask only whether a license exists, we distinguish two cases. If the client may repeal arbitrary subsets of the first one, two or three sources and ask again, the numbers of distinguishable cases become 3, 5 and 8. This follows by enumerating all allowed experiments in [compare.py](../../experiments/semantics/compare.py). Any unrepealable source masks all other grounds. With all sources editable we can isolate each one.

Three different research lines suggest tests.

- [Lifschitz, Pearce and Valverde](https://www.cs.utexas.edu/~vl/papers/ht.pdf) ask when logic programs remain equivalent after arbitrary additions. Their result concerns stable models. Our deletion test is an analogy. It does not establish strong equivalence for Law.
- [Green, Karvounarakis and Tannen](https://dl.icdst.org/pdfs/files/b763fd21b18878fd8ccc39ce43053a2a.pdf) distinguish combinations of supporting database facts. Try deleting one independent basis, then a fact shared by both proofs. A list of source names at the final step can miss that shared premise. Negation, defeat and procedural closure require extra semantics.
- [Governatori and Rotolo](https://deon2008.uni.lu/Governatori_Rotolo.pdf) study temporal modifications to legal systems. Removing a rule from the input file models a new computation. It does not specify whether to reopen yesterday's decision, preserve vested effects or apply a change retroactively.

A further rival treats the framework as a **contract** between a system and an environment. [Incer and colleagues](https://ces.eecs.umich.edu/papers/2022_SystemDesign.pdf) compare interfaces and contracts by admissible environments and implementations. A hypothetical law that guarantees review only on a timely application can be satisfied vacuously when an office accepts no applications. An independent access or progress requirement may be needed. See the [venue calculation](siblings.md).

## Separating a deadline from our evidence of it

A declaration changing at noon, a log uploaded at 14:00 and an adjudication tomorrow are different inputs. A monitor that sees a prefix can report a pending opportunity, a past deadline with incomplete coverage, or a closed deadline with established nonperformance. [Bauer, Leucker and Schallhart](https://christian.schallhart.net/publications/2011--tosem--runtime-verification-for-ltl-and-tltl.pdf) distinguish conclusive and inconclusive finite observations. Law also needs to distinguish *why* a result is open. The venue experiment deliberately separates the clock from the coverage watermark. It assumes continuous coverage from the start and no later correction. It cannot settle the effect of reopening a record.
