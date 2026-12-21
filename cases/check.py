#!/usr/bin/env python3
"""Run the curated source cases against the `law` command.

    python3 -B cases/check.py [case ...] [--no-build] [--verbose] [--strict]

A case is a directory holding one or more `*.cases` files. The format is
described in cases/README.md. Expected answers come from the cited source,
never from the engine, so a failure is either a wrong encoding, an engine
defect or a missing capability. A line starting with `!` is a check the
engine is known to fail today: it runs, counts as a gap, and is reported the
day it passes. A line starting with `~` records an expectation the notation
cannot yet express. It is counted and never executed.
"""
import argparse
import itertools, json, os, re, subprocess, sys, tempfile
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BIN = os.environ.get("LAW", os.path.join(ROOT, ".lake", "build", "bin", "law"))
WORDS = {k: k for k in ("vary", "yes", "no", "not")}


class Failure(Exception):
    pass


def lexicon(path):
    words = dict(WORDS)
    if path:
        for line in Path(path).read_text(encoding="utf-8").split("\n"):
            parts = line.split("#")[0].split()
            if len(parts) == 2 and parts[0] in words:
                words[parts[0]] = parts[1]
    return words


def law(args, lex=None):
    cmd = [BIN] + (["--lexicon", lex] if lex else []) + args
    done = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT)
    return done.returncode, done.stdout.strip(), done.stderr.strip()


def close(lines, words, values):
    """Replace every `vary cell = [not] name` whose name has a value."""
    vary = re.compile(r"^(\s*)%s\s+(.*?)\s*=\s*(?:(%s)\s+)?(\S+)\s*$"
                      % (re.escape(words["vary"]), re.escape(words["not"])))
    out = []
    for line in lines:
        m = vary.match(line.split("#")[0].rstrip())
        if m and m.group(4) in values:
            truth = values[m.group(4)] != bool(m.group(3))
            out.append("%s%s %s" % (m.group(1), words["yes" if truth else "no"], m.group(2)))
        else:
            out.append(line)
    return out


def findings(lines, words):
    vary = re.compile(r"^\s*%s\s+.*=\s*(?:%s\s+)?(\S+)\s*$"
                      % (re.escape(words["vary"]), re.escape(words["not"])))
    names = []
    for line in lines:
        m = vary.match(line.split("#")[0].rstrip())
        if m and m.group(1) not in names:
            names.append(m.group(1))
    return names


def formula(text, names):
    """A condition over finding or report names: and, or, not, parentheses."""
    tokens = re.findall(r"\[[^\]]*\]|\(|\)|[^\s()]+", text)
    code = []
    for t in tokens:
        if t in ("and", "or", "not", "(", ")"):
            code.append(t)
        elif t in ("true", "false"):
            code.append(t.capitalize())
        elif t in names:
            code.append("v[%r]" % t)
        else:
            raise Failure("unknown name %s in expected condition" % t)
    source = " ".join(code)
    return lambda v: bool(eval(source, {"__builtins__": {}}, {"v": v}))


def settings(names):
    if len(names) > 10:
        raise Failure("too many parameters to tabulate")
    for bits in itertools.product([False, True], repeat=len(names)):
        yield dict(zip(names, bits))


def parameter(item):
    """Named settings use the case notation. Unnamed ones keep their kind."""
    if isinstance(item, dict) and len(item) == 1:
        kind, name = next(iter(item.items()))
        if isinstance(name, str) and name:
            if kind == "finding":
                return name
            if kind == "provision":
                return "[" + name + "]"
            if kind == "pending":
                return (kind, name)
        if (kind == "provider" and isinstance(name, dict) and set(name) == {"key", "subject"}
                and all(isinstance(v, str) and v for v in name.values())):
            return (kind, name["key"], name["subject"])
    raise Failure(f"invalid answer parameter: {item}")


def decision_parameter(tree):
    if not isinstance(tree, dict) or "yes" not in tree or "no" not in tree:
        raise Failure(f"invalid decision tree: {tree}")
    return {k: v for k, v in tree.items() if k not in ("yes", "no")}


