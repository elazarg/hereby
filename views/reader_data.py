"""Shared data boundary for Hereby publishers and offline readers. Standard library only."""
import hashlib
import json

FORMAT = "hereby.reader/1"


def payload_of(data):
    """The same JSON can be placed in the HTML script's data slot."""
    return json.dumps(data, ensure_ascii=False, separators=(",", ":"), allow_nan=False).replace("<", r"\u003c")


def digest(kind, content):
    # Order is significant for some menus. Hash the same bytes the publisher emits.
    return hashlib.sha256(payload_of([FORMAT, kind, content]).encode()).hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def model(value):
    require(isinstance(value, dict) and type(value.get("version")) is int and value["version"] == 1,
            "unsupported exploration model")
    for key in ("code", "fields", "params", "relations", "readings"):
        require(isinstance(value.get(key), list), f"expected model.{key} array")
    require("allowed" in value, "missing admissibility condition")


def edition(value):
    model(value["explore"])
    origins = value["origins"]
    require(len(origins) == value["source"].count("\n"), "source line count differs from origins")
    for lang in ("en", "he"):
        page = value[lang]
        styles = value["styles"][lang]
        require(isinstance(page, list) and "" in styles["versions"], f"missing {lang} projection")
        for patches in styles["versions"].values():
            for line, replacement in patches:
                require(type(line) is int and 0 <= line < len(page) and
                        type(replacement) is int and 0 <= replacement < len(styles["blocks"]),
                        f"invalid {lang} wording reference")
                require(page[line]["origin"] == styles["blocks"][replacement]["origin"],
                        "wording changed paragraph origin")


def citations(item, document):
    if "citations" not in item:
        return
    require(isinstance(document, dict) and isinstance(item["citations"], dict), "invalid citation map")
    visible = set(item["primary"])
    origins = {b["origin"] for b in item["en"] if b["kind"] in ("heading", "clause")
               and b["origin"].split(".")[0] in visible}
    for key, places in item["citations"].items():
        require(key in origins and isinstance(places, list) and places, "invalid citation origin")
        name = item["references"][key.split(".")[0] + ".head"]["name"]
        for place in places:
            i = place["section"]
            require(type(i) is int and 0 <= i < len(document["sections"]), "invalid citation section")
            section = document["sections"][i]
            require(name in section["links"], "citation points to an unrelated definition")
            if "paragraph" in place or "part" in place:
                j = place.get("paragraph")
                require(type(j) is int and 0 <= j < len(section["paragraphs"]), "invalid citation paragraph")
                label = place["part"][document["lang"]]
                require(section["paragraphs"][j].startswith(f"({label})"), "wrong citation paragraph")


def validate(kind, content):
    if kind == "explorer":
        require(isinstance(content["title"], str) and isinstance(content["source"], str),
                "missing book title or source")
        model(content["model"])
    elif kind == "collection":
        require(isinstance(content, list) and content, "empty collection")
        ids = set()
        for book in content:
            name = book["id"]
            require(isinstance(name, str) and name and name not in ids, "invalid or duplicate book id")
            ids.add(name)
            require(book["language"] in ("en", "he"), f"unsupported reader language for {name}")
            editions = book["editions"]
            require(isinstance(editions, list) and editions, f"missing editions for {name}")
            if len(editions) > 1:
                slugs = book["slugs"]
                require(len(slugs) == len(editions) == len(set(slugs)) and slugs[0] == "",
                        f"invalid edition routes for {name}")
            for item in editions:
                edition(item)
                citations(item, book.get("document"))
    else:
        raise ValueError(f"unsupported reader kind {kind!r}")


def bundle(kind, content):
    validate(kind, content)
    return dict(format=FORMAT, kind=kind, content=content, sha256=digest(kind, content))


def unpack(data):
    require(isinstance(data, dict) and data.get("format") == FORMAT, "unsupported reader format")
    try:
        kind, content = data["kind"], data["content"]
        require(data["sha256"] == digest(kind, content), "reader data digest mismatch")
        validate(kind, content)
    except (KeyError, TypeError, AttributeError, IndexError) as error:
        raise ValueError(f"malformed reader data ({error})") from error
    return kind, content
