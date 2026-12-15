# Frozen score · Quay Watch

The [author's nine cards](CHECKLIST.md) expand to 15 complete readings. All 15 matched for each of Lead, Silence and Earn, including the sets of flare labels and the stipend tuple for K. **Roll received zero of nine for direct expression.** A person can inspect the list of readings and choose Pay, Hold or Refuse. The frozen framework has no way to specify that choice.

[Machine results](first.txt) include four edits. Removing the priority test, treating ties as defeats, pooling quays and pooling channels all change at least one expected answer. The channel edit preserves all priority lists. On reading 9.11, dropping priority changes the list of priority flares while still rejecting the stipend. Scoring only the bottom line would miss it there.

## What the translation cost

- All cards share [one rule text](quay.rules), [a finite clock](clock.txt) and [one window](quay.window). The [transcriber](cards.py) supplies only the candidate facts, including the same candidate's attributes under both role names. Each damaged mark selects one entry. It never computes winners or selects an earliest witness.
- The first run on a blank watch failed because of the nonempty domain and eager clock lookup. Its evidence now includes one unused candidate dated zero with no positive membership fact. No flare, check or witness is created for it. This is a representation workaround.
- A single earliest view cannot group a choice across different relations. Instead [the rules](quay.rules) compute two kinds of absence over the watch. One looks for an earlier rival. The other also looks for an answer during the next two minutes. Both use the original clock and join only entries present on this reading. This encodes a moving window with comparisons and an explicit eight-row deadline table. It is verbose, and depends on the evidence supplier keeping duplicated attributes consistent.
- Both Lead and Silence output labels, while Earn outputs the beneficiary alone. Named result columns check these three bases. They do not check every possible intermediate derivation. The original cards contain no witness to two qualifying K flares on one reading.

No new syntax or executable case-specific logic computed a result before this score. Subsequent support for a cross-reading decision is a revision on known data.
