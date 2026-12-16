# Live regression checks

Run `lake test` or `bash check.sh --live` from the project root to verify the archived source hashes, run trials 01–22 on the current library and run the [experiment checks](../experiments/README.md). The [trial notebook](../docs/TRIALS.md) explains the questions and results.

For a focused run, choose one command below. Each suite builds its dependencies and creates its own temporary files. The focused commands skip the global archive verification.

| Trials | Command | Coverage |
|---|---|---|
| 01 | `bash trials/01/check.sh` | Original executable, prototype tests and the first comparison |
| 02–05 | `bash checks/relations.sh` | Rule comparisons, witnesses, edits and field choices |
| 06–09, including 06b | `bash checks/procedure.sh` | Registers, handoff, testimony and office procedures |
| 10–11 | `bash checks/readings.sh` | Watch records, market transfers and majority decisions |
| 12–13 | `bash checks/books.sh` | Book evaluation, short and expanded forms, English and Hebrew |
| 14–22 | `bash checks/applications.sh` | History, shares, articles, catalogs, conflicts, planning and calendars |
| 23 | `python3 -B experiments/induction/regression.py corpus` | Separate live replay of the frozen corpus |

Use [common.sh](common.sh) for shared Lean setup and output comparisons. Keep trial-specific fixtures and expected outputs under `trials/NN/`. Generate any inputs a suite needs within that suite, even when another suite uses the same data.

For historical results, see the [replay guide](../history/README.md) before editing shared inputs. The archived editions use their original launchers.
