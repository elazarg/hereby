"""Export one book with an installed Hereby executable and no browser assets."""
import argparse
import json
from pathlib import Path
import subprocess

from reader_data import bundle, payload_of


def export_book(path, law):
    def run(command):
        return subprocess.run([law, command, path], check=True, encoding="utf-8",
                              stdout=subprocess.PIPE).stdout

    return bundle("explorer", dict(title=path.name, model=json.loads(run("explore")), source=run("source")))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("book", type=Path)
    parser.add_argument("--law", default="law", help="Hereby executable (default: law on PATH)")
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    if args.book.resolve() == args.out.resolve():
        parser.error("choose an output distinct from the book")
    try:
        publication = export_book(args.book, args.law)
        args.out.parent.mkdir(exist_ok=True, parents=True)
        args.out.write_text(payload_of(publication) + "\n", encoding="utf-8")
    except subprocess.CalledProcessError as error:
        raise SystemExit(error.returncode) from error
    except (OSError, ValueError) as error:
        parser.error(str(error))
