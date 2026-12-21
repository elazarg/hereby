"""Bidirectional phrases over a finite vocabulary, independent of the case facts."""
from collections import defaultdict
from itertools import product
from pathlib import Path
import re

from provision import Condition, Selection, fresh

SLOT = re.compile(r"\$\((\w+)\)")
PREFIXED = re.compile(r"((?<!\S)\w+)?\$\((\w+)\)")
KINDS = ("new", "same", "other", "each", "minimum")
FORMS = {"one", "name", "singular", "plural"}


def column(path, language):
    rows = [tuple(part.strip() for part in line.split("|"))
            for line in path.read_text(encoding="utf-8").splitlines()
            if line.strip() and not line.lstrip().startswith("#")]
    if (not rows or rows[0][0] != "language" or language not in rows[0][1:]
            or len(set(rows[0][1:])) != len(rows[0]) - 1):
        raise ValueError(f"{path.name} has no unique {language} column")
    index = rows[0].index(language, 1)
    entries = {}
    for row in rows[1:]:
        if (len(row) != len(rows[0]) or not row[index] or not row[0] or row[0] in entries
                or "‹" in row[index] or "›" in row[index]):
            raise ValueError(f"{path.name} has a bad or duplicate row {row[0]}")
        entries[row[0]] = row[index]
    return entries


def check_slots(pattern, fields):
    if sorted(SLOT.findall(pattern)) != sorted(fields) or "$" in SLOT.sub("", pattern):
        raise ValueError(f"expected one mention of each of {fields} in {pattern}")


def check_construction(key, pattern):
    # One phrase supplies all the anchors. A reference uses only the name.
    slots = SLOT.findall(pattern)
    if key == "same":
        check_slots(pattern, ["name"])
        return
    forms = [k for k in slots if k in FORMS and k != "name"]
    if len(forms) != 1:
        raise ValueError(f"expected one restriction in {key}")
    if key == "other" and "name" in slots:
        forms.append("name")
    check_slots(pattern, forms + (["n"] if key == "minimum" else []))


def fill(pattern, arguments):
    return SLOT.sub(lambda match: arguments[match[1]], pattern)


def bindings(fields, choices):
    """Enumerate phrases for a single application, never assignments to the book."""
    for row in product(*(choices(sort) for _, sort in fields)):
        yield tuple((key, value) for (key, _), value in zip(fields, row))


