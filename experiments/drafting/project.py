"""Try the same constructions on existing Hereby definitions. No draft required."""
import argparse
from dataclasses import replace
import json
from pathlib import Path

from draft import render
from provision import Condition, Ground, Interface, Selection, compile_book, fresh, hereby
from wording import Lexicon


def conjuncts(body):
    # Keep both source order and association. Never distribute over 'or'.
    if body[0] == "and":
        yield from conjuncts(body[1])
        yield body[2]
    else:
        yield body


def call(lex, node):
    negative = node[0] == "not"
    if negative:
        node = node[1]
    if node[0] != "call":
        raise ValueError(f"expected an atomic condition, found {node[0]}")
    _, name, terms = node
    if (name, negative) not in lex.patterns:
        raise ValueError(f"missing vocabulary for {'!' if negative else ''}{name}")
    args = []
    for (field, _), (kind, arg) in zip(lex.book.signatures[name].fields, terms, strict=True):
        if kind not in ("role", "value"):
            raise ValueError(f"unsupported term {kind}")
        args.append((field, "@" + arg if kind == "value" else arg))
    return Condition(name, tuple(args), negative)


def recover(lex, head, clause):
    live, steps = {}, []
    pending = {x for x, _ in clause["witnesses"]}
    nodes = list(reversed(list(conjuncts(clause["body"]))))
    while nodes:
        node = nodes.pop()
        uses = {x: replace(s, kind="same", antecedent=x) for x, s in live.items()}
        number = earlier = None
        match node:
            case ["every", x, _, ["or", ["not", restriction], test]]:
                kind = "each"
            case ["compare", "≥", ["count", x, _, ["and", restriction, test]], ["value", n]]:
                kind, number = "minimum", int(n)
            case _:
                test = node
                unseen = [arg for _, arg in call(lex, node).arguments if arg in pending]
                if not unseen:
                    kind = None
                else:
                    kind, x, restriction = "new", unseen[0], node
                    pending.remove(x)
                    if nodes and nodes[-1][0] == "not":
                        match nodes.pop():
                            case ["not", ["equal", ["role", y], ["role", z]]] if x == y and z in live:
                                kind, earlier = "other", z
                            case _:
                                raise ValueError("expected a difference from a previous participant")
                    if not nodes:
                        raise ValueError("no test follows the witness restriction")
                    test = nodes.pop()
        if kind:
            guard = call(lex, restriction)
            if guard.negative:
                raise ValueError("expected a positive noun restriction")
            fields = [f for f, a in guard.arguments if a == x]
            if len(fields) != 1 or (guard.predicate, fields[0]) not in lex.nouns:
                raise ValueError(f"no noun for {x} in {guard.predicate}")
            anchors = tuple((f, a) for f, a in guard.arguments if a != x)
            var = fresh(head, len(steps)+1)
            selection = Selection(kind, guard.predicate, fields[0], anchors, var, earlier, number)
            uses[x] = selection
            if kind in ("new", "other"):
                if var != x:
                    raise ValueError(f"would rename the public witness {x} to {var}")
                live[x] = selection
        atom = call(lex, test)
        step = replace(atom, arguments=tuple((k, uses.get(v, v)) for k, v in atom.arguments))
        if kind and step.selection() != selection:
            raise ValueError("the restricted participant must fill one field of the test")
        steps.append(step)
    return Ground(clause["label"], head.name, tuple(steps))


def local_names(node, stack=()):
    """Ignore only the spellings of local count and universal binders."""
    if not isinstance(node, list):
        return node
    match node:
        case ["role", x] if x in stack:
            return ["local", stack.index(x)]
        case [("every" | "count") as kind, x, sort, body]:
            return [kind, sort, local_names(body, (x,) + stack)]
        case _:
            return [local_names(n, stack) for n in node]


def checked_shape(tree):
    for r in tree["relations"]:
        for clause in r["clauses"]:
            clause["body"] = local_names(clause["body"])
    return tree


def project(path, directory, language, heads, explicit=False):
    book = Interface(path, heads=heads)
    lex = Lexicon(directory, book, language)
    grounds = []
    for name in heads:
        relation = book.definitions[name]
        for clause in relation["clauses"]:
            try:
                grounds.append(recover(lex, book.signatures[name], clause))
            except ValueError as e:
                raise ValueError(f"[{clause['label']}] {e}") from e
    text = render(tuple(grounds), lex, explicit)
    rebuilt = json.loads(hereby("structure", compile_book(book, grounds)))
    if checked_shape(rebuilt) != checked_shape(book.structure):
        raise ValueError("projection changed the book")
    return text


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("book", type=Path)
    parser.add_argument("vocabulary", type=Path)
    parser.add_argument("language")
    parser.add_argument("heads", nargs="+")
    parser.add_argument("--explicit", action="store_true")
    args = parser.parse_args()
    try:
        print(project(args.book, args.vocabulary, args.language, args.heads, args.explicit), end="")
    except (OSError, ValueError) as e:
        parser.exit(1, f"{e}\n")


if __name__ == "__main__":
    main()
