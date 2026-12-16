"""Compare a fictional association and a statutory example against one order model."""
from html import escape
from itertools import product
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys

root = Path(__file__).resolve().parents[2]
il = root / "examples/il"

def book(folder, rules, evidence):
    return (il / folder / (rules + ".ruleset")).read_text() + "\n" + (il / folder / (evidence + ".evidence")).read_text()

def cli(source, command="run", lang="--en", ok=True):
    with TemporaryDirectory() as temp:
        path = Path(temp) / "input.book"
        path.write_text(source)
        result = subprocess.run([root / "lawbook", lang, command, path], text=True, capture_output=True)
        assert (result.returncode == 0) == ok, (result.stderr, result.stdout[:300])
        return result.stdout

def rows(trace, marker='Reading "'):
    return [s.split('"\n', 1) for s in trace.split(marker)[1:]]

panel = (root / "examples/panel.book").read_text()
orders = book("rescue", "rescue", "orders")
assert cli(cli(panel, "expand", "--he"), "articles") == panel
assert cli(cli(orders, "expand"), "articles", "--he") == orders
en = cli(panel)
he = cli(orders, lang="--he")
def score(trace, marker, power, duty):
    return [(power in text, duty in text) for _, text in rows(trace, marker)]

a = score(en, 'Reading "', '"power to impose obligation" for', 'must "reimburse"')
b = score(he, 'גרסה "', '"בית המשפט מוסמך להטיל את החיוב" לגבי', 'חייב "לשפות"')
assert a == b[:3] == [(True, False), (True, False), (True, True)]
assert b[3:] == [a[0], a[0], (False, False), (False, False), (False, False), a[2]]

# Independently enumerate all subsets of five pieces of evidence. Then change
# one ordered slot at a time, keeping both parties and items in their domains.
base = panel.split('Reading "')[0]
facts = panel.split('Reading "binding decision"\n')[1].strip().splitlines()
assert len(facts) == 5
variants = []
for mask in product([False, True], repeat=len(facts)):
    variants.append(([f for f, use in zip(facts, mask) if use], all(mask[:3]), all(mask)))
for i, before, after in [(1, '"Jo"', '"Kim"'), (1, '"fare"', '"rent"'),
                         (2, '"Kim"', '"Jo"'), (3, '"Kim"', '"Jo"'),
                         (3, '"Jo"', '"Kim"'), (3, '"fare"', '"rent"'), (4, '"A"', '"B"')]:
    changed = facts.copy()
    changed[i] = changed[i].replace(before, after)
    assert changed != facts
    variants.append((changed, i > 2, False))
batch = base + '\n\n'.join('\n'.join([f'Reading "{i}"', *fs]) for i, (fs, _, _) in enumerate(variants)) + '\n'
assert score(cli(batch), 'Reading "', '"power to impose obligation" for', 'must "reimburse"') == [
    (p, d) for _, p, d in variants]

# One duty per recipient. Delivering to one holder does not serve another.
lost = book("lost", "lost", "watch")
pair = lost + '''מתקיים "החפץ נמצא ברשותו של בעל הרשות" לגבי "השעון", "דני"
מתקיים "בעל הרשות דרש מהמוצא למסור לו את החפץ" לגבי "דני", "אמיר", "השעון"
'''
trace = rows(cli(pair, lang="--he"), 'גרסה "')[-1][1]
for who in ["יואב", "דני"]:
    assert f'"אמיר" חייב "למסור את האבידה" כלפי "{who}"' in trace
    assert (f'"המוצא קיים את חובת המסירה לבעל הרשות" לגבי "אמיר", "{who}", "השעון"' in trace) == (who == "יואב")

# The institution exists even when this statute's class excludes it.
rescue = book("rescue", "rescue", "cases")
subset = rescue.replace("    לפי סעיף 1(ב) — מגן דוד אדום\n      אם הגוף הוא מגן דוד אדום\n", "")
mda = dict(rows(cli(subset, lang="--he"), 'גרסה "'))["מגן דוד אדום"]
assert '"הגוף הוא מגן דוד אדום" לגבי "מגן דוד אדום"' in mda
assert "קיים את חובת ההצלה" not in mda
cli(rescue.replace('  ייבוא "ישראל — משטרת ישראל"\n', ''), ok=False)
cli(rescue.replace('גרסה "עזרה ישירה"', 'גרסה "עזרה ישירה"\nמתקיים "הגוף הוא משטרת ישראל" לגבי "עירייה"'), ok=False)
print("Trial 19 passed. Two clients, 39 panel variations, nine rescue readings, distinct recipients and regional identities.")

if len(sys.argv) < 2:
    sys.exit()
out = Path(sys.argv[1])
out.mkdir(exist_ok=True, parents=True)
(out / "orders.book").write_text(orders)
(out / "panel.book").write_text(panel)
html = '''<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>When does an order create a duty?</title><style>
body{font:18px/1.55 system-ui;max-width:860px;margin:auto;padding:4%;background:#f8f7f1;color:#16313a}
h1{font:2.6em/1.1 Georgia}h2,a{color:#126454}section{margin:2em 0}
details{background:white;border-bottom:1px solid #ddd;padding:.7em}
summary{cursor:pointer}pre{font:inherit;white-space:pre-wrap;overflow-wrap:anywhere}
small{color:#28655e;display:block;margin-inline-start:1.3em}
</style><h1>When does an order create a duty?</h1>
<p>Two clients use the same rules. The first supplies a fictional association’s conditions for power.
The second uses <a href="https://fs.knesset.gov.il/14/law/14_lsr_211515.PDF">§§1 and 2(b) of Israel’s rescue law as enacted</a>.
Both require a matching order and evidence that this very order is in force.
This is a modeling assumption. A missing result leaves the question open.</p>'''
for title, direction, source, trace, heading, marker, scores in [
        ("Association panel", "ltr", panel, en, "Articles", 'Reading "', a),
        ("חובת הצלה ושיפוי", "rtl", orders, he, "סעיפים", 'גרסה "', b)]:
    rtl = direction == "rtl"
    html += f'<section dir="{direction}"><h2>{title}</h2>'
    for (name, text), (power, duty) in zip(rows(trace, marker), scores, strict=True):
        labels = ["סמכות לא הוכחה", "סמכות בלבד", "חובת שיפוי"] if rtl else [
            "Power unestablished", "Power only", "Reimbursement due"]
        html += f'<details><summary>{escape(name)}<small>{labels[int(power)+int(duty)]}</small></summary><pre>{escape(text)}</pre></details>'
    rules = source.split('\n\n' + heading + '\n')[1].split('\n\n')[0]
    html += f'<details><summary>{heading}</summary><pre>{escape(rules)}</pre></details></section>'
(out / "orders.html").write_text(html + '</html>')
