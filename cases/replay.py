"""Compare the reader with saved programs for every executable ask and why."""
import argparse
import json
import subprocess
import tempfile
from pathlib import Path

import check


def question(book, lex, op, args, want, previous):
    target, flags = check.question_args(args)
    request = [op, book, target, *flags]
    options = ["--lexicon", lex] if lex else []

    def run(binary, command):
        p = subprocess.run([binary, *options, *command], cwd=check.ROOT, capture_output=True)
        return p.returncode, p.stdout, p.stderr

    direct = [*request, "--full-json" if op == "ask" else "--json"]
    response = run(check.BIN, direct)
    if previous and response != run(previous, direct):
        raise check.Failure("exit code or output differs from the previous executable")
    code, out, err = response
    status, saved, diagnostic = run(check.BIN, ["snapshot", *request])
    error = want.startswith("error ")
    if code != int(error) or status != code or diagnostic:
        raise check.Failure(f"direct exit {code}, snapshot exit {status} · {(err or diagnostic or saved)[:200]}")
    snapshot = json.loads(saved)
    if snapshot["operation"] != op:
        raise check.Failure("wrong snapshot operation")
    if error:
        message = want[6:].strip()
        if message.encode() not in out + err or message not in snapshot["diagnostic"]:
            raise check.Failure("wrong failure diagnostic")
        return snapshot, None
    answer = json.loads(out)
    if answer["target"] != check.atom(target):
        raise check.Failure("wrong answer target")
    return snapshot, answer


def replay(tmp, stream, previous):
    cases = Path(check.ROOT) / "cases"
    observed = {}
    for path in sorted(cases.glob("*/*.cases")):
        source = path.relative_to(cases).as_posix()
        scenarios = check.read(str(path.parent), path)
        observed[source] = sum(len(s.checks) for s in scenarios)
        for s in scenarios:
            book = None
            for line in s.checks:
                op, args, want = check.parse_check(line)
                if op not in ("ask", "why"):
                    continue
                if book is None:
                    book = s.write(tmp, s.source(s.base))
                label = f"{source} · {s.name} · {line}"
                try:
                    snapshot, answer = question(book, s.lex, op, args, want, previous)
                    print(json.dumps([label, snapshot, answer], ensure_ascii=False), file=stream)
                except (check.Failure, KeyError, TypeError, ValueError) as exc:
                    raise check.Failure(f"{label} · {exc}") from exc
    check.check_baseline(cases, [], observed)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--against", type=Path, help="also compare direct command output byte for byte")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp, subprocess.Popen(
            ["node", "checks/replay-cases.cjs"], cwd=check.ROOT,
            stdin=subprocess.PIPE, text=True, encoding="utf-8") as reader:
        replay(tmp, reader.stdin, args.against and args.against.resolve())
    raise SystemExit(reader.returncode)
