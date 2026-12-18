"""Check the shared window, the finite calendar adapter and both clients."""
import json
import subprocess
import tempfile
import unittest
from pathlib import Path

from civil import anniversary, parse, roll, schedule, table

ROOT = Path(__file__).resolve().parents[2]
LAW = ROOT / ".lake/build/bin/law"
LIB = ROOT / "library/time/window.lib"


def law(*args, status=0):
    result = subprocess.run([LAW, *args], capture_output=True, text=True)
    if result.returncode != status:
        raise AssertionError(result.stderr or result.stdout)
    return (result.stderr if status == 1 else result.stdout).strip()


class CalendarTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.work = Path(folder.name)

    def test_clients(self):
        for name, years, parts in [
            ("uk-nullity", 3, ["dated"]),
            ("us-amendment", 7, ["assessed", "general-assessed", "dated", "general-dated", "ratifications"]),
        ]:
            folder = ROOT / "cases" / name
            for part in parts:
                path = folder / (part + ".parts")
                verified = law("verify", path)
                source = law("source", path).splitlines()
                starts = next(x.split(" = ")[1].split(", ") for x in source if x.startswith("type Date = "))
                clocks = []
                if not part.endswith("assessed"):
                    clocks.append(("period", years, "calendar.law", "Cutoff", "anniversary"))
                if name == "us-amendment":
                    clocks.append(("first", 1, "first-year.law", "FirstCutoff", "first_anniversary"))
                for alias, span, file, cutoff, endpoint in clocks:
                    self.assertIn(f"verified {alias}.boundary", verified)
                    expected = table(starts, span, "feb28", cutoff=cutoff, endpoint=endpoint).splitlines()
                    self.assertCountEqual([x for x in expected if x.startswith("yes ")],
                                          [x for x in source if x.startswith(f"yes {endpoint}(")])
                    if part == "dated":
                        self.assertEqual((folder / file).read_text().splitlines(), expected)

    def test_separate_clocks(self):
        # Hold the threshold and submission fixed. Exercise a missing
        # calendar row and move just the end of the waiting year.
        source = law("source", ROOT / "cases/us-amendment/dated.parts") + """
yes mode(XVIII,legislatures)
yes submitted(XVIII,19171218)
yes three_fourths(XVIII,legislatures,19190116)
yes lapse_clause(XVIII)
"""
        row = "yes first_anniversary(19190116, 19200116)"
        self.assertIn(row, source)
        path = self.work / "comparison.law"
        for replacement, answer in [(row, True), (row.replace("19200116", "19210116"), False),
                                    ("", {"provider": {"key": "first.identified(19190116)",
                                                       "subject": "first.through(19190116, 19200117)"},
                                          "yes": False, "no": True})]:
            path.write_text(source.replace(row, replacement))
            self.assertEqual(law("ask", path, "timely(XVIII)"), "always")
            self.assertEqual(json.loads(law("ask", path, "prohibition(19200117)", "--json")), answer)

    def fixture(self, record):
        (self.work / "test.law").write_text(
            "type Date = 20200229, 20230227, 20230228, 20230301, 20230302, 20230303\n"
            "point Date = yyyymmdd\n" + record)
        path = self.work / "test.parts"
        path.write_text(f"""book test.law
use {LIB} as period expect calendar.window@1
bind period.Date Date
bind period.Cutoff Cutoff
bind period.endpoint anniversary
""")
        return path

    def test_conventions(self):
        start = "20200229"
        for leap, expected in [("feb28", 20230228), ("mar1", 20230301)]:
            path = self.fixture(table([start], 3, leap))
            for t in (20230227, 20230228, 20230301, 20230302):
                for query, answer in (("through", t <= expected), ("until", t < expected)):
                    result = json.loads(law("ask", path, f"period.{query}({start},{t})", "--full-json"))
                    self.assertIs(result["condition"], answer)
        self.assertEqual(anniversary(parse("20960229"), 4, "mar1"), parse("21000301"))
        self.assertEqual(anniversary(parse("19960229"), 4, "mar1"), parse("20000229"))

    def test_exhausted_calendar(self):
        schedule_file = self.work / "days"
        schedule_file.write_text("20230228 closed\n20230302 open\n")
        days = schedule(schedule_file)
        path = self.fixture(table(["20200229"], 3, "feb28", days))
        target = "period.through(20200229, 20230302)"
        result = json.loads(law("ask", path, target, "--full-json"))
        self.assertEqual(result["condition"], {"provider": {"key": "period.identified(20200229)",
                         "subject": target}, "yes": True, "no": False})
        days[parse("20230301")] = False
        path = self.fixture(table(["20200229"], 3, "feb28", days))
        self.assertEqual(roll(parse("20230228"), days), parse("20230302"))
        self.assertIs(json.loads(law("ask", path, target, "--full-json"))["condition"], True)
        self.assertIs(json.loads(law("ask", path, target.replace("0302","0303"), "--full-json"))["condition"], False)

    def test_invalid_calendar(self):
        with self.assertRaises(ValueError):
            table(["20230229"], 3, "feb28")
        record = table(["20200229", "20230301"], 3, "feb28")
        path = self.fixture(record.replace("point Cutoff = yyyymmdd", "point Cutoff = hour"))
        self.assertIn("expected point Cutoff", law("verify", path, status=1))
        path = self.fixture(record + "yes anniversary(20200229,20260301)\n")
        self.assertIn("period.coherent", law("verify", path, status=2))


if __name__ == "__main__":
    unittest.main()
