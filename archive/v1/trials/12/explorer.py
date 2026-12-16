"""Make the offline radio example from the sealed Lean observations."""
import json
import sys
from pathlib import Path
from hashlib import sha256

path = Path(__file__).parent
if len(sys.argv) == 2:
    data = Path(sys.argv[1]).read_bytes()
elif len(sys.argv) == 1:
    import tempfile
    import subprocess
    with tempfile.TemporaryDirectory() as tmp:
        project = path.resolve().parents[1]
        subprocess.run(["lake","build","Law.Projection"],cwd=project,check=True,stdout=sys.stderr)
        subprocess.run([sys.executable,"-B",path/"radio.py",tmp],check=True)
        data = subprocess.check_output(["lake","env","lean","--run","trials/12/First.lean",tmp],cwd=project)
else:
    raise SystemExit("usage: explorer.py [traces.jsonl]")
if sha256(data).hexdigest() != (path/'outputs.sha256').read_text().split()[0]:
    raise SystemExit("Unrecognized radio traces")
rows = [r for r in map(json.loads, data.splitlines()) if r["mode"] in ("original","amended")]
assert len(rows) == 10
payload = json.dumps(rows, ensure_ascii=False, separators=(",",":")).replace("<",r"\u003c")
print(r'''<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>The opening track · Law 12</title>
<style>
:root{--ink:#142d31;--teal:#086961;--light:#d9f0e5;--red:#a33625;--paper:#faf8f2;--rule:#d6d9ce}
*{box-sizing:border-box}
body{background:var(--paper);color:var(--ink);font:16px/1.48 system-ui,sans-serif;margin:0}
main{max-width:1080px;margin:auto;padding:24px 36px 40px}
header,.bar,.row,.switch{display:flex;flex-wrap:wrap;align-items:center;gap:10px;justify-content:space-between}
header{border-bottom:2px solid;padding-bottom:13px}
.label,header,th{font:700 12px/1.35 system-ui;letter-spacing:.1em;text-transform:uppercase}
header span:last-child{display:flex;align-items:center;gap:10px;color:var(--teal)}
h1,h2{font:normal clamp(34px,5vw,62px)/1.02 Georgia,serif;letter-spacing:-.035em;margin:26px 0 8px}
h2{font-size:27px;margin:0}
p{margin:6px 0} .intro{max-width:830px;color:#375356;font-size:17px}
.bar{margin:22px 0 15px}.switch{gap:4px;background:#e8eae2;border-radius:10px;padding:4px}
button{appearance:none;background:transparent;color:inherit;border:0;cursor:pointer;border-radius:7px;padding:10px 16px;font:inherit;font-weight:600;font-size:14px}
button:hover{background:#d3e3dc}
button:focus-visible,summary:focus-visible{outline:3px solid #bd6336;outline-offset:2px}
button[aria-pressed=true]{background:var(--ink);color:white}
.row{gap:12px}
#result{display:grid;grid-template-columns:1.2fr 1fr;align-items:stretch;border-radius:13px;overflow:hidden;background:var(--ink);color:white}
#result>div{padding:20px 24px;min-width:0}#result .judgment{background:#f6e7de;color:#7a291c}
#result.yes .judgment{background:var(--light);color:#075b50}
#decision{font:normal 30px/1.1 Georgia,serif;margin:7px 0}#result .label{opacity:.84}
#rule,pre{font:14px/1.6 ui-monospace,monospace;white-space:pre-wrap;overflow-wrap:anywhere;margin:12px 0 0}
#rule{color:#eef7e9;display:block}
#ground{font-weight:500;margin:0}
#evidence{margin:27px 0 11px}
.table{border:1px solid var(--rule);border-radius:12px;background:white;overflow:hidden}
table{width:100%;border-collapse:collapse;text-align:left}
td,th{padding:11px 18px;border-bottom:1px solid #e6e9e1}
tr:last-child td{border-bottom:0}
th{color:#426264;font-size:11px;background:#f1f3ee}
td:first-child{font-weight:650}
td:last-child{text-align:right;font-size:14px;font-weight:600}
th:last-child{text-align:right}
tr.win{background:#e6f6ed;color:#075b50}
.mute{color:#728882;font-size:14px}
.note{font-size:14px;color:#3d5958;margin:9px 0}
.explain{border-left:3px solid #ca744a;margin:20px 0;padding-left:14px;max-width:850px}
details{border-top:1px solid var(--rule);margin-top:22px;padding-top:14px}
summary{cursor:pointer;font-weight:650}
pre{background:white;padding:18px;border:1px solid var(--rule);border-radius:10px;font-size:13px}
mark{background:#ffe6b8;color:#3b2a14}
footer{font-size:13px;color:#4a6364;margin-top:20px}
@media(max-width:700px){main{padding:16px}header{font-size:10px}.bar{align-items:flex-start}button{padding:9px 12px}#result{display:block}#result>div{padding:16px}.intro{font-size:15px}td,th{padding:10px 6px;font-size:13px;overflow-wrap:anywhere}th{font-size:10px;letter-spacing:.01em}td:last-child{font-size:12px}.mute{font-size:12px}#cards{gap:1px}#cards button{min-width:36px}h2{font-size:24px}#rule,pre{font-size:12px}pre{padding:9px}.label{font-size:11px}}
</style>
<main>
<header><span>Law &nbsp;/&nbsp; Experiment 12</span><span><svg aria-hidden="true" width="54" height="22" viewBox="0 0 54 22"><path d="M2 9v4m5-9v14m5-11v8m5-14v20m5-16v12m5-9v6m5-11v16m5-12v8m5-13v18m5-13v8m5-6v4" stroke="currentColor" stroke-width="2.5"/></svg>School radio</span></header>
<h1>Can the show go on?</h1>
<p class="intro">A listener can vouch for a clip if someone else edited it. The club has several accounts of who did what. What has to stay the same across all of them?</p>
<div class="bar">
<div class="row"><span class="label">Case</span><div class="switch" id="cards" role="group" aria-label="Case"></div></div>
<div class="switch" id="version" role="group" aria-label="Provision"><button>Original</button><button>Amendment</button></div>
<div class="switch" id="style" role="group" aria-label="Display"><button>Short</button><button>All roles</button></div>
</div>
<div id="result" aria-live="polite">
<div><span class="label" id="ask"></span><code id="rule"></code></div>
<div class="judgment"><span class="label">Decision</span><div id="decision"></div><p id="ground"></p></div>
</div>
<div class="row" id="evidence"><h2 id="case"></h2><span class="label" id="readiness"></span></div>
<div class="table"><table aria-label="Support in each account"><thead id="columns"></thead><tbody id="support"></tbody></table></div>
<p class="note" id="legend"></p>
<p class="explain" id="explanation"></p>
<details><summary>Read the full provision and the evidence</summary><pre id="source"></pre></details>
<footer>Fictional case · Decisions and supporting witnesses come from the Lean run. The table groups those witnesses by the roles the selected clause keeps.</footer>
</main>
<script>
const data=''' + payload + r''';
const el=id=>document.getElementById(id);
const cases=['A different editor','Three accounts','The listeners swap clips','One listener, two clips','Editing alone'];
const notes=[
'In account A, Ada also edited Bell. Ben’s work lets her vouch for it. In B, Cy fills that role. The editor can change under both versions.',
'Any two accounts agree on someone who can vouch for Bell. The third always rules that person out. All three support Bell.',
'Ada and Ben both appear in both accounts. So do Bell and Rain. Each listener changes clips, so no listener stays with the same clip.',
'Ada can vouch for something in both accounts. She switches from Bell to Rain. Even the amendment requires one clip to persist.',
'In B, Ben heard Bell and was its only editor. Ada worked on Rain, which nobody heard. No one in B can vouch for either clip.'];
let card=3,amended=false,expanded=false;
function add(parent,tag,text,cls=''){const x=document.createElement(tag);x.textContent=text;x.className=cls;parent.append(x);return x}
function group(id,fn){[...el(id).children].forEach((b,i)=>b.onclick=()=>{fn(i);draw()})}
function active(id,n){[...el(id).children].forEach((b,i)=>b.setAttribute('aria-pressed',String(i===n)))}
for(let i=1;i<=5;i++)add(el('cards'),'button',i);
group('cards',i=>card=i+1);group('version',i=>amended=!!i);group('style',i=>expanded=!!i);
function draw(){
 active('cards',card-1);active('version',+amended);active('style',+expanded);
 const r=data.find(x=>x.card===card&&x.mode===(amended?'amended':'original'));
 const page=r[expanded?'expanded':'short'],rule=page.match(/    under "Schedule".*(?:\n      .*)*/)[0];
 el('source').replaceChildren(page.slice(0,page.indexOf(rule)));add(el('source'),'mark',rule);el('source').append(page.slice(page.indexOf(rule)+rule.length));
 el('rule').textContent=rule.trim().replace(/\n      /g,'\n  ').replace(' if every','\n  if every');
 el('ask').textContent=amended?'Same clip in every account':'Same clip and listener in every account';
 const key=x=>x.clip+(amended?'':' · '+x.listener);
 const winners=r.outcomes.filter(x=>x.relation==='schedule').map(x=>key(x.roles));
 el('result').classList.toggle('yes',!!winners.length);
 el('decision').textContent=winners.length?'Schedule':'Leave unscheduled';
 el('ground').textContent=winners.length?winners.join('   /   '):amended?'No clip qualifies throughout.':'No pair qualifies throughout.';
 el('case').textContent=cases[card-1];
 const ready=r.readings.filter(row=>row.some(x=>x.relation==='ready')).length;
 el('readiness').textContent=ready+' of '+r.readings.length+' accounts ready';
 const matrix=r.readings.map(row=>row.filter(x=>x.relation==='can vouch').map(x=>x.roles));
 const names=[...new Set(matrix.flat().map(key))].sort();
 el('columns').replaceChildren();el('support').replaceChildren();
 const header=add(el('columns'),'tr','');
 [amended?'Clip':'Clip · listener',...matrix.map((_,i)=>'Account '+'ABC'[i]),'All'].forEach(s=>add(header,'th',s));
 for(const k of names){
  const win=winners.includes(k),tr=add(el('support'),'tr','',win?'win':'');add(tr,'td',k);
  for(const a of matrix){const values=[...new Set(a.filter(v=>key(v)===k).map(v=>amended?v.listener:v.editor))];add(tr,'td',values.join(', ')||'—',values.length?'':'mute')}
  add(tr,'td',win?'Yes':'No')
 }
 el('legend').textContent=(amended?'Each cell names the listeners who can vouch for that clip.':'Each cell names the other editors who support that listener.')+' A dash means the account gives no support. Only choices with at least one match are shown.';
 el('explanation').textContent=notes[card-1]
}
draw()
</script></html>''')
