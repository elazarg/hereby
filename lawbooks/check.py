"""A synthetic bilingual register with a joint amendment and a withdrawal."""
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from unittest import TestCase

from publication_history import changes, verified_history


def check(root):
    def git(*args):
        env = os.environ.copy()
        for role in ("AUTHOR", "COMMITTER"):
            env[f"GIT_{role}_NAME"] = "Example Register"
            env[f"GIT_{role}_EMAIL"] = "register@example.invalid"
        return subprocess.check_output(["git", "-C", root, *args], env=env).decode().strip()

    git("init", "-q", "-b", "main")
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
        events.append(({}, (title + "\n").encode(), files))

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
    print("Publication history · pin, repeated file, joint amendment, removal, mismatches and section alignment.")


if __name__ == "__main__":
    with TemporaryDirectory() as temp:
        check(Path(temp))
