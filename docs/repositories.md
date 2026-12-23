# Hereby and the formal-law repositories

The [Hereby repository](https://github.com/formal-law/hereby) publishes the [example reader](https://formal-law.github.io/hereby/). The package and executable remain `law`, the Lean namespace remains `Law`, and the file extension remains `.law`. Existing book imports, wire formats and scripts keep their names.

The repositories below belong to [formal-law](https://github.com/formal-law). Hereby, the Israeli lawbook and the metatheory are public. The others are private for now. Hereby still holds its own copy of the reader and the shared tools, so that part of the split is unfinished.

A separate repository earns its maintenance cost when someone can use, release or review it independently. The strongest boundary here is what a commit means. A release of the evaluator, a revised interpretation of a statute and a publication in the official gazette are three different events.

## Where to go

| I want to… | Repository | What changes together |
| --- | --- | --- |
| Write a rule, run a query or improve the language | `hereby` | Lean semantics, CLI, solvers, standard library, checked projection, examples and conformance tests |
| Build a reading or editing interface | `reader` | Browser components, accessibility, layouts, interactive queries and rendering tests. Extract after the interface tests below pass. |
| Study the mathematics | `normative-metatheory` | Existing independent Lean project and research notes. The [realization proofs](../experiments/realization/README.md) stay with Hereby as a client of both. |
| Build a lawbook for a new jurisdiction | `lawbook-tools` | [Publication checks, replay and section comparisons](../lawbooks/README.md), with shared import and release tools as they mature |
| Inspect Israeli statutes at a particular publication | `lawbook-israel` | Existing legislative Git history, one published change per commit |
| Check, reproduce or improve that reading | `israel` | Companion data, reviewed event inputs, local concepts, assemblies, evidence, tests and source adapters |
| Study the US Constitution | `lawbook-us` | Transcription, provision index, formalized questions, checks and tailored presentation. It has no legislative replay invariant today. |
| Browse publications or reproduce a site release | `formal-law.github.io` | Landing page, routes, release manifest, assembly and deployment checks |

The US work is pending publication review. Remove the copies in Hereby last, after the reader and the tools have been tested without them.

## What stays together

**Standard library.** Ship [library](../library/README.md) with Hereby. Its contracts and examples test the language. A consumer can already select a versioned definition such as `order.strict@1`. Pin the revision containing its implementation too. A change to an Israeli roster or commencement rule belongs in the Israeli companion. Promote a definition when unrelated clients share its meaning and its assumptions can be made explicit. Split the library only if it must support several engine releases on an independent schedule. First make manifest imports resolve against an explicit library root and test an installed copy outside the checkout.

**Legal standard library.** Give [shared legal concepts](../library/legal/README.md) a distinct catalogue and review policy inside the distribution. The language can also serve nonlegal domains. No country owns the definition of duty performance. Each jurisdiction owns its choices about who owes the duty, what counts as performance and how to express it. Keep concept identities independent of repository paths and display languages. If legal reviewers eventually need a separate release process, move the catalogue and definitions together and retain the same identities.

**Wording.** The author must be able to generate, inspect and read back a law without a browser. Keep [the grammar](../lexicons/grammar), agreement, binding, checked wording alternatives and occurrence identities in Hereby. The [CLI](../LawCLI/Load.lean) embeds the grammar at build time. The old `views/grammar` link keeps existing exporters and the [locked edition](../examples/edition/README.md) usable. Book-specific names, translations and citations travel with the book. A Hebrew adapter can serve many jurisdictions. A Hebrew term denoting a particular statutory office still belongs to its book.

**Portable evaluation.** The [JavaScript runtime](../runtime/README.md) belongs with Hereby. Both report replay and the reader consume it. A reader release carries its own pinned copy. CI builds the CLI and checks saved reports with the entire reader directory absent.

**Reader.** The [publication interface](../views/interface.md) serves single books, the example collection and [embedded projections](../views/interface.md#embed-a-projection-in-another-site). The renderer runs offline from a Python archive. The Israeli client now uses the embedded component for layout, language selection, inspection and definition jumps. Its own adapter supplies Hebrew transformations, editorial notices and links to legislation. The US guided cases can use `publish_book.export_book` and `render.render` directly. Keep sample vocabularies with the examples that import them.

## What a new country should supply

Keep language, jurisdiction and publication channel independent. Two authorities can publish in Hebrew. One authority can issue several equally authoritative texts. A translation, a second official text and a rival interpretation need separate provenance.

| Common operation | Supplied by the book or source adapter |
| --- | --- |
| Read a register, cache inputs and match releases | Source endpoint, publication identifiers, file formats and evidence of authenticity |
| Match or reconstruct a Git publication journal | Journal order, commit message, source files, recording identity and timestamp. The journal convention is optional. |
| Track missing amendments and reviews due | Dated title and document IDs, journal matches, corrections and review evidence |
| Compare successive sections | Stable provision IDs, local numbering rules and explicit links across renumbering |
| Verify a reading and display alternatives | Rules, jurisdictions, authority, commencement, local evidence policy and competing readings |
| Render and navigate checked projections | Language resources, names, source anchors and local notes |
| Publish a collection | Selection, edition pins, citations, review status and routes |

The [history checker and replay tool](../lawbooks/README.md), [inspection checks](../views/inspection.py), portable runtime and reader are shared today. The [coverage checker](../lawbooks/register_coverage.py) tracks missing links and review freshness across registers. Source ingestion, review priorities and release orchestration still contain local assumptions. Move a reusable operation once its inputs and independent tests are clear. Keep special corrections to a named publication in data with precise applicability and provenance. Avoid copying a country's build scripts to start a second lawbook.

The Israeli preview compares two constructions of the same frozen events. Its existing importer builds the candidate. The shared replay tool builds a separate reference checkout with the recording details supplied by the companion. The companion also checks earlier texts and any approved corrections. A different book can use the same replay tool with its own journal and review policy. Set `LAWBOOK_TOOLS` to the directory containing `publication_history.py` to test a standalone tools checkout.

## Preserve Israeli history

The current coordination directory is not a repository. Never import it wholesale. Start the companion from an explicit list of reviewed inputs. Include the event descriptors, verbatim messages and file bytes needed for replay, the checks and their supporting libraries. Separate redistributable sources from local caches, operational logs, working drafts and historical checkouts. Keep a reproducible inventory of any required external inputs. Review provenance, size and publication rights before the first push.

- Commit draft inputs independently of released inputs. A pending review can replace hundreds of historical rule files while leaving the publication count unchanged. Replay the exact companion revision paired with the release, then check a candidate separately against its stated predecessor.
- The legislative tree contains resulting statutes. Commit messages carry the original Hebrew enactment or amendment. Keep CI, setup, metadata, corrections to tooling and merge commits out of that history. One publication can change several laws.
- Publication order differs from commencement and from Git recording time. A citation should include the gazette reference and provision, plus the precise model edition being inspected.
- A backfill can change all later commit IDs. Retain the old tip under an immutable release reference before replacement. Pair it with the companion commit and engine revision. A text hash alone cannot reconstruct the commit chain. Run `python3 -B tools/history.py check` from the companion against a clean independent checkout and require identical tip IDs.
- Preserve the verification of the previous tip and the explicit lease in `tools/publish_checked.sh`. Test organization rules against a disposable replay first. Restrict any permission to replace legislative history to the publication process. Ordinary development repositories need no such exception.

## One working checkout per repository

Keep `formal-law/` as a plain local parent. Hereby's working directory is `formal-law/hereby/`. Move the original directory with its Git history, local branches, remotes and untracked work. A second checkout can silently fall behind while a reader continues building from it.

Test callers that depend on directory depth. The original lawbook tools look for a nested `lawbook-israel` in `tools/history.py` and a sibling `law` in `tools/upstream.py`. Pass explicit paths to the engine, library, reader and legislative history where possible. Keep staging paths relative to each isolated replay.

A compatibility symlink can keep an old working path usable. Verify that `git rev-parse --absolute-git-dir` returns the same directory through both paths, then run the clients from the new location. Local moves and GitHub ownership transfers are separate decisions.

Pin releases by revision. Keep historical archives and legislative replays independent of the working checkout. A symlink to a live book would make a frozen archive change with the next publication.

## Testing the split

Run rehearsals in a temporary directory without publication remotes. Build Hereby at the intended public revision. Export the renderer from its declared assets and compare the repacked archive byte for byte. Run the US checks and both readers with the sibling engine, standard library and renderer. Check library references inside manifests too. Retain the release artifacts and discard the temporary checkouts after verification.

For the Israeli companion, freeze the journal before comparing the inventory and replay. Validate each interactive question against the same edition. A newer fixture can refer to a predicate absent from the released law, and a valid question can exceed the export budget. Preserve the prior static release until its replacement passes the reader checks. Never use the register count as a proxy for interactive coverage.

## Publication and cutover

Use one site with independent releases. Reserve `/` for navigation, `/examples/` for the Hereby collection, `/israel/` for the reviewed Israeli selection and `/us/` for the US reader when published. Preserve old example fragments at the root. Label a reader's actual coverage independently of the latest model inventory.

Each route records its own producer commit, book revision, Hereby and reader versions, selected entries and artifact digest. Assemble only reviewed static files. Test a one-route update with unchanged digests elsewhere, plus direct links with query strings and fragments. Restore a prior manifest and artifacts to roll back. The present `gh-pages` branch holds both the sample site and Israeli files, including fonts and license. Preserve the complete tree as the first baseline.

1. Inventory public branches, tags, default branches, rules, workflow permissions and Pages settings. Compare remote tips with the intended public trees. Preserve local research branches and separate article checkouts privately.
2. Prepare the site and test the old routes before transferring the repository serving them. [GitHub redirects repository URLs but excludes Pages](https://docs.github.com/en/repositories/creating-and-managing-repositories/transferring-a-repository). Where the former account site is available, serve a compatibility page there preserving path, query and fragment. Avoid recreating the old repository name, which destroys repository redirects.
3. Transfer the existing repositories in place. Verify refs before any new commits. Update remotes, source URLs, Lake configuration and manifests without changing the pinned theory revision. Run replay and the [integration checks](roadmap.md#0--reproduce-the-baseline) against the transferred clients. Keep legislative publishing paused until the checked tip, remote destination and release permissions agree.
4. Release from pinned sources. Test fresh clones and old citations, including a backfilled edition.
