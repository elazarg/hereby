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

### Optional source locations

An edition can include `citations`, a map from primary heading or clause
origins to lists of locations in the book's `document`. Each location
has a zero-based `section` index. A more precise link has a zero-based
`paragraph` and a `part` label per language. The visible number comes
from the section. A collection of enactments can supply each section's
`work` name in each language. The [publisher](documents.py) checks
ground labels and paragraph alignment in the original and available
translations. The renderer checks the target, bounds and original
paragraph label. Older collections can omit this map.

### Optional forms for whole sentences

An edition may carry a `forms` object keyed by language and a
`formsSource` path relative to the publication project. See the
[two language entries](drive.forms.json). These supplement ordinary
[named phrases](drive). Each noun uses its exact controlled wording as
key. `introduce` is its indefinite form. `subject` identifies the form
that controls a relative, such as “they” or “הוא”. In English it can also
license “it” for a unique inanimate participant. In Hebrew a relative
can already contain the controller as a suffix.

In `relatives`, use the words between the two arguments. If the verb
continues after the second argument, include both parts joined with
` … `, as in `hat … ausgeliehen`. Set `controller`
to `first` or `last` **in the printed phrase**, then give `forms` for the
subject forms this relative can take. The other argument has to be the
noun being described. English `adjectives` licenses sharing “is” across
predicates that already share their subject in the controlled wording.
Omitting this list retains each copula in English.

An adapter can license a split verb. It can request a separate
`agreement` position when a different participant determines the
verb form, using the same `first` or `last` convention. The
[German trial](../checks/fixtures/reading/de.forms.json) uses `cases`
for the actor and the theme. A missing or ambiguous case form leaves
the whole provision explicit. A displayed reference must refer to its
own binder or to a preceding occurrence of that binder within the same
paragraph. Repeating a variable name in two counts cannot link them.

The [planner](provision.mjs) consumes the checked roles and the actual
arguments at this occurrence. It handles one unscoped ground of a
two-participant duty or permission. The object can carry a positive
restriction. Remaining tests must be positive unary predicates with a
common subject, optionally joined by one connective throughout. It
compares the expansion with the source, preserving the order of every
argument and branch. Unsupported shapes keep the ordinary reading.
With the default compact options, [the language adapter](realization.mjs)
selects word forms after that comparison. The normal checks for visible
origins still run. Use `node checks/test-provisions.mjs` to try the
constructions on two independent vocabularies.

For a witness or a local `some`, the [subject planner](subjects.mjs)
can introduce the subject directly. In [the inspection vocabulary](inspection)
`subject visited` designates field 2, whereas `subject signed` designates
field 1. `inspect --structure` exports the enabled `subjects` in each
language. Store them as a name-to-slot map alongside that language's
dictionary. A dictionary line can exist even when its column says `-`.
Missing slot information leaves the wording explicit.

Supply a noun's `introduce` and optionally its `relative` as in the
[examiner forms](inspection.forms.json). The latter licenses a positive
description of one participant who must also satisfy the next condition.
Two independent scopes introduce the noun twice. Competing referents
inside the description, a reflexive, and identical introductions for
different sorts all prevent this shortening. Use
`node checks/test-subjects.mjs --show` to see the two languages before
the typographic joining of Hebrew prepositions.

Another construction needs only the existing named vocabulary.
[A fixed participant](identity.mjs) can be named in the heading and
every call when a single unscoped ground starts by equating a role with
a named constant, followed by a conjunction of positive calls. At least
one such call must use the role. The noun features have to match.
The link check reconstructs the binding from the rule and checks every
site. Both the original role and the equality remain inspectable.
The [filing example](../checks/fixtures/reading/filing.law) contrasts
a fixed office, alternatives, separate grounds and a role appearing
only in the equality. No choice depends on the current record.

For [first mentions](introductions.mjs), a noun's optional `resume`
sets the later wording, such as “that attempt”. A positive test can
introduce a witness in the object position of the verb. An `events`
entry gives the names of its event and actor fields and a verb for the
actor. The event must be the declared subject in the original phrase.
An `adjuncts` entry maps a reviewed predicate opening to a preposition,
as in “was directed toward” and “toward”. The [gift forms](gift.forms.json)
exercise both alternatives and the subsequent reference. The inspector
connects the verb to the event binder and the original argument.

The [writing forms](writing.forms.json) illustrate two ways to use
named case fields.

- `topics` maps a relation to the field that selects a branch. Each
  ground must begin with a positive equality to a different constant.
  The selected field cannot appear in the other tests.
