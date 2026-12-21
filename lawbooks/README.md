# Lawbook tools

These tools work on publications. They are independent of the Hereby evaluator and of the way a jurisdiction numbers provisions. This directory is the starting point for the proposed `lawbook-tools` repository. It can already be copied and tested on its own with Python 3.10 or later and Git.

## A register with one commit per publication

Run `python3 -B lawbooks/check.py` for a [small working example](check.py). One notice is translated, two texts change in a single publication, then one is withdrawn. A working edit exists alongside the published files. The test also checks a pinned earlier release.

Pass [verified_history](publication_history.py) a repository, an ordered sequence of events and a revision. Each event is a triple of local metadata, the original message as bytes including the final newline, and a dictionary from relative `Path` objects to file bytes. Use `None` for an explicit deletion. A publication may repeat an unchanged file together with files that changed.

```python
from publication_history import verified_history

for commit, (metadata, message, files) in verified_history(repository, events, revision):
    display_publication(commit, metadata, message, files)
```

The function checks the entire sequence before returning it. It follows the chosen revision and reads Git objects directly. It requires a complete linear history with one event per commit. Every file change must be declared and each supplied snapshot must agree with that commit. An unrelated working edit has no effect. An extra changed file, a message mismatch, a missing event or a merge fails the comparison. The supported tree contains regular non-executable files.

The adapter supplies event order, source authentication, publication dates, exact filenames, decoding and metadata. A pinned commit identifies a release. Independently reproducing the exact commit IDs also requires the original authorship and recording metadata. The check says nothing about the legal effect of publication or the accuracy of a reading.

## Rebuilding a release

Use `replay` for a journal recorded by a single identity per event, with the author and committer sharing a timestamp. The callback reads the local metadata. It supplies the Git name, email and recording time in ISO format with an explicit UTC offset. The recording time can differ from enactment, publication and commencement.

```python
from pathlib import Path
from tempfile import TemporaryDirectory
from publication_history import replay

def recording(metadata):
    return "Example Register", "register@example.invalid", metadata["time"]

with TemporaryDirectory() as directory:
    tip = replay(Path(directory) / "register", events, recording,
                 expected_tip=release_commit)
```

Supply a full commit ID from a trusted release record for a historical reconstruction. This checks recording metadata as well as the chain of snapshots and messages. When preparing a new release, omit `expected_tip` and compare the returned ID to an independently assembled candidate. Replay uses SHA-1 by default and selects SHA-256 for a 64-digit pin. Every successful replay also passes `verified_history`.

Use a fresh destination outside your working books. Replay creates an independent Git repository on `main`, with no remote configured by the tool. It runs ordinary Git hooks. A failed run can leave a partial checkout for inspection. Keep only successful results. Use trusted inputs, Git configuration and hooks. Paths must be relative, with no traversal, symlinks, Git control directories or `.gitattributes`. Use a regular file tree on a case-sensitive filesystem. Each event must change at least one file.

Reconstruction has no authority to publish. The custodian still decides which release to trust, whether earlier publications may be corrected and who may update the official register. A book with signed commits or separate author and committer details can use the read-only checker independently.

## Finding gaps and reviews due

[reconcile](register_coverage.py) compares the links in a dated register with
a journal in publication order. A link identifies one source document for
one title. Keep its source namespace when two series reuse numbers. A joint
act can satisfy a link on each of several titles. An unindexed correction
can advance an edition without satisfying any link.

```python
from register_coverage import reconcile

act = ("act", 7)
order = ("order", 7)
register = {"port": [act], "city": [act, order]}
journal = [("A", {"port": [act], "city": [act]}),
           ("B", {"port": []})]
status = reconcile(register, journal, {"port": "A", "city": "A"})
assert status["port"].complete and status["port"].review == "stale"
assert status["city"].missing == (order,) and status["city"].review == "current"
```

A title is complete relative to this register when it has a recorded edition
and no missing links. Review status compares the supplied review ID with
the latest edition touching that title. A missing review is `absent`. A
historical review can reference an older release outside this journal.
Keep both dimensions in the work queue. A current review of the recorded
text can coexist with missing amendments.

The adapter supplies hashable IDs, resolves source matches and checks review
evidence. Use verified release IDs when available. Preserve the register date
and journal tip alongside the report. Unknown titles, duplicate links within
a title, reuse of an edition ID and claims against unlisted links fail.
The result makes no claim about the register's exhaustiveness, the law in
force or the quality of an interpretation.

## Comparing sections

