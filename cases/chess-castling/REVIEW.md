# Castling and repeated positions

## Scope

Under [FIDE Articles 3.8 and 9.2](SOURCE.md), can White castle on this wing at this time? Do two positions count alike for repetition? A king move loses both rights from the next position. A rook move loses its own. An obstruction or attack prevents the move only while present.

## Evidence

The book fixes six observation times, the two original rooks and the king’s paths. It assumes both rights at the first observation. The scorer supplies complete move, obstruction, attack and en passant findings. Each omitted row is false. For repetition the scorer supplies ordered pairs with matching pieces and side to move, including the current position paired with itself. Assume Black’s rights stay fixed and a single possible en passant capture distinguishes the positions.

## Checks

In [castling.cases](castling.cases), “A piece between king and rook blocks one move” leaves the other wing available and the blocked wing available next time. In “A capture available only on the first visit changes the count” the third visit qualifies only when that capture was absent. The count supports a claim on the current position. It cannot decide a claim based on a proposed move or detect a change in Black’s rights.
