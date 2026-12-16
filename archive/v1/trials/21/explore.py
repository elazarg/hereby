"""Render the eight checked experiments. The browser only selects a result."""
from html import escape
import json
import sys

cases = json.load(sys.stdin)
assert len(cases) == 8
print('''<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Can Jo comply?</title>
<style>
*{box-sizing:border-box}body{background:#f5f3ea;color:#192e37;font:17px/1.5 system-ui;margin:auto;max-width:920px;padding:3vw}
header{border-bottom:1px solid #aaa;padding-bottom:12px;font-size:.78rem;letter-spacing:.14em;font-weight:bold}
h1{font:clamp(2.4rem,6vw,4rem)/1.1 Georgia;letter-spacing:-.04em;margin:.45em 0 .2em}
h2{font-size:1.15em;margin:1em 0 .4em}p{max-width:66ch;margin:.6em 0 1.2em}
fieldset{border:none;padding:0;margin:0;display:grid;gap:.55em;grid-template-columns:repeat(3,1fr)}
label{cursor:pointer;background:white;border-radius:8px;padding:1em;border:1px solid #c7c9bd}
label:has(input:checked){background:#173e46;color:white}input{width:1.2em;height:1.2em;accent-color:#40957b;margin:0 .5em 0 0;vertical-align:middle}
small{font-size:.85em;display:block;margin:.3em 0 0 1.75em}b{font-weight:630}
.result{border-left:4px solid;padding:.7em 1em;margin:1.2em 0 .5em}
.good{color:#11654d;background:#e3efe7}.bad{color:#913d28;background:#f9e7dc}
table{width:100%;border-collapse:collapse;background:white}td,th{padding:.6em 1em;text-align:left;border-bottom:1px solid #e4e1d7}
th{font-size:.85em;color:#475c61}details{padding:.7em 0;border-bottom:1px solid #cdccbf}
summary{cursor:pointer;font-weight:600}pre{white-space:pre-wrap;overflow-wrap:anywhere;font-size:.88em}
footer{color:#45565c;font-size:.87rem;margin:2em 0}
@media(max-width:640px){fieldset{grid-template-columns:1fr}label{padding:.6em}small{display:inline;margin-left:.7em}td,th{padding:.4em}body{font-size:16px;padding:5vw}}
</style>
<header>LAW &nbsp; / &nbsp; COMPATIBILITY LAB &nbsp; 01</header>
<h1>Can Jo comply?</h1>
<p>Jo can serve notice by post or email. Try turning off one rule at a time.
Which combinations leave Jo a way to comply?</p>
<fieldset aria-label="Active requirements">
<label><input type="checkbox" checked><b>Service rule</b><small>Give notice</small></label>
<label><input type="checkbox" checked><b>Paperless policy</b><small>No post</small></label>
<label><input type="checkbox" checked><b>Confidentiality</b><small>No email</small></label>
</fieldset><main aria-live="polite">''')
for mask, case in enumerate(cases):
    rows = case["rows"]
    assert len(rows) == 4 and case["direct"].endswith(" = 0")
    n = sum(not row["failed"] for row in rows)
    assert n == [4, 3, 2, 1, 2, 1, 1, 0][mask]
    assert case["message"].startswith(f"Compliant plans = {n}/4")
    print(f'<section id="case{mask}" {"" if mask == 7 else "hidden"}>')
    print(f'<div class="result {"good" if n else "bad"}"><b>{n} of 4 plans comply</b> · 0 direct clashes</div>')
    print('<table><tr><th>What Jo does</th><th>Rules left unsatisfied</th></tr>')
    for row in rows:
        action = {'': 'Neither', 'post': 'Post only', 'email': 'Email only', 'post email': 'Both'}[' '.join(row['choices'])]
        reason = escape(', '.join(row['failed']).capitalize()) or '<b class="good">None · complies</b>'
        print(f'<tr><td>{action}</td><td>{reason}</td></tr>')
    print('</table>')
    if n == 0:
        print('<p>Every pair of requirements can be met. Together they close both routes. The checker supplies a plan for each pair below.</p>')
    print('<details><summary>Lean results</summary><pre>'+escape(case["direct"]+'\n'+case["message"])+'</pre></details>')
    print('<details><summary>Executable book</summary><pre>'+escape(case["source"])+'</pre></details></section>')
print('''</main><footer>The three switches change the facts activating the rules. All eight settings were evaluated in Lean.
The demonstration treats the listed choices and routes as exhaustive. It uses fictional rules.</footer>
<script>
const controls = [...document.querySelectorAll('input')];
function choose() {
  const index = controls.reduce((n,c,i) => n + (c.checked ? 2 ** i : 0), 0);
  document.querySelectorAll('section').forEach((s,i) => s.hidden = i !== index);
}
controls.forEach(c => c.addEventListener('change',choose)); choose();
</script></html>''')
