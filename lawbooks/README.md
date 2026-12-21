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

## Comparing sections

`changes(old, new)` accepts two lists of sections with an `id`, a `title` and a `body` of paragraph strings. IDs must be unique within each edition. The output lists changed sections in new order, followed by removals. Concatenating spans marked `=` and `-` recovers the old text. Using `=` and `+` recovers the new text. Paragraphs are joined with two newlines.

A book supplies stable provision identities, including any correspondence across a renumbering. The comparison does not infer identity from similar wording, report moves of otherwise identical sections, or claim that a textual amendment changes the formal answers. Use [amendment review](../docs/amendments.md) for the last question.

Books arranged as curated editions can use the section comparison and [projection host](../views/interface.md#embed-a-projection-in-another-site) without adopting the legislative Git convention.
