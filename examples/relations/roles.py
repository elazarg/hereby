"""Print a draft or check the effects of sharing one object across cases."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "library/authoring"))
from role_keys import RoleKeys

LAW = Path(os.environ.get("LAW", ROOT / ".lake/build/bin/law")).resolve()


def leases(shared):
    aliases = {("flat", "new"): "old"} if shared else {}
    plan = RoleKeys(["old", "new"], {
        "leak": ["flat"],
        "informed": ["tenant", "flat", "lease"],
    }, aliases)
    rules, record = plan.keys()
    rules.extend([
        plan.field("leak", "closed"),
        plan.field("informed", "open", "Day"),
        'define needsNotice(c:Case)\n  under "Notice outstanding" if leak(c) and not informed(c,@1)',
    ])
    record.extend([
        plan.fact("leak", "old", True),
        plan.fact("informed", "old", True, "1"),
        plan.fact("informed", "new", False, "1"),
    ])
    source = ["type Case = old, new", "type Day = 1, 2", "point Day = day", *rules, *record]
    return "\n".join(source) + "\n", plan


def rejected(call):
    try:
        call()
    except ValueError:
        return
    raise AssertionError("Accepted an invalid role assignment or fact")


def check():
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "leases.law"

        def query(source, target):
            path.write_text(source)
            result = subprocess.check_output([LAW, "ask", path, target, "--json"], text=True)
            return json.loads(result)

        separate, _ = leases(False)
        shared, plan = leases(True)
        assert query(separate, "needsNotice(new)") is False
        assert query(shared, "needsNotice(new)") is True
        assert query(shared, "needsNotice(old)") is False
        assert plan.fact("leak", "new", True) is None
        rejected(lambda: plan.fact("leak", "new", False))
        rejected(lambda: plan.fact("leak", "third", True))
        rejected(lambda: plan.fact("informed", "old", True))
        rejected(lambda: plan.field("leak", "open"))
        assert len(plan.probes) == 4
        for name, role, case, fact, replacement in plan.probes:
            assert case == "old" and shared.count(fact) == 1
            moved = shared.replace(fact, replacement)
            if name == "informed":
                assert query(moved, "needsNotice(old)") is True, role
                assert query(moved, "needsNotice(new)") is True, role
            else:
                assert query(moved, "needsNotice(new)") is False
        # Unlisted evidence for the right tuple remains an open question.
        answer = query(shared, "informed(new,2)")
        assert answer["yes"] is True and answer["no"] is False and "pending" in answer, answer
        spec = {"leak": ["flat"]}
        rejected(lambda: RoleKeys(["a", "a"], spec))
        rejected(lambda: RoleKeys(["a", "other"], spec))
        rejected(lambda: RoleKeys(["a"], {"p": ["x", "x"]}))
        rejected(lambda: RoleKeys(["a"], {"p": {"x", "y"}}))
        for bad in [{("flat", "a"): "b", ("flat", "b"): "c"},
                    {("tenant", "a"): "b"}, {("flat", "a"): "d"}]:
            rejected(lambda: RoleKeys(["a", "b", "c"], spec, bad))
    print("Role keys · separate tenants, shared premises, four contrasts and open evidence")


if __name__ == "__main__":
    if sys.argv[1:] == ["--check"]:
        check()
    else:
        print(leases(True)[0], end="")
