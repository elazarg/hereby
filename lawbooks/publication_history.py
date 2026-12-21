"""Read-only checks for a lawbook published as one Git commit per event.

Each ordered event is (local metadata, original message bytes, path -> bytes).
A repeated file may be unchanged. None denotes an explicit removal.
"""
from difflib import SequenceMatcher
from pathlib import Path
import re
import subprocess


def verified_history(repository, events, revision="HEAD"):
    """Return matched events only after checking the entire supplied history."""
    def git(*args):
        return subprocess.check_output(["git", "--no-replace-objects", "-C", repository, *args])

    tip = git("rev-parse", "--verify", "--end-of-options", revision + "^{commit}").decode().strip()
    commits = git("rev-list", "--reverse", tip).decode().splitlines()
    result = []
    previous = None
    for sha, event in zip(commits, events, strict=True):
        _, message, files = event
        header, _, body = git("cat-file", "commit", sha).partition(b"\n\n")
        parents = [line[7:].decode() for line in header.splitlines() if line.startswith(b"parent ")]
        if parents != ([previous] if previous else []):
            raise ValueError(f"Expected a complete linear publication history at {sha}")
        if body != message:
            raise ValueError(f"Publication message differs at {sha}")
        # Check the complete delta, including paths the event didn't mention.
        raw = git("diff-tree", "--root", "--no-renames", "--no-commit-id", "-r", "-z", sha)
        fields = iter(raw.split(b"\0")[:-1])
        changed = {}
        for entry, name in zip(fields, fields, strict=True):
            _, mode, _, blob, _ = entry.split()
            path = Path(name.decode())
            if mode not in (b"100644", b"000000"):
                raise ValueError(f"Expected a regular publication file at {sha} {path}")
            changed[path] = None if mode == b"000000" else blob.decode()
        if not changed or not changed.keys() <= files.keys():
            raise ValueError(f"Unrecorded paths or empty publication at {sha}")
        for path, expected in files.items():
            if path.is_absolute() or ".." in path.parts:
                raise ValueError(f"Invalid publication path {path}")
            # A repeated snapshot can include unchanged files. Check those
            # against the tree at this exact commit, never the working copy.
            blob = changed.get(path, f"{sha}:{path.as_posix()}")
            actual = None if blob is None else git("cat-file", "blob", blob)
            if actual != expected:
                raise ValueError(f"Snapshot differs at {sha} {path}")
        result.append((sha, event))
        previous = sha
    return result


def paragraph_diff(old, new):
    """Word spans retain the original text including spaces and line breaks."""
    def tokens(section):
        if section is None:
            return []
        text = section["title"] + "\n\n" + "\n\n".join(section["body"])
        return re.findall(r"\s+|\S+\s*", text)

    left, right = tokens(old), tokens(new)
    pieces = []
    for tag, a, b, c, d in SequenceMatcher(None, left, right, autojunk=False).get_opcodes():
        if a < b and tag != "equal":
            pieces.append(["-", "".join(left[a:b])])
        if c < d:
            pieces.append(["=" if tag == "equal" else "+", "".join(right[c:d])])
    return pieces


def changes(old, new):
    """Align by the caller's section identity. Reject ambiguous editions."""
    def index(sections):
        result = {}
        for section in sections:
            key = section["id"]
            if key in result:
                raise ValueError(f"Duplicate section identity {key}")
            result[key] = section
        return result

    left, right = index(old), index(new)
    return [dict(id=key, parts=paragraph_diff(left.get(key), right.get(key)))
            for key in dict.fromkeys([*right, *left]) if left.get(key) != right.get(key)]