def evaluate(tree, values, *, reports=False):
    """Read one leaf without changing the alternatives available inside a rule."""
    while not isinstance(tree, bool):
        if reports:
            if not isinstance(tree, dict) or set(tree) != {"report", "yes", "no"}:
                raise Failure(f"invalid report tree: {tree}")
            key = tree["report"]
        else:
            key = parameter(decision_parameter(tree))
        if key not in values:
            raise Failure(f"unexpected parameter in answer: {key}")
        tree = tree["yes" if values[key] else "no"]
    return tree


def atom_word(name):
    """Spell a raw name as in Law.Atom.text."""
    return "\\" + name if name.startswith("\\") else name


def atom(text):
    # The question parser consumes one leading escape. A nonbreaking
    # space belongs to the name, even next to a comma or parenthesis.
    def word(token):
        return atom_word(token.strip(" \t\r\n").removeprefix("\\"))
    name, opening, rest = text.strip(" \t\r\n").partition("(")
    if not opening or not rest.endswith(")"):
        raise Failure("expected a question with arguments")
    return word(name) + "(" + ", ".join(map(word, rest[:-1].split(","))) + ")"


def replay(witness, names, disagreement, before, after):
    """Check the path and the reported outcomes in the original open books."""
    if not isinstance(witness, dict) or not isinstance(witness.get("settings"), list):
        raise Failure("missing or malformed disagreement witness")
    given = {}
    for part in witness["settings"]:
        if (not isinstance(part, dict) or part.get("finding") not in names or
                part["finding"] in given or not isinstance(part.get("value"), bool)):
            raise Failure("bad witness setting: %s" % part)
        given[part["finding"]] = part["value"]
    # Every completion must witness a real disagreement. The displayed
    # outcomes use the engine's false default for unspecified findings.
    for extra in settings([name for name in names if name not in given]):
        if not evaluate(disagreement, {**given, **extra}):
            raise Failure("witness does not guarantee disagreement: %s" % given)
    values = dict.fromkeys(names, False)
    values.update(given)
    if (witness.get("before") is not evaluate(before, values) or
            witness.get("after") is not evaluate(after, values)):
        raise Failure("witness outcomes do not replay: %s" % witness)


def parse_check(line):
    split = line.rpartition if line.startswith("value ") else line.partition
    command, separator, want = split(" = ")
    if not separator or not command.strip(" \t") or not want.strip(" \t"):
        raise Failure("missing expectation in: " + line)
    kind, _, rest = command.strip(" \t").partition(" ")
    return kind, rest, want.strip(" \t")


def question_args(rest):
    m = re.match(r"[ \t]*([^ \t\r\n(]+\(.*?\))[ \t]*(.*)$", rest)
    if not m:
        raise Failure("expected a result such as name(args)")
    return m.group(1), question_options(m.group(2))


def question_options(text):
    """An option takes one value. Clause labels may have spaces or start with --."""
    args = []
    while text:
        key, _, tail = text.partition(" ")
        if key not in ("--vary", "--without", "--all", "--some") or not tail.strip():
            raise Failure("expected a question option and its value")
        fields = re.split(r" +(?=--(?:all|some|vary|without)(?: |$))", tail.strip(), maxsplit=1)
        args.extend([key, fields[0]])
        text = fields[1] if len(fields) == 2 else ""
    return args


def verification_paths(case, request):
    """Several scenarios may share a contract while requiring different rosters."""
    fields = request.split()
    if len(fields) == 1:
        contract, inventory = fields[0], fields[0] + ".json"
    elif len(fields) == 3 and fields[1] == "--expect":
        contract, inventory = fields[0], fields[2]
    else:
        raise Failure("expected verify CONTRACT [--expect INVENTORY]")
    return os.path.join(case, contract), os.path.join(case, inventory)


