"""Build a portable Python application from the renderer and its declared assets."""
import argparse
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from components import READING
from render import ROOT, TEMPLATES

ENTRY = b"""import sys
import zipfile
import render

with zipfile.ZipFile(sys.argv[0]) as archive:
    render.main(zipfile.Path(archive))
"""


def pack(destination):
    names = {"embedded.html", "embedded.js", "components.py", "render.py", "reader_data.py", *READING}
    for template, _, assets in TEMPLATES.values():
        names.update([template, *assets])
    destination.parent.mkdir(exist_ok=True, parents=True)
    with ZipFile(destination, "w") as archive:
        # Exclude file timestamps, machine paths and working tree permissions.
        archive.writestr(ZipInfo("__main__.py"), ENTRY)
        for name in sorted(names):
            archive.writestr(ZipInfo(name), (ROOT / name).read_bytes(), compress_type=ZIP_DEFLATED)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    if args.destination.suffix != ".pyz":
        parser.error("choose a .pyz destination")
    pack(args.destination)
