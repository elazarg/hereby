# Games and fiction

Read seven short rule systems from the [trial archive](../../trials/23/CATALOG.md) and two new examples with the current [rule inspector](../instances/README.md). The reader opens on a chess draw offer. Select **Next book** to follow the tour, or choose a book and conclusion directly.

```sh
python3 -B experiments/play/build.py /tmp/play.html
```

Open the generated HTML. **Rule text** shows the definition for the selected question. Hover or focus a name to see its declaration. Select a different reading to keep the same question and change the evidence. **Inspect** follows a particular premise including its argument values. The syntax switch preserves the vocabulary of the original model.

| Opening link fragment | What to try |
|---|---|
| [Chess](../../trials/23/games/chess.book) · `#1/4/9/0` | Switch from “touch alone” to “deliberate touch”. Inspect `answered`. Why does the offer survive a touch in one case? |
| [Go](../../trials/23/games/go.book) · `#2/3/20/0` | Both players agree. Reverse the order of their passes. Does White owe another pass under this ruleset? |
| [Through the Looking-Glass](../../trials/23/fiction-classics/looking-glass.book) · `#3/4/38/0` | Keep Tuesday fixed. Follow `jam promised` and `jam excluded` and compare their reference days. |
| [Runaround](../../trials/23/fiction-robots/three-laws.book) · `#4/7/17/0` | Inspect the two opposing directives. Compare “human interests collide” with “forbidden despite order”. |
| [Animal Farm](../../trials/23/fiction-speculative/wall.book) · `#5/3/38/0` | Compare the bare bed and sheets after the change, then put the sheets on another bed. |
| [The Jungle Book](../../trials/23/fiction-tales/council.book) · `#6/2/13/0` | Which two speakers count? Try two parents and one other supporter. |
| [Alice’s Adventures in Wonderland](../../trials/23/fiction-classics/wonderland.book) · `#7/2/5/0` | Compare a mile exactly with one yard over. Then keep the height and change when the rule was written. |
| [A promise of jam](../promises/README.md) · `#8/2/320/0` | Compare offering terms with undertaking to perform. In reading 3, the Queen gives no answer on Tuesday. Is jam unavailable? |
| [Lantern Paths](../turns/README.md) · `#9/1/342/0` | Follow a move to B. Inspect the next lantern, dark squares and player. The separate playable board lets you continue to the end. |

Each model isolates one question. **Source and modeling assumptions** carries the archived citation, scope and limitations. For instance, the robot model assumes exactly two possible actions. The Wonderland model deliberately gives each procedural objection veto power.

The builder runs the existing Lean reader over the original books. It checks the supported answers to the 61 archived readings, eight new jam readings and one opening position against the adjacent JSON expectations before adding the tour. The expectations never supply the displayed results. The chosen starting examples use names so changes to domain order cannot silently select different cases. The printed fragments refer to positions in the generated edition.