def verified_failures(result, book, source, code):
    """These requests use the reference evaluator on a flattened book with one explicit contract."""
    status = "counterexample" if code == 2 else "verified"
    if result["book"] != book:
        raise Failure("verification answered for a different book")
    expected = dict(format="law.verify/1", status=status, selection="explicit",
                    backend="reference", method="reference", skipped=[])
    if any(result[key] != value for key, value in expected.items()):
        raise Failure("wrong verification result or selection")
    if "failure" in result or "diagnostic" in result:
        raise Failure("verification returned both a result and an error")
    entry, = result["contracts"]
    inventory, = result["obligations"]
    if entry["source"] != source or not entry["properties"]:
        raise Failure("expected property checks for " + source)
    declarations = inventory["declarations"]
    if not isinstance(declarations, list) or not all(isinstance(x, str) for x in declarations):
        raise Failure("invalid contract declarations")
    signatures = sum(x.startswith(("define ", "input ")) for x in declarations)
    for key, value in (("signatures", signatures), ("declarations", len(declarations))):
        if type(entry[key]) is not int or entry[key] != value:
            raise Failure("wrong verification count for " + key)

    def coverage(properties):
        seen = {}
        for prop in properties:
            name, n = prop["name"], prop["tuples"]
            if not isinstance(name, str) or not name or name in seen or type(n) is not int or n < 1:
                raise Failure("invalid or duplicate property in verification")
            seen[name] = n
        return seen

    if coverage(inventory["properties"]) != coverage(entry["properties"]):
        raise Failure("verification omitted a property or changed its coverage")
    failures = []
    for prop in entry["properties"]:
        counterexample = prop["failure"]
        if type(prop["checked"]) is not int or not 0 < prop["checked"] <= prop["tuples"]:
            raise Failure("invalid verification counts")
        if counterexample is None:
            if prop["checked"] != prop["tuples"]:
                raise Failure("property check stopped early")
            continue
        target = counterexample["tuple"]
        if counterexample["replayed"] is not True or not target.startswith(atom_word(prop["name"]) + "("):
            raise Failure("expected a replayed failure of " + prop["name"])
        values = counterexample["settings"]
        if not isinstance(values, list):
            raise Failure("expected a list of counterexample settings")
        seen = set()
        for item in values:
            key = parameter({k: v for k, v in item.items() if k != "value"})
            if key in seen or type(item["value"]) is not bool:
                raise Failure("invalid counterexample setting")
            seen.add(key)
        failures.append(target)
    if bool(failures) != (code == 2):
        raise Failure("verification status and failures disagree")
    return failures


