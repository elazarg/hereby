"""Check the frozen article language on §1 and export an offline Hebrew reader."""
from html import escape
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[2]
folder = root / "examples/il/rescue"
rules = (folder / "rescue.ruleset").read_text()
evidence = (folder / "cases.evidence").read_text()
source = rules + "\n" + evidence

def run(command, text, lang="--he"):
    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp) / "rescue.book"
        path.write_text(text)
        return subprocess.check_output([root / "lawbook", lang, command, path], text=True)

assert run("articles", run("expand", source, "--en")) == source
trace = run("run", source)
# Duty, deemed assistance under §1(b), fulfilled duty. These are independent queries.
expected = {
    "עזרה ישירה": "101", "משטרת ישראל": "111", "מגן דוד אדום": "111",
    "שירות הכבאות": "111", "עירייה": "100", "הזעקת טל": "111",
    "היכולת של דן בלבד": "100", "דן הזעיק את עצמו": "100",
    "סיוע מרצון מחוץ לשדה הראייה": "010", "שתי סכנות": "000",
    "שתי דרכי סיוע": "000", "עזרה באירוע אחר": "100", "עזרה לאדם אחר": "100",
    "פגיעה בגוף": "101", "פגיעה בבריאות": "101",
}
keys = ['"דן" חייב "להושיט עזרה" כלפי "גיל" בעניין "מפולת"',
        '"רואים את האדם כמי שהושיט עזרה לנפגע" לגבי "דן", "גיל", "מפולת"',
        '"האדם קיים את חובת ההצלה כלפי הנפגע" לגבי "דן", "גיל", "מפולת"']
rows = []
cases = evidence.split('גרסה "')[1:]
for case, result in zip(cases, trace.split('גרסה "')[1:], strict=True):
    name, facts = case.split('"\n', 1)
    title, proof = result.split('"\n', 1)
    assert name == title
    bits = ''.join('1' if k in proof else '0' for k in keys)
    assert bits == expected.pop(name), (name, bits)
    cells = ''.join('<td>כן</td>' if b == '1' else '<td>—</td>' for b in bits)
    rows.append(f'<tr><td><details><summary>{escape(name)}</summary><b>ממצאים</b>'
                f'<pre>{escape(facts.strip())}</pre><b>מסקנות ונימוקים</b>'
                f'<pre>{escape(proof.strip())}</pre></details></td>{cells}</tr>')
assert not expected
print("Trial 18 passed. 15 readings, 45 checks and bilingual recovery.")
if len(sys.argv) == 1:
    sys.exit()
out = Path(sys.argv[1])
out.mkdir(exist_ok=True, parents=True)
(out / 'rescue.book').write_text(source)
articles = escape(rules.split('סעיפים\n')[1])
html = '''<!doctype html><html lang="he" dir="rtl"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>חובת הצלה · סעיפים 1 ו־2(ב)</title>
<style>
body{max-width:920px;margin:auto;padding:4%;font:18px/1.6 Arial;background:#f7f5ee;color:#182e39}
h1{font-size:clamp(2rem,5vw,3rem);line-height:1.15}a,summary,b{color:#00685b}
table{width:100%;background:white;border-collapse:collapse;table-layout:fixed}
th,td{padding:.45em;border-bottom:1px solid #cbdad6;vertical-align:top;text-align:center}
th{background:#153b47;color:white}th:first-child,td:first-child{text-align:right;width:45%}
summary{cursor:pointer}pre{white-space:pre-wrap;font:inherit;overflow-wrap:anywhere}
article{padding:1em 3%;background:white;border-right:5px solid #00776a}
details[open]{font-size:.94em}details[open] summary{font-weight:bold}
</style>
<a href="https://fs.knesset.gov.il/14/law/14_lsr_211515.PDF">חוק לא תעמוד על דם רעך · התשנ״ח · סעיפים 1 ו־2(ב) בנוסח המקורי</a>
<h1>מתי הזעקת אדם אחר נחשבת לעזרה?</h1>
<p>דן הזעיק את טל לעזרת גיל. מה משתנה אם רק דן מסוגל לעזור? ומה אם דן כלל לא ראה את גיל?</p>
<p>לחצו על שם הגרסה כדי לקרוא את הממצאים ואת נימוקי המערכת. קו מציין שהמסקנה לא הוסקה. אין בכך קביעה שהחוק הופר.</p>
<table><thead><tr><th>גרסה</th><th>חובה</th><th>עזרה לפי 1(ב)</th><th>קיום החובה</th></tr></thead>
<tbody>''' + ''.join(rows) + '''</tbody></table>
<h2>הכללים שהורצו</h2>
<p>ניסוי בשפה פורמלית. מידת הסכנה, היכולת לסייע ובטיחות הסיוע נתונות כממצאים. אין כאן ייעוץ משפטי.</p>
<article><pre>''' + articles + '</pre></article></html>'
(out / 'rescue.html').write_text(html)
