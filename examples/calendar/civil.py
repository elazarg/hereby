"""Produce finite, inspectable Gregorian anniversary tables for a book."""
import argparse
from datetime import date, timedelta
from pathlib import Path


def parse(value):
    if len(value) != 8 or value.startswith("0") or not value.isascii() or not value.isdigit():
        raise ValueError("expected YYYYMMDD")
    return date.fromisoformat(value[:4] + "-" + value[4:6] + "-" + value[6:])


def stamp(day):
    return day.isoformat().replace("-", "")


def anniversary(start, years, leap):
    if years <= 0 or leap not in ("feb28", "mar1"):
        raise ValueError("choose a positive number of years and a leap convention")
    target = start.year + years
    try:
        return start.replace(year=target)
    except ValueError:
        if (start.month, start.day) != (2, 29):
            raise
        return date(target, 2, 28) if leap == "feb28" else date(target, 3, 1)


def roll(day, calendar):
    """The first missing row stops certification, even if a later day is open."""
    if calendar is None:
        return day
    while day in calendar:
        if calendar[day]:
            return day
        if day == date.max:
            break
        day += timedelta(days=1)
    return None


def table(starts, years, leap, calendar=None, *, cutoff="Cutoff", endpoint="anniversary"):
    labels = sorted(set(starts))
    if not labels:
        raise ValueError("empty start roster")
    nominal = {s: anniversary(parse(s), years, leap) for s in labels}
    ends = {s: roll(d, calendar) for s, d in nominal.items()}
    # Keep the nominal endpoints in the finite type even if the calendar runs out.
    dates = set(nominal.values()) | {d for d in ends.values() if d}
    policy = "first certified open day" if calendar is not None else "no adjustment"
    period = "1 year" if years == 1 else f"{years} years"
    lines = [f"# Gregorian anniversary, {period}, leap convention {leap}, {policy}.",
             f"type {cutoff} = " + ", ".join(sorted(stamp(d) for d in dates)),
             f"point {cutoff} = yyyymmdd", f"input {endpoint}(Date, {cutoff}) closed"]
    for start, end in ends.items():
        lines.append(f"yes {endpoint}({start}, {stamp(end)})" if end else f"# Uncovered start {start}")
    return "\n".join(lines) + "\n"


def schedule(path):
    entries = {}
    for row in path.read_text().splitlines():
        if not row.strip() or row.startswith("#"):
            continue
        value, status = row.split()
        day = parse(value)
        if day in entries or status not in ("open", "closed"):
            raise ValueError(f"invalid calendar entry {row}")
        entries[day] = status == "open"
    return entries


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("starts", nargs="+")
    parser.add_argument("--years", type=int, required=True)
    parser.add_argument("--leap", choices=("feb28", "mar1"), required=True)
    parser.add_argument("--roll", type=Path, help="table of YYYYMMDD open/closed")
    args = parser.parse_args()
    try:
        print(table(args.starts, args.years, args.leap,
                    schedule(args.roll) if args.roll else None), end="")
    except (ValueError, OverflowError) as e:
        parser.error(str(e))
