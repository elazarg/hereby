"""Render a trusted publication offline. No source checkout or evaluator required."""
import argparse
import json
from pathlib import Path

from components import components, extract, reading_script
from reader_data import payload_of, unpack

ROOT = Path(__file__).resolve().parent
EXPLORER = ("circuit.js", "readings.js", "explore.js", "explore.css")
COLLECTION = EXPLORER + (
    "inspect.js", "styles.js", "review.js", "collection.js", "collection.css",
    "reader.js", "reader.css", "query.js", "tree.js", "tree.css",
    "interview.js", "interview.css", "phrasing.js", "reference.js", "bindings.js",
    "relationships.js", "locales.js", "outcomes.js",
)
TEMPLATES = {
    "explorer": ("standalone.html", "/*BOOK*/{}", EXPLORER),
    "collection": ("audit.html", "/*BOOKS*/[]", COLLECTION),
}


def render(data, assets_root=ROOT):
    kind, content = unpack(data)
    filename, slot, assets = TEMPLATES[kind]
    template = (assets_root / filename).read_text(encoding="utf-8")
    if kind == "collection":
        template = template.replace("/*RULEWORDS*/", reading_script(assets_root))
    for asset in assets:
        key = "INSPECTOR" if asset == "inspect.js" else asset.removesuffix(".js").replace(".", "_").upper()
        marker = f"/*{key}*/"
        if template.count(marker) != 1:
            raise ValueError(f"expected one {marker} in {filename}")
        template = template.replace(marker, (assets_root / asset).read_text(encoding="utf-8"))
    template = extract(template, None)
    if template.count(slot) != 1:
        raise ValueError(f"expected one data slot in {filename}")
    return template.replace(slot, payload_of(content))


def main(assets_root=ROOT):
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("publication", type=Path, nargs="?")
    source.add_argument("--components", action="store_true", help="Export trusted projection assets for a custom host")
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    try:
        if args.publication and args.publication.resolve() == args.out.resolve():
            parser.error("choose an output distinct from the publication")
        if args.components:
            output = payload_of(components(assets_root)) + "\n"
        else:
            output = render(json.loads(args.publication.read_text(encoding="utf-8")), assets_root)
        args.out.parent.mkdir(exist_ok=True, parents=True)
        args.out.write_text(output, encoding="utf-8")
    except (ValueError, OSError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