- `predications` declares the context, subject and object fields and
  a title. Each ground needs two assignments and one positive unary
  test from `classifiers`. The selected context's `frames` entry supplies
  a verb and optionally a nominal prefix. The predicate supplies the
  subject's class description. The object comes from the value assigned
  by the rule. Mark a caption that already names the full source
  `citation: true` to avoid printing the reference twice.

Both layouts retain the selecting equality. The publisher's links
to source passages have no effect on their eligibility. See
`node checks/test-introductions.mjs` for a game with the same grammar,
reordered fields, two possible shots and a duplicate key.

## Compatibility checks

After `lake build law`, run `python3 -B checks/reader.py`. The test exports from an isolated publisher directory, builds the renderer archive and exercises it with an empty command search path. It also reads a saved v1 publication and tries damaged and incompatible inputs.

`python3 -B checks/reader.py --collection` builds the full collection through the portable renderer. The [reader suite](../checks/stability.sh) then checks that resulting page against Hereby and in Chromium. Keep old fixtures when a producer changes. A release that claims to support a version should read earlier publications of that version.

## Embed a projection in another site

A lawbook with its own catalogue can keep its routes, dates, citations and source links. The [shared component](embedded.js) handles the projected rules, definitions, language controls, explanations, navigation and layout.

```sh
python3 -B hereby-reader.pyz --components --out projection.json
```

The output format is `hereby.projection/1`. This file contains **executable assets**. Obtain it from a trusted renderer. A site builder checks the format, includes `css` in its stylesheet, inserts `html` once in the document, then loads `script` as a classic script after the markup. Include `circuit` separately if the site runs compiled queries. The embedded surface shares the document's IDs and styles. It supports one reader instance per document.

```js
const reader = createHerebyProjection();
const edition = book.editions[0];
reader.mount(document.getElementById("modelHost"), book, edition);
// Before navigating away
reader.unmount();
```

Mounting replaces the target element. Supply a new target for the next mount. The [host test](check-host.cjs) demonstrates the complete sequence with native-only Hebrew, translated and native-only English editions.

- `book.language` selects the original. Supply a projection for each available language in `edition.styles` and the matching block list at `edition[language]`. The current locale tables support Hebrew and English. A monolingual book needs only its own blocks. A host may request another available language with the `language` mount option.
- A publisher can build the shared part of the edition with [add_language](inspection.py). Start with compact `source`, audit `tables` keyed by name and an empty `styles` object. Add each checked inspection result, then supply the roster, primary rule IDs, component origins and local vocabulary as in the collection. The publisher remains responsible for reading the generated page back and checking its formal source.
- The optional `toggle` is a host button for inspection. `decorate(group, index)` can attach source links to each rendered rule. `notice(element)` can supply an editorial warning. `onLayout` at creation lets the host adjust its surrounding navigation. The optional `decode(version)` helper reads an edition stored in `version.model` as base64 of gzip-compressed JSON.
- A language can supply a layout adapter under `layouts[language]` at creation. Its `blocks` method receives the checked blocks, edition and naming helpers. Its optional `annotate` method receives a block, a rendered cell and the standard annotation callback. Preserve block order, origins and kinds. Check referents and recoverability separately. Preserving paragraph identity alone cannot establish that a rewritten sentence is faithful.

The component exporter assembles explicitly named sections and modules. A host never needs to search the collection template for a CSS selector or copy part of a JavaScript function. Run `python3 -B checks/reader.py --collection --browser` with Playwright and Chromium installed to exercise the packaged interface.

## Read a fragment without a case

`law structure BOOK` emits the parsed rule tree. Use this for a library or a statute with unfilled roles, missing type rosters or references to other books. It runs the same source reader as `law source`. An invalid sentence still fails. A successful parse establishes no claim about linking, type correctness, truth or the availability of an answer. The command does not choose a sample case, supply unknown facts, expand assignments or export an executable model. Normal serialization limits apply to each document.

```sh
.lake/build/bin/law structure books/watch.law
```

The UTF-8 JSON object has format `hereby.structure/1`.

- `inputs` lists names, ordered role bindings and modes (`required`, `open`, `closed`). A binding is a pair of name and sort. An anonymous input column has an empty name.
- `relations` lists names, bindings, optional coverage calls and ordered alternative clauses. Each clause has a distinct position, a label, witness bindings and a body. Preserve the entire label even when the reader shows only a citation.
- `assumptions` contains formula trees. `declarations` holds the remaining canonical notation, including domains, categories, sort declarations and evidence.
- `types` exposes the explicit domain, sort and category declarations as ordered data. Older documents can omit this field. Keep the original `declarations` string for canonical notation.

