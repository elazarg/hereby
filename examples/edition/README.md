# Reproduce an attributed answer

This pilot asks whether the driver is exempt under two readings of a single passage. It uses the [quoted source and citation](../../cases/me-overtime/SOURCE.md), the [formalization](../../cases/me-overtime/rules.law) and [attributed readings](../parts/overtime.readings.json). The driver distributes and the second worker packs for distribution. The two readings give opposite results for each of those workers. The shipment packer is exempt under both.

From the repository root, after `lake build law`, run

```sh
node checks/edition.cjs
node checks/edition.cjs --replay .lake/overtime.edition.json
```

The first command reads a fixed list of files. It runs both assembled contracts, projects and recovers each book in English and Hebrew, compares the readings and compiles snapshots for the individual grounds and the entire exemption relation. The bundle contains the inputs, projections, contract results and programs. Rebuilding compares the file and bundle digests to [lock.json](lock.json) before writing the bundle.

The second command uses Node and the checked-out checker and lock. It needs neither Lean nor a network connection. It never executes paths or programs supplied by the bundle as host code. It replays the saved circuits, checking decisions, grounds, and the reported changes against the [reviewed alignment](alignment.json). Here both records are settled so there are no findings to align. The comparison has one common record, two changed answers and two changed applications.

The lock covers the reviewed source strings and the bundle serialized from parsed JSON. Changing only the indentation of the outer JSON does not invalidate it. It cannot authenticate its own publisher. Obtain the lock and checker from a trusted revision separately from a bundle under examination. Only a rebuild repeats the compilation, contract checks and language round trips. Independent replay checks the saved finite programs. Neither check establishes legal fidelity, accuracy of the attributions or translation quality.

## Deliberate changes

Run `node checks/edition.cjs --propose` to print candidate digests without changing the lock. If the executable revisions changed, first follow the [alignment review](../../docs/amendments.md#saving-and-replaying-a-result) for `law snapshot review examples/edition/dairy.parts examples/edition/drivers.parts exempt`. Check the selected profiles, the meanings of shared inputs, the ground changes, the contract output and both languages before committing new pins. A change to the inventory of input files also requires updating the explicit list in [the builder](../../checks/edition.cjs). This pilot has no automatic discovery of dependencies.