`changes(old, new)` accepts two lists of sections with an `id`, a `title` and a `body` of paragraph strings. IDs must be unique within each edition. The output lists changed sections in new order, followed by removals. Concatenating spans marked `=` and `-` recovers the old text. Using `=` and `+` recovers the new text. Paragraphs are joined with two newlines.

A book supplies stable provision identities, including any correspondence across a renumbering. The comparison does not infer identity from similar wording, report moves of otherwise identical sections, or claim that a textual amendment changes the formal answers. Use [amendment review](../docs/amendments.md) for the last question.

Books arranged as curated editions can use the section comparison and [projection host](../views/interface.md#embed-a-projection-in-another-site) without adopting the legislative Git convention.

## Reviewing distinctions inside inputs

Pass the JSON from `law structure` and the words to look for to the browser
or Node module. For example, with the parsed document in `doc`:

```js
import {compoundInputs} from './distinctions.mjs';
for (const [name, input] of compoundInputs(doc, ['or', 'או'])) {
  for (const use of input.uses) console.log(name, use);
}
```

The index matches whole interior underscore-separated words in input names.
It includes unused inputs. Each direct call records its arguments, enclosing
assumption, coverage condition or labelled clause, and path through the syntax
tree. Indices start at zero. An `or` on the path combines expressions around
the call. The name itself still supplies one answer per tuple. Use these
matches to ask which distinctions a reader needs. Names alone cannot establish
that the assessment should be split, or find every bundled assessment.

## Can a reader tell the participants apart?

An input such as `delivered(Person,Item,Person)` specifies the argument
order but leaves the direction of delivery to the author. Locate those
declarations and inspect every direct call with the same parsed document.

```js
import {reviewInputs} from './distinctions.mjs';
const {compounds, positions} = reviewInputs(doc, ['or', 'או']);
for (const [name, input] of positions) {
  for (const group of input.groups) console.log(name, group.sort, group.unnamed);
  for (const use of input.uses) console.log(use.relation, use.clause, use.args);
}
```

The `positions` index selects a repeated sort when at least one of its
positions is unnamed. `group.positions` covers the entire group and
`group.unnamed` lists the missing names. An input can appear in both
indices. Each use has an `occurrence` number among calls of that input in
one clause, coverage guard or assumption. Positions and occurrences start
at zero. They follow the parsed order, independently of word order in a
translation. They are local to the edition.

A named field helps a reviewer ask which role a call supplies. A
well-named predicate can still have its arguments reversed in a rule.
Test the two directions separately. This review works without a roster
and makes no claim about which direction the law intends.

## Which values must agree?

Use the same parsed document with `keys.mjs`. For a valid book, a recognized
bound holds on every admitted record. No case roster or sample is used.

```js
import {cardinality, reviewJoins} from './keys.mjs';
const keys = cardinality(doc);
for (const row of reviewJoins(doc, keys)) {
  console.log(row.relation, row.left.sort, row.common?.assumption);
}
```

`keys.forRelation(name)` returns the positions of the key and value, a
`total` flag and a link to the assumption. Indices start at zero.
A fact means *at most one* value for each key. Only an exact count of one
on a single input establishes totality here. An upper bound on a union
also bounds each member. An exact count on the union alone does not make
any individual member total.

The analysis recognizes universal counts in unconditional assumptions,
including conjuncts. Every key variable and the counted variable must each
occupy one position. Membership can follow through positive calls that
pass the full tuple in any order, provided every alternative implies the
same bound on the same positions. The analysis skips coverage fallbacks
and does not rely on circular reasoning.

`reviewJoins` looks at positive conjunctions of different calls on the same
ordered arguments. It follows simple forwarding definitions to a single
clause with local witnesses. A pair of witnesses of the same sort warrants
a question. Should the acts or observations concern a single value?
`common` identifies a shared upper bound on the same key when both
witnesses must belong to that population. Without such a certificate the
review leaves the question open. It cannot conclude that different values
are possible. It also skips many policies, including negative tests,
alternative definitions and changes of the calling tuple.

Run `node check-keys.mjs` here to exercise the structural checks.

The review also compares inline `some` conditions and calls to helpers,
including inside a surrounding quantifier. Each inline choice is treated
as a helper whose parameters are its free variables in enclosing
declaration order. The arm's `inline` field identifies that binder in
the syntax tree. Renaming a bound variable does not make it a parameter.
The review skips unused variables, does not descend through negation or
record comparisons, and never combines two alternatives.

A pair can have two kinds of evidence, conditional on **both** arms
succeeding in an admitted record.

* `common` identifies the assumption and key establishing a shared value.
* `disjoint` records two necessary comparisons that no single integer can
  satisfy together. Only direct conjuncts comparing the local variable
  with an integer literal supply bounds. The tests preserve exact
  integers and strict inequalities. Overlapping intervals do not show
  that a suitable value occurs in the roster.

When both kinds are present the two arms cannot succeed together. This
says nothing about other alternatives or about whether the book admits
records. When neither is present, ask whether the same value is required
and test the consequences in a concrete book.

`scope.mjs` also exports `walkExpression(root, visitor)` and
`capturedFields(expr, enclosingFields)`. The visitor receives each node,
its path and the fields bound inside the expression. Return false to
skip its children. The field lookup returns null if a free name has no
unique declaration in the supplied environment.

## Where is a particular value named?

`valueUses(doc)` in `scope.mjs` returns occurrences of fixed values in
calls and identity tests, including assumptions and coverage. Each entry
retains the syntax node, the zero-based position, the sort, the value
and the enclosing clause or assumption. Call positions come from the
named predicate's declaration. An equality such as `x = @Court` uses
the declared type of x in its scope. Arithmetic literals, words in
predicate names and arguments of unresolved calls are outside this index.

A matching spelling across two sorts need not identify the same object.
Use an explicit shared carrier when comparing roles of one domain. These
occurrences record the references made by the rules. They establish
neither membership in the final roster nor truth in a given case.

## Where does a variable go?

`bindingIndex(rule)` in `scope.mjs` indexes one definition. Its `heading`
array follows the declared order. The `fields` array also includes local
declarations. Each field has a list of `sites` in coverage and clauses.
A call site records a zero-based argument `position` and an index into
`calls`. Sites in arithmetic and identity tests give the enclosing node
and operand position. The path identifies the occurrence in that condition.

To follow an argument, start with `index.calls[i].args[position]` in
the caller. All references to the same variable return the same field.
To continue into the definition of the called relation, look up its
`heading[position]`. A variable passed twice has one identity in the
caller and two positions in the called definition. A constant has no
local binding. Missing or ambiguous variable declarations appear in
`unresolved` and never supply a guessed field.

Use `index.indexOf(node)` on an occurrence in a parsed tree. It returns
null for a node outside the definition or one shared by several paths.
Call numbering is in syntax traversal order, starting with coverage.
An occurrence index is meaningful only within that rule and version.
Run `node check-scope.mjs` to exercise these distinctions.

## What is the reader pointing at?

Use [reading.mjs](reading.mjs) to work with a whole `hereby.structure/1`
document. It uses the same expression traversal as `bindingIndex`. It
requires neither a model nor a vocabulary.

```js
import {readingIndex, wordLinks} from './reading.mjs';

const index = readingIndex(document);
const call = index.calls.find(x => x.purpose === 'current');
if (call) {
  const other = index.byId.get(call.peer);
  console.log(call.source, call.args, other.args);
}
```

`rules` lists the conclusions, each with its own binders, optional coverage
test and grounds. `paragraphs` includes assumptions. `byId` covers the
expressions, labels, binders and arguments. An input or conclusion has a
signature and any declared category. A call's `target` is its declaration.
For each argument, `field` and `expected` come from that declaration. A
variable's `target` and `sort` come from its own binding. A constant has
no binder. A numeric literal outside a call or equality has no slot.
`uses(id)` goes the other way. `unresolved` includes missing predicates,
wrong arity, missing referenced grounds and missing or ambiguous bindings.
An empty list cannot establish that the book passes the type checker.

Identifiers are local to one edition. `at(node)` looks up an object from
the parsed tree, returning null if the object occurs more than once. Use
`occurrences(node)` for a shared subtree. The optional metadata from
`law structure BOOK --origins` gives each occurrence its canonical line
and contributing parts and gives library exports their versioned identity.

For each rendering, create `const links = wordLinks(index)` and call
`links.attach(token, ...items)` with the occurrences expressed by a token
object. Query `links.meaning(token)` or `links.words(id)`. A single
report phrase can stand for two tests, one in each record. The two
occurrences retain independent IDs and argument lists even if identical.
Whether a particular wording is faithful is a separate check.

A field with no sites in a definition may be intentional. For instance,
several rules may share a time parameter that only some of them read.
Conversely, a syntactic use need not affect a verdict. A predicate may
ignore the argument it receives, or another ground may settle the case.
Check dependency with admitted records separately.