class Scenario:
    def __init__(self, case, name, base, lex):
        self.case, self.name, self.base, self.lex = case, name, base, lex
        self.facts, self.checks, self.pending, self.gaps = [], [], [], []
        self.words = lexicon(lex)
        self.admitted = None

    def write(self, tmp, lines, tag="book"):
        path = os.path.join(tmp, tag + ".law")
        with open(path, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
        return path

    def source(self, files):
        lines = []
        for name in files:
            path = os.path.join(self.case, name)
            if name.endswith(".parts"):
                code, source, err = law(["source", path], self.lex)
                if code:
                    raise Failure(err or source)
                lines += source.splitlines()
            else:
                with open(path, encoding="utf-8") as f:
                    lines += f.read().split("\n")
        return lines + self.facts

    def verdict(self, tmp, lines, query, flags):
        code, out, err = law(["ask", self.write(tmp, lines), query] + flags, self.lex)
        if code != 0:
            raise Failure(err or out)
        return out

    def json_result(self, *args):
        flag = "--full-json" if args[0] == "ask" else "--json"
        code, out, err = law([*args, flag], self.lex)
        if code:
            raise Failure(err or out)
        try:
            return json.loads(out)
        except json.JSONDecodeError as exc:
            raise Failure("invalid %s response: %s" % (args[0], exc)) from exc

    def answer(self, path, query, flags, names, *, grounds=False):
        """Read an answer to exactly this question, including its free inputs."""
        data = self.json_result("why" if grounds else "ask", path, query, *flags)
        options = {key: [] for key in ("all", "some", "vary", "without")}
        for flag, value in zip(flags[::2], flags[1::2]):
            options[flag.removeprefix("--")].append(value)
        if (not isinstance(data, dict) or not isinstance(data.get("parameters"), list)
                or "domain" not in data or "condition" not in data):
            raise Failure("expected a complete answer")
        if data.get("target") != atom(query) or any(data.get(k) != v for k, v in options.items()):
            raise Failure("answer to a different question")
        fields = {"target", "parameters", "condition", "domain", *options}
        if grounds:
            fields.add("grounds")
        if set(data) != fields:
            raise Failure("unexpected complete answer fields")
        hidden = options["all"] + options["some"]
        free = [n for n in names if n not in hidden] + ["[" + v + "]" for v in options["vary"]]
        roster = set()
        for item in data["parameters"]:
            key = parameter(item)
            if (key in roster or ("finding" in item and (key not in names or key in hidden))
                    or ("provision" in item and item["provision"] not in options["vary"])):
                raise Failure(f"duplicate or unexpected free parameter: {key}")
            roster.add(key)

        # Even a branch reachable only outside the domain must not require
        # a hidden finding. Unused parameters can remain in a focused query.
        used = []

        def inspect(tree):
            if isinstance(tree, bool):
                return
            item = decision_parameter(tree)
            if item not in data["parameters"]:
                raise Failure(f"undeclared decision input: {item}")
            key = parameter(item)
            if key not in used:
                used.append(key)
            inspect(tree["no"])
            inspect(tree["yes"])

        inspect(data["domain"])
        inspect(data["condition"])
        if grounds:
            if hidden or not isinstance(data.get("grounds"), list):
                raise Failure("expected direct applications before quantification")
            for row in data["grounds"]:
                if not isinstance(row, dict) or set(row) != {"label", "witnesses", "condition"}:
                    raise Failure("invalid ground")
                inspect(row["condition"])
        return data, free, used

    def admitted_settings(self, data, free, used, *, formula_expected=False):
        # A constant can be about a large book. Tabulate the inputs read
        # by either tree, plus every named setting in the case expectation.
        names = free if formula_expected or self.admitted is not None else []
        for values in settings(list(dict.fromkeys(names + used))):
            # Both quantifiers retain settings with at least one completion.
            # Never let the returned domain decide which expectations to skip.
            admitted = self.admitted is None or any(
                all(k not in values or values[k] == b for k, b in world.items())
                for world in self.admitted)
            if evaluate(data["domain"], values) != admitted:
                raise Failure(f"wrong projected domain for {values} (check ? admissible)")
            if admitted:
                yield values

    def admissible(self, tmp, want):
        """Check the expected domain independently, including every exclusion."""
        lines = self.source(self.base)
        names = findings(lines, self.words)
        test = formula(want, names)
        tree = self.json_result("possible", self.write(tmp, lines))
        admitted = []
        for values in settings(names):
            path = self.write(tmp, close(lines, self.words, values))
            code, out, err = law(["check", path], self.lex)
            if code and "no admissible world" not in err:
                raise Failure(err or out)
            expected = test(values)
            if expected != (code == 0) or evaluate(tree, values) != expected:
                raise Failure("unexpected admissibility for %s" % values)
            if expected:
                admitted.append(values)
        if not admitted:
            raise Failure("use an explicit error check for contradictory assumptions")
        self.admitted = admitted

    def ask(self, tmp, query, flags, want):
        lines = self.source(self.base)
        if want == "error":
            raise Failure("expected error text")
        if want.startswith("error "):
            code, out, err = law(["ask", self.write(tmp, lines), query] + flags, self.lex)
            if code == 0:
                raise Failure("expected an error, got %s" % out)
            if want[5:].strip() not in err + out:
                raise Failure("another error: %s" % (err or out))
            return
        data, free, used = self.answer(self.write(tmp, lines), query, flags, findings(lines, self.words))
        tree = data["condition"]
        test = symbolic = None
        # A printed key alone cannot distinguish the opposite polarity,
        # another subject or dependence on a second input.
        single = re.fullmatch(r"(not )?(pending|awaiting) (.+)", want)
        if single:
            negative, kind, key = single.groups()
            expected = {"yes": not negative, "no": bool(negative)}
            if kind == "pending":
                expected["pending"] = atom(key)
            else:
                gate, _, subject = key.partition(" for ")
                expected["provider"] = {"key": atom(gate), "subject": atom(subject or query)}
            if tree != expected:
                raise Failure("expected %s, got %s" % (expected, tree))
        else:
            symbolic = self.verdict(tmp, lines, query, flags)
            if want in ("always", "never"):
                if symbolic != want:
                    raise Failure("expected %s, got %s" % (want, symbolic))
            elif want == "open":
                if symbolic in ("always", "never"):
                    raise Failure("expected an open answer, got %s" % symbolic)
            else:
                test = formula(want, free)

        seen = set()
        for values in self.admitted_settings(data, free, used, formula_expected=test is not None):
            got = "always" if evaluate(tree, values) else "never"
            seen.add(got)
            if test is not None:
                target = "always" if test(values) else "never"
                if got != target:
                    setting = ", ".join("%s=%s" % (k, "yes" if b else "no") for k, b in values.items())
                    raise Failure("with %s expected %s, got %s" % (setting or "no findings", target, got))
        if symbolic is not None:
            constant = len(seen) == 1
            if constant != (symbolic in ("always", "never")) or (constant and symbolic not in seen):
                raise Failure("symbolic answer %s disagrees with its leaves" % symbolic)

    def why(self, tmp, query, flags, want):
        expected = [] if want == "none" else [g.strip() for g in want.split(";")]
        if any(not g or g == "none" for g in expected):
            raise Failure("expected a list of grounds or none")
        lines = self.source(self.base)
        answer, free, used = self.answer(self.write(tmp, lines), query, flags,
                                          findings(lines, self.words), grounds=True)
        ground = {}
        for row in answer["grounds"]:
            label, bindings = row.get("label"), row.get("witnesses")
            if (not isinstance(label, str) or not label or not isinstance(bindings, list)
                    or not all(isinstance(pair, list) and len(pair) == 2
                               and all(isinstance(x, str) and x for x in pair) for pair in bindings)
                    or len({pair[0] for pair in bindings}) != len(bindings)):
                raise Failure("invalid ground label or witness bindings")
            witness = ", ".join(f"{role}={value}" for role, value in bindings)
            name = label + (f" [{witness}]" if witness else "")
            if (name in ground or name.endswith("!") or name == "none"
                    or re.search(r" \[[^\]]*=.*\]$", label)):
                raise Failure(f"ambiguous ground in case notation: {name}")
            ground[name] = (label, row["condition"])
        names = {g.removesuffix("!").strip() for g in expected}
        if len(names) != len(expected):
            raise Failure("duplicate expected ground")
        # Test the support law even if a damaged report has removed the
        # last occurrence of a provision or provider from its trees.
        providers = [parameter(p) for p in answer["parameters"]
                     if p.get("provider", {}).get("subject") == answer["target"]]
        switches = [parameter(p) for p in answer["parameters"] if "provision" in p]
        possible, certain = set(), set(ground)
        for values in self.admitted_settings(answer, free, used + providers + switches):
            active = {name for name, (_, tree) in ground.items() if evaluate(tree, values)}
            holds = evaluate(answer["condition"], values)
            if active and not holds:
                raise Failure(f"active ground for a negative answer at {values}")
            if holds and not active and not any(values[p] for p in providers):
                raise Failure(f"positive answer has neither a ground nor a provider at {values}")
            for name in active:
                label = ground[name][0]
                if (label in answer["without"] or
                        (label in answer["vary"] and not values.get("[" + label + "]"))):
                    raise Failure(f"active ground for a disabled provision at {values}")
            possible.update(active)
            certain.intersection_update(active)
        if possible != names:
            raise Failure("expected grounds %s, got %s" % (sorted(names), sorted(possible)))
        for g in expected:
            if g.endswith("!") and g[:-1].strip() not in certain:
                raise Failure("ground %s is not certain" % g)

    def policy(self, tmp, action, reports):
        code, out, err = law(["plan", self.write(tmp, self.source(self.base)), action] + reports, self.lex)
        if code != 0:
            raise Failure(err or out)
        if not out.startswith(("policy exists", "no policy")):
            raise Failure("unexpected plan result: %s" % out)
        return out.startswith("policy exists")

    def plan(self, tmp, action, reports, want):
        if want not in ("policy", "none"):
            raise Failure("expected policy or none")
        got = self.policy(tmp, action, reports)
        if got != (want == "policy"):
            raise Failure("expected %s, got %s" % (want, "policy" if got else "none"))

    def reports(self, tmp, action, names, want):
        test = formula(want, names)
        tree = self.json_result("reports", self.write(tmp, self.source(self.base)), action, *names)
        for values in settings(names):
            chosen = [name for name in names if values[name]]
            expected = test(values)
            if evaluate(tree, values, reports=True) != expected:
                raise Failure("wrong reports condition for %s" % (chosen or "no reports"))
            if self.policy(tmp, action, chosen) != expected:
                raise Failure("plan disagrees with reports for %s" % (chosen or "no reports"))

    def distinguish(self, tmp, other, query, want):
        mine, theirs = self.source(self.base), self.source([other])
        a, b = self.write(tmp, mine), self.write(tmp, theirs, "other")
        result = self.json_result("distinguish", a, b, query)
        fields = {"target", "beforeDomain", "afterDomain", "domain", "lost", "gained",
                  "disagreement", "witness"}
        if not isinstance(result, dict) or not fields.issubset(result):
            raise Failure("incomplete comparison: %s" % result)
        if result["target"] != atom(query):
            raise Failure("wrong comparison target: %s" % result["target"])
        # Ask each book separately. Settling the facts in advance can change
        # an across question, and either book can restrict the shared records.
        left, right = (self.json_result("possible", path) for path in (a, b))
        first, second = findings(mine, self.words), findings(theirs, self.words)
        lhs, _, _ = self.answer(a, query, [], first)
        rhs, _, _ = self.answer(b, query, [], second)
        before, after = lhs["condition"], rhs["condition"]
        free = list(dict.fromkeys(first + second))
        test = None if want in ("agree", "differ") else formula(want, free)
        common, some = False, False
        for values in settings(free):
            x, y = evaluate(left, values), evaluate(right, values)
            if evaluate(lhs["domain"], values) != x or evaluate(rhs["domain"], values) != y:
                raise Failure(f"ask and possible disagree on domain for {values}")
            both = x and y
            differs = both and evaluate(before, values) != evaluate(after, values)
            for key, expected in (("beforeDomain", x), ("afterDomain", y),
                                  ("domain", both), ("lost", x and not y),
                                  ("gained", y and not x), ("disagreement", differs)):
                if evaluate(result[key], values) != expected:
                    raise Failure("wrong %s for %s" % (key, values))
            if both and test is not None and differs != test(values):
                raise Failure("unexpected comparison for %s" % values)
            common |= both
            some |= differs
        if not common:
            raise Failure("comparison succeeded with no common admissible record")
        if test is None and some != (want == "differ"):
            raise Failure("expected the books to %s" % want)
        if some:
            replay(result["witness"], free, result["disagreement"], before, after)
        elif result["witness"] is not None:
            raise Failure("unexpected witness for agreement")

    def roundtrip(self, tmp, want):
        """Transcribe to the default vocabulary and back. Nothing may change."""
        if want != "same":
            raise Failure("expected roundtrip = same")
        lines = self.source(self.base)
        code, plain, err = law(["transcribe", self.write(tmp, lines), "-"], self.lex)
        if code != 0:
            raise Failure(err or plain)
        code, back, err = law(["transcribe", self.write(tmp, plain.split("\n"), "plain"), self.lex])
        if code != 0:
            raise Failure(err or back)
        if back.strip() != "\n".join(lines).strip():
            raise Failure("the book changed in transcription")
        code, original, err = law(["run", self.write(tmp, lines)], self.lex)
        if code:
            raise Failure("original run failed: " + (err or original))
        code, translated, err = law(["run", self.write(tmp, plain.split("\n"), "plain")])
        if code:
            raise Failure("transcribed run failed: " + (err or translated))
        if not original or original != translated:
            raise Failure("the transcribed book gives other answers")

    def build(self, tmp, want):
        if want != "ok" and not want.startswith("error "):
            raise Failure("expected check = ok or check = error TEXT")
        code, out, err = law(["check", self.write(tmp, self.source(self.base))], self.lex)
        if want == "ok":
            if code != 0:
                raise Failure(err or out)
            return
        needle = want[len("error"):].strip()
        if code == 0:
            raise Failure("expected the book to be rejected")
        if needle not in err + out:
            raise Failure("rejected for another reason: %s" % (err or out))

    def verify(self, tmp, request, want):
        expected = [] if want == "ok" else [x.strip(" \t") for x in want.removeprefix("fails ").split(";")]
        if expected and (not want.startswith("fails ") or not all(expected)):
            raise Failure("expected ok or fails followed by tuples")
        source, inventory = verification_paths(self.case, request)
        try:
            reviewed = json.loads(Path(inventory).read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            raise Failure(f"cannot read reviewed inventory {inventory} · {exc}") from exc
        if not isinstance(reviewed, list) or len(reviewed) != 1:
            raise Failure(f"expected one contract in the inventory array {inventory}")
        # A case directory can contain several scenarios using the same
        # contract. Even a valid reply for an earlier scenario must fail.
        with tempfile.TemporaryDirectory(dir=tmp) as folder:
            path = self.write(folder, self.source(self.base))
            code, out, err = law(["verify", path, source, "--expect", inventory, "--json"], self.lex)
        if code not in (0, 2):
            try:
                detail = json.loads(out)["diagnostic"]
            except (ValueError, KeyError, TypeError):
                detail = err or out or "verification failed"
            raise Failure(f"verify {request} · {detail}")
        try:
            result = json.loads(out)
            failures = verified_failures(result, path, source, code)
            if result["obligations"] != reviewed:
                raise Failure("verification differs from the reviewed inventory")
            if sorted(failures) != sorted(expected):
                raise Failure(f"expected failures {expected}, received {failures}")
        except (ValueError, KeyError, TypeError, AttributeError) as exc:
            raise Failure(f"invalid verification report for {source}") from exc

    def run(self, tmp, line):
        kind, rest, want = parse_check(line)
        parts = rest.split()
        if kind in ("check", "roundtrip", "admissible") and parts:
            raise Failure("unexpected arguments to " + kind)
        if kind == "value":
            code, out, err = law(["value", self.write(tmp, self.source(self.base)), rest], self.lex)
            if code or out.split() != [want, "always"]:
                raise Failure(err or "expected a fixed value of %s, received %s" % (want, out))
        elif kind == "verify":
            self.verify(tmp, rest, want)
        elif kind == "admissible":
            self.admissible(tmp, want)
        elif kind in ("ask", "why"):
            query, args = question_args(rest)
            (self.ask if kind == "ask" else self.why)(tmp, query, args, want)
        elif kind == "plan":
            if not parts:
                raise Failure("missing action for plan")
            self.plan(tmp, parts[0], parts[1:], want)
        elif kind == "inquire":
            policy = self.json_result("inquire", self.write(tmp, self.source(self.base)), *parts)
            got = "none" if policy is None else str(policy["maxRequests"])
            if got != want:
                raise Failure("expected worst-case requests %s, got %s" % (want, got))
        elif kind == "reports":
            self.reports(tmp, parts[0], parts[1:], want)
        elif kind == "distinguish":
            comparison = re.split(r"[ \t]+", rest.strip(" \t"), maxsplit=1)
            if len(comparison) != 2:
                raise Failure("expected a second book and a question")
            other, query = comparison
            self.distinguish(tmp, other, query, want)
        elif kind == "roundtrip":
            self.roundtrip(tmp, want)
        elif kind == "check":
            self.build(tmp, want)
        else:
            raise Failure("unknown check " + kind)


def read(case, path):
    base, lex, scenarios = ["rules.law"], None, []
    current = Scenario(case, "(shared facts only)", base, lex)
    for raw in Path(path).read_text(encoding="utf-8").split("\n"):
        line = raw.rstrip()
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if line.startswith("book "):
            base = line.split()[1:]
            current.base = base
        elif line.startswith("lexicon "):
            lex = os.path.normpath(os.path.join(case, line.split()[1]))
            current.lex, current.words = lex, lexicon(lex)
        elif line.startswith("=="):
            scenarios.append(current)
            shared = scenarios[0].facts
            current = Scenario(case, line.strip("= ").strip(), base, lex)
            current.facts = list(shared)
        elif line.startswith("?"):
            current.checks.append(line[1:].strip())
        elif line.startswith("!"):
            current.gaps.append(line[1:].strip())
        elif line.startswith("~"):
            current.pending.append(line[1:].strip())
        else:
            current.facts.append(line)
    return scenarios + [current]


def check_baseline(here, selection, observed):
    """An unfiltered run must also notice when a whole source disappeared."""
    try:
        lines = (Path(here) / "baseline.txt").read_text(encoding="utf-8").splitlines()
    except OSError as exc:
        raise Failure("cannot read cases/baseline.txt: " + exc.strerror) from exc
    expected = {}
    for number, line in enumerate(lines, 1):
        match = re.fullmatch(r"([^/\s]+/[^/\s]+\.cases)\s+([0-9]+)", line)
        if not match or match[1] in expected:
            raise Failure("invalid or duplicate entry in cases/baseline.txt at line %d" % number)
        expected[match[1]] = int(match[2])
    problems = []
    for path in sorted(expected.keys() | observed.keys()):
        if selection and path.split("/")[0] not in selection:
            continue
        if path not in observed:
            problems.append("%s missing (expected %d checks)" % (path, expected[path]))
        elif path not in expected:
            problems.append("%s added (%d checks)" % (path, observed[path]))
        elif observed[path] != expected[path]:
            problems.append("%s expected %d checks, found %d" % (path, expected[path], observed[path]))
    if problems:
        raise Failure("Coverage differs from cases/baseline.txt:\n  " + "\n  ".join(problems))


def main(argv):
    parser = argparse.ArgumentParser(description="Replay the source cases.")
    parser.add_argument("cases", nargs="*")
    parser.add_argument("--verbose", action="store_true")
    parser.add_argument("--no-build", action="store_true")
    parser.add_argument("--strict", action="store_true",
                        help="require baseline coverage, executable checks in each selected case and no gaps or pending items")
    args = parser.parse_intermixed_args(argv)
    verbose = args.verbose
    here = os.path.join(ROOT, "cases")
    cases = sorted(d for d in os.listdir(here) if os.path.isdir(os.path.join(here, d))
                   and not d.startswith(".") and d != "__pycache__")
    unknown = set(args.cases) - set(cases)
    if unknown:
        parser.error("unknown case: " + ", ".join(sorted(unknown)))
    if not cases:
        parser.error("no source cases found")
    if not args.no_build:
        subprocess.run(["lake", "build", "law"], cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
    total = [0, 0, 0, 0]
    empty = []
    observed = {}
    for name in cases:
        if args.cases and name not in args.cases:
            continue
        case = os.path.join(here, name)
        files = sorted(f for f in os.listdir(case) if f.endswith(".cases"))
        passed, failed, pending, gaps, closed = 0, [], 0, 0, []
        with tempfile.TemporaryDirectory() as tmp:
            for f in files:
                scenarios = read(case, os.path.join(case, f))
                observed[name + "/" + f] = sum(len(s.checks) for s in scenarios)
                for s in scenarios:
                    pending += len(s.pending)
                    for line in s.gaps:
                        try:
                            s.run(tmp, line)
                            closed.append("%s · %s" % (s.name, line))
                        except Failure as e:
                            gaps += 1
                            if verbose:
                                print("  gap   %s · %s\n      %s" % (s.name, line, e))
                    for line in s.checks:
                        try:
                            s.run(tmp, line)
                            passed += 1
                            if verbose:
                                print("  ok    %s · %s" % (s.name, line))
                        except Failure as e:
                            failed.append("%s · %s\n      %s" % (s.name, line, e))
        if not passed and not failed:
            empty.append(name)
        if not files:
            state = "no executable cases yet"
        else:
            state = "%d passed, %d failed, %d gaps, %d pending" % (passed, len(failed), gaps, pending)
        print("%-26s %s" % (name, state))
        reasons = {}
        for f in failed:
            reasons.setdefault(f.split("\n      ")[-1], []).append(f)
        for reason, group in reasons.items():
            print("  FAIL  " + group[0])
            if len(group) > 1:
                print("        and %d more checks with the same message" % (len(group) - 1))
        for c in closed:
            print("  NOW PASSES, move from ! to ?  " + c)
        total = [total[0] + passed, total[1] + len(failed) + len(closed), total[2] + gaps, total[3] + pending]
    print("%-26s %d passed, %d failed, %d gaps, %d pending" % ("total", *total))
    if args.strict and empty:
        print("No executable checks for " + ", ".join(empty), file=sys.stderr)
    if args.strict:
        try:
            check_baseline(here, args.cases, observed)
        except Failure as e:
            print(e, file=sys.stderr)
            return 1
    return int(bool(total[1] or (args.strict and (empty or total[2] or total[3]))))


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
