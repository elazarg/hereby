#!/usr/bin/env python3
"""Run the curated source cases against the `law` command.

    python3 -B cases/check.py [case ...] [--no-build] [--verbose]

A case is a directory holding one or more `*.cases` files. The format is
described in cases/README.md. Expected answers come from the cited source,
never from the engine, so a failure is either a wrong encoding, an engine
defect or a missing capability. A line starting with `!` is a check the
engine is known to fail today: it runs, counts as a gap, and is reported the
day it passes. A line starting with `~` records an expectation the notation
cannot yet express. It is counted and never executed.
"""
import itertools, json, os, re, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BIN = os.environ.get("LAW", os.path.join(ROOT, ".lake", "build", "bin", "law"))
WORDS = {k: k for k in ("vary", "yes", "no", "not")}


class Failure(Exception):
    pass


def lexicon(path):
    words = dict(WORDS)
    if path:
        for line in open(path, encoding="utf-8"):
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


def evaluate(tree, values):
    """Read one leaf without changing the alternatives available inside a rule."""
    while not isinstance(tree, bool):
        if "finding" in tree:
            key = tree["finding"]
        elif "provision" in tree:
            key = "[" + tree["provision"] + "]"
        else:
            raise Failure("unexpected provider in answer: %s" % tree)
        if key not in values:
            raise Failure("unexpected parameter in answer: %s" % key)
        tree = tree["yes" if values[key] else "no"]
    return tree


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
                lines += open(path, encoding="utf-8").read().split("\n")
        return lines + self.facts

    def verdict(self, tmp, lines, query, flags):
        code, out, err = law(["ask", self.write(tmp, lines), query] + flags, self.lex)
        if code != 0:
            raise Failure(err or out)
        return out

    def admissible(self, tmp, want):
        """Check the expected domain independently, including every exclusion."""
        lines = self.source(self.base)
        names = findings(lines, self.words)
        test = formula(want, names)
        if len(names) > 10:
            raise Failure("too many findings to tabulate")
        admitted = []
        for bits in itertools.product([False, True], repeat=len(names)):
            values = dict(zip(names, bits))
            path = self.write(tmp, close(lines, self.words, values))
            code, out, err = law(["check", path], self.lex)
            if code and "no admissible world" not in err:
                raise Failure(err or out)
            if test(values) != (code == 0):
                raise Failure("unexpected admissibility for %s" % values)
            if test(values):
                admitted.append(values)
        if not admitted:
            raise Failure("use an explicit error check for contradictory assumptions")
        self.admitted = admitted

    def ask(self, tmp, query, flags, want):
        lines = self.source(self.base)
        if want.startswith("error"):
            code, out, err = law(["ask", self.write(tmp, lines), query] + flags, self.lex)
            if code == 0:
                raise Failure("expected an error, got %s" % out)
            if want[5:].strip() not in err + out:
                raise Failure("another error: %s" % (err or out))
            return
        got = self.verdict(tmp, lines, query, flags)
        if want.startswith("awaiting"):
            if want not in got:
                raise Failure("expected %s, got %s" % (want, got))
            return
        if want in ("always", "never"):
            if got != want:
                raise Failure("expected %s, got %s" % (want, got))
            return
        if want == "open":
            if got in ("always", "never"):
                raise Failure("expected an open answer, got %s" % got)
            return
        symbolic = got
        pairs = list(zip(flags[0::2], flags[1::2]))
        hidden = [v for k, v in pairs if k in ("--all", "--some")]
        clauses = ["[%s]" % v for k, v in pairs if k == "--vary"]
        tree = json.loads(self.verdict(tmp, lines, query, flags + ["--json"]))
        free = [n for n in findings(lines, self.words) if n not in hidden] + clauses
        test = formula(want, free)
        if len(free) > 10:
            raise Failure("too many findings to tabulate")
        seen = set()
        for bits in itertools.product([False, True], repeat=len(free)):
            values = dict(zip(free, bits))
            if self.admitted is not None and not any(
                    all(k not in values or values[k] == b for k, b in world.items())
                    for world in self.admitted):
                continue
            got = "always" if evaluate(tree, values) else "never"
            target = "always" if test(values) else "never"
            seen.add(target)
            if got != target:
                setting = ", ".join("%s=%s" % (k, "yes" if b else "no") for k, b in values.items())
                raise Failure("with %s expected %s, got %s" % (setting or "no findings", target, got))
        constant = len(seen) == 1
        if constant != (symbolic in ("always", "never")) or (constant and symbolic not in seen):
            raise Failure("symbolic answer %s disagrees with its leaves" % symbolic)

    def why(self, tmp, query, flags, want):
        code, out, err = law(["why", self.write(tmp, self.source(self.base)), query] + flags, self.lex)
        if code != 0:
            raise Failure(err or out)
        got = {}
        for row in out.split("\n")[1:]:
            ground, _, condition = row.strip().rpartition("  ")
            got[ground.strip()] = condition.strip()
        expected = [g.strip() for g in want.split(";") if g.strip() and g.strip() != "none"]
        names = {g.rstrip("!").strip() for g in expected}
        if set(got) != names:
            raise Failure("expected grounds %s, got %s" % (sorted(names), sorted(got)))
        for g in expected:
            if g.endswith("!") and got[g.rstrip("!").strip()] != "always":
                raise Failure("ground %s is not certain: %s" % (g, got[g.rstrip('!').strip()]))

    def policy(self, tmp, action, reports):
        code, out, err = law(["plan", self.write(tmp, self.source(self.base)), action] + reports, self.lex)
        if code != 0:
            raise Failure(err or out)
        return out.startswith("policy exists")

    def plan(self, tmp, action, reports, want):
        got = self.policy(tmp, action, reports)
        if got != (want == "policy"):
            raise Failure("expected %s, got %s" % (want, "policy" if got else "none"))

    def reports(self, tmp, action, names, want):
        test = formula(want, names)
        for bits in itertools.product([False, True], repeat=len(names)):
            chosen = [n for n, b in zip(names, bits) if b]
            if self.policy(tmp, action, chosen) != test(dict(zip(names, bits))):
                raise Failure("reports %s: expected %s" % (chosen or "none",
                              "a policy" if test(dict(zip(names, bits))) else "no policy"))
        code, out, err = law(["reports", self.write(tmp, self.source(self.base)), action] + names, self.lex)
        if code != 0:
            raise Failure(err or out)

    def distinguish(self, tmp, other, query, want):
        a = self.write(tmp, self.source(self.base), "book")
        b = self.write(tmp, self.source([other]), "other")
        code, out, err = law(["distinguish", a, b, query], self.lex)
        if code != 0:
            raise Failure(err or out)
        got = "agree" if out.startswith("agree") else "differ"
        if want in ("agree", "differ"):
            if got != want:
                raise Failure("expected the books to %s, got: %s" % (want, out.split("\n")[0]))
            return
        # A condition: the two books differ exactly in the worlds it describes.
        mine, theirs = self.source(self.base), self.source([other])
        first, second = (json.loads(self.verdict(tmp, src, query, ["--json"])) for src in (mine, theirs))
        free = list(dict.fromkeys(findings(mine, self.words) + findings(theirs, self.words)))
        test, some = formula(want, free), False
        for bits in itertools.product([False, True], repeat=len(free)):
            values = dict(zip(free, bits))
            if self.admitted is not None and not any(
                    all(k not in values or values[k] == b for k, b in world.items())
                    for world in self.admitted):
                continue
            x, y = evaluate(first, values), evaluate(second, values)
            some = some or x != y
            if (x != y) != test(values):
                setting = ", ".join("%s=%s" % (k, "yes" if b else "no") for k, b in values.items())
                raise Failure("with %s the books give %s and %s" % (setting, x, y))
        if some != (got == "differ"):
            raise Failure("distinguish says %s" % out.split("\n")[0])

    def roundtrip(self, tmp, want):
        """Transcribe to the default vocabulary and back. Nothing may change."""
        lines = self.source(self.base)
        code, plain, err = law(["transcribe", self.write(tmp, lines), "-"], self.lex)
        if code != 0:
            raise Failure(err or plain)
        code, back, err = law(["transcribe", self.write(tmp, plain.split("\n"), "plain"), self.lex])
        if code != 0:
            raise Failure(err or back)
        if back.strip() != "\n".join(lines).strip():
            raise Failure("the book changed in transcription")
        runs = [law(["run", self.write(tmp, lines)], self.lex)[1],
                law(["run", self.write(tmp, plain.split("\n"), "plain")])[1]]
        if runs[0] != runs[1] or not runs[0]:
            raise Failure("the transcribed book gives other answers")

    def build(self, tmp, want):
        code, out, err = law(["check", self.write(tmp, self.source(self.base))], self.lex)
        if want.startswith("ok"):
            if code != 0:
                raise Failure(err or out)
            return
        needle = want[len("error"):].strip()
        if code == 0:
            raise Failure("expected the book to be rejected")
        if needle and needle not in err + out:
            raise Failure("rejected for another reason: %s" % (err or out))

    def run(self, tmp, line):
        split = line.rpartition if line.startswith("value ") else line.partition
        command, _, want = split(" = ")
        if not command:
            raise Failure("missing expectation in: " + line)
        want = want.strip()
        kind, _, rest = command.strip().partition(" ")
        parts = rest.split()
        if kind == "value":
            code, out, err = law(["value", self.write(tmp, self.source(self.base)), rest], self.lex)
            if code or out.split() != [want, "always"]:
                raise Failure(err or "expected a fixed value of %s, received %s" % (want, out))
        elif kind == "admissible":
            self.admissible(tmp, want)
        elif kind in ("ask", "why"):
            m = re.match(r"\s*(\S+\(.*?\))\s*(.*)$", rest)
            if not m:
                raise Failure("expected a result such as name(args)")
            flags = m.group(2).split(" --")
            flags = [f if f.startswith("--") else "--" + f for f in flags if f.strip()]
            args = []
            for f in flags:
                key, _, value = f.partition(" ")
                args += [key, value.strip()]
            (self.ask if kind == "ask" else self.why)(tmp, m.group(1), args, want)
        elif kind == "plan":
            self.plan(tmp, parts[0], parts[1:], want)
        elif kind == "inquire":
            code, out, err = law(["inquire", self.write(tmp, self.source(self.base)),
                                  *parts, "--json"], self.lex)
            if code:
                raise Failure(err or out)
            policy = json.loads(out)
            got = "none" if policy is None else str(policy["maxRequests"])
            if got != want:
                raise Failure("expected worst-case requests %s, got %s" % (want, got))
        elif kind == "reports":
            self.reports(tmp, parts[0], parts[1:], want)
        elif kind == "distinguish":
            self.distinguish(tmp, parts[0], " ".join(parts[1:]), want)
        elif kind == "roundtrip":
            self.roundtrip(tmp, want)
        elif kind == "check":
            self.build(tmp, want)
        else:
            raise Failure("unknown check " + kind)


def read(case, path):
    base, lex, scenarios = ["rules.law"], None, []
    current = Scenario(case, "(shared facts only)", base, lex)
    for raw in open(path, encoding="utf-8").read().split("\n"):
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


def main(argv):
    verbose = "--verbose" in argv
    if "--no-build" not in argv:
        subprocess.run(["lake", "build", "law"], cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
    here = os.path.join(ROOT, "cases")
    chosen = [a for a in argv if not a.startswith("--")]
    cases = sorted(d for d in os.listdir(here) if os.path.isdir(os.path.join(here, d)))
    total = [0, 0, 0, 0]
    for name in cases:
        if chosen and name not in chosen:
            continue
        case = os.path.join(here, name)
        files = sorted(f for f in os.listdir(case) if f.endswith(".cases"))
        passed, failed, pending, gaps, closed = 0, [], 0, 0, []
        with tempfile.TemporaryDirectory() as tmp:
            for f in files:
                for s in read(case, os.path.join(case, f)):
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
    return 1 if total[1] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
