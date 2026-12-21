"""Replay and verification for a lawbook published as one Git commit per event.

Each ordered event is (local metadata, original message bytes, path -> bytes).
A repeated file may be unchanged. None denotes an explicit removal.
"""
from datetime import datetime
from difflib import SequenceMatcher
from pathlib import Path
import os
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


def replay(repository, events, stamp, *, expected_tip=None):
    """Build a fresh register. stamp(metadata) returns name, email and recording time.

    Use a disposable destination. Failure can leave a partial repository for
    inspection. Only a successful return identifies a verified reconstruction.
    """
    if any(k in os.environ for k in (
            "GIT_DIR", "GIT_WORK_TREE", "GIT_COMMON_DIR", "GIT_INDEX_FILE",
            "GIT_OBJECT_DIRECTORY", "GIT_ALTERNATE_OBJECT_DIRECTORIES", "GIT_NAMESPACE")):
        raise ValueError("Replay requires an independent Git environment")
    if expected_tip is not None and not re.fullmatch("[0-9a-f]{40}|[0-9a-f]{64}", expected_tip):
        raise ValueError("Expected a full release commit ID")

    events = [(info, message, dict(files)) for info, message, files in events]
    if not events:
        raise ValueError("Empty publication journal")
    records = []
    for metadata, message, files in events:
        name, email, recorded = stamp(metadata)
        if not name or not email or datetime.fromisoformat(recorded).tzinfo is None:
            raise ValueError("Expected a recording identity and time with offset")
        if not isinstance(message, bytes) or not message or not files:
            raise ValueError("Expected a publication message and files")
        for path, body in files.items():
            if (path.is_absolute() or not path.parts or ".." in path.parts
                    or any(part.casefold() in {".git", ".gitattributes"} for part in path.parts)
                    or body is not None and not isinstance(body, bytes)):
                raise ValueError(f"Invalid publication file {path}")
        records.append((message, files, name, email, recorded))

    repo = Path(repository)
    repo.mkdir(mode=0o700)

    def git(*args, **kwargs):
        return subprocess.check_output(["git", "--literal-pathspecs", "-C", repo, *args], **kwargs)

    algorithm = "sha256" if expected_tip and len(expected_tip) == 64 else "sha1"
    git("init", "-q", "-b", "main", f"--object-format={algorithm}")
    for message, files, name, email, recorded in records:
        for path, body in files.items():
            dest = repo / path
            if any((repo / part).is_symlink() for part in (path, *path.parents)):
                raise ValueError(f"Symlink in publication path {path}")
            if body is None:
                dest.unlink()
            else:
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(body)
        git("add", "--", *files)
        env = os.environ.copy()
        for role in ("AUTHOR", "COMMITTER"):
            env[f"GIT_{role}_NAME"] = name
            env[f"GIT_{role}_EMAIL"] = email
            env[f"GIT_{role}_DATE"] = recorded
        git("commit", "-q", "--cleanup=verbatim", "--file=-", input=message, env=env)

    tip = git("rev-parse", "HEAD").decode().strip()
    if expected_tip is not None and tip != expected_tip:
        raise ValueError(f"Rebuilt {tip}, expected {expected_tip}")
    verified_history(repo, events, tip)
    return tip