class Lexicon:
    def __init__(self, folder, book, language):
        self.book = book
        self.load_grammar(language)
        self.load_predicates(column(folder / "words.terms", language))
        nouns = folder / "nouns.terms"
        self.load_nouns(column(nouns, language) if nouns.exists() else {})
        forms = folder / f"forms.{language}"
        self.load_forms(column(forms, language) if forms.exists() else {})

    def load_grammar(self, language):
        self.grammar = column(Path(__file__).with_name("grammar.terms"), language)
        if not {"if", "and"} <= self.grammar.keys():
            raise ValueError("missing connective")
        self.numerals = {int(k.split()[1]) for k in self.grammar if k.startswith("minimum ")}
        self.constructions = set(KINDS) | {f"minimum {n}" for n in self.numerals}
        for key in sorted(self.constructions):
            if key not in self.grammar:
                raise ValueError(f"missing construction {key}")
            check_construction(key, self.grammar[key])
        # Boundary changes depend on the actual noun in this language.
        # A proper name can start with the same letter as an article.
        self.joins, self.features = {}, {}
        for key, text in self.grammar.items():
            if key.startswith("join ") and text != "-":
                for rule in text.split():
                    prefix, start, result = re.split(r"[+=]", rule)
                    self.joins[key[5:], prefix] = start, result

    def load_predicates(self, entries):
        book = self.book
        self.patterns, self.roles, self.values, self.subjects = {}, {}, {}, {}
        for key, text in entries.items():
            parts = key.split()
            if len(parts) == 3 and parts[0] == "role":
                check_slots(text, [])
                self.roles[parts[1], parts[2]] = text
            elif len(parts) == 2 and parts[0] == "value":
                check_slots(text, [])
                self.values[parts[1]] = text
            elif len(parts) == 3 and parts[:2] in (["noun", "role"], ["noun", "value"]):
                self.features[("@" if parts[1] == "value" else "") + parts[2]] = text
            elif len(parts) == 2 and parts[0] == "subject":
                if text != "-":
                    self.subjects[parts[1]] = int(text)
            else:
                name = key.partition("(")[0].removeprefix("!")
                negative = key.startswith("!")
                sig = book.signatures.get(name)
                if not sig or not all(f.isidentifier() for f, _ in sig.fields):
                    raise ValueError(f"expected named fields for {name}")
                actual = key.removeprefix("!").replace(", ", ",")
                if actual != sig.declaration().replace(", ", ",") or (name, negative) in self.patterns:
                    raise ValueError(f"expected a single wording for {sig.declaration()}")
                check_slots(text, [f for f, _ in sig.fields])
                self.patterns[name, negative] = text
        self.terms = {x for x, _ in self.roles} | {"@" + x for x in self.values}
        if len(self.terms) != len(self.roles) + len(self.values) or not self.features.keys() <= self.terms:
            raise ValueError("noun features require a unique declared role or value")
        for name in book.missing:
            if (name, False) not in self.patterns:
                raise ValueError(f"missing head {name}")
            for field in book.signatures[name].fields:
                if field not in self.roles:
                    raise ValueError(f"missing wording for {field} in {name}")
        for name, position in self.subjects.items():
            if (name, False) not in self.patterns or not 1 <= position <= len(book.signatures[name].fields):
                raise ValueError(f"unknown subject in {name}")
            subject = book.signatures[name].fields[position-1][0]
            if not self.patterns[name, False].startswith("$(" + subject + ") "):
                raise ValueError(f"the subject must come first in {name}")
            self.subjects[name] = subject

    def check_noun(self, name, field, tag, pattern):
        # The phrase introducing a noun supplies every other field.
        rest = [x for x, _ in self.book.signatures[name].fields if x != field]
        check_slots(pattern, [] if tag == "name" else rest)

    def load_nouns(self, entries):
        forms = defaultdict(dict)
        self.requests = {}
        for key, value in entries.items():
            tag, label = key.split()
            name, _, field = label.rpartition(".")
            if (name, False) not in self.patterns or field not in dict(self.book.signatures[name].fields):
                raise ValueError(f"unknown noun field {label}")
            if tag == "at":
                if value != "-":
                    self.requests[name, field] = value
            else:
                forms[name, field][tag] = value
        self.nouns = dict(forms)
        for (name, field), parts in forms.items():
            if set(parts) != FORMS:
                raise ValueError(f"incomplete noun {name}.{field}")
            for tag, pattern in parts.items():
                self.check_noun(name, field, tag, pattern)

    def load_forms(self, entries):
        # A form is requested by an occurrence, never by a person's identity.
        self.variants = {}
        for key, text in entries.items():
            form, target, part = key.split(maxsplit=2)
            name, _, field = target.rpartition(".")
            if form not in self.requests.values():
                raise ValueError(f"unrequested form in {key}")
            if target in ("role", "value"):
                if ("@" if target == "value" else "") + part not in self.terms:
                    raise ValueError(f"unknown participant in {key}")
                check_slots(text, [])
            elif (name, field) not in self.nouns:
                raise ValueError(f"unknown noun in {key}")
            elif part in FORMS:
                self.check_noun(name, field, part, text)
            elif part in self.constructions:
                check_construction(part, text)
            else:
                raise ValueError(f"unknown form in {key}")
            self.variants[key] = text

    def realize(self, pattern, name, args):
        sorts = dict(self.book.signatures[name].fields)

        def slot(match):
            prefix, key = match.groups()
            arg = args[key]
            word = self.term(arg, sorts[key], self.requests.get((name, key)))
            rule = self.joins.get((self.features.get(arg), prefix))
            if rule and word.startswith(rule[0]):
                return rule[1] + word[len(rule[0]):]
            return (prefix or "") + word
        return PREFIXED.sub(slot, pattern)

    def heading(self, name):
        fields = self.book.signatures[name].fields
        phrase = self.realize(self.patterns[name, False], name, {x: x for x, _ in fields})
        return phrase[:1].upper() + phrase[1:]

    def phrase(self, obj, form=None):
        key = f"minimum {obj.minimum}" if obj.minimum in self.numerals else obj.kind
        prefix = f"{form} {obj.predicate}.{obj.field} "
        if form and prefix + key not in self.variants:
            raise ValueError(f"missing form {prefix}{key}")
        pattern = self.variants[prefix + key] if form else self.grammar[key]
        forms = self.nouns[obj.predicate, obj.field]
        words = {}
        for part in SLOT.findall(pattern):
            if part == "n":
                words[part] = str(obj.minimum)
            else:
                word = self.variants.get(prefix + part, forms[part])
                words[part] = self.realize(word, obj.predicate, dict(obj.anchors))
        return fill(pattern, words)

    def term(self, arg, sort, form):
        if isinstance(arg, Selection):
            return self.phrase(arg, form)
        if form:
            key = f"{form} value {arg[1:]}" if arg.startswith("@") else f"{form} role {arg}"
            if key not in self.variants:
                raise ValueError(f"missing form {key}")
            return self.variants[key]
        try:
            if arg.startswith("@"):
                return self.values[arg[1:]]
            return self.roles[arg, sort]
        except KeyError as e:
            raise ValueError(f"missing name for {arg} of sort {sort}") from e

    def surface(self, condition, previous=None):
        name = condition.predicate
        args = dict(condition.arguments)
        pattern = self.patterns[name, condition.negative]
        subject = self.subject(condition)
        # Only an identical, previously stated subject licenses ellipsis.
        if previous and isinstance(subject, str) and subject == self.subject(previous):
            pattern = pattern.split(" ", 1)[1]
        return self.realize(pattern, name, args)

    def subject(self, condition):
        key = self.subjects.get(condition.predicate)
        if key and self.patterns[condition.predicate, condition.negative].startswith("$(" + key + ") "):
            return dict(condition.arguments)[key]
        return None

    def choices(self, head, sort):
        roles = [key for key, t in head.fields if t == sort]
        constants = ["@" + k for k in self.values if k in self.book.values(sort)]
        return roles + constants

    def selections(self, head, visible, variable, numbers):
        for (name, field), kind in product(self.nouns, KINDS):
            sig = self.book.signatures[name]
            sort = dict(sig.fields)[field]
            prior = [s for s in visible if (s.predicate, s.field) == (name, field)]
            if kind == "same":
                for s in prior:
                    yield sort, Selection(kind, name, field, s.anchors, s.variable, s.variable)
                continue
            fields = [(x, t) for x, t in sig.fields if x != field]
            for anchors in bindings(fields, lambda t: self.choices(head, t)):
                if kind == "other":
                    for s in prior:
                        if s.anchors == anchors:
                            yield sort, Selection(kind, name, field, anchors, variable, s.variable)
                elif kind == "minimum":
                    for n in numbers:
                        yield sort, Selection(kind, name, field, anchors, variable, minimum=n)
                else:
                    yield sort, Selection(kind, name, field, anchors, variable)

    def condition(self, text, head, steps, visible):
        # Slot numbers, names, roster order and proximity never break a tie.
        variable = fresh(head, len(steps)+1)
        numbers = self.numerals | {int(x) for x in re.findall("[0-9]+", text)}
        options = defaultdict(list)
        for sort, obj in self.selections(head, visible, variable, numbers):
            options[sort].append(obj)
        matches = {}
        previous = steps[-1] if steps else None
        candidates = set()
        for name, negative in self.patterns:
            fields = self.book.signatures[name].fields
            nouns = {}
            for field, sort in fields:
                form = self.requests.get((name, field))
                if (sort, form) not in matches:
                    matches[sort, form] = [o for o in options[sort] if self.phrase(o, form) in text]
                nouns[field] = matches[sort, form]
            for focus in [None] + [f for f in nouns if nouns[f]]:
                # At most one position takes a restricted noun. Other
                # positions can mention any compatible heading role or value.
                choices = [nouns[f] if f == focus else self.choices(head, t) for f, t in fields]
                for row in product(*choices):
                    args = tuple((f, x) for (f, _), x in zip(fields, row))
                    call = Condition(name, args, negative)
                    noun = call.selection()
                    if negative and noun and noun.kind != "same":
                        continue
                    if text == self.surface(call) or text == self.surface(call, previous):
                        candidates.add(call)
        if not candidates:
            raise ValueError(f"no well-scoped reading of {text!r}")
        if len(candidates) != 1:
            readings = sorted(c.lower(self.book)[1] for c in candidates)
            raise ValueError(f"ambiguous phrase or antecedent in {text!r} — " + " / ".join(readings))
        return next(iter(candidates))
