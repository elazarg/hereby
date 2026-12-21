"""A synthetic bilingual register with a joint amendment and a withdrawal."""
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from unittest import TestCase

from publication_history import changes, replay, verified_history
from register_coverage import reconcile


def stamp(info):
    return "Example Register", "register@example.invalid", info["time"]


def check_register():
    # Two authorities can use the same number. One act can affect both titles.
    act, order, later = ("act", 7), ("order", 7), ("act", 8)
    index = {"port": [act, order], "city": [act, later], "new": []}
    journal = [("A", {"port": [act], "city": [act]}), ("B", {"port": [order]})]
    reviews = {"port": "B", "city": "A"}
    before = reconcile(index, journal, reviews)
    assert before["port"].complete and before["port"].review == "current"
    assert not before["city"].complete and before["city"].review == "current"
    assert before["city"].missing == (later,)
    assert not before["new"].complete and before["new"].review == "absent"

    # Unindexed correction. Only the port review expires.
    after = reconcile(index, [*journal, ("C", {"port": []})], reviews)
    assert after["port"].complete and after["port"].review == "stale"
    assert after["city"] == before["city"]
    assert reconcile(index, [("D", {"port": [act, order]})])["port"].complete
    case = TestCase()
    for bad in [("D", {"port": [act]}), ("D", {"city": [order]}),
                ("B", {"city": [later]}), ("D", {"unknown": []}), ("D", {})]:
        with case.assertRaises(ValueError):
            reconcile(index, [*journal, bad])
    with case.assertRaises(ValueError):
        reconcile({"port": [act, act]}, [])
    with case.assertRaises(ValueError):
        reconcile(index, journal, {"unknown": "A"})
    print("Register coverage · joint acts, corrections, missing links and stale reviews.")


def check(base):
    root = base / "original"
    root.mkdir()

    def git(*args):
        env = os.environ.copy()
        for role in ("AUTHOR", "COMMITTER"):
            env[f"GIT_{role}_DATE"] = "2024-03-04T14:00:00-03:30"
            env[f"GIT_{role}_NAME"] = "Example Register"
            env[f"GIT_{role}_EMAIL"] = "register@example.invalid"
        return subprocess.check_output(["git", "-C", root, *args], env=env).decode().strip()

    git("init", "-q", "-b", "main", "--object-format=sha1")
    events = []

    def publish(title, files):
        for path, value in files.items():
            dest = root / path
            dest.parent.mkdir(exist_ok=True)
            if value is None:
                dest.unlink()
            else:
                dest.write_bytes(value)
        git("add", "--all")
        git("commit", "-q", "-m", title)
        events.append(({"time": "2024-03-04T14:00:00-03:30"}, (title + "\n").encode(), files))

    left, right = Path("port/notice.txt"), Path("public/avis.txt")
    publish("Notice", {left: b"Tell the port.\n"})
    first = git("rev-parse", "HEAD")
    publish("Avis", {left: b"Tell the port.\n", right: b"Avertir le port.\n"})
    publish("Change of authority", {left: b"Tell the city.\n", right: b"Avertir la ville.\n"})
    publish("Retrait", {right: None})
    (root / left).write_bytes(b"Unpublished change")
    assert len(verified_history(root, events)) == 4
    assert verified_history(root, events[:1], first) == [(first, events[0])]
    case = TestCase()
    tip = git("rev-parse", "HEAD")
    copy = base / "another register"
    assert replay(copy, iter(events), stamp, expected_tip=tip) == tip
    assert (copy / left).read_bytes() == b"Tell the city.\n"
    assert not (copy / right).exists()
    assert not subprocess.check_output(["git", "-C", copy, "remote"])
    with case.assertRaises(FileExistsError):
        replay(root, events, stamp)
    assert (root / left).read_bytes() == b"Unpublished change"
    with case.assertRaisesRegex(ValueError, "Rebuilt"):
        replay(base / "wrong-time", events[:1],
               lambda _: stamp({"time": "2024-03-04T14:00:01-03:30"}),
               expected_tip=first)
    with case.assertRaisesRegex(ValueError, "offset"):
        replay(base / "no-zone", [({"time": "2024-03-04"}, *events[0][1:])], stamp)
    for path in [Path("../outside"), base.resolve() / "outside", Path(".Git/config"),
                 Path("sub/.git/hooks/x"), Path(".gitattributes"), Path(".")]:
        with case.assertRaisesRegex(ValueError, "Invalid publication file"):
            replay(base / "unsafe", [(*events[0][:2], {path: b"x"})], stamp)
    assert not (base / "unsafe").exists()
    literal = Path(":(glob)two/levels/*")
    replay(base / "literal", [(*events[0][:2], {literal: b"raw\0bytes"})], stamp)
    assert (base / "literal" / literal).read_bytes() == b"raw\0bytes"
    with case.assertRaisesRegex(ValueError, "Rebuilt"):
        replay(base / "wrong-text", [(events[0][0], b"Notice amended\n", events[0][2])],
               stamp, expected_tip=first)
    for problem in [events[:-1], events[::-1], [*events, events[-1]]]:
        with case.assertRaises(ValueError):
            verified_history(root, problem)
    for index, bad in [(1, {left: b"different", right: events[1][2][right]}),
                       (2, {right: events[2][2][right]}), (3, {right: b""})]:
        changed = events.copy()
        changed[index] = ({}, events[index][1], bad)
        with case.assertRaises(ValueError):
            verified_history(root, changed)

    a = dict(id="A", title=" Avis", body=["Le port.", "א"])
    b = dict(a, body=["La ville.", "ב"])
    delta, = changes([a], [b])
    for skip, original in [("+", a), ("-", b)]:
        assert "".join(text for tag, text in delta["parts"] if tag != skip) == "\n\n".join(
            [original["title"], *original["body"]])
    with case.assertRaises(ValueError):
        changes([a, a], [b])
    print("Publication history · reconstruction, pin, repeated file, joint amendment, removal, mismatches and section alignment.")


if __name__ == "__main__":
    check_register()
    with TemporaryDirectory() as temp:
        check(Path(temp))
