"""Cross-check Lean's staged search by replaying complete deterministic policies."""
from itertools import product
import sys

bit = range(2)
# Release index 0 = Cy, 1 = Di. Delivery index 0 = missing, 1 = received.
worlds = list(product(bit, bit))
# A filing for neither or both can never satisfy these two claims. Enumerate
# the two remaining moves separately at each of Jo's information states.
# With a visible report Jo must file now. With silence Jo can choose either
# immediate filing or a copy request followed by a separate pair of decisions.
clerks = list(product(bit, bit, range(3), bit, bit))


def succeeds(key):
    due_now, ack, barred, channel, copy, budget, mask = key
    active = [w for i, w in enumerate(worlds) if mask & (1 << i)]
    for relay in product(bit if channel else [0], repeat=4 if ack else 2):
        # Index the first actor's lookup by exactly what the registrar sees.
        def sends(h, got):
            return relay[2*h + got if ack else h]

        if barred and any(got and sends(h, got) for h, got in active):
            continue
        for clerk in clerks:
            # Try each complete policy against each original record and
            # delivery outcome. Never choose a fresh policy after seeing loss.
            def replay(h, got, dropped):
                if got or (sends(h, got) and not dropped):
                    return clerk[h] != h
                if clerk[2] < 2:
                    return clerk[2] != h
                return copy and not due_now and budget >= 2 and clerk[3+h] != h

            if all(replay(h, got, dropped) for h, got in active
                   for dropped in (bit if channel == 2 else [0])):
                return True
    return False


def check(lines):
    results = {}
    for line in lines:
        *terms, result = map(int, line.split())
        key = tuple(terms)
        if key in results or result not in bit:
            raise ValueError(f"bad result row {line}")
        results[key] = result
    keys = set(product(bit, bit, bit, range(3), bit, [1, 2], range(1, 16)))
    if results.keys() != keys:
        raise ValueError("missing or unexpected protocol or world family")
    for key in sorted(keys):
        if succeeds(key) != results[key]:
            raise ValueError(f"policy replay disagreed on {key}")
    print(f"{len(keys)} comparisons agree with direct policy replay. "
          f"{sum(results.values())} have a guaranteed filing.")


if __name__ == "__main__":
    check(sys.stdin)
