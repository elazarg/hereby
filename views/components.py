"""Named parts of the reader shared by the collection and custom page hosts."""
import re

FORMAT = "hereby.projection/1"
MARKER = re.compile(r"(?:<!--|/\*)(/?)share:([a-z]+)(?:-->|\*/)\n?")


def extract(text, parts):
    """Remove share directives and optionally retain the corresponding source."""
    begin = None
    for match in MARKER.finditer(text):
        close, name = match.groups()
        if close:
            if begin is None or name != begin[0]:
                raise ValueError(f"unmatched component end {name}")
            if parts is not None:
                if name in parts:
                    raise ValueError(f"duplicate component {name}")
                parts[name] = text[begin[1]:match.start()]
            begin = None
        else:
            if begin is not None:
                raise ValueError(f"nested component {name}")
            begin = name, match.end()
    if begin is not None:
        raise ValueError(f"unclosed component {begin[0]}")
    return MARKER.sub("", text)


def components(root):
    def read(file):
        return (root / file).read_text(encoding="utf-8")

    parts = {}
    for file in ("audit.html", "reader.css", "reader.js"):
        extract(read(file), parts)

    markup = read("embedded.html")
    for name in ("popup", "reference", "guide", "styles"):
        marker = f"<!--{name}-->"
        if markup.count(marker) != 1:
            raise ValueError(f"expected one {marker} in embedded.html")
        markup = markup.replace(marker, parts[name].rstrip())
    css = ("legend", "options", "paragraphs", "inspector", "controls", "grounds")
    modules = ("locales", "relationships", "inspect", "styles", "bindings", "phrasing", "reference")
    scripts = [parts["elements"], *(read(name + ".js") for name in modules),
               parts["sheet"], parts["layout"], parts["navigation"]]
    template = read("embedded.js")
    if template.count("/*PROJECTION*/") != 1:
        raise ValueError("expected one projection slot in embedded.js")
    return dict(format=FORMAT, html=markup, css="\n".join(parts[name] for name in css),
                script=template.replace("/*PROJECTION*/", "\n".join(scripts)), circuit=read("circuit.js"))
