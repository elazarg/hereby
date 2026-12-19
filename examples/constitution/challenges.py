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


def rankings(folder):
    """Sort vote recipients directly. Only a tie crossing the cutoff is unresolved."""
    people = ["Ada", "Ben", "Cy", "Drew"]
    base = (HERE.parents[1] / "lawbooks/us-constitution/selection.law").read_text()
    common = [base, "type Line = " + ", ".join([*people, "not_voting"]),
              "type V = 0, 1, 2, 3, 4, 5, 6", "type Attendance = 0", "type State = One",
              *[f"yes person({p})" for p in people],
              "yes ballot(One,Drew)", "yes tally(in_senate,Drew,2)"]
    path = folder / "count.law"
    for counts in [(3, 3, 0, 0), (2, 0, 0, 0), (3, 2, 1, 0), (2, 2, 1, 1),
                   (2, 2, 2, 0), (1, 1, 1, 1), (4, 1, 1, 0), (0, 0, 0, 0)]:
        totals = dict(zip(people, counts))
        seats = [n for n in sorted(counts, reverse=True) if n > 0]
        # A six-elector denominator includes uncast votes. The chamber
        # attempts to select Drew even when no elector voted for Drew.
        rows = [*totals.items(), ("not_voting", 6 - sum(counts))]
        for explicit in (True, False):
            data = [f"yes tally({office},{p},{n})" for office in ["for_president", "for_vice"]
                    for p, n in rows if n or explicit]
            path.write_text("\n".join(common + data) + "\n")
            for role, gate, choice, limit in [("finalist", "rank_settled", "president", 3),
                                             ("runner", "vice_rank_settled", "vice_president", 2)]:
                for p, n in totals.items():
                    target = f"{role}({p})"
                    want = False
                    if n and max(counts) <= 3:
                        if n in seats[:limit]:
                            want = outside(f"{gate}({p})", target) if n in seats[limit:] else True
                    got = json.loads(law("ask", path, target, "--json"))
                    if got != want:
                        raise AssertionError((totals, explicit, target, want, got))
                    if p == "Drew":
                        elected = json.loads(law("ask", path, f"{choice}(Drew)", "--json"))
                        if elected != want:
                            raise AssertionError((totals, explicit, choice, want, elected))
    print("Rankings · two offices, eight distributions, explicit and omitted zeros, tie providers and attempted selections")


