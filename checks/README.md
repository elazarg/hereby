# Stability checks

The [Stability workflow](../.github/workflows/stability.yml) runs `bash checks/stability.sh` on pushes and pull requests. The `baseline` job starts from a fresh checkout with the [pinned Lean toolchain](../lean-toolchain), Bash and Python. It prints tool versions and suite results. The job summary counts source checks only after strict replay agrees with [the inventory](../cases/baseline.txt).

After the reference suite, CI runs [`bash checks/interchange.sh`](interchange.sh) with the runner's Node. That step checks historical and current snapshots, damaged reports, alignments and the edition lock on every change. Locally, run it after `lake build law`. The optional browser suite includes the same checks.

In **Actions → Stability → Run workflow**, select any combination below. Each selected job runs in its own checkout and includes the baseline, just like its local command. Unselected jobs show as skipped.

| Job | Local command | Additional checks |
| --- | --- | --- |
| `reader` | `bash checks/stability.sh --reader` | Components, [v1 and v2 replay](test-snapshot.cjs), [admission](test-domains.cjs), [complete answers](../views/check-answer.cjs), [evidence checks](test-correspondence.cjs), editions, browser and interviews |
| `legacy` | `bash checks/stability.sh --legacy` | Differential comparison with [the archived package](../archive/v1/README.md) |
| `sqlite` | `bash checks/stability.sh --external` | Independent [SQLite calendar comparison](../examples/calendar/README.md#an-independent-calculation) |
| `research` | `bash checks/stability.sh --research` | SAT and diagram comparisons and the [selected experiments](../docs/roadmap.md#0--reproduce-the-baseline) |

The workflow pins the checkout action by commit and verifies the [Elan release](https://github.com/leanprover/elan/releases/tag/v4.5.0) by SHA-256. The [runner image](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2604-Readme.md) supplies Python and SQLite. The reader alone installs a fixed Playwright version into a temporary directory and selects the runner's Chrome via `CHROMIUM`. The runner's tool versions can change.

The [external client](../examples/issues/README.md) stays local. Use `bash checks/stability.sh --israel PATH` with a separate repository. Even `--all` leaves it out. CI checks out only this repository, uploads no artifacts and has no deployment step.

## Checking a command change

The baseline runs `python3 -B checks/test-cli.py` after the Lean tests. Its [command matrix](test-cli.py) exercises the exit codes and output channels of the public commands, reads the generated English and Hebrew editions and checks one amendment witness in both formats. These tests complement the replay and case suites.

When moving code, save the executable first. Run `python3 -B checks/test-cli.py --against PATH` after each step. The comparison runs the same requests on both binaries, with the same source files. A change in the exit code, standard output or standard error fails the comparison. For intentional changes in output, use the case and replay checks to evaluate the changed content.

## A missing case can leave every executed check green

In a disposable checkout, removing [the tie scenarios](../cases/us-contingent-election/tie.cases) left every other expectation passing. Running the `baseline` job's **Reference and strict source checks** command locally gave exit 1 with `us-contingent-election/tie.cases missing (expected 11 checks)`. Restoring the file made the election suite pass again.

To exercise the inventory guard without editing any source, run the [runner test](../cases/test_runner.py) on temporary fixtures. It also moves one check between files while keeping the total fixed.

```sh
python3 -B cases/test_runner.py RunnerTest.test_strict_baseline_matches_selected_files_and_counts
```
