"""The runner must reject a damaged CLI result even if other commands work."""
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import check


class RunnerTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        self.scenario = check.Scenario(tmp.name, "overlap", ["before.law"], None)
        # Only one book mentions each side condition. Both admit two
        # common records, with the outcome changing in just one of them.
        # Settling the evidence before replay would remove the alternative.
        common = """input filed()
vary filed() = filing
"""
        (self.folder / "before.law").write_text(common + """input registered()
vary registered() = registration
assume registered()
define accepted()
  under "Disputed filing" if filed() and across some record (not filed())

type Decision = accept, reject
define action(d:Decision)
  under "Accept" if d = @accept and accepted()
  under "Reject" if d = @reject and not accepted()
""")
        (self.folder / "after.law").write_text(common + """input withdrawn()
vary withdrawn() = withdrawal
assume not withdrawn()
define accepted()
  under "Also withdrawn" if filed() and withdrawn()
""")
        self.compare = "distinguish after.law accepted() = filing"
        self.reports = "reports action accepted = accepted"

    def test_unsettled_answer_checks_kind_polarity_subject_and_other_inputs(self):
        line = "ask accepted() = pending filed()"
        pending = {"pending": "filed()", "yes": True, "no": False}
        provider = {"provider": {"key": "filed()", "subject": "accepted()"}, "yes": True, "no": False}
        for tree in [provider, {**pending, "yes": False, "no": True},
                     {**pending, "yes": {"finding": "extra", "yes": True, "no": False}}]:
            with patch.object(self.scenario, "json_result", return_value=tree), self.assertRaises(check.Failure):
                self.scenario.run(self.folder, line)
        with patch.object(self.scenario, "json_result", return_value=provider):
            self.scenario.run(self.folder, "ask accepted() = awaiting filed()")
            with self.assertRaises(check.Failure):
                self.scenario.run(self.folder, "ask accepted() = awaiting filed() for withdrawn()")

    def test_unknown_selection_fails_before_build(self):
        with patch("sys.stderr", new_callable=io.StringIO) as errors, self.assertRaises(SystemExit) as stop:
            check.main(["uk-nullity", "missing-study", "--no-build"])
        self.assertEqual(stop.exception.code, 2)
        self.assertIn("missing-study", errors.getvalue())

    def test_strict_run_rejects_empty_pending_and_known_gaps(self):
        case = self.folder / "cases" / "sample"
        case.mkdir(parents=True)
        source = case / "test.cases"
        def run_line(tmp, line):
            if line == "gap":
                raise check.Failure("expected gap")

        with patch.object(check, "ROOT", str(self.folder)), patch("sys.stdout", io.StringIO()), \
                patch("sys.stderr", io.StringIO()), patch.object(check.Scenario, "run", side_effect=run_line):
            def replay(*flags):
                return check.main(["sample", "--no-build", *flags])
            self.assertEqual(replay("--strict"), 1)
            source.write_text("? good\n")
            self.assertEqual(replay("--strict"), 0)
            for marker in ("!", "~"):
                source.write_text("? good\n" + marker + " gap\n")
                self.assertEqual(replay(), 0)
                self.assertEqual(replay("--strict"), 1)

    def test_unmodified(self):
        self.scenario.run(self.folder, self.compare)
        self.scenario.run(self.folder, self.reports)

    def test_quantity_range_is_separate_from_the_candidate_type(self):
        args = ["value", "books/ledger.law", "sum i:Item, a:Amount (payable(i,a))"]
        code, out, err = check.law(args + ["--into", "Amount"])
        self.assertEqual(code, 2, err)
        self.assertEqual(out.splitlines(), ["5  ¬?journey", "9  ?journey  outside Amount"])
        code, out, err = check.law(["value", "examples/typed/delivery.law",
                                    "5:Rate * 2:Days", "--into", "Days"])
        self.assertEqual(code, 1)
        self.assertIn("cannot put crown in Days", err)

    def test_failure_needs_a_counterexample_for_the_requested_property(self):
        line = "verify promise.contract = fails conserved()"
        for reply in [(1, "", "syntax error"), (2, "contract failed at different() on []", ""),
                      (0, "verified conserved on 1 tuples in all admissible records", "")]:
            with patch.object(check, "law", return_value=reply), self.assertRaises(check.Failure):
                self.scenario.run(self.folder, line)

    def test_same_answer_on_a_smaller_domain(self):
        before, after = self.folder / "full.law", self.folder / "limited.law"
        source = "input p()\nvary p() = x\ndefine ok()\nunder Original if p()\n"
        before.write_text(source)
        after.write_text(source + "assume p()\n")
        code, answer, err = check.law(["distinguish", before, after, "ok()"])
        self.assertEqual(code, 0, err)
        self.assertIn("lost ¬?x", answer)
        self.assertIn("agree on ok()", answer)
        data = self.scenario.json_result("why", after, "ok()")
        self.assertTrue(data["condition"] is True)
        self.assertTrue(data["grounds"][0]["condition"] is True)
        for bit in [False, True]:
            self.assertEqual(check.evaluate(data["domain"], {"x": bit}), bit)

    def test_full_answer_projects_domain_for_both_quantifiers(self):
        for quantifier in ["all", "some"]:
            code, out, err = check.law(["ask", "books/dispatch.law", "deliver(West)",
                                       "--" + quantifier, "west", "--full-json"])
            self.assertEqual(code, 0, err)
            data = json.loads(out)
            self.assertEqual(data[quantifier], ["west"])
            self.assertEqual({k["finding"] for k in data["parameters"]}, {"north", "east"})
            for record in check.settings(["north", "east"]):
                admitted = not all(record.values())
                self.assertEqual(check.evaluate(data["domain"], record), admitted)
                if admitted:
                    self.assertEqual(check.evaluate(data["condition"], record), not any(record.values()))

    def reject(self, line, corrupt, reason):
        original = check.law

        def altered(args, lex):
            code, out, err = original(args, lex)
            if args[0] == line.split()[0] and code == 0:
                out = json.dumps(corrupt(json.loads(out)))
            return code, out, err

        with patch.object(check, "law", altered), self.assertRaisesRegex(check.Failure, reason):
            self.scenario.run(self.folder, line)

    def test_disagreement(self):
        self.reject(self.compare, lambda r: dict(r, disagreement=r["domain"]), "wrong disagreement")

    def test_disagreement_outside_overlap(self):
        self.reject(self.compare, lambda r: dict(r, disagreement={"finding": "filing",
                                                                 "yes": True, "no": False}),
                    "wrong disagreement")

    def test_domain(self):
        self.reject(self.compare, lambda r: dict(r, domain=r["beforeDomain"]), "wrong domain")

    def test_lost_and_gained(self):
        self.reject(self.compare, lambda r: dict(r, lost=r["gained"], gained=r["lost"]), "wrong lost")

    def test_no_witness(self):
        self.reject(self.compare, lambda r: dict(r, witness=None), "missing .*witness")

    def test_bad_settings(self):
        self.reject(self.compare, lambda r: dict(r, witness=dict(r["witness"], settings=[])),
                    "witness does not guarantee disagreement")

    def test_reversed_outcomes(self):
        def reverse(result):
            w = result["witness"]
            w["before"], w["after"] = w["after"], w["before"]
            return result

        self.reject(self.compare, reverse, "witness outcomes do not replay")

    def test_report_condition(self):
        self.reject(self.reports, lambda r: True, "wrong reports condition")


if __name__ == "__main__":
    unittest.main()
