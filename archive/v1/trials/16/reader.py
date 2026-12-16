"""Static Hebrew reader. All clauses, evidence, bindings and results come from lawbook."""
from pathlib import Path
from html import escape
import subprocess, re

root = Path(__file__).resolve().parents[2]
folder = root/"examples/il/gift"

def book(cmd, rules, case):
    return subprocess.check_output([root/"lawbook",cmd,folder/(rules+".ruleset"),
                                    folder/(case+".evidence")],cwd=root,text=True)

def articles(src):
    rows = src.split("\n\nסעיפים\n")[1].split("\n\n")[0].splitlines()
    blocks = []
    for row in rows:
        body = escape(row.strip())
        body = re.sub(r'  (\[.*\])$',r' <small>\1</small>',body)
        if row.startswith("      "):
            body = re.sub(r'^(אלא אם|אם|וגם) ',r'<b>\1</b> ',body)
            blocks[-1] += '<div>'+body+'</div>'
        elif row.startswith("    "):
            blocks[-1] += '<h3>'+body+'</h3>'
        else:
            blocks.append('<h2>'+body+'</h2>')
    return ''.join('<article>'+s+'</article>' for s in blocks)

def show(label, text):
    return '<details><summary>'+label+'</summary><pre>'+escape(text)+'</pre></details>'

def results(trace):
    pages = []
    for chunk in trace.split('גרסה "')[1:]:
        name,body = chunk.split('"\n',1)
        pages.append(show(escape(name),body.strip()))
    return ''.join(pages)

focus = book("articles","withdrawal","withdrawal")
full = book("articles","gift","violin")
trace = book("run","withdrawal","withdrawal")
assert focus == (folder/"withdrawal.ruleset").read_text()+"\n"+(folder/"withdrawal.evidence").read_text()
assert len(trace.split('גרסה "'))==5
print('''<!doctype html>
<html dir="rtl" lang="he"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>חוק המתנה · האם אפשר לחזור מהתחייבות?</title>
<style>
*{box-sizing:border-box}body{margin:0 auto;max-width:860px;background:#faf8f1;color:#162f37;
font:19px/1.65 Arial,sans-serif;padding:34px 5% 70px}
header{border-block:2px solid #26695f;padding:10px 0;display:flex;justify-content:space-between;gap:15px;font-size:16px}
h1,h2{font-family:Georgia,"Times New Roman",serif;line-height:1.25}
h1{font-size:clamp(34px,5vw,49px);margin-bottom:10px}
h2{font-size:26px;margin:0 0 6px} h3{font-size:17px;margin:18px 0 2px;color:#985125}
a,b{color:#07675e}article,details{background:white;border:1px solid #deddd5;border-radius:10px;margin:14px 0;padding:16px 21px}
article div{padding-inline-start:18px}small{font:15px Arial;color:#526774}
summary{cursor:pointer;color:#075e57;font-weight:bold} pre{white-space:pre-wrap;overflow-wrap:anywhere;font:16px/1.7 Arial}
aside{border-inline-start:4px solid #b27843;padding:5px 16px;background:#f4ead7;font-size:17px}
nav{display:flex;gap:18px;flex-wrap:wrap;margin:20px 0}details[open]>summary{margin-bottom:14px}
</style>
<header><strong>חוק המתנה, התשכ״ח–1968</strong>
<a href="https://fs.knesset.gov.il/6/law/6_lsr_210199.pdf">הנוסח המקורי בכנסת</a></header>
<h1>מתי רשאי הנותן לחזור בו?</h1>
<p>אמיר התחייב לתת לגל נול. אם אמיר מתכוון לחזור בו, האם הוא רשאי לעשות זאת? האם כבר עשה זאת? הכללים בודקים כל שאלה בנפרד.</p>
<nav><a href="#rules">סעיף 5</a><a href="#cases">ארבע גרסאות</a><a href="#full">כל שמונת הסעיפים</a></nav>
<aside>זהו מודל ניסיוני של החוק בעת חקיקתו. הנוסח להלן נוצר מהכללים שהמחשב קורא. כל שורת ״לפי״ פותחת מסלול נפרד. הסוגריים המרובעים מציינים את התפקידים בכל מסקנה או מסלול.</aside>
<section id="rules">''')
print(articles(focus))
print('''</section><h2 id="cases">מה משתנה בין הגרסאות?</h2>
<p>פתחו כל גרסה כדי לראות אילו מסקנות התקבלו ומאיזה סעיף. היעדר מסקנה שמתירה חזרה אינו קביעה שהחזרה אסורה.</p>''')
print(results(trace))
print(show("נוסח קריא להרצה, כולל הנתונים",focus))
print(show("כל התנאים עם התפקידים המפורשים",book("expand","withdrawal","withdrawal")))
print('''<h2 id="full">המודל המלא</h2>
<p>הדוגמה הממוקדת מפרטת את הכוונה ואת מועד הביצוע. המודל של כל שמונת הסעיפים משתמש בממצאים כלליים יותר ובתיק הכינור.</p>
<details><summary>כללי החוק לפי סדר התלויות</summary>''')
print(articles(full),'</details>',show('הכללים המלאים ונתוני הכינור',full),'</html>')
