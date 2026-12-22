"""Exercise the publisher and renderer in separate directories, without Lake on PATH."""
import argparse
from copy import deepcopy
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from unittest import TestCase

ROOT = Path(__file__).resolve().parents[1]
VIEWS = ROOT / "views"
sys.path.insert(0, str(VIEWS))
from inspection import add_language
from reader_data import digest, payload_of
from render import TEMPLATES
from pack_reader import pack


def isolated(script, *args, error=None):
    result = subprocess.run([sys.executable, "-B", script, *args], cwd=script.parent,
                            env={**os.environ, "PATH": "", "PYTHONPATH": ""},
                            capture_output=True, text=True)
    if error is None:
        if result.returncode:
            raise AssertionError(result.stderr)
    elif not result.returncode or error not in result.stderr:
        raise AssertionError((error, result.stderr))


def package(directory, names):
    directory.mkdir()
    for name in names:
        shutil.copyfile(VIEWS / name, directory / name)


def check_projection():
    """An aligned translation must preserve the role signatures and paragraphs."""
    def run(command, *args):
        return subprocess.check_output([ROOT / ".lake/build/bin/law", command,
                                        "library/legal/notice.parts", *args], cwd=ROOT, text=True)

    report = json.loads(run("audit", "--json"))
    edition = dict(source=run("source"), tables={t["name"]: t for t in report["tables"]}, styles={})
    add_language(edition, "he", json.loads(run("inspect", "he", "@", "--styles")))
    translation = json.loads(run("inspect", "en", "@", "--styles"))
    bad_roles = deepcopy(translation)
    bad_roles["signatures"].pop()
    bad_order = deepcopy(translation)
    bad_order["blocks"].reverse()
    case = TestCase()
    with case.assertRaisesRegex(ValueError, "signatures"):
        add_language(edition, "en", bad_roles)
    with case.assertRaisesRegex(ValueError, "paragraph alignment"):
        add_language(edition, "en", bad_order)
    add_language(edition, "en", translation)


def check(directory, collection, browser):
    publisher, reader = directory / "publisher", directory / "reader"
    publication = directory / "edition.json"
    if collection:
        # Only the example publisher needs the repository and the Lean example modules.
        subprocess.run([sys.executable, "-B", "views/audit.py", "--export", publication],
                       cwd=ROOT, check=True, stdout=subprocess.PIPE)
        kind = "collection"
    else:
        check_projection()
        package(publisher, ["publish_book.py", "reader_data.py"])
        isolated(publisher / "publish_book.py", ROOT / "library/legal/notice.parts",
                 "--law", ROOT / ".lake/build/bin/law", "--out", publication)
        kind = "explorer"
    _, slot, _ = TEMPLATES[kind]
    reader.mkdir()
    app = reader / "hereby-reader.pyz"
    pack(app)
    component_file = directory / "components.json"
    isolated(app, "--components", "--out", component_file)
    assets = json.loads(component_file.read_text())
    assert assets["format"] == "hereby.projection/1"
    assert assets["circuit"] == (ROOT / "runtime/circuit.js").read_text()
    assert all(assets[key] for key in ("html", "css", "script"))
    output = directory / "index.html"
    args = (app, publication, "--out", output)
    isolated(*args)
    data = json.loads(publication.read_text())
    html = output.read_text()
    assert data["kind"] == kind and payload_of(data["content"]) in html and slot not in html

    def reject(damaged, message):
        publication.write_text(payload_of(damaged))
        isolated(*args, error=message)
        assert output.read_text() == html, "a rejected edition replaced the previous page"

    reject(dict(data, format="hereby.reader/99"), "unsupported reader format")
    reject(dict(data, sha256="0" * 64), "digest mismatch")
    content = data["content"]
    if collection:
        assert {b["language"] for b in content} == {"en", "he"}
        if browser:
            subprocess.run(["node", ROOT / "checks/test-reading.mjs", publication], cwd=ROOT, check=True)
            sample = next(b for b in content if b["id"] == "responses")
            subprocess.run(["node", VIEWS / "check-host.cjs"], check=True, text=True,
                           input=payload_of(dict(assets=assets, book=sample)))
        # A bad citation must not silently focus a neighbouring paragraph.
        gift = next(b for b in content if b["id"] == "gift")
        pins = gift["editions"][0]["citations"]
        pin = next(p for places in pins.values() for p in places if p.get("paragraph") == 2)
        for field, value, message in [("section", -1, "invalid citation section"),
                                      ("paragraph", 1, "wrong citation paragraph")]:
            old = pin[field]
            pin[field] = value
            reject(dict(data, sha256=digest(kind, content)), message)
            pin[field] = old
        # Do not let a malformed patch silently select the last paragraph.
        edition = content[0]["editions"][0]
        edition["styles"]["he"]["versions"][""].append([-1, 0])
        reject(dict(data, sha256=digest(kind, content)), "invalid he wording reference")
        dest = ROOT / ".lake/audit/index.html"
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(output, dest)
    else:
        # A reader must keep working with an earlier publisher, even when
        # today’s producer and consumer have both changed.
        fixture = ROOT / "checks/fixtures/reader/notice-v1.json"
        isolated(app, fixture, "--out", output)
        assert payload_of(json.loads(fixture.read_text())["content"]) in output.read_text()
        assert "חובה.met" in content["source"]
        content["title"] = "</script><p>/*BOOK*/{}"
        publication.write_text(payload_of(dict(data, sha256=digest(kind, content))))
        isolated(*args)
        assert content["title"] not in output.read_text() and payload_of(content) in output.read_text()
        output.write_text(html)
        content["model"]["version"] = 99
        reject(dict(data, sha256=digest(kind, content)), "unsupported exploration model")
    print(f"Standalone {kind} · isolated render, revision and rejection checks passed.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--collection", action="store_true")
    parser.add_argument("--browser", action="store_true", help="Also test a custom projection host in Chromium")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        check(Path(tmp).resolve(), args.collection or args.browser, args.browser)
