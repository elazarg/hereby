"""Read clauses, check them with Hereby, and optionally render a new draft."""
import argparse
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

from provision import Ground, Interface, LAW, compile_book
from wording import Lexicon


def blocks(source):
    block = []
    for n, raw in enumerate(source.splitlines() + [""], 1):
        if raw.strip():
            block.append((n, raw.strip()))
        elif block:
            yield block
            block = []


def parse(source, lex):
    grounds = []
    for block in blocks(source):
        (n, title), *lines = block
        label = re.fullmatch(r"\[([^\[\]]+)\]", title)
        if not label or not label[1].strip() or len(lines) < 2:
            raise ValueError(f"line {n} needs [label], conclusion and condition")
        label = label[1].strip()
        if any(g.label == label for g in grounds):
            raise ValueError(f"line {n} repeats [{label}]")
        (n, heading), *premises = lines
        heads = [name for name in lex.book.missing if heading == lex.heading(name)]
        if len(heads) != 1:
            raise ValueError(f"line {n} must match exactly one open heading")
        head = lex.book.signatures[heads[0]]
        steps, visible = [], []
        for i, (n, line) in enumerate(premises):
            prefix = lex.grammar["and" if i else "if"] + " "
            if not line.startswith(prefix):
                raise ValueError(f"line {n} must start with {prefix!r}")
            if line.endswith(".") != (i == len(premises) - 1):
                raise ValueError(f"line {n} needs a period only at the end of a ground")
            try:
                step = lex.condition(line[len(prefix):].removesuffix("."), head, steps, visible)
            except ValueError as e:
                raise ValueError(f"line {n} of [{label}] — {e}") from e
            steps.append(step)
            obj = step.selection()
            if obj and obj.kind in ("new", "other"):
                visible.append(obj)
        grounds.append(Ground(label, head.name, tuple(steps)))
    if not grounds:
        raise ValueError("empty draft")
    return tuple(grounds)


def render(grounds, lex, explicit=False):
    clauses = []
    for g in grounds:
        lines = [f"[{g.label}]", lex.heading(g.head)]
        previous = None
        for step in g.conditions:
            word = lex.grammar["and" if previous else "if"]
            lines.append(word + " " + lex.surface(step, None if explicit else previous))
            previous = step
        clauses.append("\n".join(lines) + ".")
    result = "\n\n".join(clauses) + "\n"
    if parse(result, lex) != grounds:
        raise ValueError("printing changed the structure of the draft")
    return result


def explain(source, grounds, book):
    for block, g in zip(blocks(source), grounds, strict=True):
        print(f"[{g.label}]  {book.signatures[g.head].declaration()}")
        origin = {}
        for (n, line), step in zip(block[2:], g.conditions, strict=True):
            print(f"  {n}  {line}")
            obj = step.selection()
            if obj and obj.antecedent:
                print(f"     {obj.kind} — {obj.antecedent} from line {origin[obj.antecedent]}")
            if obj and obj.kind in ("new", "other"):
                origin[obj.variable] = n
            bindings, clause = step.lower(book, named=True)
            print("     " + ("for " + ", ".join(bindings) + "   " if bindings else "") + clause)


def read(path, restore=None):
    source = path.read_text(encoding="utf-8")
    reopen = [block[0][1][1:-1].strip() for block in blocks(source)] if restore else []
    book = Interface(restore or path.with_name("book.law"), reopen)
    lex = Lexicon(path.parent, book, path.suffix[1:])
    grounds = parse(source, lex)
    return source, book, grounds, compile_book(book, grounds)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("draft", type=Path)
    parser.add_argument("--restore", type=Path, metavar="BOOK",
                        help="redraft whole definitions from an existing book by clause label")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--to", metavar="LANG", help="render and reread in this language")
    mode.add_argument("--explain", action="store_true", help="show the contribution of each line")
    mode.add_argument("--compare", nargs=2, metavar=("DRAFT", "QUERY"), help="run law distinguish")
    parser.add_argument("--explicit", action="store_true", help="repeat subjects in --to output")
    args = parser.parse_args()
    if args.explicit and not args.to:
        parser.error("--explicit requires --to")
    try:
        source, book, grounds, compiled = read(args.draft, args.restore)
        if args.to:
            lex = Lexicon(args.draft.parent, book, args.to)
            print(render(grounds, lex, args.explicit), end="")
        elif args.explain:
            explain(source, grounds, book)
        elif args.compare:
            other, query = args.compare
            with TemporaryDirectory() as tmp:
                a, b = Path(tmp) / "first.law", Path(tmp) / "second.law"
                a.write_text(compiled, encoding="utf-8")
                b.write_text(read(Path(other), args.restore)[3], encoding="utf-8")
                return subprocess.run([LAW, "distinguish", a, b, query]).returncode
        else:
            print(compiled, end="")
    except (OSError, ValueError) as e:
        parser.exit(1, f"{e}\n")


if __name__ == "__main__":
    sys.exit(main())
