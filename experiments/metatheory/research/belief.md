# Belief, knowledge and publicity

Take $S$ to be possible histories at a given stage, including which messages were sent and received. A proposition $P\subseteq S$ can concern a past event, a present obligation, or another person's beliefs. For an issue $q$ about facts $w$ take $P=w^{-1}(q)$.

## What does a view establish?

For person $p$ let $E_p(s)=\lbrace t\mid u_p(t)=u_p(s)\rbrace$ be the possibilities compatible with their [available information](adjudication.md#when-the-judge-saw-the-event). Choose nonempty subjective possibilities $B_p(s)\subseteq S$. For any relation $R$ write

$$
[R]P=\lbrace s\mid R(s)\subseteq P\rbrace.
$$

In a partition model $[E_p]P$ means the information settles $P$ in the affirmative. It implies truth because $s\in E_p(s)$. It makes no claim about a person's ability to [retrieve or use](capacity.md) the information. $[B_p]P$ means belief in $P$. For a belief state determined by the view require $B_p(s)$ constant at equal views.

- Knowledge implies belief for **every** proposition iff $B_p(s)\subseteq E_p(s)$ everywhere. Test with $P=E_p(s)$ for necessity.
- Belief implies truth for every proposition iff $s\in B_p(s)$ everywhere. Test with $P=B_p(s)$. Together with the first condition and view dependence this forces $B_p=E_p$. Indeed every $t$ in the cell belongs to $B_p(t)=B_p(s)$.

Thus mistaken belief and incomplete use of available information call for different relaxations. These are [possible-world models](https://plato.stanford.edu/entries/logic-epistemic/). A restricted repertoire of questions can model failure even to consider an issue.

## When does restricting the file change knowledge?

There are two ways to restrict attention to $F\subseteq S$. We can inspect answers already given at points of $F$, or recompute the answers with only $F$ possible. For a view class $I$ meeting $F$ and acceptable acts $L(s)$ the safe acts in these two readings are

$$
\bigcap_{s\in I}L(s)
\quad\text{and}\quad
\bigcap_{s\in I\cap F}L(s).
$$

**Fixed task.** These agree iff for every act ruled out somewhere in $I$, some retained situation in that class still rules it out. This follows by taking complements. For agreement on every nonempty restriction, $L$ must be constant on the class. Take each singleton restriction for necessity.

**All propositions.** Knowledge of all propositions at retained points survives recomputation iff $F$ is a union of view classes. This keeps each retained person's possibilities intact. Conversely after recomputation $F$ itself is certain. If an original class straddled the boundary, this was false at its retained points. For a group require the condition for each member. It then suffices for nested questions by induction, restricting each factual proposition to $F$.

For example, keep only histories where a clerk checks a signature. A clerk remembering the check can satisfy the condition. An auditor who saw only an identical receipt after either choice can now appear to know the clerk checked. To study an unannounced policy, evaluate the auditor's knowledge before filtering histories by the clerk's choice. A public announcement can instead justify recomputation. This is the distinction between the [trace calculation](interfaces.md#when-do-complete-histories-suffice) with a fixed terminal observation and a change in that observation.

## Degrees and revision

In a finite model let $\mu$ be a person's distribution on histories. Taking $B$ to be its positive support makes belief above equivalent to probability one. Threshold belief $\mu(P)\ge\tau$ with $0<\tau<1$ can behave differently. At $\tau=3/4$, two events each missing a different one of four equiprobable histories pass, while their intersection fails. No single possibility set gives these judgments on every proposition, since containment is preserved under intersection.

For a report $y$ with assessed likelihood $L(y\mid s)$, [conditioning](https://plato.stanford.edu/entries/bayes-theorem/) gives

$$
\mu_y(s)=\frac{\mu(s)L(y\mid s)}{\sum_t\mu(t)L(y\mid t)}
$$

when the denominator is positive. The likelihood concerns receipt of the report. Treating it as proof of its content requires ruling out receipt when the content is false. A report expected equally in every state leaves belief unchanged. An impossible report leaves this rule undefined. One [revision](https://plato.stanford.edu/entries/logic-belief-revision/) alternative fixes a plausibility preorder on all histories and takes the most plausible among those compatible with the new observation, allowing previously discarded histories to return.

## What the group knows

Fix a finite nonempty group $G$. Let $E=\bigcup_{p\in G}E_p$. Three conditions at $s$ ask whether $P$ contains the following sets.

| Reading | Possibilities to check |
|---|---|
| Distributed knowledge, pooling everyone's information | $\bigcap_{p\in G}E_p(s)$ |
| Everyone individually knows | $E(s)$ |
| Common knowledge | $E^*(s)$, the component under finite chains of individual indistinguishability |

Thus common knowledge implies individual knowledge throughout the group, which implies distributed knowledge. Two people each seeing one of two bits can jointly determine parity when neither knows it. For the other separation take states $0,1,2$, with the first person grouping $0,1$ and the second grouping $1,2$, all other cells singletons. At $0$ everyone knows $\lbrace0,1\rbrace$, but the chain through $1$ reaches $2$.

**Publicity criterion.** The largest [common knowledge](https://plato.stanford.edu/entries/common-knowledge/) event inside $P$ is the union of entire components contained in $P$. A common signal recoverable by each person must be constant along every edge and hence on each component. Conversely each person can recover the component from their own cell. This is the [closure construction](constructions.md#3-generation-from-a-basis) on histories. For common belief at all positive depths use paths of positive length through $\bigcup_p B_p$. Including the zero-length path would also demand truth.

An [ideal public announcement](https://plato.stanford.edu/entries/dynamic-epistemic/) of a stable fact restricts the model to histories satisfying it, making it common knowledge. Private delivery to everyone in the actual history need not. In the three-state example let $\lbrace0,1\rbrace$ mean a notice was issued. The first person receives it at $0,1$, the second only at $0$. At $0$ both received it, but the first cannot rule out the second's ignorance. To make delivery itself public one needs the corresponding condition on the histories of delivery. [Institutional notice](documents.md) can have effects without either condition.
