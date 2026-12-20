# Giving case evidence a subject

Two leases concern one flat. A leak observed at the same assessment is relevant to both. Notice to the first tenant tells us nothing about notice to the second. Encoding both inputs as facts about a case alone hides that distinction.

[RoleKeys](role_keys.py) takes an author's choice of roles and produces ordinary Law source. See the [two leases](../../examples/relations/roles.py) for a complete example. From the repository root, after `lake build law`, run

```sh
python3 -B examples/relations/roles.py
python3 -B examples/relations/roles.py --check
```

## Making the choice explicit

```python
from library.authoring.role_keys import RoleKeys

plan = RoleKeys(
    ["old", "new"],
    {"leak": ["flat"], "informed": ["tenant", "flat", "lease"]},
    aliases={("flat", "new"): "old"},
)
rules, record = plan.keys()
rules.append(plan.field("leak", "closed"))
rules.append(plan.field("informed", "open", "Day"))
record.append(plan.fact("leak", "old", True))
record.append(plan.fact("informed", "old", True, "1"))
```

The caller declares `Case` and `Day`. Each role gets a separate type, one key per case, a reserved key for testing and a constraint that each case selects exactly one key. The caller chooses which roles each field reads, in order. A field can retain one final value, such as a day. For example, calling `informed(new,1)` tests the row

```text
evidence_informed(tenant_new,flat_old,lease_new,1)
```

The helper supports explicit positive and negative observations. `fact` returns a line for a new fact, `None` for an identical row already emitted and an error for opposite signs on the same row. Omit `None` when collecting lines. The choice of `open` or `closed` applies to the projected evidence table. An omitted open observation remains unsettled. For a closed table an explicit shared observation applies to every case selecting that row, even when the original draft mentioned it only once.

Each positive row yields one entry in `plan.probes` per role. A probe contains the field, role, originating case, original line and a replacement. The replacement denies the old row and asserts a row with just that role changed to the unused key. Apply one probe at a time and rerun the client's checks. A probe can affect multiple cases sharing the same observation.

## Boundaries

- Supply simple identifiers and a direct canonical case for each shared key. Chains and cycles across distinct cases are errors. The reserved case name defaults to `other`. Changing the sharing map leaves the finite rosters intact, including unused keys. Count selected keys explicitly when counting actual objects.
- Each role has its own domain. When sender and recipient can be the same person, the identity comparison needs an ordinary common `Person` domain. Multiple owners or repeated events within one case also require explicit relations. An observation that changes over time needs a time or assessment key.
- The generator takes structured inputs. A client can supply `Names` and a keyword dictionary from its lexicon. Keep parsing of a particular draft format in that adapter. Review existing assumptions, guards and labels when replacing an input by a definition, especially assumptions restricted to primitive facts.
- The generated assumptions restrict admissibility. Inspect them before checking contracts. No check here establishes that the author selected the right objects, that a register is complete or that a case-only draft and its rewrite are equivalent.
