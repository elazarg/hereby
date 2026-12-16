"""Match reader responses to simulated adaptive paths and a reserved check."""
from paired import d, edited_keys, blocks
import json

keys = json.loads((d/"secret.json").read_text())
reviews = (d/"reviews.txt").read_text().strip().splitlines()
cases = (d/"cases.txt").read_text().strip().splitlines()
table = dict(b.split("\n")[0].split("\t") for b in blocks)
assert len(keys) == len(reviews) == len(cases) == 6

def oracle(rule):
    out = ""
    for recipients in [["Tal"],["Noa"],["Tal","Noa"],[]]:
        for ts in ([[4],[3],[2,4]] if recipients else [[4]]):
            ok = {"Either":bool(recipients),"Both":len(recipients)==2}.get(
                rule["who"],rule["who"] in recipients)
            compare = all if rule["receipts"] == "all" else any
            when = compare(3 < t if rule["time"] == "strict" else 3 <= t for t in ts)
            out += "Y" if when and ok else "N"
    return out

def infer(bits):
    if bits[0] == "?":
        return "uncertain","uncertain"
    path = [0,1,2] if bits[0] == "Y" else [0,4,5]
    if any(bits[i]=="?" for i in path):
        return "uncertain","uncertain"
    [key] = [k for k,r in table.items() if all(bits[i]==r[i] for i in path)]
    if bits[3] == "?":
        return key,"uncertain"
    return key, key if table[key][3] == bits[3] else "outside"

if __name__ == "__main__":
    results = [0]*5
    for i,(k, draft, review, observed) in enumerate(zip(keys,edited_keys(),reviews,cases),1):
        gold = oracle(k)
        assert len(observed) == 10 and set(observed) <= set("YN?")
        correct = table[draft] == gold
        decision, sep, example = review.partition(" ")
        assert decision in ["ACCEPT","REJECT","UNSURE"]
        valid = correct and decision=="ACCEPT"
        if decision=="REJECT" and not correct:
            w,ts = example.split("/")
            offset = {"T":0,"N":3,"B":6,"Z":9}[w]+{"4":0,"3":1,"24":2}[ts]
            valid = gold[offset] != table[draft][offset]
        guess,after = infer(observed)
        goal = (" ".join(k[x] for x in ("who","time","receipts"))
                if k["who"] in ("Tal","Noa") else "outside")
        predicted = after == draft
        print(f"{i} {gold} draft={draft} same={correct} A={review} valid={valid}"
              f" B={observed} after3={guess} after4={after}")
        for j,v in enumerate([valid,guess==goal,after==goal,
              after!="uncertain" and predicted==correct,observed==gold]):
            results[j] += int(v)
    print("Of six, valid A decisions with witnesses, B model after 3, after 4, B decisions, exact B vectors")
    print(results)
