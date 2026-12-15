# Replaying earlier versions

Run from the project root. Replay uses ordinary temporary directories and the pinned Lean toolchain. It works from a source archive without Git history.

```sh
python3 -B history/replay.py 13 --verify
python3 -B history/replay.py 13
bash check.sh --history
bash check.sh --live
```

The first command verifies the source hashes. The second reconstructs a single edition and reruns its recorded experiment. The last two run all historical editions and the current regression suite respectively. With no flags, `bash check.sh` runs both suites.

| Edition | What it reproduces |
|---|---|
| 09 | Original suite through trial 09, including earlier draws |
| 10 | First watch translation |
| 11 | First market translation |
| 11b | Follow-up before majority voting |
| 12 | Radio rules and amendment |
| 13 | First Hebrew Gift Law model |

## Preserve a source before editing

Each manifest records the original paths and SHA-256 digests. Unchanged files are shared. Before modifying a shared file, run the following command with the file's current path. It stores only the copies needed by the listed editions.

```sh
python3 -B history/replay.py all --preserve Law/Relations.lean
```

The replay tool checks a saved `.orig` first, then the working file. It can also recover a relocated client from [cli](../cli/), a document from [docs](../docs/) or an old shell script from [launchers](launchers/). Those archived scripts use the original directory layout. Use [the current launcher](../cli/README.md) in this checkout.

The original trial 10 manifest includes a temporary review report. The report was removed during cleanup. Replay explicitly reports the omission and verifies the other 58 entries. The report supplied no build inputs, cases or scores.

Use `python3 -B history/replay.py 09 --restore /path/to/new-directory` to inspect an old layout. Run historical draw scripts inside the restored edition because they read the original file paths. Keep the manifests unchanged when modifying the live implementation.