def electoral(folder):
    trial = Trial(folder, "electoral")
    record, returns = "electoral.law", "offered.law"
    # Same total and same candidates, one different paper. Keep the
    # attestation in place and check that the discrepancy is discoverable.
    flip = ("yes mark(One,white,for_president,Ada)", "yes mark(One,white,for_president,Ben)")
    trial.change(record, flip)
    trial.expect("full_count(for_president)", True)
    trial.expect("certified(for_president)", False)
    trial.expect("devolves(House)", outside("return_known(House)", "devolves(House)"))
    trial.expect("choice_pool(House,not_voting)", False)
    trial.expect("choice_pool(House,Ada)", outside("return_known(House)", "ranked(House, Ada)"))
    trial.expect("certified(for_vice)", True)
    trial.fails("attested_lines(for_president, Ada)")

    # Changing where an elector lives and changing who appointed the
    # elector answer different questions. Neither moves an existing mark.
    trial.change(record, ("yes appointed(Western,One)", "yes appointed(District,One)"))
    trial.expect("agrees(for_president,Ada)", True)
    trial.expect("certified(for_president)", False)
    trial.fails("complete_appointment(Western)")
    local = (("vary candidate_home(Ben,Western) = ben_local", "yes candidate_home(Ben,Western)"),
             ("vary candidate_home(Ben,District) = not ben_local", ""))
    trial.change(record, *local, ("yes elector_home(One,Western)", "yes elector_home(One,District)"))
    trial.expect("home_test(One)", True)
    trial.expect("certified(for_president)", True)
    trial.change(record, *local, ("yes candidate_home(Ada,Western)", ""))
    trial.expect("home_test(One)", outside("homes_known(One)", "home_test(One)"))
    trial.change(record, ("yes cast_on(One,white,10)", ""))
    trial.expect("timely_ballot(One,for_president)",
                 outside("dates_reported(One, white)", "same_date(One, white)"))
    trial.change(record, ("yes prescribed(Western,10)", ""))
    trial.expect("uniform_day()", outside("calendar_decided()", "uniform_day()"))
    # The missing order might agree with one of two conflicting dates.
    # It cannot make them agree with each other.
    unreported = (("yes prescribed(Western,10)", ""),
                  ("vary prescribed(District,10) = not split", "yes prescribed(District,10)"),
                  ("vary prescribed(District,11) = split", ""))
    for paper in ["blue", "white"]:
        trial.change(record, *unreported, (f"yes cast_on(Two,{paper},10)", f"yes cast_on(Two,{paper},11)"))
        trial.expect("ballot_checks(Two)", False)
        trial.expect("timely_ballot(Two,for_president)",
                     outside("dates_reported(Two, white)", "same_date(Two, white)"))
    trial.change(record, *unreported, ("yes cast_on(Two,white,10)", "yes cast_on(Two,white,11)"),
                 ("yes cast_on(Two,blue,10)", "yes cast_on(Two,blue,11)"))
    trial.expect("ballot_checks(Two)", False)
    trial.expect("certified(for_president)", True)
    trial.change(record, unreported[0], (unreported[1][0], ""), unreported[2],
                 ("yes cast_on(Two,blue,10)", "yes cast_on(Two,blue,11)"))
    trial.expect("ballot_checks(Two)", False)
    trial.change(record, ("yes attested(for_vice)", "no attested(for_vice)"))
    trial.expect("choice_pool(Senate,Drew)", False)
    trial.expect("choice_pool(Senate,not_voting)", False)
    trial.expect("vice_elect(Ben)", outside("certified(for_vice)", "vice_return(Ben)"))
    law("verify", trial.manifest)
    trial.change(record, ("type Electors = 3", "type Electors = 4"))
    trial.fails("district_result()")

    # A choice may be pending before one chamber but not the other.
    death = "vary death(Cy,3) = died"
    for t in range(1, 6):
        trial.change(record, (death, f"yes death(Ben,{t})"), add=["yes close_event(House,4)"])
        trial.expect("death_case(House,Ben)", 1 < t < 4)
        trial.expect("death_case(Senate,Ben)", t > 2)
    # Move the fourth elector and the official return together. Only
    # the presidential election is now decided by a direct majority.
    trial.change(record, ("yes mark(Four,white,for_president,Ben)", "yes mark(Four,white,for_president,Ada)"))
    trial.change(returns, ("yes tally(for_president,Ada,3)", "yes tally(for_president,Ada,4)"),
                 ("yes tally(for_president,Ben,2)", "yes tally(for_president,Ben,1)"))
    trial.expect("president_elect(Ada)", True)
    trial.expect("may_provide(House,Ada)", False)
    trial.expect("may_provide(Senate,Ada)", True)
    law("verify", trial.manifest)

    # The Senate has two seats in this record. Neither a partial return
    # nor a return exceeding its size can establish a winner.
    trial.reset()
    for n in [1, 3]:
        trial.change(returns, add=[f"yes tally(in_senate,Ben,{n})"])
        trial.expect("poll.seated()", outside("poll.attendance_known()", "poll.seated()"))
        trial.expect("poll.majority(in_senate,Ben)",
                     outside("poll.senate_complete()", "poll.senate_majority(Ben)"))
        trial.fails("senate_accounted()")

    # An actual decision with no date cannot extend the window forever.
    votes = ["yes ballot(West,Ada)", "yes tally(in_senate,Ben,2)"]
    trial.change(returns, add=votes)
    trial.expect("president_elect(Ada)", True)
    trial.expect("vice_elect(Ben)", True)
    for chamber in ["House", "Senate"]:
        trial.expect(f"during_choice({chamber},3)",
                     outside(f"closure_known({chamber})", f"still_open({chamber}, 3)"))
    trial.fails("documented_end(House)")
    trial.change(record, add=["yes close_event(House,3)"])
    trial.fails("documented_end(Senate)")
    trial.change(record, add=["yes close_event(House,3)", "yes close_event(Senate,4)"])
    trial.expect("during_choice(House,3)", False)
    trial.expect("during_choice(Senate,3)", True)
    trial.expect("during_choice(Senate,4)", False)
    law("verify", trial.manifest)
    trial.change(returns, add=["yes ballot(West,Ada)", "yes tally(in_senate,Ada,2)"])
    trial.fails("one_choice(Ada)")
    # The overlapping selections become a violation only when both
    # offices are certified. A pending return names no actual winner.
    trial.change(record, ("yes attested(for_president)", "no attested(for_president)"),
                 add=["yes close_event(Senate,4)"])
    trial.expect("president_elect(Ada)", outside("certified(for_president)", "presidential_return(Ada)"))
    trial.expect("vice_elect(Ada)", True)
    law("verify", trial.manifest)
    print("Electoral return · misattribution, missing evidence, appointment, result range and independent referrals")


if __name__ == "__main__":
    with TemporaryDirectory() as tmp:
        calendar(Path(tmp))
        rankings(Path(tmp))
        electoral(Path(tmp))
