# Which normative systems arise from standards?

The [account of conduct](README.md#conduct-now) asks which distinctions must be kept to determine conduct now and after later events. Here we ask which standards and institutions can generate those distinctions. These are different identification problems.

## Normative systems generated from force

Fix situations $S$, possible standards $N$, acts $X_a$ for each actor $a$, and possible edges $s\xrightarrow e t$ with $t\in U(s,e)$. For each standard $n$ specify the acts $P_n(s,a)\subseteq X_a$ that satisfy it, using $X_a$ when it is silent. A group can act by profiles $X_G=\prod_{a\in G}X_a$.

A **kind** in this family is a triple $(\mathcal F,\gamma,\rho)$. Fix the factual inputs $d(s)$ and $b(s,e,t)$ that each rule may inspect. They may include standard contents, observations, jurisdiction or event labels. Specify these and the rules before varying candidate systems.

- $\mathcal F$ restricts the possible force maps $V:S\to 2^N$, for example by their origins, practice, or consequences.
- $\gamma(d(s),V(s))$ supplies, for each actor, a preorder $R(s,a)$ on acts and guidance $C(s,a,\mathcal X)\subseteq \mathcal X$ on every menu $\mathcal X\subseteq X_a$.
- $\rho(b(s,e,t),V(s))\in\lbrace0,1\rbrace$ says whether an occurrence counts. It can inspect the incoming force and stated facts of the occurrence. It has no access to the proposed successor force.

A **system of this kind** is a $V\in\mathcal F$ satisfying inertia. Write $T(s,e)$ for the successors with gate $\rho=1$. Require

$$
\Delta_V(s,e)=\lbrace t\in U(s,e)\mid V(t)\ne V(s)\rbrace
\ \subseteq\ T(s,e)\ \subseteq\ U(s,e).
$$

Recognition permits change. A further condition on force can prescribe the actual update. With fixed rules, projection to $V$ and reconstruction of $(V,R,C,T)$ are inverse. There may be zero, one or many admissible $V$.

## From force to guidance

Suppress $s,a$. Put $F=V(s)$ and $W_F(x)=\lbrace n\in F\mid x\notin P_n\rbrace$. A common value rule and two guidance rules are

```math
\begin{aligned}
xR^F y &\iff W_F(x)\subseteq W_F(y),\\
C^{N_{\rm req}}_F(\mathcal X)&=\lbrace x\in \mathcal X\mid W_F(x)\cap N_{\rm req}=\varnothing\rbrace,\\
C^*_F(\mathcal X)&=\lbrace x\in \mathcal X\mid \nexists y\in \mathcal X,\ W_F(y)\subsetneq W_F(x)\rbrace.
\end{aligned}
```

$N_{\rm req}\subseteq N$ is the mandatory stock. Write $C^0$ for full compliance ($N_{\rm req}=N$) as in the [value note](violations.md). A purely aspirational standard can make an act better while both acts remain permissible. **Full compliance and minimal violation agree wherever compliance is possible.** Every preorder has a violation representation with free standards. With a fixed stock one can [select standards realizing a proposed order iff the upper standards separate every failed comparison](violations.md#a-fixed-stock-of-standards).

## What can determine force?

Use the same definition for any input view $u:X\to I$ and output space $Y$.

$$
\mathrm{Dep}_Y(u)=\lbrace f\circ u\mid f:u[X]\to Y\rbrace .
$$

By the [dependence test](constructions.md#1-dependence-on-a-view), this is constancy on the classes of $E_u$, equality of inputs. For force take $X=S$, $Y=2^N$ and omit $Y$. Sources are the facts the theory may consult. They can differ from what an individual knows.

**Inclusion.** With at least two possible outputs, $\mathrm{Dep}_Y(u)\subseteq\mathrm{Dep}_Y(v)$ iff $u$ factors through $v$. One direction is composition. Otherwise distinguish two different $u$ values inside one $v$ class by assigning different outputs. For force this assumes $N\ne\varnothing$.

**Combination.** Requiring dependence on $u$ alone and also on $v$ alone forces equality along every chain of $E_u\cup E_v$. Conversely constancy on these components suffices. Allowing the pair $(u,v)$ requires equality only on $E_u\cap E_v$. For two bits with all four combinations possible, the first condition forces a constant and the second admits every map.

**Sensitivity** beyond a baseline $v$ means $v(s)=v(t)$ but $V(s)\ne V(t)$ for some pair. A constant code belongs to every dependence class and passes no sensitivity test. The test needs a frame with the relevant variations.

### Sources and moral limits

Fix social facts $u$, a moral system $m$ and, for each source value $i$, a test $j_i$ such as restriction to a designated set of standards. Set $w(s)=(u(s),j_{u(s)}(V_m(s)))$.

| Hypothesis | Class of legal force maps |
|---|---|
| Social sources suffice | $\mathrm{Dep}(u)$ |
| Sources select admissible moral tests | $\mathrm{Dep}(w)$ |
| Legal force is morally bounded | $V_\ell(s)\subseteq V_m(s)$ everywhere |

The first specializes the second, strictly for nonempty $N$ iff the selected test varies within some source class. The third constrains outputs. It excludes even the constant full stock whenever moral force is incomplete. On two situations with equal sources and different moral force, constant full force satisfies source dependence but violates the bound. Copying moral force satisfies the bound but violates source dependence.

Combined with source dependence, the bound gives the greatest possible legal force

$$
V_{\max}(s)=\bigcap_{t:\ u(t)=u(s)} V_m(t).
$$

Every candidate must lie in this intersection and the intersection itself depends only on $u$. Additional mandatory inclusions $L(s)$ are compatible iff $L(s)\subseteq V_{\max}(s)$ everywhere. With fixed recognition, intersect over the components generated by equal sources and unrecognized edges instead. See the [projection table](expressiveness.md#what-survives-projection) for the effect of hiding morality.

## How much history is needed?

Keep two questions separate. **Sources** specify what a rule can consult at a step. **Memory** specifies what it can carry forward. The same event can supply an input to a moral or legal rule. Either rule may remember its effect.

Work on a forest of finite histories. Fix present facts $u(s)$ and, for an occurrence $\alpha=(s,e,t)$, input $b(\alpha)=(u(t),\lambda(\alpha))$. The extra data $\lambda$ can include the event label, jurisdiction or a transmission relation. Fix these data independently of the force to be explained. Write $h(s)$ for the root's $u$ followed by the sequence of $b$ inputs on the path to $s$.

| Class | Restriction on $V$ |
|---|---|
| Present facts suffice | $V(s)=f(u(s))$ at every state, including roots |
| Force suffices as memory | $V(r)=\iota(u(r))$ at roots and $V(t)=\Phi(b(\alpha),V(s))$ on each edge |
| Input history suffices | $V(s)=\psi(h(s))$ |

Each row requires a single choice of its functions across the forest. Prescribing specific functions further narrows the class. Ignore other restrictions here, or take every edge to be recognized.

**Exact transition test.** The middle row holds iff equally observed roots have equal force and, for every two edges,

$$
b(\alpha)=b(\alpha'),\quad V(s)=V(s')\quad\Longrightarrow\quad V(t)=V(t').
$$

Apply the dependence test to the roots and to the map from occurrences to successor force. This determines $\Phi$ on realized inputs. An injective event description makes the edge test vacuous. When testing a single law of change across several candidate systems, compare their edges together.

**Hierarchy.** The first row implies the second by using the same $f$ at the root and on the target facts inside $b$. The second implies the third by induction on history length. If $b$ carries more than $u(t)$, ignoring incoming force alone need not give the first row. Including the entire past in $u$ would hide the memory in the inputs.

Both inclusions can be strict. Take a chain of three dates with constant $u$, identical edge inputs and one standard. The three classes allow respectively 2, 6 and 8 sequences of force bits. The sequence $010$ is a toggle. The sequences $001$ and $110$ alone require different results from identical one-step inputs. History distinguishes the dates by length.

On a graph with merging paths the local test still applies. For prescribed rules generated from roots also check [path agreement](law.md#generation-on-histories). Predicting an event's effect does not in itself predict [whether the event is available](interfaces.md#is-the-update-enough-to-predict-the-process).

## Three kinds on the same frame

These are three specifications within the same family. Each fixes the initial force and the update once its parameters are chosen. On realized edges inertia requires $\Phi(b,F)=F$ whenever $\rho(b,F)=0$. An equivalent total rule first checks the gate, keeps $F$ on rejection and uses the specified update on acceptance. Use $R^F$ to rank acts throughout.

| Example | Root | Next stock on an edge $s\xrightarrow e t$ | Guidance |
|---|---|---|---|
| Equal concern | $f(L(r))$ | $f(L(t))$ | $C^{N_{\rm req}}$ |
| Coordination convention | $P(r)\cap J(r)$ | $P(t)\cap J(t)$ | $C^0$ |
| [Generated institutional law](law.md#generation-on-histories) | Founding stock | $H_e[F]$ if authorized, $F$ otherwise | $C^*$ |

In the first two rows take $u=L$ or $u=(P,J)$ respectively. Recognize changes of $u$, including its previous value in $\lambda$ for that test. The stock is always determined by the target facts. A change of input can count even when the same stock wins.

**Moral code.** For a finite nonempty candidate family $\mathcal B\subseteq 2^N$ and finite nonempty affected population $G$, take $V_m(s)=f(L(s))$ with

$$
f(L)\in\arg\min_{F\in\mathcal B}\sum_{a\in G} L_a(F).
$$

Choose consistently on equal tables, including ties. This is [equal-weight rule evaluation](ethics.md#rules-and-courses-of-conduct). A fixed code $F_0$ uses the constant selector without the minimization requirement. In this family a change of acceptance or enactment alone cannot change force **holding losses fixed**. If practice affects the losses it can matter indirectly. Other moral theories can specify different inputs.

**Convention.** For each standard fix a group $G$, profile $z_n$ and joint requirement $P_n(s,G)=\lbrace z_n\rbrace$. Let $P$ collect those with observed profile $z_G(s)=z_n$. Use the practice, payoffs and information cells to compute $J$, the standards for which it is [common knowledge](belief.md#what-the-group-knows) that $z_n$ is practiced and that it and some alternative are [strict equilibria](comparison.md#the-strict-equilibrium-test). Put $V_c=P\cap J$. Here $J\subseteq P$ because knowledge implies truth. Using [observed approval or legal acceptance](practice.md#practice-and-attitude-as-one-construction) for $J$ instead can make both tests essential. The effective input in either specification is $(P,J)$.

**Institutional law.** Fix a common founding stock, or distinguish different bases by a root input. Supply the event's alternative grants, transmission relation $H_e$ and jurisdiction facts in $\lambda$. Authorization is the [grant test](law.md#a-public-institution) on these facts and incoming $F$. The sequence of authorized transmissions is an output of this recursion. Given the initial basis, retaining only those transmissions suffices to replay the result because every skipped step preserves force. The bare institutional test $\mathsf{Inst}$ does not require a deterministic update. The [generated subclass](law.md#generation-on-histories) does.

**A moral power with memory.** Start without a directed duty $p$. A [promise by the obligor and release by the holder](institutions.md#exact-updates) respectively set and clear $p$. Let other events leave it unchanged. Recognize the two acts, rank by violations and require full compliance. With present facts constant, a neutral event after a promise leaves $p$ in force, while that same event after release leaves it absent. The identical equations describe a stipulated legal undertaking. Conversely [customary law](law.md#two-tests-for-legal-custom) can depend on present observations alone.

**Separation.** A public switch between strict equilibria at fixed losses can change conventional force alone. A new unique loss minimizer at fixed practice and coordination gives the reverse. A grant can make the same event effective in one history and ineffective in another. These examples distinguish the specified rules. None assigns a unique memory requirement to morality, convention or law.

## Results about legal origins

- [Independent transmission](force.md#fixed-stocks-and-additivity) is additive. With a freely chosen basis and hidden standards it can reproduce any [finite-memory record](force.md#what-survives-a-hidden-stock) in the all-authorized experiment. Varying the founding grants under [one common rule](force.md#can-different-founding-grants-act-jointly) makes additivity testable again.
- [Authorization](law.md#generation-on-histories) from a fixed initial basis on a tree of histories determines one candidate. With merging histories the equations can be inconsistent even with only initial seeds.
- [Moral impact](law.md#law-and-morality-as-a-pair) on a tree, after hiding an unrestricted moral system, is exactly a pedigree test. The relevant duties start absent and can be added only by designated institutional events. Fixing a particular moral kind can strengthen the test.
- Applying impact to **every** standard is incompatible with the public institution above. The empty initial force gives nobody power to introduce the first grant. Restricting impact to duties leaves room for founding powers.

## One frame, four observations

The four observations $(V,R,C,T)$ also make sense with only their types and inertia imposed. Use $k=\ell,m,c,\ldots$ to index legal, moral and conventional standpoints. At fixed $V$, recognition can then vary on unchanged edges. A [preference given knowledge](models.md#information-restriction) can itself be the code.

**When is reduction to force exact?** For a class on fixed inputs, rules $\gamma,\rho$ as above exist iff across all its systems and situations identical pairs $(d,F)$ give identical conduct outputs and identical pairs $(b,F)$ give identical recognition bits. Necessity is substitution. Conversely define each rule by any representative on realized inputs and arbitrarily elsewhere. Take $\mathcal F$ to be the observed force maps. Inertia is inherited. Two different rankings at identical inputs refute the reduction. Allowing a fresh arbitrary rule for each system would erase this test.

**Ruling and evidence.** An [item of evidence](adjudication.md#what-is-proved) is a potential input to a decision view about an issue. Admission changes the record, possibly without changing what follows. A [ruling](institutions.md#finality-and-fallibility) is an act announcing an answer. Guidance tests warrant. Actual settlement requires that all recognized results of an effective ruling put that answer alone in force for the issue. A model can take the view as given without specifying how anyone perceived, believed or remembered its contents.

## What is a theory?

Specify a space $M$ of models and a class $H\subseteq M$ satisfying the proposed restrictions. On fixed data, specialization is inclusion, combination is intersection and compatibility is nonempty intersection. Across descriptions, first say what is shared.

Given theories $H_i\subseteq M_i$ and observations $p_i:M_i\to Z$, their combination over $Z$ is

$$
H_1\times_Z H_2=\lbrace(m_1,m_2)\in H_1\times H_2\mid p_1(m_1)=p_2(m_2)\rbrace.
$$

- Compatibility amounts to $p_1(H_1)\cap p_2(H_2)\ne\varnothing$. To allow several translations, include the chosen translation as a witness in the model. To fix context, include it in $Z$ or fix it on both sides.
- Equality of the images means agreement about $Z$. An isomorphism requires mutually inverse translations preserving the specified structure. For instance [duty and claim](roles.md) are converses. [Maximal choices](violations.md) need not determine the ranking that generated them.
- Combine before hiding shared data. Each office may have a qualified candidate, while [independent staffing](implementation.md#can-the-roles-be-combined) is impossible. Forgetting identities first would lose the conflict. Matching several descriptions at once amounts to imposing all their equalities on a tuple. The order of imposing them is immaterial.

**Example.** Let $H_1$ be the policies a plan permits and $H_2$ the policies exhibited by exemplary characters. At one information state $j$, take $p_1=p_2$ to be evaluation at $j$. Then compatibility just requires one available act in common there. Even if this works separately at every $j$, the [sets of policies can be disjoint](plans.md#exact-reduction-to-local-guidance). Matching on the identity of the policy requires a single witness that works everywhere. The [dependence test](constructions.md#1-dependence-on-a-view) tells when projection loses a specified distinction.

## Shared notation

These are the quantities passed between [normative systems](README.md) and [cases](bridge.md). A claim identifier is kept fixed when comparing support, adjudication and performance. Equal terms do not identify two claims. Suppress $k$ only when the system being evaluated is clear.

| Symbols | Meaning |
|---|---|
| $s,t\in S$, $e\in E$, $t\in U(s,e)$ | Situations, event and possible successor |
| $a\in A$, $x\in\mathcal X\subseteq X_a$ | Actor, act, menu and universe of acts |
| $k\in\mathcal K$, $V_k,R_k,C_k,T_k$ | System, force, value, guidance and recognition |
| $n\in N$, $L$ | Identified standard and a founding basis, a set of standards or initial situation–standard pairs |
| $(r,k)\in\Gamma\subseteq\mathcal R\times\mathcal K$ | [Reading and system](readings.md#interpretation-across-documents-and-systems) that can hold together |
| $B\in\mathcal B(s,r)\subseteq 2^I$ | One admitted record of identified items, among the possible records |
| $\omega=(s,r,B)$, $v_a(\omega)$ | Case scenario at fixed $k$ and the actor's view of it |
| $H_q(B),P_q(B),S_q(B),D_q(B)$ | [Active grounds, raw signs, selected signs, warranted findings](support.md) for issue $q$ |
| $c\in D\subseteq N$, $F(u)=V_k(u)\cap D$, $\widehat F(B)$ | Claim token, live claims in situation $u$, claims with positive support |
| $J$, $M\subseteq J\times F(u)$, $Z(M)$ | [Delivery units, actual credit, satisfied claims](performance.md) |
| $Y_\omega$ | Joint answers at one scenario, preserving dependencies across questions |

When the scenario space serves as the situation space, a fact map can be $\omega\mapsto w(s)$. A view can reveal only part of $B$ and need not reveal $r$. A single reading can interpret several instruments. An individual can act personally, occupy an office for another party and receive evidence as an observer. [Role assignments](participation.md) specify which identities agree.

Other letters in individual proofs are local. In particular a bare pair of sets in a statement about arbitrary relations carries no interpretation as a record or a stock. For a relation $K:X\rightrightarrows Y$ write $K(x)\subseteq Y$ for the possible results. An empty set means no result.

## Reading map

The core comparisons use [standards and rankings](violations.md), [choices on menus](models.md), [practice and acceptance](practice.md), [coordination](comparison.md), [institutional change](institutions.md), [legal origins](law.md) and [adjudication](adjudication.md). The [construction index](constructions.md) lists the shared results. The [projection table](expressiveness.md#what-survives-projection) applies to arbitrary projections. The [order-theoretic appendix](information.md) treats a restricted fragment.

### Optional models

Follow a row when the proposed explanation needs its extra data. No row is a prerequisite for the definition of a normative system.

| Question | Extra model |
|---|---|
| What gets from an event to an observer, a witness to a judge, or a past self to a future self? | [Communication and side information](communication.md) |
| What is known, believed, pooled or public? | [Belief, revision and common knowledge](belief.md) |
| Can a person use the information in time? | [Memory, retrieval and decision capacity](capacity.md) |
| Which facts can be investigated, which risks anticipated? | [Inquiry and foresight](inquiry.md) |
| What justifies or motivates obedience? | [Grounds, commands, authority and obligation](authority.md) |
| What does a moral theory evaluate? | [Welfare, duties, objections and character](ethics.md) · [plans and rule governance](plans.md) |
| Who holds a right or acts for whom? | [Persons and offices](roles.md) · [overlap and disqualification](participation.md) · [collective decisions](organizations.md) |
| What does a document accomplish? | [Meaning, execution, evidence, registration and control](documents.md) |
| How does an institution actually perform? | [Functions, errors and repair](implementation.md) · [causes and social reproduction](causes.md) |

The [research trail](sources.md) and links within the notes identify the motivations. Each proof concerns the mathematical assumptions given here.
