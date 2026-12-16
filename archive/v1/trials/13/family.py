"""Can a relationship or a justification about one person leak to another?"""
from fixtures import record, example
import json, sys

giver, other, a, b = "נועה", "עידו", "יעל", "רות"
cases = [
    ("אותו אדם",giver,a,a,a,True),
    ("נפגע אחר",giver,a,b,b,False),
    ("הצדקה לגבי אדם אחר",giver,a,a,b,False),
    ("קרובת המקבל",other,a,a,a,False),
    ("כיוון הפוך",a,giver,a,a,False),
]
base = ["free","intent","writing","waiver"]
data = record([(name,base+[("kin",person,relative),("mistreat",target),("warrants",reason)])
               for name,person,relative,target,reason,_ in cases],
              promise=True,giver=giver,receiver=other,parties=[a,b])
path = example/"family.evidence"
if __name__ == "__main__":
    if sys.argv[1:] == ["--write"]:
        path.write_text(data)
    else:
        assert path.read_text() == data
        for row,(name,*_,expected) in zip(json.load(sys.stdin)["rows"],cases,strict=True):
            assert row["name"] == name
            labels = [h[0] for h in row["results"] if h[1] == "הנותן רשאי לחזור בו"]
            assert labels == (["סעיף 5(ג) — כלפי בן משפחה"] if expected else []), name
