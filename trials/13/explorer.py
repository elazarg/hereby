"""Offline Hebrew reader. All case results and reasons are from the Lean trace."""
import json
import subprocess
import sys
from pathlib import Path

root=Path(__file__).resolve().parents[2]
folder=root/"examples/il/gift"
evidence=[folder/f"{name}.evidence" for name in ("promise","violin")]
if len(sys.argv)==1:
    subprocess.run(["lake","build","Law.Hebrew"],cwd=root,stdout=sys.stderr,check=True)
    raw=subprocess.check_output(["lake","env","lean","--run","trials/13/First.lean",*evidence],cwd=root)
elif len(sys.argv)==2:
    raw=Path(sys.argv[1]).read_bytes()
else:
    raise SystemExit("usage: explorer.py [gifts.jsonl]")
cases=list(map(json.loads,raw.splitlines()))
for case,file in zip(cases,evidence,strict=True):
    case["evidence"]=file.read_text()
    assert len(case["rows"])==2
assert len(cases)==2
source=(folder/"gift.ruleset").read_text()
payload=json.dumps([cases,source],ensure_ascii=False,separators=(',',':')).replace('<',r'\u003c')
print(r'''<!doctype html>
<html lang="he" dir="rtl">
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>חוק המתנה · שתי שאלות על מתנה</title>
<style>
:root{--paper:#f9f7f0;--ink:#112f3c;--teal:#136355;--accent:#984523;--rule:#d8d9cd}
*{box-sizing:border-box}
body{margin:0;background:var(--paper);color:var(--ink);font:18px/1.55 Arial,sans-serif}
main{max-width:1060px;margin:auto;padding:25px 36px 42px}
header,.line,nav,.controls{display:flex;align-items:center;flex-wrap:wrap;justify-content:space-between;gap:12px}
header{border-bottom:2px solid var(--ink);padding-bottom:13px;font-size:15px;font-weight:bold}
header strong{display:flex;gap:10px;align-items:center}
a{color:var(--teal);text-underline-offset:4px}
h1,h2,h3,p{margin:0}
h1,h2,.verdict{font-family:"Noto Serif Hebrew","Times New Roman",serif}
h1{font-size:clamp(39px,6vw,64px);line-height:1.1;margin:23px 0 10px}
h2{font-size:clamp(24px,4vw,32px);line-height:1.3}
h3{font-size:20px}
#facts{max-width:740px;margin:10px 0 13px}
nav,.choices{display:flex;justify-content:flex-start;flex-wrap:wrap;gap:6px}
nav{margin:20px 0;border-bottom:1px solid var(--rule)}
button,summary{font:inherit;font-weight:bold;cursor:pointer;color:inherit}
button{border:0;padding:9px 17px;background:none}
nav button{border-bottom:3px solid transparent}
nav button[aria-pressed=true]{border-color:var(--accent);color:var(--accent)}
button:hover{background:#e6ebe4}
:focus-visible{outline:3px solid #c96435;outline-offset:2px}
.choices{border-radius:11px;padding:4px;background:#e6e9e1;margin-bottom:16px;width:fit-content}
.choices button{font-size:16px;border-radius:8px;padding:8px 14px}
.choices [aria-pressed=true]{background:var(--ink);color:#fff}
.panel{display:grid;grid-template-columns:1.08fr 1fr;border:1px solid var(--rule);border-radius:15px;overflow:hidden;margin-bottom:19px}
.panel>div{padding:21px 24px;background:white;min-width:0}
.panel>div:first-child{background:var(--ink);color:white}
.small{font-size:14px;font-weight:bold;color:var(--teal)}
.panel>div:first-child .small{color:#9fe5cc}
.verdict{font-size:28px;line-height:1.27;margin:8px 0 9px;font-weight:bold}
#why{font-size:16px;color:#e3ecef}
#reasons{list-style:none;padding:0;margin:6px 0}
#reasons li{font-size:16px;display:flex;justify-content:space-between;gap:10px;padding:6px 0;border-bottom:1px solid #e4e8e6}
#reasons li:last-child{border-bottom:0}
#reasons span{color:#455e63;text-align:left}
#conclusion{font-size:17px;border-inline-start:4px solid #ca724b;padding-inline-start:14px;margin:18px 0 24px}
details{border-top:1px solid var(--rule);padding:12px 0}
summary{font-size:19px}
pre{background:white;border:1px solid var(--rule);border-radius:10px;overflow-wrap:anywhere;white-space:pre-wrap;direction:rtl;line-height:1.65;font:16px/1.65 Arial,sans-serif;padding:15px 19px;margin:12px 0 0;tab-size:2}
mark{background:#fff1cc;color:inherit}
footer,.muted{font-size:15px;color:#3e575d}
footer{border-top:2px solid var(--ink);padding:14px 0}
ol{padding-inline-start:24px;margin:8px 0 16px}
li{padding:3px 0}
details p{margin:9px 0}
@media(max-width:650px){main{padding:15px}body{font-size:17px}.panel{display:block}.panel>div{padding:16px}.choices{display:grid;width:100%;grid-template-columns:1fr 1fr;gap:2px}.choices button{font-size:15px;padding:8px}header{font-size:13px}nav button{padding:8px 10px;font-size:16px}pre{font-size:15px;padding:11px}.verdict{font-size:25px}}
</style>
<main>
<header><strong><svg viewBox="0 0 32 32" aria-hidden="true" width="32" height="32" fill="none" stroke="currentColor" stroke-width="2"><path d="M2 6h10l4 3 4-3h10v20H20l-4 3-4-3H2ZM16 9v20M6 12h6m-6 5h6m8-5h6m-6 5h6"/></svg>שפה לכללים משפטיים &nbsp; / &nbsp; ניסוי 13</strong>
<a href="https://fs.knesset.gov.il/6/law/6_lsr_210199.pdf">לנוסח הרשמי בכנסת ↗</a></header>
<h1>חוק המתנה, התשכ״ח–1968</h1>
<p>מה משתנה כשמחליפים רק ממצא אחד בתיק? בחרו מקרה ועברו בין שתי גרסאות של העובדות.</p>
<nav id="topics" aria-label="בחירת מקרה"><button>הפסנתר · סעיף 5</button><button>הכינור · סעיף 4</button></nav>
<h2 id="question"></h2><p id="facts"></p>
<div class="choices" id="options" role="group" aria-label="בחירת גרסה"><button></button><button></button></div>
<section class="panel" aria-live="polite">
<div><div class="small">התוצאה בגרסה שנבחרה</div><div id="answer" class="verdict"></div><p id="why"></p></div>
<div><div class="small" id="topic"></div><ul id="reasons"></ul></div>
</section>
<p id="conclusion"></p>
<details open><summary>הכלל שמכריע במקרה הזה</summary>
<p class="muted">כל שורה המתחילה במילה ״לפי״ מציעה דרך נוספת להגיע למסקנה. כל התנאים באותה דרך צריכים להתקיים יחד.</p>
<pre id="rule"></pre></details>
<details><summary>כל שמונת סעיפי החוק במודל</summary>
<p>סדר החישוב מתחיל בתחולת החוק. כל קביעה נשענת על הממצאים או על קביעות שכבר נבדקו.</p>
<ol>
<li>מהות המתנה וסוגי הענקה, לרבות ויתור ומחילה.</li>
<li>השלמת מתנה לאלתר בהקניה ובהסכמה.</li>
<li>חזקת הסכמה והשפעת הודעה לנותן על דחייה בזמן סביר.</li>
<li>תנאי, חיוב לעשות או להימנע ומי רשאי לדרוש את קיומו.</li>
<li>דרישת כתב להתחייבות עתידית והעילות לחזרה ממנה.</li>
<li>דרכי הקניית הבעלות והסייג בדבר הוראות מיוחדות בדין אחר.</li>
<li>ביטול הספר השביעי של המג׳לה.</li>
<li>תחילה ביום 1 באוקטובר 1968 ושמירת הדין הקודם לפעולות הקודמות המתאימות.</li>
</ol>
<p class="muted">ההשוואה בין גרסאות בסוף הקובץ היא שאלת מחקר. היא אינה סעיף נוסף בחוק.</p>
<pre id="full"></pre></details>
<details><summary>נתוני התיק בשתי הגרסאות</summary><pre id="inputs"></pre></details>
<details><summary>פלט החישוב המלא בעברית</summary><pre id="trace"></pre></details>
<footer>הדגמה מחקרית של נוסח החוק כפי שפורסם. המקרים בדיוניים. התוצאות חושבו מראש באמצעות Lean. סבירות, הצדקה ועניין לציבור נמסרים כממצאים. אין כאן ייעוץ משפטי או הכרעה בדינים אחרים.</footer>
</main>
<script>
const [cases,source]='''+payload+r''';
const el=id=>document.getElementById(id);
const labels=['הנותן רשאי לחזור בו','רשאי לדרוש מהמקבל את קיום החיוב'];
let topic=0,option=0;
function press(id,index){[...el(id).children].forEach((b,i)=>b.setAttribute('aria-pressed',String(i===index)))}
function show(id,text){el(id).textContent=text}
function item(key,value){
 const row=document.createElement('li'),strong=document.createElement('strong'),text=document.createElement('span');
 strong.textContent=key;text.textContent=value;row.append(strong,text);el('reasons').append(row)
}
function draw(){
 const c=cases[topic],row=c.rows[option],results=row.results, matches=results.filter(h=>h[1]===labels[topic]);
 const has=x=>results.some(h=>h[1]===x);
 press('topics',topic);press('options',option);
 c.rows.forEach((r,i)=>el('options').children[i].textContent=r.name);
 show('question',topic?'מי רשאי לדרוש מעידו לנגן בקונצרט?':'האם נועה רשאית לחזור בה מההתחייבות?');
 show('facts',topic?'נועה נתנה לעידו כינור שכבר היה ברשותו והודיעה לו על המתנה. עידו התחייב לנגן בקונצרט לילדי השכונה לטובת המתנ״ס. שתי הגרסאות חלוקות בשאלת העניין לציבור.':'נועה התחייבה בכתב לתת לעידו פסנתר. עידו שינה את מצבו בהסתמך על ההבטחה, ונועה ויתרה בכתב על האפשרות לחזור בה. מצבה הכלכלי הורע במידה ניכרת. האם ההרעה מצדיקה חזרה?');
 el('reasons').replaceChildren();
 const positive=matches.length>0;
 if(topic){
  show('topic','מי יכול לדרוש ומכוח מה');
  show('answer',matches.map(h=>h[3]).join(' · '));
  matches.forEach(h=>item(h[3],h[0]));
  show('why',has('המתנה הושלמה')?'בגרסה זו המתנה הושלמה. הזכות לדרוש את קיום החיוב נבדקת בנפרד.':'אין ממצא על השלמה.');
  const certain=c.summary.filter(h=>h[1]==='זכות הדרישה קיימת בכל הגרסאות').map(h=>h[3]);
  const mixed=c.summary.filter(h=>h[1]==='זכות הדרישה תלויה בגרסה').map(h=>h[3]);
  show('conclusion','זכות הדרישה של '+certain.join(' ושל ')+' עומדת בשתי הגרסאות. לגבי '+mixed.join(' ולגבי ')+', התוצאה תלויה בקיומו של עניין לציבור.');
 }else{
  show('topic','הדרכים שנבדקו');
  show('answer',positive?'נועה רשאית לחזור בה':'לא נמצאה עילה לחזרה');
  show('why',positive?'ההרעה מצדיקה חזרה לפי הממצא שבחרתם. סעיף 5(ג) מספק עילה נפרדת.':'עצם ההרעה הניכרת אינו מספיק בגרסה זו. נדרש גם ממצא שהיא מצדיקה את החזרה.');
  item('התחייבות בכתב',has('התחייבות בכתב שטרם קוימה')?'טרם קוימה':'לא הוכחה');
  item('סעיף 5(ב)','הסתמכות וגם ויתור בכתב');
  item('סעיף 5(ג)',positive?matches[0][0].split(' — ')[1]:'אין עילה שהוכחה');
  show('conclusion','בשתי הגרסאות די בכל אחד משני הממצאים, ההסתמכות או הוויתור בכתב, כדי לחסום את דרך החזרה הרגילה. רק ההצדקה לחזרה בשל ההרעה משתנה.');
 }
 const block=source.split('\n  "').find(s=>s.startsWith(labels[topic]+'" לגבי'));
 show('rule','  "'+block.split('\n\n')[0]);
 show('inputs',c.evidence);show('trace',c.report)
}
show('full',source);
[...el('topics').children].forEach((b,i)=>b.onclick=()=>{topic=i;option=0;draw()});
[...el('options').children].forEach((b,i)=>b.onclick=()=>{option=i;draw()});
draw()
</script></html>''')
