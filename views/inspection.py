"""Check projected occurrences and references without running the example publisher."""
import json
from pathlib import Path


def occurrences(blocks, origins):
    """Check both readers can navigate every annotation exposed by this edition."""
    nodes = set()
    for block in blocks:
        if block["origin"] not in origins:
            raise ValueError("paragraph has no compact source")
        for piece in block["parts"]:
            if piece["node"]:
                nodes.add((piece["node"], piece["kind"], piece["code"], piece["target"], piece["slot"],
                           tuple(piece["mention"]["slots"]) if piece["mention"] else ()))
            elif piece["text"].strip(" (),.\n"):
                raise ValueError(f"unmapped text {piece['text']!r}")
    targets = set(origins) | {node for node, *_ in nodes}
    for node, kind, _, target, _, slots in nodes:
        if kind == "claim":
            parent = node.removesuffix(".claim")
            if parent not in targets or any(f"{parent}.{i}" not in targets for i in slots):
                raise ValueError(f"unbound claim at {node}")
        if target and target not in targets:
            raise ValueError(f"{node} has no definition for {target}")
    # An omitted role keeps its binding. The explicit negator and verb
    # together correspond to a single direct negative in another style.
    negated = {node[:-4]: code for node, kind, code, *_ in nodes
               if kind == "neg" and node.endswith(".not")}
    if not negated.keys() <= {node for node, *_ in nodes}:
        raise ValueError("negation without a predicate")
    return {(node, "role" if kind == "implicit" else kind, negated.get(node, code), target, slot, slots)
            for node, kind, code, target, slot, slots in nodes if not node.endswith(".not")}


def variants(doc, origins, language):
    """Keep one copy of each changed block for all checked combinations."""
    versions, blocks, seen = {}, [], {}
    expected = occurrences(doc["blocks"], origins)
    dictionary = dict(doc["dictionary"])
    for entry in dictionary.values():
        entry["file"] = str(Path(entry["file"]).resolve().relative_to(Path.cwd()))
    for keys, changes in doc["variants"]:
        page = doc["blocks"].copy()
        patches = []
        for index, block in changes:
            if block["origin"] != page[index]["origin"]:
                raise ValueError("style moved a paragraph")
            page[index] = block
            key = (index, json.dumps(block, sort_keys=True))
            if key not in seen:
                seen[key] = len(blocks)
                blocks.append(block)
            patches.append((index, seen[key]))
        if occurrences(page, origins) != expected:
            raise ValueError(f"wording changed a source occurrence in {language} for {keys}")
        nodes = {p["node"] for block in page for p in block["parts"]}
        for block in page:
            for p in block["parts"]:
                if p["antecedent"] and p["antecedent"] not in nodes:
                    raise ValueError("missing source for a shared subject")
                if change := p["change"]:
                    if any(k not in dictionary for k in change["keys"]) or not set(change["rules"]) <= set(keys):
                        raise ValueError(f"untraced wording rule in {language} at {p['node']}")
        versions[",".join(keys)] = patches
    if len(versions) != 8:
        raise ValueError("missing style check")
    return dict(versions=versions, blocks=blocks, dictionary=dictionary)


def references(doc):
    """Check predicate links against calls in Lean, independently of wording."""
    heads = {name: f"r{i}.head" for i, (name, _) in enumerate(doc["references"])}
    calls = {key: [] for key in heads.values()}
    for block in doc["blocks"]:
        if block["kind"] == "assume":
            continue
        key = block["origin"].split(".")[0] + ".head"
        for p in block["parts"]:
            if p["kind"] in ("input", "rule") and p["node"] != p["target"] and not p["mention"]:
                calls[key].append(p["target"])
    graph = {}
    for name, refs in doc["references"]:
        key = heads[name]
        targets = [heads.get(ref, "input." + ref) for ref in refs]
        if set(calls[key]) != set(targets):
            raise ValueError(f"unpaired references in {name}: {calls[key]} versus {targets}")
        graph[key] = dict(name=name, reads=targets)
    return graph


def add_language(edition, language, doc):
    """Attach one checked 'inspect --styles' result to a shared source and audit."""
    if language in edition or language in edition["styles"]:
        raise ValueError(f"duplicate or reserved language key {language}")
    origins, lines = zip(*doc["source"])
    if "\n".join(lines) + "\n" != edition["source"]:
        raise ValueError(f"source locations disagree with the source printer in {language}")
    for block in doc["blocks"]:
        for p in block["parts"]:
            if p["kind"] == "input" and not p["mention"]:
                table = edition["tables"].get(p["target"].removeprefix("input."))
                if not table or table["policy"] not in ("closed", "open", "required"):
                    raise ValueError(f"no evidence policy for {p['target']} in {language}")
    shared = dict(references=references(doc), origins=origins, signatures=dict(doc["signatures"]))
    if "structure" in doc:
        shared["structure"] = doc["structure"]
    for key, value in shared.items():
        if key in edition and edition[key] != value:
            raise ValueError(f"{key} changed in {language}")
    first = next(iter(edition["styles"]), None)
    if first:
        if ("structure" in edition) != ("structure" in doc):
            raise ValueError("include the rule tree in all languages or none")
        def paragraphs(blocks):
            return [(b["origin"], b["kind"]) for b in blocks]

        if paragraphs(edition[first]) != paragraphs(doc["blocks"]):
            raise ValueError(f"paragraph alignment changed between {first} and {language}")
        if occurrences(edition[first], origins) != occurrences(doc["blocks"], origins):
            raise ValueError(f"unpaired occurrence between {first} and {language}")
    styles = variants(doc, origins, language)
    if "structure" in doc:
        styles["mentions"] = doc["mentions"]
        styles["subjects"] = dict(doc.get("subjects", []))
    edition.update(shared)
    edition[language] = doc["blocks"]
    edition["styles"][language] = styles
