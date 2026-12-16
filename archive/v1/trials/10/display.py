"""Optional browser test. Supply a local Chromium executable and two built labs."""
import json
from pathlib import Path
import sys
import subprocess
import tempfile

browser, *pages = sys.argv[1:]
assert len(pages) == 2
root = Path(__file__).resolve().parents[2]
marker = "<b>fold & file</b>"
for name, page in zip(("06","08"), pages):
    var = "data" if name == "06" else "db"
    src = Path(page).read_text().split(f"const {var}=", 1)[1]
    data, _ = json.JSONDecoder().raw_decode(src)
    if name == "06":
        data["referral"]["root"]["moves"][0]["label"] = marker
    else:
        data["items"][6]["text"] = marker
    tpl = f"trials/{name}/explorer.template.html"
    for old in [True, False]:
        doc = (root/"history/09/sources"/(tpl+".orig") if old else root/tpl).read_text()
        html = doc.replace("/*DATA*/", json.dumps(data).replace("<",r"\u003c"))
        with tempfile.TemporaryDirectory() as tmp:
            file = Path(tmp)/"test.html"
            file.write_text(html)
            out = subprocess.check_output([browser, "--headless", "--no-sandbox", "--disable-gpu",
                "--user-data-dir="+tmp, "--dump-dom", file.as_uri()], stderr=subprocess.DEVNULL,
                timeout=30, text=True)
            area = out.split("<main",1)[1].split("</main>",1)[0]
            assert ("<b>fold &amp; file</b>" in area) == old
            assert ("&lt;b&gt;fold &amp; file&lt;/b&gt;" in area) == (not old)
    print("Trial",name,"— original interpreted bold tags, current page displayed the literal source.")
