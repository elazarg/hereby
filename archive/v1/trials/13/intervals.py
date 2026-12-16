"""Regression cases for the live model, outside the frozen trial."""
from fixtures import record, example
import json, sys

a,b,c = "20260502","20260503","20260504"
cases = [
    ("פרק הזמן סביר",a,b,(a,b),True),
    ("אותם מועדים ללא אישור סבירות",a,b,None,False),
    ("הודעה לפני הידיעה",b,a,(b,a),False),
    ("ידיעה והודעה באותו יום",b,b,(b,b),True),
    ("הסבירות נקבעה להודעה אחרת",a,c,(a,b),False),
    ("הסבירות נקבעה ממועד ידיעה אחר",b,c,(a,c),False),
]
rows = [(name,["free","intent",("learn",start),("decline",end)] +
         ([("timely",*pair)] if pair else [])) for name,start,end,pair,_ in cases]
data = record(rows,dates=[a,b,c])
path = example/"intervals.evidence"
if __name__ == "__main__":
    if sys.argv[1:] == ["--write"]:
        path.write_text(data)
    else:
        assert path.read_text() == data
        for row,(name,*_,expected) in zip(json.load(sys.stdin)["rows"],cases,strict=True):
            results = {hit[1] for hit in row["results"]}
            assert row["name"] == name
            assert ("חזקת ההסכמה נשללה" in results) == expected, name
            assert ("חזקה שהמקבל הסכים" in results) != expected, name
