# Writing a rule once

Suppose two listeners trade places. In one account Ada heard Bell and Ben heard Rain. In another, Ada heard Rain and Ben heard Bell. Cy edited both. Each person can vouch for a clip in both accounts. Can the station name a particular person and clip that work together in both?

Run from the project root with the pinned Lean toolchain. The [provision](CHECKLIST.md), [rules](radio.ruleset) and [evidence for case 3](radio.evidence) are separate. The rules can run against another record unchanged.

```sh
d=trials/12
./lawbook run "$d/radio.ruleset" "$d/radio.evidence"
python3 -B "$d/explorer.py" > radio.html
```

Open the local HTML file. Begin on case 3. Switch to **Amendment**. The evidence stays put. Now a row in the table represents one clip, and different listeners can supply the support in different accounts. Click case 4 to see why the amended rule can still fail with two ready accounts.

## The smallest useful distinction

A heading lists the roles that later clauses can rely on. Each indented clause is a sufficient route to the result. More clauses give alternatives. Conditions joined by `and` must hold together for one assignment of roles.

```text
  "can vouch" for "show", "clip", "listener"
    under "Vouch" for some "editor"
      if "on the show" and "heard" and "edited" and "editor" differs from "listener"
  "backed" for "show", "clip"
    under "Backing" for some "listener" if "can vouch"
```

Read the first heading as a question about one show, clip and listener. An editor must exist. The witness appears in the explanation. A later clause asking who can vouch gets the three roles in the heading. It can rely on the answer without having to keep that editor. The second heading makes the same move with the listener.

The original scheduling clause is in the section called `Across readings`.

```text
  "schedule" for "show"
    under "Schedule" for some "clip", "listener" if every reading supports "can vouch"
```

The amendment replaces the indented clause with [this line](amendment.txt).

```text
    under "Schedule" for some "clip" if every reading supports "backed"
```

The original looks for a single clip and listener that work everywhere. The amendment keeps just the clip fixed. The local clause has already found a listener in each account. To try both versions on the same evidence, use the supplied generator.

```sh
dir="$(mktemp -d)"
python3 -B trials/12/radio.py "$dir"
./lawbook run "$dir/original.ruleset" "$dir/r3.evidence"
./lawbook run "$dir/amended.ruleset" "$dir/r3.evidence"
```

## Reading or editing the text

```sh
./lawbook check trials/12/radio.{ruleset,evidence} > "$dir/short.book"
./lawbook expand "$dir/short.book" > "$dir/full.book"
./lawbook run "$dir/full.book"
./lawbook shorten "$dir/full.book" | diff -u "$dir/short.book" -
```

Both presentations use the same commands. In the full copy each call repeats the actual roles, for example `"heard" for "clip", "listener"`. Edited annotations must agree with the declarations and any explicit substitutions. To make a change, edit the short copy and expand it again. Compare the expanded copies when a declaration changes. A new role can silently change several short calls if it is already in scope.

Names are quoted. Use two spaces before a definition, four before `under` and six before a continued `if` or `and`. Leave one blank line between sections. The printer aims for 96 characters when breaking conjunctions. It keeps a quoted name or one long condition intact.

## A reference for authors

| Construct | Meaning | Check |
|---|---|---|
| `Roles` | Give each role a finite domain. Multiple roles can use the same domain. | Different role names allow the same value. Require inequality when identity matters. |
| `fixed` or `varying` | The declared roles set the default arguments for every call. A fixed finding can be used directly across readings. | An individual reading can only supply varying findings. |
| `with one "payment"` | Exactly one payment for each combination of the other roles. | Checked against each complete record. |
| `using "sender" as "recipient"` | Fill the recipient position with the current sender. See [accounts](accounts.book). | Substitutions are simultaneous and must preserve domains. Repeating the same formal position is an error. |
| `for some` | List exactly the roles used and omitted from this result. | A hidden role needs a positive source, a literal value or a singleton domain. A comparison alone supplies no value. |
| `not` | Negate this particular call at the current assignment. | An unanswered required finding raises an error. To say nobody qualifies, first define the existence result, then negate it. |
| `In each reading` | Work from fixed evidence and one account at a time. | Earlier definitions in the same section are available, including in negative tests. Cycles and forward references fail. |
| `After the register` | Use a settled register effect with the findings. | Raw pre-register candidates stay private. A single open or uncovered check withholds this reading's continuation. |
| `Across readings` | Work from fixed findings, scoped calls and earlier final definitions. | Only complete, nonempty families can produce decisions and balances. |
| `Evidence` | Give finite domains, optional dates and shared facts. Use either explicit named readings or unresolved fields. With only fixed findings one record suffices. | `Complete` declares an exhaustive relation. Only then does an omitted tuple in it count as false. |

`every reading supports`, `some reading supports`, `no reading supports` and `more than half of the listed readings support` qualify one call at a time. So `some reading supports A and some reading supports B` permits different readings. For a common reading define a local result that requires A and B together, then ask whether some reading supports that result. Majority counts named accounts once apiece. Generated combinations of field assignments have no automatic voting rights.

## Time and money

```sh
./lawbook run trials/12/market.{ruleset,evidence}
python3 -B trials/12/prepare.py "$dir"
./lawbook run trials/12/quay.ruleset "$dir/extra.evidence" at 8 8
./lawbook run trials/12/quay.ruleset "$dir/extra.evidence" at 9 8
./lawbook run trials/12/quay.ruleset "$dir/extra.evidence" at 9 9
```

The numbers are observation time and certified coverage through that time. The first watch is open, the second lacks coverage, and the third yields Hold. The cutoff governs the register's matching and absence check. It does not date every supplied judgment. In particular, account labels can still name alternatives supplied by the author. A rule writer must identify which inputs are available at decision time. With a register, `check` without a cutoff checks structure, role origins and evidence declarations. Supply a cutoff to exercise lookups and time checks too.

The [market](market.ruleset) has a single three-crown fund. The ground tuples in the last section are concrete values. Each listed deduction is taken once if its result exists. Duplicating a reason does not duplicate this deduction. A successful calculation conserves the declared amount. The document leaves the beneficiary, payment deadline and any actual transfers unspecified.

## Reproducing and changing the experiment

```sh
python3 -B history/replay.py 12
bash check.sh --live
```

The first command restores the original language in a temporary directory, runs all radio cases, checks the complete output digest and scores against the author key. The second tests the working library. Before changing a file used by an old edition, preserve its original bytes. For example, before changing a shared file run the loop below with its actual path. It skips editions that never used that path.

```sh
for v in 09 10 11 11b 12
do
  python3 -B history/replay.py "$v" --preserve Law/Book.lean
done
```
