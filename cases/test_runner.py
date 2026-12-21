"""The runner must reject a damaged CLI result even if other commands work."""
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import check
import inventory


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

    def test_admissible_and_why_reject_unused_text(self):
        for line in ("admissible ignored = true", "why accepted() = ;",
                     "why accepted() = none; Disputed filing"):
            with self.subTest(line=line), patch.object(check, "law") as cli:
                with self.assertRaises(check.Failure):
                    self.scenario.run(self.folder, line)
                cli.assert_not_called()

    def test_unsettled_answer_checks_kind_polarity_subject_and_other_inputs(self):
        line = "ask accepted() = pending filed()"
        pending = {"pending": "filed()", "yes": True, "no": False}
        provider = {"provider": {"key": "filed()", "subject": "accepted()"}, "yes": True, "no": False}
        answer = dict(target="accepted()", domain=True, all=[], some=[], vary=[], without=[],
                      parameters=[{"pending": "filed()"}, {"provider": provider["provider"]},
                                  {"finding": "filing"}])
        for tree in [provider, {**pending, "yes": False, "no": True},
                     {**pending, "yes": {"finding": "filing", "yes": True, "no": False}}]:
            with patch.object(self.scenario, "json_result", return_value=dict(answer, condition=tree)), \
                    self.assertRaisesRegex(check.Failure, "expected .*pending"):
                self.scenario.run(self.folder, line)
        with patch.object(self.scenario, "json_result", return_value=dict(answer, condition=pending)):
            self.scenario.run(self.folder, line)
        with patch.object(self.scenario, "json_result", return_value=dict(answer, condition=pending, domain=False)), \
                self.assertRaisesRegex(check.Failure, "wrong projected domain"):
            self.scenario.run(self.folder, line)
        with patch.object(self.scenario, "json_result", return_value=dict(answer, condition=provider)):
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
        baseline = case.parent / "baseline.txt"
        baseline.write_text("")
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
            baseline.write_text("sample/test.cases 1\n")
            self.assertEqual(replay("--strict"), 0)
            for marker in ("!", "~"):
                source.write_text("? good\n" + marker + " gap\n")
                self.assertEqual(replay(), 0)
                self.assertEqual(replay("--strict"), 1)

    def test_strict_baseline_matches_selected_files_and_counts(self):
        root = self.folder / "cases"
        sample = root / "sample"
        sample.mkdir(parents=True)
        baseline = root / "baseline.txt"
        (sample / "one.cases").write_text("? good\n")
        (sample / "two.cases").write_text("? good\n== second\n? good\n")
        with patch.object(check, "ROOT", str(self.folder)), patch("sys.stdout", io.StringIO()), \
                patch.object(check.Scenario, "run"):
            def replay(status, *flags):
                with patch("sys.stderr", new_callable=io.StringIO) as errors:
                    self.assertEqual(check.main(["--no-build", *flags]), status)
                    return errors.getvalue()

            replay(0)  # Exploratory runs need no manifest.
            self.assertIn("cannot read cases/baseline.txt", replay(1, "--strict"))
            entries = "sample/one.cases 1\nsample/two.cases 2\n"
            baseline.write_text(entries)
            replay(0, "--strict")
            baseline.write_text(entries + "lost/all.cases 1\n")
            self.assertIn("lost/all.cases missing", replay(1, "--strict"))
            replay(0, "--strict", "sample")
            # Trading a check between files keeps the total unchanged.
            baseline.write_text("sample/one.cases 2\nsample/two.cases 1\n")
            errors = replay(1, "--strict", "sample")
            self.assertIn("sample/one.cases expected 2 checks, found 1", errors)
            self.assertIn("sample/two.cases expected 1 checks, found 2", errors)
            baseline.write_text(entries)
            (sample / "one.cases").rename(sample / "new.cases")
            errors = replay(1, "--strict")
            self.assertIn("sample/one.cases missing", errors)
            self.assertIn("sample/new.cases added", errors)
            replay(0)
            for extra in ("sample/one.cases 1", "sample/bad.cases nope"):
                baseline.write_text(entries + extra)
                self.assertIn("baseline.txt at line 3", replay(1, "--strict"))

    def test_malformed_expectations_fail_before_calling_law(self):
        for line in ("check", "check = ", "check = typo", "check = okay", "check = error",
                     "check unused = ok", "ask accepted() = error", "plan action",
                     "plan = policy", "plan action = typo", "roundtrip", "roundtrip = bogus"):
            with self.subTest(line=line), patch.object(check, "law") as law:
                with self.assertRaises(check.Failure):
                    self.scenario.run(self.folder, line)
                law.assert_not_called()

    def test_roundtrip_requires_both_runs_to_succeed(self):
        text = (self.folder / "before.law").read_text()
        transcribe = (0, text, "")
        good, bad = (0, "matching", ""), (1, "matching", "interrupted")
        for first, second in [(bad, bad), (bad, good), (good, bad)]:
            replies = [transcribe, transcribe, first, second]
            with patch.object(check, "law", side_effect=replies), \
                    self.assertRaisesRegex(check.Failure, "run failed: interrupted"):
                self.scenario.run(self.folder, "roundtrip = same")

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

    def promise(self, text):
        """Make a private baseline before damaging this test's book or response."""
        source = self.folder / "promise.contract"
        source.write_text(text)
        code, out, err = check.law(["verify", str(self.folder / "before.law"), str(source), "--json"])
        self.assertIn(code, (0, 2), err or out)
        (self.folder / "promise.contract.json").write_text(json.dumps(json.loads(out)["obligations"]))
        return source

    def test_atom_spelling_in_questions_and_counterexamples(self):
        self.promise("define \\\\missed()\nunder R if 0 = 1\ndefine \u00a0m()\nunder S if 0 = 1\n")
        self.scenario.run(self.folder, "verify promise.contract = fails \\\\missed(); \u00a0m()")
        self.scenario.run(self.folder, r"distinguish after.law \accepted() = filing")
        self.assertEqual(check.atom("a( x, \u00a0y)"), "a(x, \u00a0y)")
        self.assertEqual(check.question_args("a\u00a0b() --all f"), ("a\u00a0b()", ["--all", "f"]))
        self.assertNotEqual(check.atom(r"r(\x)"), check.atom(r"r(\\x)"))

    def test_nonbreaking_space_at_start_of_name_survives_comparison(self):
        for file, answer in [("before.law", "0"), ("after.law", "1")]:
            (self.folder / file).write_text("define b()\nunder One if 1 = 1\n"
                                           f"define \u00a0b()\nunder Two if 1 = {answer}\n")
        self.scenario.run(self.folder, "distinguish after.law \u00a0b() = differ")
        self.scenario.run(self.folder, "distinguish after.law b() = agree")

    def test_failure_needs_a_counterexample_for_the_requested_property(self):
        self.promise("define conserved()\nunder Check if 0 = 1\n")
        line = "verify promise.contract = fails conserved()"
        for reply in [(1, "", "syntax error"), (2, "contract failed at different() on []", ""),
                      (0, "verified conserved on 1 tuples in all admissible records", "")]:
            with patch.object(check, "law", return_value=reply), self.assertRaises(check.Failure):
                self.scenario.run(self.folder, line)

    def test_contract_expects_the_exact_replayed_failures(self):
        contract = self.promise("define a()\nunder A if 0 = 1\ndefine b()\nunder B if 0 = 1\n")
        line = "verify promise.contract = fails b(); a()"
        self.scenario.run(self.folder, line)
        def modify(result):
            props = result["contracts"][0]["properties"]
            if damage == "unreplayed":
                props[1]["failure"]["replayed"] = False
            elif damage == "omitted":
                props.pop()
            elif damage == "wrong head":
                props[0]["name"], props[1]["name"] = props[1]["name"], props[0]["name"]
            elif damage == "unchecked":
                props[0]["checked"] = 0
            elif damage == "bad setting":
                props[0]["failure"]["settings"] = [{"finding": "x", "value": 1}]
            return result

        for damage, reason in [("unreplayed", "expected a replayed failure"),
                               ("omitted", "omitted a property"), ("wrong head", "expected a replayed failure"),
                               ("unchecked", "invalid verification counts"), ("bad setting", "invalid counterexample")]:
            with self.subTest(damage=damage):
                self.reject(line, modify, reason)
        contract.write_text("define a()\nunder A if 0 = 1\n")
        with self.assertRaisesRegex(check.Failure, "missing or changed contract obligations"):
            self.scenario.run(self.folder, line)

    def test_deleting_a_passing_property_cannot_shrink_its_own_inventory(self):
        first = "define a()\nunder A if 1 = 1\n"
        contract = self.promise(first + "define b()\nunder B if 1 = 1\n")
        line = "verify promise.contract = ok"
        self.scenario.run(self.folder, line)

        def omit(result):
            for key in ("contracts", "obligations"):
                result[key][0]["properties"].pop()
            return result

        self.reject(line, omit, "reviewed inventory")
        saved = self.folder / "promise.contract.json"
        original = saved.read_bytes()
        contract.write_text(first)
        with self.assertRaisesRegex(check.Failure, "missing or changed contract obligations"):
            self.scenario.run(self.folder, line)
        self.assertEqual(saved.read_bytes(), original)
        saved.unlink()
        with self.assertRaisesRegex(check.Failure, "cannot read reviewed inventory"):
            self.scenario.run(self.folder, line)
        self.assertFalse(saved.exists())

    def test_an_inventory_is_specific_to_the_reviewed_roster(self):
        self.promise("define action(d:Decision)\ndefine checked(d:Decision)\nunder A if d = d\n")
        line = "verify promise.contract --expect saved.json = ok"
        (self.folder / "promise.contract.json").rename(self.folder / "saved.json")
        self.scenario.run(self.folder, line)
        book = self.folder / "before.law"
        book.write_text(book.read_text().replace("reject", "decline"))
        with self.assertRaisesRegex(check.Failure, "missing or changed contract obligations"):
            self.scenario.run(self.folder, line)

    def test_conservation_alone_cannot_replace_one_credit_per_debt(self):
        # The two positive credits add up to the entire payment. Both are
        # assigned to the same debt. Use the real contract and reviewed roster.
        case = Path(check.ROOT) / "cases" / "de-appropriation"
        (self.folder / "bad.law").write_text("""type Debt = loan, rent, tax, invoice
type Amount = 0, 100, 200, 250, 300, 400, 500, 600
type Payment = 0, 500
unit Amount = EUR
unit Payment = EUR
input owes(Debt, Amount) closed
input paid(Payment) closed
yes owes(rent,600)
yes owes(tax,400)
yes paid(500)
define determined()
  under None if 0 = 1
define credited(d:Debt, k:Amount)
  under Both if d = @rent and (k = @200 or k = @300)
""")
        contract = (case / "allocation.contract").read_text()
        (self.folder / "allocation.contract").write_text(contract)
        (self.folder / "equal-ranks.json").write_bytes((case / "equal-ranks.json").read_bytes())
        bad = check.Scenario(str(self.folder), "double credit", ["bad.law"], None)
        line = "verify allocation.contract --expect equal-ranks.json = fails single_credit(rent)"
        bad.run(self.folder, line)
        (self.folder / "allocation.contract").write_text(contract.replace("<= 1", "<= 2"))
        with self.assertRaisesRegex(check.Failure, "expected failures"):
            bad.run(self.folder, line)

    def test_inventory_proposals_do_not_pick_one_of_two_incompatible_rosters(self):
        base = Path(check.ROOT) / "cases" / "de-appropriation"
        target = base / "equal-ranks.json"
        self.assertEqual(inventory.propose(target), json.loads(target.read_text()))
        collision = [(s, contract, target, want) for s, contract, path, want in inventory.requests()
                     if path.parent == base]
        with patch.object(inventory, "requests", return_value=collision):
            with self.assertRaisesRegex(check.Failure, "different inventory"):
                inventory.propose(target)

    def test_proposals_cover_known_gaps_and_require_fresh_property_results(self):
        case = self.folder / "cases" / "sample"
        case.mkdir(parents=True)
        source = case / "test.cases"
        contract = case / "post.contract"
        target = case / "post.contract.json"
        (case / "rules.law").write_text("type Box = one\ninput item(Box) closed\n")
        contract.write_text("input item(Box) closed\n")
        source.write_text("! verify post.contract = ok\n")
        with patch.object(check, "ROOT", str(self.folder)):
            with self.assertRaisesRegex(check.Failure, "expected property checks"):
                inventory.propose(target)
            contract.write_text("define empty(b:Box)\nunder Test if not item(b)\n")
            self.assertEqual(inventory.propose(target)[0]["properties"][0]["tuples"], 1)
            source.write_text("? verify post.contract = ok\n== two\nextend Box = two\n! verify post.contract = ok\n")
            with self.assertRaisesRegex(check.Failure, "different inventory"):
                inventory.propose(target)
            previous = []
            original = check.law
            def stale(*args):
                if not previous:
                    previous.append(original(*args))
                return previous[0]
            with patch.object(check, "law", stale), self.assertRaisesRegex(check.Failure, "different book"):
                inventory.propose(target)
        self.assertFalse(target.exists())

    def test_verification_requires_this_run_of_this_book(self):
        self.promise("define denied()\nunder Denial if not accepted()\n")
        line = "verify promise.contract = ok"
        original, replies = check.law, []

        def record(args, lex):
            reply = original(args, lex)
            replies.append(reply)
            return reply

        other = check.Scenario(str(self.folder), "other", ["after.law"], None)
        with patch.object(check, "law", record):
            other.run(self.folder, line)
        self.scenario.run(self.folder, "verify promise.contract = fails denied()")
        with patch.object(check, "law", return_value=replies[0]), self.assertRaisesRegex(check.Failure, "different book"):
            self.scenario.run(self.folder, line)

    def test_verification_rejects_conflicting_results_and_bad_counts(self):
        self.promise(
            "define accepted()\ndefine ok()\nunder Total if accepted() or not accepted()\n")
        line = "verify promise.contract = ok"
        self.scenario.run(self.folder, line)
        self.reject(line, lambda r: dict(r, failure={"reason": "timeout"}), "both a result and an error")
        self.reject(line, lambda r: dict(r, skipped=["promise.contract"]), "selection")
        self.reject(line, lambda r: dict(r, backend="diagram"), "selection")

        def modify(result):
            c = result["contracts"][0]
            if damage == "duplicate":
                for key in ("contracts", "obligations"):
                    result[key][0]["properties"] *= 2
            elif damage == "boolean":
                c["properties"][0]["checked"] = True
            else:
                c[damage] = 0
            return result

        for damage, reason in [("duplicate", "duplicate property"), ("boolean", "invalid verification counts"),
                               ("declarations", "count for declarations"), ("signatures", "count for signatures")]:
            with self.subTest(damage=damage):
                self.reject(line, modify, reason)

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

    def alter(self, command, corrupt):
        original = check.law

        def altered(args, lex):
            code, out, err = original(args, lex)
            if args[0] == command and code in (0, 2) and args[-1] in ("--json", "--full-json"):
                out = json.dumps(corrupt(json.loads(out)))
            return code, out, err

        return patch.object(check, "law", altered)

    def reject(self, line, corrupt, reason):
        with self.alter(line.split()[0], corrupt), self.assertRaisesRegex(check.Failure, reason):
            self.scenario.run(self.folder, line)

    def test_compact_constant_cannot_replace_the_complete_answer(self):
        code, out, err = check.law(["ask", "books/dispatch.law", "needed()", "--json"])
        self.assertEqual(code, 0, err)
        self.assertIs(json.loads(out), True)
        code, out, err = check.law(["ask", "books/dispatch.law", "deliver(West)", "--json"])
        self.assertEqual(code, 0, err)
        tree = json.loads(out)
        for called in ("north", "east", "west"):
            record = {depot: depot == called for depot in ("north", "east", "west")}
            self.assertEqual(check.evaluate(tree, record), called == "west")
        self.reject("ask accepted() --all filing = never", lambda a: a["condition"], "complete answer")

    def test_ask_requires_declared_exclusions_even_for_constants(self):
        for line in ["ask accepted() = filing", "ask accepted() = open",
                     "ask accepted() --all filing = never", "ask accepted() --some filing = always"]:
            with self.subTest(line=line), self.assertRaisesRegex(check.Failure, "wrong projected domain"):
                self.scenario.run(self.folder, line)
        self.scenario.run(self.folder, "admissible = registration")
        self.scenario.run(self.folder, "ask accepted() = open")
        with patch.object(self.scenario, "verdict", return_value="always"), \
                self.assertRaisesRegex(check.Failure, "expected never"):
            self.scenario.run(self.folder, "ask accepted() --all filing = never")
        self.reject("ask accepted() = filing", lambda a: dict(a, domain=False), "wrong projected domain")
        self.reject("ask accepted() --all filing = never", lambda a: dict(a, domain=True),
                    "wrong projected domain")
        self.reject("ask accepted() --some filing = always", lambda a: dict(a, condition=False),
                    "disagrees with its leaves")

    def test_ask_checks_the_question_and_free_parameters(self):
        self.scenario.run(self.folder, "admissible = registration")
        self.scenario.run(self.folder, "ask accepted( ) = filing")
        line = "ask accepted() --vary Disputed filing = filing and [Disputed filing]"
        self.scenario.run(self.folder, line)
        for changes in [dict(target="filed()"), dict(vary=[]), dict(without=["Disputed filing"])]:
            self.reject(line, lambda a: dict(a, **changes), "different question")
        self.reject(line, lambda a: dict(a, parameters=[]), "undeclared decision input")
        self.reject(line, lambda a: dict(a, parameters=a["parameters"] * 2), "duplicate")
        self.reject(line, lambda a: dict(a, condition=True), "expected never, got always")

    def test_projected_case_reads_only_visible_inputs_and_only_admitted_outcomes(self):
        dispatch = (Path(check.ROOT) / "books" / "dispatch.law").read_text()
        (self.folder / "before.law").write_text(dispatch)
        self.scenario.run(self.folder, "admissible = (north and not east and not west) or "
                          "(east and not north and not west) or (west and not north and not east)")
        self.scenario.run(self.folder, "ask needed() = always")
        for quantifier in ["all", "some"]:
            line = f"ask deliver(West) --{quantifier} west = not (north or east)"
            self.scenario.run(self.folder, line)
            self.reject(line, lambda a: dict(a, domain=True), "wrong projected domain")
            self.reject(line, lambda a: dict(a, parameters=a["parameters"] + [{"finding": "west"}]),
                        "unexpected free parameter")

            # Both north and east true is excluded. The result there is arbitrary,
            # but the consumer must never need a value of west in either tree.
            def at_excluded(other):
                return dict(finding="north", no=dict(finding="east", no=True, yes=False),
                            yes=dict(finding="east", no=False, yes=other))

            with self.alter("ask", lambda a: dict(a, condition=at_excluded(True))):
                self.scenario.run(self.folder, line)
            hidden = dict(finding="west", yes=True, no=False)
            self.reject(line, lambda a: dict(a, condition=at_excluded(hidden)), "undeclared decision input")
            self.reject(line, lambda a: dict(a, domain=hidden), "undeclared decision input")

    def test_comparison_cross_checks_each_answer_domain(self):
        with self.alter("ask", lambda a: dict(a, domain=True)), \
                self.assertRaisesRegex(check.Failure, "ask and possible disagree"):
            self.scenario.run(self.folder, self.compare)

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

    def test_why_requires_direct_support_on_the_admitted_domain(self):
        query = "why accepted() = Disputed filing"
        self.scenario.run(self.folder, "admissible = registration")
        self.scenario.run(self.folder, query)
        self.reject(query, lambda a: dict(a, domain=True), "wrong projected domain")
        self.reject(query, lambda a: dict(a, condition=False), "active ground")
        self.reject(query, lambda a: dict(a, grounds=a["grounds"] * 2), "ambiguous ground")
        self.reject(query, lambda a: dict(a, target="other()"), "different question")
        self.reject(query, lambda a: dict(a, grounds=[dict(a["grounds"][0],
                    condition={"finding": "typo", "no": False, "yes": True})]), "undeclared")
        with self.assertRaisesRegex(check.Failure, "not certain"):
            self.scenario.run(self.folder, query + "!")

    def test_positive_why_needs_a_ground_or_its_own_true_provider(self):
        (self.folder / "before.law").write_text(
            "input covered() closed\ndefine status() when covered()\nunder Record if 1 = 1\n"
            "define review()\nunder Refer if status()\n")
        direct = "why status() = none"
        self.scenario.run(self.folder, direct)
        self.reject(direct, lambda a: dict(a, condition=True), "neither a ground nor a provider")
        self.scenario.run(self.folder, "why review() = Refer")
        self.reject("why review() = none", lambda a: dict(a, grounds=[]), "neither a ground nor a provider")
        self.reject(direct, lambda a: dict(a, failure={"reason": "limit"}), "unexpected complete answer")

    def test_disabled_grounds_and_flag_shaped_labels(self):
        (self.folder / "before.law").write_text(
            'define survives()\nunder First if 1 = 1\nunder "--json" if 1 = 1\n')
        self.scenario.run(self.folder, "why survives() --without --json = First")
        self.scenario.run(self.folder, "ask survives() --without --json --without First = never")
        self.scenario.run(self.folder, "why survives() --vary --json = First; --json")

        def enable(answer):
            for g in answer["grounds"]:
                if g["label"] == "--json":
                    g["condition"] = True
            return answer

        for flag in ("--without", "--vary"):
            self.reject(f"why survives() {flag} --json = First; --json", enable, "disabled provision")

    def test_excluded_setting_does_not_support_or_defeat_a_ground(self):
        self.scenario.run(self.folder, "admissible = registration")
        registration = {"finding": "registration", "no": False, "yes": True}
        outside = dict(registration, no=True, yes=False)

        def change(a):
            return dict(a, condition=True, grounds=[
                dict(a["grounds"][0], condition=registration),
                dict(a["grounds"][0], label="Excluded only", condition=outside)])

        with self.alter("why", change):
            self.scenario.run(self.folder, "why accepted() = Disputed filing!")

    def test_ground_identity(self):
        (self.folder / "before.law").write_text('''type G = D
input p()
vary p() = x
define q()
under R for g:G if p()
under "R [g=D]" if not p()
''')
        with self.assertRaisesRegex(check.Failure, "ambiguous ground"):
            self.scenario.run(self.folder, "why q() = R [g=D]")

    def test_ground_cannot_impersonate_a_witness(self):
        book = self.folder / "before.law"
        book.write_text('type G = D\ndefine q()\nunder "R [g=D]" if 1 = 1\n')
        with self.assertRaisesRegex(check.Failure, "ambiguous ground"):
            self.scenario.run(self.folder, "why q() = R [g=D]!")
        book.write_text("type G = D\ndefine q()\nunder R for g:G if 1 = 1\n")
        self.scenario.run(self.folder, "why q() = R [g=D]!")

    def test_report_condition(self):
        self.reject(self.reports, lambda r: True, "wrong reports condition")


if __name__ == "__main__":
    unittest.main()
