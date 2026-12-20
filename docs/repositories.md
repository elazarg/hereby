# Hereby and the formal-law repositories

Proposed layout for [formal-law](https://github.com/formal-law). Hereby is the name of the language. The package and executable remain `law`, the Lean namespace remains `Law`, and the file extension remains `.law`. Existing book imports, wire formats and scripts keep their names.

A separate repository earns its maintenance cost when someone can use, release or review it independently. The strongest boundary here is what a commit means. A release of the evaluator, a revised interpretation of a statute and a publication in the official gazette are three different events.

## Where to go

| I want to… | Proposed repository | What changes together |
| --- | --- | --- |
| Write a rule, run a query or improve the language | `hereby` | Lean semantics, CLI, solvers, standard library, checked projection, examples and conformance tests |
| Build a reading or editing interface | `reader` | Browser components, accessibility, layouts, interactive queries and rendering tests. Extract after the interface tests below pass. |
| Study the mathematics | `normative-metatheory` | Existing independent Lean project and research notes. The [realization proofs](../experiments/realization/README.md) stay with Hereby as a client of both. |
| Inspect Israeli statutes at a particular publication | `lawbook-israel` | Existing legislative Git history, one published change per commit |
| Check, reproduce or improve that reading | `israel-tools` | Event inputs, replay, reviewed inventories, local libraries, assemblies, evidence, tests, Hebrew terminology and publication adapters |
| Study the US Constitution | `lawbook-us` | Transcription, provision index, formalized questions, checks and tailored presentation. It has no legislative replay invariant today. |
| Browse publications or reproduce a site release | `formal-law.github.io` | Landing page, routes, release manifest, assembly and deployment checks |

Start with the three existing repositories, then the Israeli companion and site. The US work is a separate local project pending publication review. Extract the reader last. Repository names describe the target layout, not live links.

## What stays together

**Standard library.** Ship [library](../library/README.md) with Hereby. Its contracts and examples test the language. A consumer can already select a versioned definition such as `order.strict@1`. Pin the revision containing its implementation too. A change to an Israeli roster or commencement rule belongs in the Israeli companion. Promote a definition when unrelated clients share its meaning and its assumptions can be made explicit. Split the library only if it must support several engine releases on an independent schedule. First make manifest imports resolve against an explicit library root and test an installed copy outside the checkout.

**Legal standard library.** Give [shared legal concepts](../library/legal/README.md) a distinct catalogue and review policy inside the distribution. The language can also serve nonlegal domains. No country owns the definition of duty performance. Each jurisdiction owns its choices about who owes the duty, what counts as performance and how to express it. Keep concept identities independent of repository paths and display languages. If legal reviewers eventually need a separate release process, move the catalogue and definitions together and retain the same identities.

**Wording.** The author must be able to generate, inspect and read back a law without a browser. Keep [the grammar](../lexicons/grammar), agreement, binding, checked wording alternatives and occurrence identities in Hereby. The [CLI](../LawCLI/Load.lean) embeds the grammar at build time. The old `views/grammar` link keeps existing exporters and the [locked edition](../examples/edition/README.md) usable. Book-specific names, translations and citations travel with the book. A Hebrew adapter can serve many jurisdictions. A Hebrew term denoting a particular statutory office still belongs to its book.

**Reader.** The [publication interface](../views/interface.md) now separates production from rendering. A client can publish a single explorer using the installed executable and two Python files. The same portable renderer handles the example collection offline. The [compatibility test](../checks/reader.py) separates the two directories, reads an earlier publication and checks rejection of incompatible data. The shared [inspection checks](../views/inspection.py) are independent of the example catalogue.

Before moving the reader to a separate repository, address the remaining dependencies.

1. The Israeli publisher takes fragments of HTML, CSS and JavaScript from the collection to embed in its own site. Give embedded projections a supported interface and check an Israeli chapter against its current wording and source jumps. The US guided cases still import the compatibility functions from `audit.py`. Switch them to saved explorer data and test their links.
2. Some `.parts` files import sample vocabulary tables under `views/`. Keep these with the examples. [Snapshot replay](../checks/snapshot.cjs) still imports the browser's circuit evaluator. Assign ownership of that evaluator and test both clients against the same saved fixtures before separating them.
3. Keep the custom collection's navigation and interviews with its publisher as the generic reading components become reusable. Test keyboard navigation, RTL, source jumps, answers and grounds with a separately released renderer. A browser shortening must preserve the mapping to the full expression. No separate naturalization repository yet.

## Preserve Israeli history

The current coordination directory is not a repository. Never import it wholesale. Start the companion from an explicit list of reviewed inputs. Include the event descriptors, verbatim messages and file bytes needed for replay, the checks and their supporting libraries. Separate redistributable sources from local caches, operational logs, working drafts and historical checkouts. Keep a reproducible inventory of any required external inputs. Review provenance, size and publication rights before the first push.

- Commit draft inputs independently of released inputs. A pending review can replace hundreds of historical rule files while leaving the publication count unchanged. Replay the exact companion revision paired with the release, then check a candidate separately against its stated predecessor.
- The legislative tree contains resulting statutes. Commit messages carry the original Hebrew enactment or amendment. Keep CI, setup, metadata, corrections to tooling and merge commits out of that history. One publication can change several laws.
- Publication order differs from commencement and from Git recording time. A citation should include the gazette reference and provision, plus the precise model edition being inspected.
- A backfill can change all later commit IDs. Retain the old tip under an immutable release reference before replacement. Pair it with the companion commit and engine revision. A text hash alone cannot reconstruct the commit chain. Run `python3 -B tools/history.py check` from the companion against a clean independent checkout and require identical tip IDs.
- Preserve the verification of the previous tip and the explicit lease in `tools/publish_checked.sh`. Test organization rules against a disposable replay first. Restrict any permission to replace legislative history to the publication process. Ordinary development repositories need no such exception.

Keep `formal-law/` as a plain local parent. Use one directory per repository. Today `tools/history.py` expects a nested `lawbook-israel`, the staging scripts use the same relative name, and `tools/upstream.py` reaches a sibling called `law`. The US checks depend on their current depth too. Pass explicit engine, library, reader and legislative paths through the build entry points before relocating checkouts. Keep staging paths relative to each isolated replay. Exercise a differently named temporary layout and ensure archive copies contain real Git directories. A symlink to the live book can turn an archive into a pointer to changing data.

## Publication and cutover

Use one site with independent releases. Reserve `/` for navigation, `/examples/` for the Hereby collection, `/israel/` for the reviewed Israeli selection and `/us/` for the US reader when published. Preserve old example fragments at the root. Label a reader's actual coverage independently of the latest model inventory.

Each route records its own producer commit, book revision, Hereby and reader versions, selected entries and artifact digest. Assemble only reviewed static files. Test a one-route update with unchanged digests elsewhere, plus direct links with query strings and fragments. Restore a prior manifest and artifacts to roll back. The present `gh-pages` branch holds both the sample site and Israeli files, including fonts and license. Preserve the complete tree as the first baseline.

1. Inventory public branches, tags, default branches, rules, workflow permissions and Pages settings. Compare remote tips with the intended public trees. Preserve local research branches and separate article checkouts privately.
2. Prepare the site and test the old routes before transferring the repository serving them. [GitHub redirects repository URLs but excludes Pages](https://docs.github.com/en/repositories/creating-and-managing-repositories/transferring-a-repository). Where the former account site is available, serve a compatibility page there preserving path, query and fragment. Avoid recreating the old repository name, which destroys repository redirects.
3. Transfer the existing repositories in place. Verify refs before any new commits. Update remotes, source URLs, Lake configuration and manifests without changing the pinned theory revision. Run replay and the [integration checks](roadmap.md#0--reproduce-the-baseline) against the transferred clients. Keep legislative publishing paused until the checked tip, remote destination and release permissions agree.
4. Release from pinned sources. Test fresh clones and old citations, including a backfilled edition. Move local directories only after the path tests pass. Keep the old working layout available until then.
