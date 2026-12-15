"""Trace-level checks for a transfer to CPR 44.2, England and Wales."""
from html import escape
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[2]
folder = root / 'examples/ew/costs'
rules = (folder / 'costs.ruleset').read_text()
evidence = (folder / 'appeals.evidence').read_text()
book = rules + '\n' + evidence

def cli(command, text, lang="--en"):
    with TemporaryDirectory() as tmp:
        f = Path(tmp) / "costs.book"
        f.write_text(text)
        return subprocess.check_output([root / 'lawbook', lang, command, f], text=True)

assert cli("articles", cli("expand", book, "--he")) == book

# Each symbol identifies the payer. The other party receives the fees.
# Columns give the available directions, general rule, operative duty.
expect = {
    'no decision': ('SL', '', ''),
    'decision without terms': ('SL', 'S', ''),
    'ordinary order': ('SL', 'S', 'S'),
    'departure from general rule': ('SL', 'S', 'L'),
    'Family Division connection': ('SL', '', 'S'),
    'probate appeal': ('SL', '', 'S'),
    'unrelated appeal': ('SL', 'S', 'S'),
    'protected defendant': ('L', '', ''),
    'justified exception': ('SL', 'S', 'S'),
    'misconduct on another item': ('L', '', ''),
    'opposite direction in SLAPP': ('L', '', 'L'),
    'different order in force': ('SL', 'S', ''),
}
directions = {'S': ('Sam', 'Lee', 'fees'), 'L': ('Lee', 'Sam', 'fees')}

def result_tuples(result, name):
    return re.findall(r'^  "' + name + r'" for "(.*?)", "(.*?)", "(.*?)" under ', result, re.M)

cards = []
for row, case in zip(cli("run", book).split('Reading "')[1:], evidence.split('Reading "')[1:], strict=True):
    name, result = row.split('"\n', 1)
    title, facts = case.split('"\n', 1)
    assert name == title
    actual = [result_tuples(result, 'power to impose obligation'),
              result_tuples(result, 'the general rule favours this award'),
              re.findall(r'^  "(.*?)" must "reimburse" towards "(.*?)" concerning "(.*?)" under ', result, re.M)]
    expected = expect.pop(name)
    for tuples, codes in zip(actual, expected, strict=True):
        assert sorted(tuples) == sorted(directions[c] for c in codes), (name, tuples, codes)
    labels = [' · '.join(directions[c][0]+' → '+directions[c][1] for c in code) or '—' for code in expected]
    cells = ''.join(f'<td>{label}</td>' for label in labels)
    cards.append(f'<tr><td><details><summary>{escape(name)}</summary><b>Varying evidence</b>'
                 f'<pre>{escape(facts)}</pre><b>Trace</b><pre>{escape(result)}</pre></details></td>{cells}</tr>')
assert not expect
print('Trial 20 passed. Twelve CPR cases, 36 exact sets of directed results and bilingual recovery.')

if len(sys.argv) == 1:
    sys.exit()
out = Path(sys.argv[1])
out.mkdir(exist_ok=True, parents=True)
(out / 'costs.book').write_text(book)
(out / 'costs.html').write_text('''<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Who pays costs?</title>
<style>
body{font:17px/1.5 system-ui;color:#132e41;background:#f7f5ee;max-width:1060px;margin:auto;padding:4%}
h1{font:3em/1.1 Georgia;margin:.4em 0}p{max-width:72ch}a,summary{color:#006452}
table{width:100%;border-collapse:collapse;table-layout:fixed;background:white}
th,td{padding:.65em;text-align:left;vertical-align:top;border-bottom:1px solid #d6ddd8;overflow-wrap:anywhere}
th{background:#153649;color:white}th:first-child{width:32%}tr:nth-child(4){background:#d9eee7}
summary{cursor:pointer;font-weight:600}pre{white-space:pre-wrap;overflow-wrap:anywhere;font:inherit}
article{border-left:4px solid #006452;padding:1em 3%;background:white}
@media(max-width:660px){table{font-size:13px}td,th{padding:.35em}}
</style>
<a href="https://www.justice.gov.uk/courts/procedure-rules/civil/rules/part-44-general-rules-about-costs">England and Wales · CPR 44.2 · selected provisions</a>
<h1>Who pays costs?</h1>
<p>Sam lost. Lee won. The shaded case shows the court ordering the opposite of the usual outcome.
An arrow points from the payer to the recipient. A dash means the model established no result in that column.
Open each case to inspect its evidence and trace.</p>
<table><thead><tr><th>Case</th><th>Available directions</th><th>General rule</th><th>Ordered duty</th></tr></thead>
<tbody>''' + ''.join(cards) + '''</tbody></table>
<h2>Executable clauses</h2><article><pre>''' + escape(rules.split('Articles\n')[1]) + '''</pre></article>
<h2>Assumptions</h2><p>Two individuals, one court, identified costs and no other restrictions.
The duties shown require a matching operative order. The general rule is a separate diagnostic.
This language experiment covers direction only. It does not determine amounts, due dates, enforcement
or how discretion should be exercised. It is not legal advice.</p>
<details><summary>Full input with imports and all findings</summary><pre>''' + escape(book) + '</pre></details></html>')
