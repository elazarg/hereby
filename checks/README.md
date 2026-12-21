# Stability checks

The [Stability workflow](../.github/workflows/stability.yml) runs `bash checks/stability.sh` on pushes and pull requests. The `baseline` job starts from a fresh checkout with the [pinned Lean toolchain](../lean-toolchain), Bash and Python. It prints tool versions and suite results. The job summary counts source checks only after strict replay agrees with [the inventory](../cases/baseline.txt).

After the reference suite, CI runs [`bash checks/interchange.sh`](interchange.sh) with Node and Python. That step checks [isolated reader publication](reader.py), [publication history](../lawbooks/README.md), historical and current snapshots, damaged reports, alignments, the edition lock, the [two-client amendment report](../examples/decision/impact/README.md) and the [comparison of assessments with dates](../examples/calendar/records/README.md) on every change. Locally, run it after `lake build law`. The optional browser suite includes the same checks.

In **Actions → Stability → Run workflow**, select any combination below. Each selected job runs in its own checkout and includes the baseline, just like its local command. Unselected jobs show as skipped.

| Job | Local command | Additional checks |
| --- | --- | --- |
| `reader` | `bash checks/stability.sh --reader` | Components, [v1 and v2 replay](test-snapshot.cjs), [source replay](#replay-the-source-questions), [admission](test-domains.cjs), [complete answers](../views/check-answer.cjs), [evidence checks](test-correspondence.cjs), editions, browser and interviews |
| `legacy` | `bash checks/stability.sh --legacy` | Differential comparison with [the archived package](../archive/v1/README.md) |
| `sqlite` | `bash checks/stability.sh --external` | Independent [SQLite calendar comparison](../examples/calendar/README.md#an-independent-calculation) |
| `research` | `bash checks/stability.sh --research` | SAT and diagram comparisons and the [selected experiments](../docs/roadmap.md#0--reproduce-the-baseline) |

The workflow pins the checkout action by commit and verifies the [Elan release](https://github.com/leanprover/elan/releases/tag/v4.5.0) by SHA-256. The [runner image](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2604-Readme.md) supplies Python and SQLite. The reader alone installs a fixed Playwright version into a temporary directory and selects the runner's Chrome via `CHROMIUM`. The runner's tool versions can change.

The [external client](../examples/issues/README.md) stays local. Use `bash checks/stability.sh --israel PATH` with a separate repository. Even `--all` leaves it out. CI checks out only this repository, uploads no artifacts and has no deployment step.

## Checking a command change

The baseline runs `python3 -B checks/test-cli.py` after the Lean tests. Its [command matrix](test-cli.py) exercises the exit codes and output channels of the public commands, reads the generated English and Hebrew editions and checks one amendment witness in both formats. These tests complement the replay and case suites. The [backend checks](test-backends.py) exercise [large witness products](../docs/scale.md#why-count-applications-separately) even in the reference run.

When moving code, save the executable first. Run `python3 -B checks/test-cli.py --against PATH` after each step. The comparison runs the same requests on both binaries, with the same source files. A change in the exit code, standard output or standard error fails the comparison. For intentional changes in output, use the case and replay checks to evaluate the changed content.

## Replay the source questions

Run `python3 -B cases/replay.py` after `lake build law`. This part of the reader suite needs only Python and Node. Add `--against PATH` to compare the direct commands with a previous binary, including exit status and both output streams.

For each executable `ask` or `why` in [the source cases](../cases/README.md), [the driver](../cases/replay.py) requests a complete answer and a snapshot separately. [The reader test](replay-cases.cjs) checks that the two answers agree. It then supplies the direct answer alone to the reader. For every assignment to the free parameters it compares exclusion, verdict and active grounds with the independently executed program. For an expected error the driver checks both failures and the diagnostic.

The [case runner](../cases/check.py) checks the authors' expectations. Replay checks agreement between the compiler's outputs and the consumer. An author and a compiler could still make the same mistake.

## A missing case can leave every executed check green

In a disposable checkout, removing [the tie scenarios](../cases/us-contingent-election/tie.cases) left every other expectation passing. Running the `baseline` job's **Reference and strict source checks** command locally gave exit 1 with `us-contingent-election/tie.cases missing (expected 11 checks)`. Restoring the file made the election suite pass again.

To exercise the inventory guard without editing any source, run the [runner test](../cases/test_runner.py) on temporary fixtures. It also moves one check between files while keeping the total fixed.

```sh
python3 -B cases/test_runner.py RunnerTest.test_strict_baseline_matches_selected_files_and_counts
```
