# Publish once, read offline

A publisher runs Hereby and writes data. A renderer takes that file and produces a self-contained HTML page. You can run them on different machines. The renderer needs Python 3.10 or later with the standard library. Opening the HTML needs only a browser.

## Try one book

Run these commands from the repository root. The first command builds Hereby. The second exports a small Hebrew example. The third builds the portable renderer, which you can reuse for many publications.

```sh
lake build law
python3 -B views/publish_book.py library/legal/notice.parts \
  --law .lake/build/bin/law --out notice.json
python3 -B views/pack_reader.py hereby-reader.pyz
python3 -B hereby-reader.pyz notice.json --out notice.html
```

You can copy just `notice.json` and `hereby-reader.pyz` to another directory for the last command. Change the finding `?sent` in the explorer and inspect `חובה.met`. The page contains the source, findings and executable model. Publish only records suitable for readers to inspect in full.

For a different project, copy [publish_book.py](publish_book.py) and [reader_data.py](reader_data.py) together. With an installed `law` on the path, omit `--law`. The publisher runs `explore` and `source` on the same input. Keep the book and its dependencies fixed during export.

## Try the illustrated collection

```sh
python3 -B views/audit.py --export collection.json
python3 -B hereby-reader.pyz collection.json --out collection.html
```

Open `collection.html#responses` to check right-to-left reading and source jumps. The collection builder also performs the existing publication checks. For development, `python3 -B views/render.py collection.json --out collection.html` uses the local templates. The original single-command [builder](README.md) uses the same interface in memory.

## What crosses the boundary

The [format](reader_data.py) is UTF-8 JSON. See a [complete small publication](../checks/fixtures/reader/notice-v1.json).

| Field | Meaning |
| --- | --- |
| `format` | `hereby.reader/1`. An incompatible payload needs a new version. |
| `kind` | `explorer` or `collection`. The renderer selects its own template and assets. |
| `content` | The title, compact source and version 1 exploration model for one book, or an ordered list of catalogue entries with their editions |
| `sha256` | Hex digest of the UTF-8 serialization of `[format, kind, content]` by `payload_of`. Object order is preserved. |

A collection contains the book IDs and edition routes, default language, checked English and Hebrew projections, wording alternatives, references, source origins, and an exploration model per edition. Paragraph and occurrence identities are local to an edition. Direction comes from the reader's locale tables. The single-book explorer has no requirement for either language's vocabulary. Version 1 preserves the existing curated collection layout, including its example-specific navigation and interviews. It is not a general interchange standard for every custom site.

The publisher checks [references and wording](inspection.py) against the model. The renderer checks the envelope, digest, model version and selected structural invariants such as edition routes and wording patch indices. It inserts JSON after assembling the templates and escapes literal less-than signs. Use trusted publications. The digest detects accidental changes. It cannot authenticate the publisher, prove the interpretation or validate arbitrary programs. A site release should separately record the producer, source and renderer revisions.

## Compatibility checks

After `lake build law`, run `python3 -B checks/reader.py`. The test exports from an isolated publisher directory, builds the renderer archive and exercises it with an empty command search path. It also reads a saved v1 publication and tries damaged and incompatible inputs.

`python3 -B checks/reader.py --collection` builds the full collection through the portable renderer. The [reader suite](../checks/stability.sh) then checks that resulting page against Hereby and in Chromium. Keep old fixtures when a producer changes. A release that claims to support a version should read earlier publications of that version.
