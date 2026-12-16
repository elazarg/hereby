"""Read Lean's certified partitions. Independently reconstruct by refinement."""
import json
import sys

data = {}
for line in sys.stdin:
    if line.startswith("CELL\t"):
        _, boundary, question, i, phase, a, c, answer, code, send, arrive = line.rstrip().split("\t")
        rows = data.setdefault(boundary, {}).setdefault(question, [])
        assert int(i) == len(rows)
        rows.append(dict(phase=phase, a=a, c=c, answer=answer, code=int(code),
                         send=int(send), arrive=int(arrive)))

def partition(keys):
    return [keys.index(x) for x in keys]

assert len(data) == 2
for experiments in data.values():
    assert len(experiments) == 3
    for rows in experiments.values():
        assert len(rows) == 16
        ids = partition([r["answer"] for r in rows])
        while True:
            refined = partition([(ids[i], ids[r["send"]], ids[r["arrive"]]) for i,r in enumerate(rows)])
            if refined == ids:
                break
            ids = refined
        assert ids == partition([r["code"] for r in rows])

print('''<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>What must a legal system remember?</title>
<style>
body{background:#f7f5ed;color:#19313a;font:17px/1.55 system-ui;max-width:900px;margin:auto;padding:3vw}
h1{font:clamp(2.3rem,6vw,3.9rem)/1.04 Georgia;letter-spacing:-.04em;margin:.45em 0}
p{max-width:75ch}header{font-weight:600;font-size:.8rem;letter-spacing:.14em;border-bottom:1px solid #a9aeac;padding-bottom:1em}
a,summary{color:#006553}button,select{cursor:pointer;font:inherit;border-radius:6px;padding:.45em;background:white;border:1px solid #b9c3bf;color:inherit}
select{display:block;width:100%}.pair,.stats{display:grid;grid-template-columns:1fr 1fr;gap:1em}
.stats{background:#143d44;color:white;margin:1em 0;padding:1em;border-radius:8px;align-items:center}
strong{font-size:2.4rem;display:block;line-height:1.15;color:#bcead4}
small{display:block;font-size:.86em}h2{font-size:1.15em;margin:.8em 0 .2em}
article{background:white;padding:1em;border-radius:8px;border-top:4px solid #14705a}
output{font-weight:600;color:#08674e}button{margin:1em .3em 0 0}summary{cursor:pointer}
table{width:100%;border-collapse:collapse}td,th{text-align:left;padding:.35em;border-bottom:1px solid #d1d7d5}footer{font-size:.87em;margin:2em 0}
@media(max-width:600px){body{font-size:15px;padding:4vw}.pair{grid-template-columns:1fr}table{font-size:.85em}}
</style>
<header>LAW &nbsp; / &nbsp; SEMANTIC EXPERIMENT</header>
<h1>What must a legal system remember?</h1>
<p>Two files can give the same answer today and different answers tomorrow. Choose a question and what the office can observe. The counts come from 16 states checked in Lean.</p>
<div class="pair"><label>Public question<select id="q"></select></label>
<label>Who models the delivery?<select id="b"><option value="Transport">Office tracks the outgoing notice</option>
<option value="Intake">Office accepts certified arrival</option></select></label></div>
<div class="stats" aria-live="polite"><div><strong id="now"></strong>different answers now</div><div><strong id="later"></strong>states needed for future answers</div></div>
<h2>Try the same action on two files</h2>
<p>Both applicants consent. Neither confirmer consents. Only the second notice starts in transit. Try delivery, then change the office boundary and try again.</p>
<div id="files" class="pair" aria-live="polite"></div>
<button id="send">Send notice</button><button id="deliver"></button><button id="reset">Reset</button>
<h2>What the comparison measures</h2>
<p id="scope"></p>
<p>Two states are grouped together exactly when every finite sequence of the actions above gives identical public reports. This concerns the reporting task. An audit that asks for the original documents would need more information.</p>
<details><summary>Inspect all 16 states and their groups</summary>
<table><thead><tr><th>Phase</th><th>Consents</th><th>Report</th><th>Group</th></tr></thead><tbody id="rows"></tbody></table></details>
<footer><a href="https://uncitral.un.org/sites/uncitral.un.org/files/media-documents/uncitral/en/guarantees.pdf#page=8">UN Convention on Independent Guarantees and Stand-by Letters of Credit, Article 8</a>.
One validly issued amendment under the default provisions. Consent is fixed. “Protected” means paragraph 4 blocks a change for that person. Consent alone establishes no particular change in rights. “Authorized” means authorization before issuance. A simulated delivery opportunity has no effect without a sent notice. This is a research model.</footer>
<script>
const data=''' + json.dumps(data, ensure_ascii=False) + ''';
const el=id=>document.getElementById(id);
const q=el('q'),b=el('b');
Object.keys(data.Transport).forEach(x=>q.add(new Option(x,x)));q.selectedIndex=1;
let pair;
const model=()=>data[b.value][q.value];
const report=x=>x.answer==='true'?'amended':x.answer==='false'?'pending':x.answer;
function render(){
 const m=model();
 el('now').textContent=new Set(m.map(x=>x.answer)).size;
 el('later').textContent=new Set(m.map(x=>x.code)).size;
 el('deliver').textContent=b.value==='Transport'?'Try delivery':'Record certified arrival';
 el('scope').textContent=b.value==='Transport'?'A delivery opportunity works only if the notice is in transit. The office has to remember dispatch.':'An arrival certifies its own prior dispatch. The office can forget whether it previously saw the send.';
 el('files').innerHTML=pair.map((i,n)=>'<article><small>File '+(n+1)+' · '+m[i].phase+'</small><output>'+report(m[i])+'</output><small>Future group '+(1+m[i].code)+'</small></article>').join('');
 el('rows').innerHTML=m.map(x=>'<tr><td>'+x.phase+'</td><td>'+([x.a==='true'?'applicant':'',x.c==='true'?'confirmer':''].filter(Boolean).join(', ')||'none')+'</td><td>'+report(x)+'</td><td>'+(1+x.code)+'</td></tr>').join('');
}
function reset(){pair=[2,6];render()}
q.onchange=b.onchange=el('reset').onclick=reset;
el('send').onclick=()=>{pair=pair.map(i=>model()[i].send);render()};
el('deliver').onclick=()=>{pair=pair.map(i=>model()[i].arrive);render()};
reset();
</script></html>''')