Add `--origins` to include `source` (ordered pairs of key and canonical
line), `origins` (keys and contributing parts) and `concepts` (versioned
library identities with their local names, bindings and exports). Blank
lines have an empty key. A clause inherits its rule's part. Positions in
this text belong to the normalized book. The original files can have
different line numbers. Check file names before publishing.

An instance with [adapted input fields](../library/README.md#match-different-field-names-and-orders)
also carries `fields`. Each entry is a pair of the formal input name and
a list of `[formal, local]` field pairs in local declaration order,
excluding context keys. Look up the local predicate in the instance's
`inputs`. Multiple input names can point to that predicate. The tree
already has its arguments in local order. Applying the permutation
again would change the rule.

For controlled prose, `law inspect BOOK LANGUAGE TERMS --styles --structure`
includes the same tree under `structure`, computed from the same assembly
as the page. The three origin fields already travel with the page.
`subjects` lists the vocabulary's positive predicates with a checked
leading subject slot (one-based). A missing entry cannot license an
omitted subject in this language.
`mentions` pairs a vocabulary key with the name, sorts and one-based
slots of a quoted claim. For example, a phrase can refer to a claim
about the second and third participants in a report. Only the report is
tested. Inspection type checks the book and reads the generated prose
back. Answering a question requires a model and a record.

The controlled [word links](wording.mjs) use the same
[occurrence index](reading.mjs) as a fragment renderer.

```js
import {readingIndex} from './reading.mjs';
import {linkProjection} from './wording.mjs';

const index = readingIndex(inspection.structure, inspection);
const page = linkProjection(index, inspection.blocks, inspection.mentions);
for (const occurrence of page.meaning(piece)) {
  console.log(occurrence.id, occurrence.source, page.words(occurrence.id));
}
```

Use a piece from these exact blocks. `page.at(piece.node)` accepts a
printer address and returns every occurrence linked there. Address
strings alone can be misleading. “No person” can stand for a negation
and an existential, and a single question can compare two records.
An omitted subject keeps its own empty piece and binder. The adapter
checks the annotations against the rule tree before layout. It assumes
the words themselves came from the checked printer. Later changes to
the wording need separate checks.

For editions with a rule tree, a layout adapter also receives `links`
with the selected language's controlled projection. Retain the printer
node on each piece. A word that absorbs other pieces can give their
printer addresses in `covers` within the same paragraph. For example,
“more than half of” expresses a comparison, a multiplier and two counts.
`checkedLayout(links, blocks)` returns the laid out blocks, the links
in both directions and a map of silent occurrences. The reader restores
the controlled wording of a definition if any of its occurrences would
lose their last visible link without an explicit omission. The
`restored` set records which definitions needed that fallback. Even a
complete set of links cannot establish that a phrase expresses the
right sense or that a pronoun is unambiguous to a reader.

The optional `types` object contains three arrays of pairs. Each entry of
`domains` is a domain name and its ordered roster of value strings. An
entry of `categories` is a relation name and the category given by the
author. Each entry of `sorts` pairs a sort name with one of the following
arrays.

| Example declaration | Second element |
| --- | --- |
| `kind Person = Entity` | `["kind","Entity"]` |
| `role Recipient = Person` | `["role","Person"]` |
| `point Date = day` | `["point","day"]` |
| `unit Rate = crown / day` | `["unit",["crown"],["day"]]` |
| `unit Votes = 1` | `["unit",[],[]]` |

These are declarations as parsed. A fragment can name an absent carrier
or omit a domain entirely. No inferred unit, default category or fabricated
empty roster is added. A shared carrier permits a question about identity
in a valid book. It does not let a caller swap role types. Only a checked
assembly establishes that the declarations and their uses are compatible.

Every node is an array starting with a tag. For example, the body of the watch rule is

```json
["compare","=",["count","k","Keeper",["call","assigned",[["role","k"]]]],["value","1"]]
```

The [encoder](../LawCLI/Structure.lean) specifies the order of fields for each constructor. Keep role references distinct from constants and introduce bindings in the scope of their bodies. Preserve the difference between an absent source list and an empty list in an alternative. A label or name containing “or” is one string. Only an `or` node introduces disjunction.

A publisher supplies edition identity, source anchors and language conventions. Store the exact input separately for comparison. The syntax tree cannot recover comments, original spacing or publication history. A renderer can offer links to local definitions and show unresolved external calls explicitly. Interactive questions can use a separate [explorer export](#try-one-book) from a fully assembled case.
