# Who can write the six-bit report?

The [board](../scale/register.law) selects at most one of seven topics each year for six years. Any subset of topics can appear in a year's bulletin. The duty for a topic in a year holds exactly when the board selected it and it appeared. A clerk has the board's selections and the list of years in which anything appeared.

**How much more must the clerk learn to recover the entire duty table?** The answer depends on what the sender knows.

| Sender's access | Extra bits in the worst case | Message |
| --- | ---: | --- |
| Publications and selections | 6 | One bit per year saying whether a selected topic appeared |
| Publications alone | 42 | One bit per topic per year saying whether it appeared |

These are exact bounds for this book, with a single deterministic, fixed-length, error-free message and no questions back to the clerk. Everyone knows the rosters and the rules. We measure message length. Privacy, the cost of reading a register and whether a publisher may assess a duty are separate requirements.

## What the clerk knows already

Fix one year. There are eight allowed selections, including none, and 128 possible publication lists. The clerk sees 16 possible combinations of selection and bulletin presence.

| Selection | Bulletin | Possible duty tables for the year | Combinations visible to the clerk |
| --- | --- | --- | ---: |
| None | Either | Empty | 2 |
| One topic | Absent | Empty | 7 |
| One topic | Present | Empty or just the selected topic | 7 |

The last row is ambiguous for **one** topic. The other six answers are certainly negative. To exhibit both possibilities, publish the selected topic or publish only a different one. If other topics are already published, leave them untouched and vary just the selected topic and one other topic. Keep bulletin presence fixed.

Thus 9 of 16 observations determine the whole year's answer. The years are independent in the sense that any combination is admitted. Exactly 9⁶ of 16⁶ observations determine the entire six-year table. This counts distinct observations. It assigns no probability to any of them.

The [contract](bulletin.contract) checks this classification tuple by tuple. `negative_sound` rules out all duties outside the ambiguous cells. `both_possible` exhibits both outcomes for each ambiguous cell using the book's own `across some … matching`. The restriction to changing two publication cells makes the test stronger than merely finding two records.

## Can the clerk read the report? Can the publisher write it?

The [extension](bulletin.law) defines two views of the raw data, `selection` and `notices`. The proposed report `hit(y)` says that some selected topic appeared that year. The proposed decoder is

```text
decoded(t, y) = selection(t, y) and hit(y)
```

If the board selected water, any selected topic that appeared must be water. This is exactly where the bound of one selection enters. With two selections, publishing just water and publishing just roads could give identical selections and hits but opposite duties for water.

Run from the repository root after `lake build law`. The two exit codes of 2 are expected counterexamples.

```sh
law=.lake/build/bin/law
book=experiments/observations/bulletin.parts

# Can the clerk recover the duties already? 2
"$law" --backend sat preserve "$book" required --from selection bulletin

# Would the new report suffice, even without the list of bulletin years? 0
"$law" --backend sat preserve "$book" required --from selection hit

# Can a publisher with just the publication list make that report? 2
"$law" --backend sat preserve "$book" hit --from notices

# Does the written decoder agree? Also check the partial answers. Both exit 0.
"$law" --backend diagram verify "$book"
"$law" --backend sat verify "$book"
```

The third check holds publications fixed and varies the board's selection. Even a perfect copy of every bulletin leaves the publisher unable to compute `hit`. A computer that knows all the data can easily propose an unusable interface.

[The regression test](../../checks/test-backends.py) also removes the one-selection assumption. It expects both the decoder check and the claim that *some* decoder exists to fail. Run `python3 -B checks/test-backends.py --sat`. On this example the default diagram budget was exhausted checking the two-record sufficiency of `selection hit`, even though diagrams verified the supplied decoder. A resource limit leaves the question open.

## Lower bounds

Use the [one-way communication argument](https://timroughgarden.org/w15/l/l2.pdf) that two inputs requiring different answers for the same recipient information must send different messages. These bounds are derived here by hand. The executable checks above test the proposed views and decoder.

**A sender with access to both tables needs at least six bits.** Fix water as the selection in every year and let every year have a bulletin. Independently publish just water or just roads each year. The clerk sees the same initial information in all 64 cases and needs a different duty table in each. Six bits suffice by the decoder.

**A sender with publications alone needs at least 42 bits.** Again let all years have bulletins. The sender has 127⁶ possible inputs. Any two differ at some topic and year. A board could select exactly that topic in that year, with the same selection table in both cases. The clerk would have identical initial information and need different answers. The sender cannot tailor the message to the selection, so all 127⁶ messages must be distinct. This exceeds 2⁴¹. Sending the publication table itself achieves 42 bits.

The quantifier order matters. In the first argument we fixed **one** selection and got 64 answers. In the second we can pick a distinguishing selection **for each pair** of publication lists, because the message must work for every selection.

An interactive protocol changes the problem again. A clerk who may reveal the selections can ask about just the selected entries. Count both directions and decide whether revealing the selections is permissible before comparing protocols.

See the [methods survey](../../docs/methods.md) for ways to discover these reports and check who can compute them.
