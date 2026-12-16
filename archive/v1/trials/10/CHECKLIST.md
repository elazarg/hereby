# The Quay Watch Fund

## Article 8. The keeper’s stipend

At the close of a watch, the clerk shall decide keeper K’s claim for that watch.

- **Lead.** At each quay, all flares sent in the earliest minute in which anyone sent a flare there have priority. An answer never shifts priority to a later flare.
- **Silence.** A priority flare is unanswered if and only if no white flash was seen at its quay on its channel in either of the next two minutes.
- **Earn.** K earns one stipend for the watch if and only if at least one unanswered priority flare belongs to K.
- **Roll.** Where a mark admits several readings, decide the claim separately on each possible complete record. Pay if K earns in every record, hold for inquiry if K earns in some but not all, and refuse if K earns in none.

## What the clerk receives

One closed watch covers integer minutes 0 through 9. Flares are confined to minutes 0 through 7. White flashes may occur throughout the watch, independently of flares. For a flare at minute 3, only minutes 4 and 5 count. A flash answers every matching flare. A quay with no flare has no priority flare.

There are two keepers K and V, two quays A and B, and two channels x and y. A flare such as **a:KAx3** has label a, sender K, quay A, channel x and minute 3. Labels distinguish flares and confer no precedence. **Ax4** is a white flash at quay A on channel x in minute 4. Only flares enter the priority comparison. Both keepers and both channels compete together at each quay.

Plain entries are certain. Braces enclose the alternative readings of one damaged mark, separated by a vertical bar. Each reading is one entire entry. Exactly one reading per mark occurs, and distinct marks vary independently. A complete record consists of the certain entries plus the chosen readings, with nothing else present. Each flare label is unique within a record. With no damage there is one record, even when blank. Absence can be established on each complete record because the entire response window is observed.

## Clerk’s check cards

Each line is a separate watch. In the answer key, 1 and 2 mean the left and right readings of a mark. With two marks, 12 means left for the first and right for the second.

1. Blank watch.
2. a:KAx3 b:VAy3 Ax3 Ax6 Ay4
3. a:KAx3 b:VAy3 Ax5 Ay4
4. a:VAx1 b:KAy2 Ax2
5. a:VAx1 b:KBy2 Ax2 Ay3 Bx3
6. a:KAx2 b:KAy2 {Ax4 | Ay4}
7. b:KAy2 {a:VAx1 | a:VAx2}
8. b:KAy2 {a:VAx1 | Ay3}
9. a:KAx2 {b:VAy1 | b:VBy1} {Ax4 | Ax5}

## Answer key

The named columns give the supporting clauses for every complete record. Lead lists all priority flares. Silence lists exactly those priority flares left unanswered. Earn concerns K alone. The last column applies Roll to the whole card. A dash denotes an empty set or an undamaged card.

| Card | Reading | Lead | Silence | Earn | Roll |
|---|---|---|---|---|---|
| 1 | — | — | — | No | Refuse |
| 2 | — | a, b | a | Yes | Pay |
| 3 | — | a, b | — | No | Refuse |
| 4 | — | a | — | No | Refuse |
| 5 | — | a, b | b | Yes | Pay |
| 6 | 1 | a, b | b | Yes | Pay |
| 6 | 2 | a, b | a | Yes | Pay |
| 7 | 1 | a | a | No | Hold |
| 7 | 2 | a, b | a, b | Yes | Hold |
| 8 | 1 | a | a | No | Refuse |
| 8 | 2 | b | — | No | Refuse |
| 9 | 11 | b | b | No | Hold |
| 9 | 12 | b | b | No | Hold |
| 9 | 21 | a, b | b | No | Hold |
| 9 | 22 | a, b | a, b | Yes | Hold |

Card 6 pays even though neither flare earns in every record. Roll asks whether K earns in every record, so the supporting flare may change. On card 8 it is tempting to discard the damaged mark and pay on the strength of b. That would combine the absence of the earlier rival from reading 2 with the absence of the answering flash from reading 1. No permitted record has both absences.
