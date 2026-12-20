"""Generate a finite set of typed case keys, joins and contrasts for a draft.

The caller supplies the input signatures and explicit facts. No inference
from legal language or rewriting of existing clauses takes place here.
"""
from dataclasses import dataclass
import re


@dataclass(frozen=True)
class Names:
    case: str = "Case"
    sort: str = "Key"
    key: str = "key"
    evidence: str = "evidence"
    contrast: str = "other"
    case_var: str = "c"
    key_var: str = "k"
    value_var: str = "v"
    witnesses: tuple[str, ...] = ()  # otherwise use x1, x2, ...


def identifier(value):
    if not isinstance(value, str) or not re.fullmatch(r"\w+", value):
        raise ValueError(f"Expected a simple identifier, got {value!r}")
    return value


class RoleKeys:
    """One draft. Reuse a key with aliases[(role, case)] = canonical_case."""

    def __init__(self, cases, spec, aliases=None, *, names=Names(), words=None):
        self.names = n = names
        self.words = dict(words or {})
        if not isinstance(cases, (list, tuple)):
            raise ValueError("Expected an ordered list of cases")
        self.cases = tuple(map(identifier, cases))
        if not self.cases or len(set(self.cases)) != len(self.cases) or n.contrast in self.cases:
            raise ValueError("Expected distinct cases excluding the reserved contrast key")
        self.spec = {}
        for field, roles in spec.items():
            if not isinstance(roles, (list, tuple)) or not roles or len(set(roles)) != len(roles):
                raise ValueError(f"Expected an ordered list of distinct roles for {field}")
            self.spec[identifier(field)] = tuple(map(identifier, roles))
        self.roles = sorted({r for roles in self.spec.values() for r in roles})
        self.aliases = dict(aliases or {})
        for (role, case), target in self.aliases.items():
            if (role not in self.roles or case not in self.cases or target not in self.cases
                    or self.aliases.get((role, target), target) != target):
                raise ValueError(f"Unknown or indirect role key {(role, case, target)}")
        self.value_types = {}
        self.seen = {}
        self.probes = []

    def word(self, key):
        return self.words.get(key, key)

    def entity(self, role, case):
        return f"{role}_{self.aliases.get((role, case), case)}"

    def keys(self):
        """Return rule lines and record lines. Each case selects one key per role."""
        n, w = self.names, self.word
        rules, record = [], []
        for role in self.roles:
            sort, key = f"{n.sort}_{role}", f"{n.key}_{role}"
            c, k = n.case_var, n.key_var
            rules.extend([
                f"{w('input')} {key}({n.case},{sort}) {w('closed')}",
                f"{w('assume')} {w('every')} {c}:{n.case} ({w('count')} {k}:{sort} ({key}({c},{k})) = 1)",
            ])
            # Keep the same domain when testing a different sharing arrangement.
            domain = ", ".join(f"{role}_{case}" for case in (*self.cases, n.contrast))
            record.append(f"{w('type')} {sort} = {domain}")
            record.extend(f"{w('yes')} {key}({case},{self.entity(role, case)})" for case in self.cases)
        return rules, record

    def field(self, name, policy, value_type=None):
        """Replace a unary case input, optionally retaining one trailing value."""
        n, w = self.names, self.word
        if name not in self.spec or name in self.value_types or policy not in ("open", "closed"):
            raise ValueError(f"Invalid or duplicate field {name} with policy {policy}")
        roles = self.spec[name]
        vs = n.witnesses[:len(roles)] if n.witnesses else tuple(f"x{i+1}" for i in range(len(roles)))
        if len(vs) != len(roles) or len(set((*vs, n.case_var, n.value_var))) != len(roles) + 2:
            raise ValueError(f"Expected distinct variables for {name}")
        types = [f"{n.sort}_{r}" for r in roles]
        bind = ",".join(f"{x}:{t}" for x, t in zip(vs, types))
        head = f"{n.case_var}:{n.case}"
        if value_type is not None:
            types.append(identifier(value_type))
            head += f",{n.value_var}:{value_type}"
        args = (*vs, n.value_var) if value_type else vs
        evidence = f"{n.evidence}_{name}"
        clauses = [f"{n.key}_{r}({n.case_var},{x})" for r, x in zip(roles, vs)]
        clauses.append(f"{evidence}({','.join(args)})")
        body = f" {w('and')} ".join(clauses)
        self.value_types[name] = value_type
        return (f"{w('input')} {evidence}({','.join(types)}) {w(policy)}\n"
                f"{w('define')} {name}({head})\n"
                f'  {w("under")} "{n.key} {name}" {w("for")} {bind} {w("if")} {body}')

    def fact(self, name, case, truth, value=None):
        """Return one explicit fact, or None for an identical projected row."""
        if (name not in self.value_types or case not in self.cases or type(truth) is not bool
                or (self.value_types[name] is None) != (value is None)):
            raise ValueError(f"Check declaration, case and value for {name}({case})")
        roles = self.spec[name]
        args = [self.entity(r, case) for r in roles]
        if value is not None:
            args.append(identifier(value))

        def atom(values):
            return f"{self.names.evidence}_{name}({','.join(values)})"

        row = atom(args)
        if row in self.seen:
            if self.seen[row] != truth:
                raise ValueError(f"Conflicting evidence for {row}")
            return None
        self.seen[row] = truth
        yes, no = self.word("yes"), self.word("no")
        if truth:
            for j, role in enumerate(roles):
                other = args.copy()
                other[j] = self.entity(role, self.names.contrast)
                self.probes.append((name, role, case, f"{yes} {row}", f"{no} {row}\n{yes} {atom(other)}"))
        return f"{yes if truth else no} {row}"
