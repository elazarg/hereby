# Lantern Paths

Can the rulebook generate every position from the opening alone? [Play the book](lantern.book) by building a self-contained page. The default opponent uses a solved strategy. Two people can also share the board.

```sh
python3 -B experiments/turns/build.py /tmp/lantern.html
python3 -B experiments/turns/build.py --check
```

Sun and Moon share a lantern on F. Follow a bridge in either direction or an arrow in its indicated direction. Each departure permanently darkens the square. A player without a legal exit loses. **Inspect this position** previews the effects of any legal move. For a highlighted view of the opening, build the [rule tour](../play/README.md) and open `#9/1/342/0`.

## What belongs to the rules?

The game is one ordinary book. The initial reading supplies the lantern and turn. The board and opponents are fixed evidence. Its clauses determine reachability, permission to play, persistence, the next player and the winner. For example, the move to B derives `next lantern(B,B)`, `next dark(B,F)` and `next turn(B,Moon)`. If a later rule forgets to preserve old darkness, the board really does change.

A single evaluation of a book returns findings. The [explorer](Explore.lean) reads the [transition contract](lantern.steps) from disk and runs it with the [same interpreter](../steps/README.md) as a filing office. This separation of legal actions, updates and terminal results follows the game description language approach discussed in [Repairing General Game Descriptions](https://proceedings.kr.org/2025/38/kr2025-0038-he-et-al.pdf).

1. Start at one complete reading with two players. Each varying relation is part of the state. Each position must have exactly one `turn`.
2. Ask the existing evaluator for all `player may play concerning move` results. Each distinct move is an alternative. An active position must have no winner. A position without moves must name exactly one winner.
3. For every varying relation, declare a replacement output with the move prepended to its argument list. Collect all tuples for the chosen move simultaneously. These replace the entire state. The explorer checks the new record and declared cardinalities and reuses equal positions.
4. Reject incomplete exploration. The runtime limit is 4,096 distinct positions. The [solver](build.py) separately rejects cycles, then computes optimal play backwards from the winners. The browser follows exported edges.

## What the checks establish

Every move and successor in **289 positions** was compared with an independent description of the board and movement rule. There are **295 transitions**, **71 terminal positions** and **78 complete plays**. Distinct paths can merge. The verifier checks the initial position and every reachable turn, square, dark set and winner. It also tests missing updates, wrong actors, invalid cardinality, premature winners and updates for illegal actions. Those checks concern this finite instance and runner contract. They are executable tests, without a general Lean proof.

## Where the experiment stops

The adapter explicitly supplies the game signatures. The engine checks their roles and makes no assumptions about names. The standard CLI evaluates one position. It has no built-in turn loop. This experiment requires complete, deterministic information, a single actor per turn, one stage, ordinary rules and an explicit winner. The drawing and the independent verifier are specific to Lantern Paths. The runner has no knowledge of squares or paths.

The next useful test is a game with repeatable positions, a draw rule and history that affects legality. That needs an explicit account of which past events distinguish otherwise identical positions. The step API can play without solving the game. It still evaluates all possible replacement facts for each position. Hidden moves and chance require their own semantics.
