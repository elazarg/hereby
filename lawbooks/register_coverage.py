"""Reconcile a dated register with publications and edition-specific reviews."""
from dataclasses import dataclass
from typing import Hashable


@dataclass(frozen=True)
class Coverage:
    latest: Hashable | None
    missing: tuple[Hashable, ...]
    reviewed_at: Hashable | None

    @property
    def review(self):
        if self.reviewed_at is None:
            return "absent"
        return "current" if self.latest == self.reviewed_at else "stale"

    @property
    def complete(self):
        return self.latest is not None and not self.missing


def reconcile(register, publications, reviews=None):
    """Return coverage in register order, retaining the order of missing links.

    register maps title IDs to expected link IDs. Each publication pairs an
    edition ID with a map from affected titles to the links it satisfies.
    An empty link list advances that title without consuming a register link.
    reviews maps titles to the edition IDs of their documented reviews.
    """
    remaining = {}
    for title, links in register.items():
        pending = {}
        for link in links:
            if link in pending:
                raise ValueError(f"Duplicate register link {title!r} {link!r}")
            pending[link] = None
        remaining[title] = pending

    latest = {}
    seen = set()
    for edition, affected in publications:
        if edition is None or edition in seen or not affected:
            raise ValueError(f"Missing, repeated or empty publication {edition!r}")
        seen.add(edition)
        for title, links in affected.items():
            if title not in remaining:
                raise ValueError(f"Unknown title {title!r} at {edition!r}")
            for link in links:
                if link not in remaining[title]:
                    raise ValueError(f"Unexpected or repeated link {title!r} {link!r} at {edition!r}")
                del remaining[title][link]
            latest[title] = edition

    reviews = {} if reviews is None else reviews
    for title, edition in reviews.items():
        if title not in remaining or edition is None:
            raise ValueError(f"Invalid review for {title!r}")
    return {title: Coverage(latest.get(title), tuple(pending), reviews.get(title))
            for title, pending in remaining.items()}
