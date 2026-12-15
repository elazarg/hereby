# Editing a rule and challenging a finding

From the project root with the pinned Lean, Lake, Bash and Python 3, run the following. The commands use local files. The first run builds the relevant Lean modules.

```sh
d=trials/03
./cli/run lab check "$d/recollection.law"
./cli/run lab review "$d/recollection.law" "$d/recollection.case"
./cli/run lab compare "$d/recollection.law" "$d/split.law" "$d/recollection.case"
./cli/run lab compare "$d/recollection.law" "$d/amended.law" "$d/recollection.case"
./cli/run why "$d/recollection.law" "$d/all.case"
./cli/run lab review "$d/agency.law" "$d/agency.case"
python3 "$d/explorer.py" > explore.html
```

Open `explore.html` locally to vary eleven findings. The explorer uses the three recorded recollection drafts as they stood when the page was generated. Its labels and controls are specific to those examples. Use the command line for new drafts.

## Make a new document

Work in a fresh directory outside the frozen examples. This fictional procedure issues an instruction when a claim arrives before closing, there is a voucher left and one of two filing routes succeeds.

```sh
demo=$(mktemp -d)
cat > "$demo/office.law" <<'END'
"Proper channel" holds when any apply
  "the claimant filed directly"
  "the agent had authority"
"Eligible" holds when all apply
  clause "Proper channel"
  "receipt" is on an earlier day than "closing"
  the balance of "vouchers" is at least 1
  not "the claim was withdrawn"
Under "Office 4" when "Eligible" holds, "the office" must "issue a voucher".
END
cat > "$demo/file.case" <<'END'
no "the claimant filed directly"
dispute "the agent had authority"
day "receipt" 10
day "closing" 11
balance "vouchers" 1
no "the claim was withdrawn"
END
./cli/run lab check "$demo/office.law"
./cli/run lab expand "$demo/office.law"
./cli/run lab review "$demo/office.law" "$demo/file.case"
./cli/run why "$demo/office.law" "$demo/file.case"
```

The instruction has support in one of two alternatives. Change the closing day to 10. Now neither alternative supports it. Restore day 11 and change direct filing to yes. Both alternatives support the instruction and the fixed facts suffice. The balance test spends nothing. To see a consumable opportunity instead, run `./cli/run lab trace examples/delegation.log` on the separate [fictional log](../../examples/delegation.log).

## Authoring rules

- Use one header with `holds when all apply` or `holds when any apply`, followed by one or more tests indented by two spaces. Each test may start with `not `. Names are quoted, case sensitive and cannot contain double quotes or line breaks. Use LF line endings and no blank lines.
- A bare quoted name requests a finding. A test starting with `clause` expands a previously defined condition. The distinction matters even when the names are identical. Empty definitions, cycles, forward references, duplicate clause names and duplicate rule labels are rejected.
- A consequence has one guard, a unique source label, a subject, one of `may`, `must`, `must not`, `counts as`, and an object. The subject and object are text. They carry no automatic identity links. Multiple matching rules accumulate. A missing positive conclusion leaves the issue open.
- In a case file use `yes`, `no` or `dispute` once per finding. Days and balances use decimal natural numbers without leading zeros. Every lookup in a used rule must be supplied, including on a branch whose result would be irrelevant. Only an explicit dispute invites enumeration. Repeated uses of the same finding share one answer.
- An optional line like `default no "the agent had authority" under "fictional policy"` must follow a dispute. This demonstration filters alternatives in a separate view. The result has no effect on the original evidence. Both `compare` and `why` operate before defaults.
- The reviewer enumerates up to 12 independently disputed Booleans. Dependencies, exclusive alternatives, uncertain times and varying quantities need another representation. Do not interpret counts as likelihoods. The diagnostic for opposing effects requires identical subjects and objects and checks an express prohibition against permission or obligation.

## Reading the output

`check` prints the admitted named document. [The reader and compiler](../../Law/Draft.lean) verify individual lines and link references. The inverse theorem recovers every admitted line, in order, and equal published text implies equal compiled books for this compiler. One trailing newline is file framing. `expand` shows the binary rules after named clauses have been substituted. This can duplicate shared conditions and loses the choice of helper names. Keep the named file as the authored document.

`review` shows support, opposition and shared rule names. It supplies two contrasting rows for each finding that can change support on its own. `compare` reports differences in support and in the ordered list of firing source labels. It can miss changed reasons behind the same label if the selected file never exposes them. Supply a record containing every finding required by either draft.

`why` searches for minimal sufficient sets of the disputed findings. An empty set means fixed findings already suffice. No set means no supporting alternative. With a single fixed case, open up more findings to learn which of them matter. See [the results](RESULTS.md) for the distinction between a section label and a sufficient set.
