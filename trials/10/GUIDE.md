# Run the watch experiment

From the root directory with Bash, Python 3 and the pinned Lean toolchain, generate the standalone page.

```sh
python3 -B trials/10/explorer.py > watches.html
```

Open it locally. Start with **card 6** and select either flash. The supporting flare changes, but the decision stays Pay. On **card 8**, each reading defeats K in a different way. On **card 9**, resolve the two marks separately. Only reading 22 earns the stipend. The interface displays precomputed Lean decisions for the selected subsets. The expected answers and the finite clock assumptions appear in the [checklist](CHECKLIST.md) and [reading](READING.md).

## Read and run one complete document

```sh
d=trials/10
./cli/run register check "$d/quay.framework"
./cli/run register "$d/quay.framework" 9 9
./cli/run register "$d/quay.framework" 9 8
```

[The full card 6 document](quay.framework) contains the checking policy, rules, evidence, register and final decision. The two numbers are the observation cutoff and the last minute with certified coverage. At 9 and 9 the clerk pays. At 9 and 8 the conservative register withholds the decision. It examines absence over the whole watch. A more precise implementation could use the individual response deadlines to avoid some gaps. This limitation is outside the closed-watch test.

The existing three-file interface still runs. To make one reversible file, use `./cli/run register pack RULES FIELDS WINDOW`. A decision clause may follow the register text after a blank line. The packed form requires named roles. The watch example is a fictional exercise. No real law or payment is involved.

## Inspect a hidden choice

```sh
./cli/run relate lint trials/04/desk.rules
./cli/run relate trace trials/04/desk.rules trials/10/one.record
./cli/run relate trace trials/04/desk.rules trials/10/two.record
./cli/run relate record trials/04/desk.rules trials/04/desk.record
```

The third command deliberately fails. It introduces an appeal deadline alongside an ordinary closing without saying which governs the letter. [The regression](Control.lean) shows how to name that relationship. The last command prints normalized evidence and reports a change of category order on standard error if needed.

## Replay and develop

```sh
bash check.sh --history
bash check.sh --live
```

`bash check.sh` runs both. Historical replay first recreates the reviewed code with its own scripts and manifests. It separately builds the frozen trial 10 evaluator and compares the first score. Live replay runs earlier examples with the current library, exercises the strengthened checks, and recomputes the watch results. The [historical helper](../../history/replay.py) uses ordinary temporary directories and needs no Git metadata.

Before modifying a source that an earlier edition still shares, save its previous bytes. For example, from the project root run this before changing the relational interpreter.

```sh
python3 -B history/replay.py all --preserve Law/Relations.lean
```

The helper checks the original digest before copying. It never changes an older saved copy. To inspect the old deadline behavior directly, restore edition 09 to a new directory and run the earlier `relate` there with the absolute path of the new two-deadline record.

The optional [browser comparison](display.py) takes a Chromium executable and the generated trial 06 and 08 HTML files. It checks literal display of harmless tags against the two archived templates. The main suite does not need a browser.
