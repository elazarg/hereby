"""Exercise the unchanged CLI and publish its actual article text and traces."""
from pathlib import Path
from html import escape
from tempfile import TemporaryDirectory
import subprocess, sys

root = Path(__file__).resolve().parents[2]
folder = root/"examples/il/lost"
source = (folder/"lost.ruleset").read_text()+"\n"+(folder/"watch.evidence").read_text()

def run(cmd,src,lang="--he"):
    with TemporaryDirectory() as folder:
        path = Path(folder)/"case.book"
        path.write_text(src)
        return subprocess.check_output([root/"lawbook",lang,cmd,path],text=True)

def readings(text):
    return text.strip().split('גרסה "')[1:]

trace = run("run",source)
assert run("articles",run("expand",source,"--en"))==source
notice,demand,returning,premises = readings(trace)
may = '"אמיר" רשאי "למסור את האבידה למשטרה"'
must = '"אמיר" חייב "למסור את האבידה למשטרה"'
met = '"המוצא קיים את חובתו לפי סעיף 2(א)"'
assert may in notice and must not in notice and met in notice
assert may in demand and must in demand and met in demand
assert may not in returning and must not in returning and met in returning
assert 'לפי "סעיף 3 — קבלת האבידה" כאשר המוצא המקורי = "אמיר"' in premises
assert '"על המוצא חל סעיף 2" לגבי "יואב", "השעון"' in premises
def changed(before,after):
    assert before in source
    return readings(run("run",source.replace(before,after)))
wrong = changed('המשטרה דרשה מהמוצא למסור לה את החפץ" לגבי "אמיר','המשטרה דרשה מהמוצא למסור לה את החפץ" לגבי "יואב')[1]
assert may in wrong and must not in wrong
late = changed('מתקיים "ההודעה נמסרה בהקדם" לגבי "אמיר", "השעון"\n','')[1]
assert met not in late and must in late
excused = changed('מתקיים "החפץ אבד לבעליו" לגבי "השעון"','מתקיים "החפץ אבד לבעליו" לגבי "השעון"\nמתקיים "בנסיבות העניין יש להניח שהבעלים התייאשו מחמת מיעוט ערכו של החפץ" לגבי "השעון"')[1]
assert "סעיף 2(א) — חובת המוצא" not in excused and must in excused and met not in excused
assert met not in changed('מקבל החפץ זכאי להחזיק בו" לגבי "דני','מקבל החפץ זכאי להחזיק בו" לגבי "יואב')[2]
assert "סעיף 3 — קבלת האבידה" not in changed('בעל הרשות קיבל את החפץ לידיו" לגבי "יואב','בעל הרשות קיבל את החפץ לידיו" לגבי "דני')[3]
if len(sys.argv)==1:
    print("Four readings, five edits and bilingual recovery passed.")
    sys.exit()
out=Path(sys.argv[1])
out.mkdir(exist_ok=True,parents=True)
(out/"lost.book").write_text(source)
rules = source.split("\nסעיפים\n")[1].split("\n\nנתונים")[0]
parts=[]
for line in rules.splitlines():
    text=escape(line.strip())
    if line.startswith("      "):
        parts[-1]+=f'<div>{text}</div>'
    elif line.startswith("    "):
        parts[-1]+=f'<h3>{text}</h3>'
    else:
        parts.append(f'<h2>{text}</h2>')
html='''<!doctype html><html dir="rtl" lang="he"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>חוק השבת אבידה · השעון שנמצא</title>
<style>
body{max-width:810px;margin:auto;padding:32px 5%;background:#f7f5ef;color:#19303c;font:19px/1.6 Arial,sans-serif}
header{border-block:2px solid #17695d;padding:10px 0;font-weight:bold}
a,h3,summary{color:#146354}h1,h2{font-family:"Times New Roman",serif;line-height:1.25}
h1{font-size:clamp(30px,5vw,45px)}h2{font-size:25px;margin:0 0 10px}h3{font-size:17px;margin:16px 0 0}
article,details{background:white;padding:18px 22px;border-radius:9px;margin:12px 0;border:1px solid #e3ded5}
article:nth-of-type(9),article:nth-of-type(10){border-right:5px solid #a76328}
summary{cursor:pointer;font-weight:bold}pre{white-space:pre-wrap;font:17px/1.6 Arial}
aside{border-right:4px solid #a76328;padding:0 16px}nav{display:flex;gap:20px;flex-wrap:wrap}
</style><header>חוק השבת אבידה, התשל״ג–1973 · סעיפים 1–3</header>
<h1>מתי אמיר חייב למסור את השעון למשטרה?</h1>
<p>אמיר מצא שעון, נטל אותו והודיע למשטרה בהקדם. בשתי הגרסאות הראשונות רק עובדה אחת משתנה — האם המשטרה דרשה ממנו למסור לה את השעון.</p>
<nav><a href="#comparison">רשות וחובה</a><a href="#cases">תוצאות ההרצה</a><a href="https://fs.knesset.gov.il/7/law/7_lsr_209702.pdf">החוק המקורי</a></nav>
<p>זהו ניסוי בשפה פורמלית לפי החוק בעת חקיקתו. השורות להלן הן הכללים שהמחשב קורא. כל שורת ״לפי״ פותחת מסלול נפרד. בסוגריים מרובעים מופיעים התפקידים במסקנה או במסלול.</p>'''
for part in parts:
    anchor=' id="comparison"' if part.startswith("<h2>המוצא רשאי למסור") else ''
    html+=f'<article{anchor}>{part}</article>'
html+='<h2 id="cases">ארבע גרסאות של המקרה</h2>'
for i,row in enumerate(readings(trace)):
    title,body=row.split('"\n',1)
    html+=('<details open>' if i<2 else '<details>')+f'<summary>{escape(title)}</summary><pre>{escape(body.strip())}</pre></details>'
html+='''<aside>המודל מקבל כממצא אם ההודעה נמסרה בהקדם. הוא בודק בנפרד השבה והודעה כדרכים לקיום החובה. כשבעל הרשות מקבל את האבידה המודל מוסיף אותו כמוצא ואינו מכריע מתי מסתיימות חובותיו של המוצא המקורי.</aside>'''
html+='<details><summary>המקור להרצה עם כל הנתונים</summary><pre>'+escape(source)+'</pre></details></html>'
(out/"lost.html").write_text(html)
