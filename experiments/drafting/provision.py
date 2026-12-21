"""Language-independent draft. All truth conditions are emitted as ordinary Hereby."""
from dataclasses import dataclass
import json
from pathlib import Path
import subprocess

LAW = Path(__file__).resolve().parents[2] / ".lake/build/bin/law"


def hereby(command, text):
    # A path retains the assembly's relative imports. Generated books
    # are self-contained and can be checked entirely on standard input.
    path = text if isinstance(text, Path) else "/dev/stdin"
    data = None if isinstance(text, Path) else text
    result = subprocess.run([LAW, command, path], text=True, input=data, capture_output=True)
    if result.returncode:
        raise ValueError(result.stderr.strip() or result.stdout.strip())
    return result.stdout


@dataclass(frozen=True)
class Signature:
    name: str
    fields: tuple[tuple[str, str], ...]

    def declaration(self):
        return self.name + "(" + ", ".join(f"{x}:{t}" for x, t in self.fields) + ")"

    def call(self, arguments, named=False):
        values = [(f"{key} ← " if named else "") + arguments[key] for key, _ in self.fields]
        return self.name + "(" + ", ".join(values) + ")"


class Interface:
    """Let Hereby parse the book and determine which definitions need grounds."""

    def __init__(self, text, reopen=(), *, heads=()):
        self.source = hereby("source", text)
        book = self.structure = json.loads(hereby("structure", self.source))
        if book["format"] != "hereby.structure/1":
            raise ValueError("expected hereby.structure/1")
        self.signatures = {}
        for r in book["inputs"] + book["relations"]:
            name = r["name"]
            if name in self.signatures:
                raise ValueError(f"multiple declarations for {name}")
            self.signatures[name] = Signature(name, tuple(map(tuple, r["roles"])))
        self.definitions = {r["name"]: r for r in book["relations"]}
        self.missing = tuple(r["name"] for r in book["relations"] if not r["clauses"])
        self.reopened = {}
        if heads:
            if self.missing or set(heads) - self.definitions.keys():
                raise ValueError("projection requires defined headings in a complete book")
            reopen = [c["label"] for name in heads for c in self.definitions[name]["clauses"]]
        if reopen:
            # Reconstruct whole definitions. A typo or partial selection
            # must never silently remove a neighbouring clause.
            for r in book["relations"]:
                labels = [c["label"] for c in r["clauses"]]
                if set(labels).intersection(reopen):
                    if not set(labels).issubset(reopen):
                        raise ValueError(f"incomplete set of grounds for {r['name']}")
                    self.reopened[r["name"]] = labels
            if sorted(reopen) != sorted(label for row in self.reopened.values() for label in row):
                raise ValueError("each draft label must name one existing clause")
            self.missing += tuple(self.reopened)
        if not self.missing:
            raise ValueError("expected a definition awaiting grounds")
        for name in self.missing:
            if self.definitions[name]["coverage"] is not None:
                raise ValueError(f"cannot state the coverage of {name}")
        self.domains = dict(book["types"]["domains"])
        self.sorts = dict(book["types"]["sorts"])

    def values(self, sort):
        kind = self.sorts.get(sort)
        return self.domains.get(kind[1] if kind and kind[0] == "role" else sort, ())


@dataclass(frozen=True)
class Selection:
    """One restricted noun. The restriction is an ordinary call with one open field."""
    kind: str
    predicate: str
    field: str
    anchors: tuple[tuple[str, str], ...]
    variable: str
    antecedent: str | None = None
    minimum: int | None = None

    def restriction(self, book, named=False):
        args = {**dict(self.anchors), self.field: self.variable}
        return book.signatures[self.predicate].call(args, named)


@dataclass(frozen=True)
class Condition:
    predicate: str
    arguments: tuple[tuple[str, str | Selection], ...]
    negative: bool = False

    def selection(self):
        # Only one restricted argument per condition. Two would require
        # another decision about their relative scope.
        found = [x for _, x in self.arguments if isinstance(x, Selection)]
        if len(found) > 1:
            raise ValueError("multiple quantified arguments in one condition")
        return found[0] if found else None

    def lower(self, book, named=False):
        call = book.signatures[self.predicate].call({
            name: arg.variable if isinstance(arg, Selection) else arg
            for name, arg in self.arguments
        }, named)
        obj = self.selection()
        if self.negative:
            if obj and obj.kind != "same":
                raise ValueError("negating a quantified phrase requires explicit scope")
            call = "not " + call
        if not obj or obj.kind == "same":
            return (), call
        sort = dict(book.signatures[obj.predicate].fields)[obj.field]
        variable = f"{obj.variable}:{sort}"
        guard = obj.restriction(book, named)
        if obj.kind == "each":
            return (), f"every {variable} (not {guard} or {call})"
        if obj.kind == "minimum":
            return (), f"count {variable} ({guard} and {call}) >= {obj.minimum}"
        if obj.kind == "other":
            guard += f" and not {obj.variable} = {obj.antecedent}"
        elif obj.kind != "new":
            raise ValueError(f"unknown construction {obj.kind}")
        # A new singular remains visible throughout the ground. Hereby
        # exposes the witnesses of those grounds in its explanations.
        return (variable,), f"{guard} and {call}"


@dataclass(frozen=True)
class Ground:
    label: str
    head: str
    conditions: tuple[Condition, ...]

    def lower(self, book):
        bindings, premises = [], []
        for step in self.conditions:
            names, formula = step.lower(book)
            bindings.extend(names)
            premises.append(formula)
        intro = " for " + ", ".join(bindings) if bindings else ""
        quoted = self.label.replace('"', '""')
        return f'  under "{quoted}"{intro} if ' + " and ".join(premises)


def compile_book(book, grounds):
    # Insert into the canonical listing. No parsing of the client's
    # formulas, evidence, coverage or existing grounds in this experiment.
    groups = {name: [] for name in book.missing}
    for ground in grounds:
        groups[ground.head].append(ground.lower(book))
    for name, lines in groups.items():
        if not lines:
            raise ValueError(f"missing grounds for {name}")
    lines = []
    heads = iter(book.definitions)
    replacing = False
    for line in book.source.split("\n"):
        if replacing and line.startswith("  under "):
            continue
        lines.append(line)
        if line.startswith("define "):
            name = next(heads)
            replacing = name in book.reopened
            if replacing and book.reopened[name] != [g.label for g in grounds if g.head == name]:
                raise ValueError(f"changed labels or order for {name}")
            lines.extend(groups.get(name, ()))
    source = "\n".join(lines)
    hereby("check", source)
    return hereby("source", source)


def fresh(head, position):
    name = f"w{position}"
    while name in dict(head.fields):
        name = "_" + name
    return name
