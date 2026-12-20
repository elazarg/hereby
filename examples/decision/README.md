# What changes when a tie can win?

A council and a trust both use [strict majority](../../library/decision/majority.lib). Consider replacing it with [at least half](../../library/decision/half.lib). The very same amendment lets a school motion pass and leaves a registrar with no permitted action.

Read the [combined report](REPORT.md) for the consequences and the records that show them. A second reader can [replay the comparisons and policies](impact/README.md) with Node alone after receiving the saved evidence.

Each client binds two predicates, who counts and who favours the proposal. [The new rule](../../library/decision/half.law) requires a nonempty electorate and compares twice the number of eligible supporters with its size. Its [contract](../../library/decision/half.contract) checks the result independently. At least one eligible voter must support the proposal and supporters must be at least as numerous as all other eligible voters. Both versions use the same English and Hebrew terms for passing.

The registrar sees a published list. Compare four rules for making an entry and a fifth arrangement that [allows referral](#can-the-registrar-choose-safely-without-knowing-every-option).

| What counts as approval? | What appears on the list? | Admitted records | Records with no permitted entry | Does the list suffice? |
| --- | --- | ---: | ---: | --- |
| [Strict majority](pair.parts) | Approved plans | 27 | 0 | Yes |
| [At least half](pair-half.parts) | Approved plans | 27 | 6 | No |
| [At least half, excluding split votes](#can-a-contract-pass-because-records-disappeared) | Approved plans | 21 | 0 | Yes |
| [Strict majority](#can-a-longer-list-leave-the-registrar-less-informed) | All plans with at least half | 27 | 0 | No |

Run from the repository root after `lake build`.

```sh
law=.lake/build/bin/law
d=examples/decision
"$law" concepts "$d/council.parts" "$d/pair.parts" "$d/council-half.parts" "$d/pair-half.parts"
python3 -B "$d/check.py"
```

## Change one line of the council manifest

Each comparison starts from [the original council](council.parts) with the [same ballots](ballots.law). Compare the entire output relation.

```sh
"$law" review "$d/council.parts" "$d/council-wording.parts" vote.passed
"$law" review "$d/council.parts" "$d/participants.parts" vote.passed
"$law" review "$d/council.parts" "$d/council-half.parts" vote.passed
```

| One change | Park | School | Empty electorate | Bridge |
| --- | --- | --- | --- | --- |
| Original | Fails | Fails | Fails | Passes |
| [Wording](wording.terms) | Fails | Fails | Fails | Passes |
| [Count only participants](participants.law) | Passes if Bo abstains | Fails | Fails | Passes |
| [Accept ties](council-half.parts) | Fails | Passes | Fails | Passes |

**Wording.** The electorate phrase changes in both languages. The replay publishes both editions, reads each back, and checks that the source, answers and grounds agree. Try `"$law" publish "$d/council-wording.parts" he @`.

**Local rule.** Ada votes for the park and Cy abstains. Bo either objects or abstains. Counting only valid ballots lets Ada carry the motion alone exactly when Bo abstains (`¬?objection`). The trust still supplies its own electorate from its panel records.

**Shared rule.** Excluding Bo's recused ballot leaves a one-to-one school vote. Accepting ties now carries the motion. An empty electorate still fails, even with an ineligible ballot in favour. The bridge passes two to one either way. Its direct ground changes from `vote.Strict majority` to `vote.At least half`.

## Check the same amendment at the trust

[Ada and Bo](pair.law) sit on both panels. Each trustee may sign at most one plan. Cy has no seat. The trust requires that [at most one plan be authorized](exclusive.contract). The [registry](register.law) must file the sole approved plan or close the case if none passes.

```sh
"$law" review "$d/pair.parts" "$d/pair-half.parts" vote.passed
"$law" review "$d/pair.parts" "$d/pair-half.parts" disposition
"$law" plan "$d/pair.parts" disposition approval
for book in "$d/pair.parts" "$d/pair-half.parts"; do
  "$law" verify "$book"
  "$law" reports "$book" disposition approval vote.passed
  "$law" plan "$book" disposition vote.passed
done
"$law" verify "$d/pair.parts" "$d/exclusive.contract"
"$law" verify "$d/pair-half.parts" "$d/exclusive.contract"
```

Under strict majority, hearing that a plan passed (`approval`) leaves the registrar unable to choose between filing East and filing West. The list of approved plans (`vote.passed`) suffices.

Now let Ada sign East and Bo sign West. Under strict majority neither plan passes, so the registrar closes the case. Under the amendment both plans pass. Even a complete list of approvals leaves no permitted action. The report condition changes from `vote.passed` to `never`. Both library contracts pass. The final command checks the trust's own safeguard and intentionally returns status 2.

The original [three-person panel](trustees.parts) and [separate panels](panels.parts) isolate a second cause of double authorization. A common strict majority must share a signer with any other majority on that panel. Separate panels can approve both plans even under strict majority. Try `"$law" ask "$d/panels.parts" 'double_authorization()'` to see exactly when.

The replay covers both council records and all 27 admissible signature profiles in each respective book. These checks are relative to the supplied rosters, evidence and assumptions.

## Can a contract pass because records disappeared?

Keep the rule that accepts ties. In a [test copy](no-split.parts), add two [assumptions](no-split.law) that exclude opposite signatures by Ada and Bo. This deliberately removes the hard cases. It gives the registrar no new power.

```sh
law=.lake/build/bin/law
d=examples/decision
before="$d/pair-half.parts"
after="$d/no-split.parts"
inventory="$d/impact/exclusive.json"
# Expect the first verification to find a counterexample and exit 2.
"$law" verify "$before" "$d/exclusive.contract" --expect "$inventory" || test "$?" = 2
"$law" verify "$after" "$d/exclusive.contract" --expect "$inventory"
"$law" domains "$before" "$after" disposition
"$law" review "$before" "$after" disposition
for book in "$before" "$after"; do
  "$law" plan "$book" disposition vote.passed
done
```

The same obligation now passes and the list of approved plans suffices to choose an action. What changed? Each trustee can sign East, sign West or abstain. There are 27 records. The two ways to split Ada and Bo each combine with three choices by Cy. Those six records disappear. In each of them both plans passed and the registrar could neither file a single plan nor close the case. All decisions and direct grounds on the 21 remaining records agree.

The [regression](../../checks/test-domains.cjs) checks the inventory, replays both snapshots and inspects a lost record. Use `--expect` to pin **which obligations were tested** and `domains` to compare **where they applied**.

## Can a longer list leave the registrar less informed?

Keep strict majority for approval. Change only the notice the registrar receives. The [notice](notice.parts) lists every plan with at least half the votes. Both calculations use the same trustees, panels and signatures.

| Signatures | Notice | Approved | Required entry |
| --- | --- | --- | --- |
| Ada signs East, Bo abstains | East | None | Close |
| Ada and Bo sign East | East | East | File East |

Cy has no seat, so the example works for any of Cy's three choices. Every one of the 27 records still allows exactly one entry. The notice now has **four** possible lists instead of three. It distinguishes a split vote from two abstentions and loses the distinction in the table. Neither list determines the other.

```sh
law=.lake/build/bin/law
d=examples/decision
book="$d/notice.parts"
"$law" concepts "$book"
"$law" verify "$book"
"$law" verify "$book" "$d/exclusive.contract"
"$law" review "$d/pair.parts" "$book" disposition
"$law" plan "$book" disposition notice.passed
"$law" reports "$book" disposition vote.passed notice.passed
"$law" preserve "$book" disposition --from vote.passed
# The next two commands each return a separating pair and exit 2.
"$law" preserve "$book" disposition --from notice.passed
"$law" preserve "$book" notice.passed --from vote.passed
```

`review` finds no change to the decisions or their direct grounds. `plan` shows two records where the **same** notice calls for incompatible entries. In the tie amendment, a single record already left the registrar unable to act. Here a better report would solve the problem. Because each record permits exactly one entry, preserving all the decisions and being able to choose an entry coincide in this example.

The choice of rule for the notice needs review too. In a test copy, replacing `half.lib` with `majority.lib` for the notice still passed both libraries' contracts, the trust's safeguard and the [original inventory](../../docs/types.md#keep-a-reviewed-list-of-obligations). The two libraries use the same names and types for their properties. Their tests check different thresholds. `concepts` identifies the selected rule. The first row above catches the substitution.

Both imported libraries use the same words for passing. Automatic vocabulary selection with `@` rejects the duplicate entries. The [combined vocabulary](notice.terms) gives separate phrases to what the trust authorizes and what the notice lists. The [test](check.py) reads both editions back and compares each with the assembled book.

```sh
terms="$d/trustees.terms,$d/register.terms,$d/notice.terms"
"$law" publish "$book" en "$terms"
"$law" publish "$book" he "$terms"
```

## Can the registrar choose safely without knowing every option?

An additional [hypothetical power](referral.law) allows referral for review whenever the notice lists a plan. A referral sends the case to a reviewer. It makes no entry in the register. The [new assembly](referral.parts) keeps all the original voting, notice and registration rules.

| Same notice | Permitted response when the registrar sees the signatures | Safe on the notice alone |
| --- | --- | --- |
| East, with just Ada signing East | Close or refer | Refer |
| East, with Ada and Bo signing East | File East or refer | Refer |

The first two records still need different entries. The registrar can **close on an empty notice and refer on any nonempty notice**. When the notice lists both plans, closing is also safe. Choosing a response requires less information here than reconstructing every available response.

```sh
law=.lake/build/bin/law
d=examples/decision
book="$d/referral.parts"
"$law" review "$d/notice.parts" "$book" disposition
"$law" plan "$book" disposition notice.passed
"$law" plan "$book" response notice.passed
"$law" inquire "$book" response notice.passed --json
# Each search should find a separating pair and exit 2.
for backend in reference diagram sat; do
  "$law" --backend "$backend" preserve "$book" response --from notice.passed || test "$?" = 2
done
```

`plan` checks for a common action in each group. `preserve` checks whether the entire set of actions is constant in each group. These are different requirements even when the same person sees exactly the same list.
