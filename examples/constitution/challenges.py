"""Challenge the constitutional books by changing records under the same contracts."""
from datetime import date
import json
from pathlib import Path
from tempfile import TemporaryDirectory

from check import HERE, law


class Trial:
    """Substitute records only. Keep the include tree, library contracts and readings."""
    def __init__(self, folder, name):
        self.manifest = folder / (name + ".parts")
        self.records = {}
        lines = []
        for raw in (HERE / self.manifest.name).read_text().splitlines():
            fields = raw.split("#", 1)[0].split()
            if not fields:
                continue
            kind, name, *options = fields
            path = HERE / name
            if kind == "record":
                self.records[name] = path.read_text()
                path = folder / name
            lines.append(" ".join([kind, str(path), *options]))
        self.manifest.write_text("\n".join(lines) + "\n")
        self.reset()

    def reset(self):
        for name, text in self.records.items():
            (self.manifest.parent / name).write_text(text)

    def change(self, name, *changes, add=()):
        lines = self.records[name].splitlines()
        for old, new in changes:
            if lines.count(old) != 1:
                raise ValueError((name, old))
            lines[lines.index(old)] = new
        (self.manifest.parent / name).write_text("\n".join([*lines, *add]) + "\n")

    def expect(self, target, value, *flags):
        response = json.loads(law("ask", self.manifest, target, *flags, "--full-json"))
        if response["domain"] is not True or response["condition"] != value:
            raise AssertionError((target, value, response))

    def fails(self, *properties):
        report = law("verify", self.manifest, status=2)
        for name in properties:
            if "failed at " + name not in report:
                raise AssertionError((name, report))


def pending(atom):
    return {"pending": atom, "yes": True, "no": False}


def outside(key, subject):
    return {"provider": {"key": key, "subject": subject}, "yes": True, "no": False}


def calendar_record(days):
    # Include only dates in the question. The civil calendar supplies fields,
    # never the applicable text, first Monday or constitutional cutoff.
    roster = sorted({date.fromisoformat(str(d)) for d in days})
    for sort, values in [("Date", [int(d.strftime("%Y%m%d")) for d in roster]),
                         ("Year", [d.year for d in roster]), ("Month", [d.month for d in roster]),
                         ("Ordinal", [d.day for d in roster])]:
        yield f"type {sort} = " + ", ".join(map(str, sorted(set(values))))
    for d in roster:
        day = d.strftime("%Y%m%d")
        yield f"yes year_of({day},{d.year})"
        yield f"yes month({day},{d.month})"
        yield f"yes day_number({day},{d.day})"
        yield ("yes" if d.weekday() == 0 else "no") + f" monday({day})"


def calendar(folder):
    trial = Trial(folder, "assembly")
    record = "assembly.law"
    original = trial.records[record].splitlines()
    # Check every civil coordinate in the illustrative record.
    dates = next(line for line in original if line.startswith("type Date = ")).split(" = ")[1].split(", ")
    prefix = ("type Date ", "type Month ", "type Year ", "type Ordinal ", "yes day_number(",
              "yes year_of(", "yes month(", "yes monday(", "no monday(")
    if sorted(calendar_record(dates)) != sorted(line for line in original if line.startswith(prefix)):
        raise AssertionError("incorrect civil coordinates")

    # Mutate the ratification date without supplying any commencement dates.
    # The probe year is deliberately sparse and includes the next October.
    days = [19331014, 19331015, 19331016, 19341014, 19341015, 19360103]
    def ratify(r, probes):
        changes = {"yes three_fourths(XX,legislatures,19330123)": f"yes three_fourths(XX,legislatures,{r})"}
        rows = [changes.get(row, row) for row in original if not row.startswith(prefix)]
        added = sorted({d // 10000 for d in [r, *probes]} - {1932, 1933, 1934})
        for year in added:
            rows += [f"no governs({v},{year})" for v in ["winter", "later"]]
            rows.append(f"yes exhaustive(different_day,{year})")
        data = [*rows, *calendar_record([*dates, r, *probes])]
        (folder / record).write_text("\n".join(data) + "\n")

    for r in days[:3]:
        ratify(r, days)
        first = min(x for x in (19331015, 19341015) if x > r)
        for t in days:
            trial.expect(f"sections_in_force({t})", t >= first)
    # The seven-year deadline remains the real anniversary. Vary the
    # crossing itself and probe a year beyond both candidate commencements.
    for r, timely in [(19390302, True), (19390303, False)]:
        ratify(r, [19400103, 19401202])
        trial.expect("sections_in_force(19400103)", timely)
        trial.expect("original_day(19401202)", not timely)

    # The roster is sparse. Two purported first Mondays are a detectable
    # inconsistency even when the calendar omits the intervening weeks.
    ratify(19330123, [19321206])
    path = folder / record
    path.write_text(path.read_text().replace("no monday(19321206)", "yes monday(19321206)"))
    trial.fails("unique_ordinary_day(1932)")

    # A missing annual log, a missing interpretation and an incomplete search
    # leave three distinct unresolved questions.
    move = "vary governs(winter,1934) = move"
    stays = (move, "no governs(winter,1934)")
    moves = (move, "yes governs(winter,1934)")
    noon = "vary began(19340103,720) = noon"
    early = "vary began(19340104,719) = early"
    incomplete = ("yes complete_log(1934)", "")
    trial.change(record, stays, incomplete, (noon, ""), (early, ""))
    trial.expect("annual_minimum(1934)", outside("attendance_known(1934)", "annual_minimum(1934)"))
    result = json.loads(law("ask", trial.manifest, "proper_start(19340103,720)", "--json"))
    year = outside("attendance_known(1934)", "annual_minimum(1934)")
    opening = outside("opening_known(19340103, 720)", "opened(19340103, 720)")
    if result not in [dict(year, yes=opening), dict(opening, yes=year)]:
        raise AssertionError(("a proper opening needs a meeting that year", result))
    trial.expect("proper_start(19340103,719)", False)
    law("verify", trial.manifest)
    trial.change(record, stays, incomplete, (noon, "yes began(19340103,719)"), (early, ""))
    trial.expect("proper_start(19340103,720)", opening)
    trial.expect("annual_minimum(1934)", True)
    trial.expect("proper_start(19340103,719)", False)

    trial.change(record, stays, ("yes exhaustive(different_day,1934)", ""))
    trial.expect("ref.found(different_day,1934)", pending("match_if_incomplete(different_day, 1934)"))
    trial.expect("ordinary_due(19321205)", True)
    trial.change(record, moves, ("yes appoints(winter,19340104)", ""))
    trial.expect("ref.found(different_day,1934)", pending("external_answer(different_day, winter, 1934)"))
    trial.change(record, moves, ("yes appoints(winter,19340104)", "yes appoints(winter,19340103)"))
    trial.expect("ordinary_due(19340103)", True)

    # An alternative that is known to exist displaces the ordinary date.
    # A clash does not grant either claimant its asserted date by default.
    trial.change(record, moves, ("no governs(later,1934)", "yes governs(later,1934)"),
                 add=["yes appoints(later,19341203)"])
    trial.expect("ordinary_due(19340103)", False)
    trial.expect("due_day(19340104)", outside("replacement_known(19340104)", "replacement(19340104)"))
    trial.fails("unique_appointment(1934)")
    print("Calendar · sparse years, commencement, deadline, missing records, same day and conflicts")


if __name__ == "__main__":
    with TemporaryDirectory() as tmp:
        calendar(Path(tmp))
