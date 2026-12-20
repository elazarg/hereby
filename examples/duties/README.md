# Can one act satisfy all the duties?

Two laws can each leave a manufacturer a way to comply, yet require different acts. A finder can have express permission to deliver an item to the police while facing a competing demand. A clerk can have a compliant filing in every record and still need information to choose it.

All three examples use [duty.compatibility@1](../../library/compatibility.law). The original books are unchanged. Run the commands from the repository root after `lake build law`.

## One decision, two questions for the author

1. **Which duties apply?** Give each one an identity `d` and answer `required(d)`. Multiple grounds can trigger the same duty. Separate duties can call for exactly the same conduct.
2. **What would count?** Name a set of alternative actions. For each duty and action, answer `conforms(d,a)`. Test the same candidate against every duty. A candidate can describe a bundle or a whole plan.

For each admissible record, start with all candidates. Each applicable duty keeps only those that conform. The intersection is the set of jointly compliant acts.

| Query | Meaning in one record |
| --- | --- |
| `why joint.excluded(a)` | Which applicable duties would this act leave unmet? Each duty has a separate witness. |
| `ask joint.compliant(a)` | Does the act pass all applicable tests? With no applicable duty, every candidate passes. |
| `why joint.compatible()` | Is there at least one such act? Show each candidate that works. |
| `ask joint.impossible(d)` | Does this duty apply while even on its own it has no satisfying act? |

If compatibility fails and no individual duty is impossible, the difficulty arises from the combination. Three duties accepting respectively {A, B}, {B, C} and {A, C} pass every pairwise check and fail together.

This interpretation assumes a common decision and fixes which duties apply before choosing. A rule triggered by the act itself needs a model of the consequences of each alternative. Costs, legal priority, permission, sanctions and what the actor can know require separate questions. An incomplete action roster can manufacture an apparent impossibility.

## A warning label under two laws

The [original book](../../cases/us-preemption/rules.law) defines the state and federal tests for one manufacturer, label and choice of `keep` or `strengthen`. The [interpretation](warnings.law) binds the two tests to different duties. It adds a switch for the applicability of each standard. The [record](manufacturer.law) leaves both the maker's status and the brand label open.

```sh
law=.lake/build/bin/law
d=examples/duties
w="$d/warnings.parts"
"$law" why "$w" 'joint.excluded(keep)'
"$law" why "$w" 'joint.compatible()'
"$law" ask "$w" 'independent()'
```

| Manufacturer | Brand label | Common act in this record | One act across both labels |
| --- | --- | --- | --- |
| Brand | Either | Strengthen | Strengthen |
| Generic | Weaker | None | None |
| Generic | Stronger | Strengthen | None |

Keeping the warning always fails the state test. It also fails the federal test for a generic maker facing the stronger label. The original `conflict()` is the negation of `joint.compatible()`. The original `preempted()` is the negation of `independent()`, which chooses one act before varying the brand label and holds maker status fixed.

### Two different edits

```sh
"$law" ask "$w" 'joint.compatible()' --without 'Apply the state duty'
"$law" ask "$w" 'joint.compatible()' --without 'State law Adequate warning'
"$law" ask "$w" 'joint.impossible(state)' --without 'State law Adequate warning'
```

The first answer is `always`. With the state requirement withdrawn, matching the brand works for a generic maker. The second is `never`. The state duty still applies and its only recognized way of complying has been deleted. The third answer is `always`, identifying that individual failure. The switches express alternative edits to this model. Their legal authority is outside the example.

Try `"$law" ask "$w" 'independent()' --without 'Apply the state duty'`. The answer is still `¬?copy`. For the generic maker, removing the state duty restores a choice in every record. Matching a weaker label requires keeping the warning and matching a stronger one requires strengthening it. No fixed choice works across both.

## One watch and two demands

The [source model](../../cases/il-lost/REVIEW.md) identifies two delivery duties. It leaves their coordination open. For this [stress test](handover.law) suppose the original finder must respond to both immediately, can hand the item to at most one recipient and has no priority rule. The three candidates are delivery to the police, delivery to the occupier and retention. A sequence of transfers would require a different model.

```sh
h="$d/handover.parts"
"$law" ask "$h" 'may_hand_to_authority(לוי,שעון,IsraelPolice)'
"$law" ask "$h" 'joint.compliant(שעון,give_to_police)'
"$law" why "$h" 'joint.excluded(שעון,retain)'
"$law" ask "$h" 'joint.compatible(שעון)'
```

Levi found the watch on Reuven’s premises. The [premises tests](../../cases/il-lost/premises.law) check whether Reuven demanded that watch from Levi. The example has one possible occupier per item, so it can group the resulting duties by recipient type. A menu for two competing occupiers would need to distinguish the individual recipients.

Levi reported the watch to the police, so permission to deliver it to that institution holds throughout. Delivering it to the police passes both tests only when the occupier has made no demand. Retention fails on either demand. There is no common move exactly when both demand the watch. **This result depends on the assumed timing and menu.** It establishes no contradiction in the source text.

The [manifest](handover.parts) uses `within item:Item varying required`. Each item has its own demands. All items share the table of which move would satisfy which demand. The [record](demands.law) also contains a police demand for the key and an occupier demand for the wallet. Both are satisfiable. Joining them without the item would create a false conflict. For planning, fix the item before passing a relation to `plan`. Otherwise the planner may choose the item too.

## What can Jo do, and what did Jo do?

In [filing](filing.parts), each holder identifies one requirement. Jo must include a claim if outstanding and omit it if released. Exactly one holder released. A bundle specifies the treatment of **both** claims.

```sh
f="$d/filing.parts"
"$law" ask "$f" 'joint.compatible()'
"$law" why "$f" 'joint.excluded(both)'
"$law" ask "$f" 'affordable(1)'
"$law" ask "$f" 'affordable(2)'
"$law" plan "$f" joint.compliant
"$law" plan "$f" joint.compliant visible
"$law" ask "$f" 'review.unmet(Cy)'
```

* **Compatibility.** Every record admits a compliant bundle. Sending both always fails, and the identity of the affected holder depends on the release.
* **Resources.** Posting one letter and waiting cost two units. With one unit available no compliant filing is affordable.
* **Information.** Without a report Jo cannot select the right bundle. Seeing Cy's release lets Jo file for Di, and conversely.
* **Performance.** The [record](submission.law) admits all four submissions, including defective ones. The [assessment](filing.law) applies the very same conduct test to the submitted bundle. [duty.performance@1](../../library/performance.law) then checks the applicable duty to each holder. This particular book defines a matching breach. A general inference from nonperformance to liability would require another rule.

## How to challenge the mapping

```sh
"$law" concepts "$w" "$h" "$f"
for name in warnings handover filing; do
  "$law" verify "$d/$name.parts"
  "$law" verify "$d/$name.parts" "$d/$name.contract"
done
```

The [library contract](../../library/compatibility.contract) checks the intersection given the supplied inputs. Each client has a second contract. [Warnings](warnings.contract) checks the original questions **and** the source of each test. [Handover](handover.contract) checks the alternatives directly against the triggering facts. [Filing](filing.contract) compares candidate actions and actual performance with the original book.

`lake test` deliberately swaps the state and federal tests. The sets of compliant acts, the conflict question and independent compliance all survive. The two attribution checks fail. It also checks every one of the 4,096 tables for three duty switches and nine conduct entries against set intersection, including the duty witnesses for each excluded act.
