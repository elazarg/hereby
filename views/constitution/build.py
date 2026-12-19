"""Join the independently compiled edition to the National Archives transcription."""
from hashlib import sha256
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import sys
from urllib.request import urlopen

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "lawbooks/us-constitution"))
from edition import edition
from provisions import ROMAN, units

TRANSCRIPT = HERE / "transcription.json"
OUTPUT = ROOT / ".lake/us-constitution"
DIGEST = "1b0ef3f1e049baa098383c9176f1cbdd9b4a0f1585cac8370bcb72ec03f5faba"


class Transcript(HTMLParser):
    """Keep plain paragraphs, including the text inside links. Discard HTML."""
    def __init__(self):
        super().__init__()
        self.kind = None
        self.items = []

    def handle_starttag(self, tag, attrs):
        if tag in {"p", "h2", "h3"}:
            self.kind = tag
            self.text = []
        elif tag == "br" and self.kind:
            self.text.append(" ")

    def handle_data(self, data):
        if self.kind:
            self.text.append(data)

    def handle_endtag(self, tag):
        if tag == self.kind:
            self.items.append((tag, " ".join("".join(self.text).split())))
            self.kind = None


def read(slug):
    with urlopen("https://www.archives.gov/founding-docs/" + slug, timeout=30) as response:
        text = response.read().decode("utf-8")
    parser = Transcript()
    parser.feed(text)
    return parser.items


def retrieve():
    result = {}
    keys = iter(k for k in units() if not k.startswith("A."))
    active = False
    for tag, text in read("constitution-transcript"):
        if tag == "p" and text.startswith("We the People"):
            active = True
        if active and tag == "p":
            key = next(keys)
            result[key] = [text]
            if text.startswith("The Ratification of the Conventions of nine States"):
                break
    for slug in ("bill-of-rights-transcript", "amendments-11-27"):
        key = None
        for tag, text in read(slug):
            if tag != "p":
                m = re.fullmatch("AMENDMENT ([XVI]+)", text.upper())
                section = re.fullmatch(r"Section (\d+)\.", text)
                if m:
                    key = "A." + m[1]
                elif key and section:
                    key = "A." + key.split(".")[1] + "." + section[1]
                else:
                    key = None
            elif key and text and not text.startswith(("Passed by Congress", "Note:", "*", "Originally proposed")):
                result.setdefault(key, []).append(text)
                if key in {"A.X", "A.XXVII"}:
                    break
    return result


def transcription():
    return validate(json.loads(TRANSCRIPT.read_text(encoding="utf-8")))


def validate(result):
    keys = list(units())
    unmatched = set(result) ^ set(keys)
    if unmatched:
        raise ValueError(("unmatched provisions", sorted(unmatched)))
    for expected, found in zip(keys, result):
        if expected != found:
            raise ValueError(f"Provisions out of order, expected {expected} and found {found}")
    digest = sha256(json.dumps(result, ensure_ascii=False).encode()).hexdigest()
    if digest != DIGEST:
        raise ValueError(f"Inspect the transcription before updating its digest ({digest})")
    return result


def build():
    data = edition()
    for key, text in transcription().items():
        data["sections"][key]["text"] = text
    data["roman"] = ROMAN
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")
    html = (HERE / "reader.html").read_text().replace("/*DATA*/{}", payload)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    (OUTPUT / "index.html").write_text(html)
    print((OUTPUT / "index.html").relative_to(ROOT))


if __name__ == "__main__":
    if sys.argv[1:] == ["--check-source"]:
        if validate(retrieve()) != transcription():
            raise ValueError("Published text differs from the pinned transcription")
        print("National Archives paragraphs match the pinned transcription.")
    elif sys.argv[1:]:
        raise SystemExit("usage: build.py [--check-source]")
    else:
        build()
