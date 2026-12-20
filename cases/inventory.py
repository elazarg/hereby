"""Print a candidate inventory for review. Never write the accepted file."""
import argparse
import json
import tempfile
from pathlib import Path

import check


def requests():
    for path in sorted((Path(check.ROOT) / "cases").glob("*/*.cases")):
        for scenario in check.read(str(path.parent), path):
            for line in scenario.checks:
                kind, args, want = check.parse_check(line)
                if kind == "verify":
                    contract, inventory = check.verification_paths(scenario.case, args)
                    yield scenario, contract, Path(inventory), want


def propose(target):
    first = None
    with tempfile.TemporaryDirectory() as tmp:
        for scenario, contract, path, _ in requests():
            if path.resolve() != target.resolve():
                continue
            book = scenario.write(tmp, scenario.source(scenario.base))
            code, out, err = check.law(["verify", book, contract, "--json"], scenario.lex)
            if code not in (0, 2):
                raise check.Failure(err or out or "verification failed")
            rows = json.loads(out)["obligations"]
            if first is not None and rows != first:
                raise check.Failure(f"{scenario.name} needs a different inventory · use --expect")
            first = rows
    if first is None:
        raise check.Failure(f"no source verification uses {target}")
    return first


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inventory", type=Path, help="inventory path named by a source case")
    args = parser.parse_args()
    try:
        print(json.dumps(propose(args.inventory), indent=2, ensure_ascii=False))
    except check.Failure as exc:
        parser.error(str(exc))
