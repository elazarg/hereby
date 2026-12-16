"""Independent finite models. No calls to the Law interpreter."""
from itertools import combinations, product

def powerset(xs):
    return [frozenset(t) for k in range(len(xs)+1) for t in combinations(xs,k)]

# Merging possible readings into a choice at each input.
def correlations():
    inputs = range(3)
    families = powerset(list(product([0,1], repeat=3)))[1:]
    for width in [1,2,3]:
        def summary(fam):
            return tuple(frozenset(tuple(f[i] for i in key) for f in fam)
                         for key in combinations(inputs,width))
        def reconstruct(fam):
            return {f for f in product([0,1], repeat=3) if
                    all(v in cell for cell, key in zip(summary(fam),combinations(inputs,width))
                        for v in [tuple(f[i] for i in key)])}
        covers = [reconstruct(fam) for fam in families]
        assert all(fam <= cover and summary(fam)==summary(cover)
                   for fam,cover in zip(families,covers))
        exact = sum(a == b for a,b in zip(families,covers))
        classes = len({summary(f) for f in families})
        assert exact == classes
        print(f"{width}-input reports: {classes} distinct, {exact}/255 exact, "
              f"{255-exact} allow spurious readings")
    # Two amendments can produce the same applicable answer on all
    # inputs. Retain *which* grounds support it if future repeal matters.
    rules = powerset(["one","two","three"])
    questions = [(), ("one",), ("one","two"), ("one","two","three")]
    for allowed in questions:
        answers = {tuple(bool(law - revoked) for revoked in powerset(allowed)) for law in rules}
        print(f"May repeal any of {len(allowed)} sources: {len(answers)}/8 distinguishable profiles")

def agency():
    moves = [0,1]
    ws = [0,1]
    for roster in ["hidden","visible"]:
        totals = [0,0,0]
        for wins in powerset(list(product(ws,moves))):
            possible = bool(wins)
            each = all(any((w,m) in wins for m in moves) for w in ws)
            signals = [0,0] if roster == "hidden" else [0,1]
            policies = product(moves, repeat=len(set(signals)))
            sure = any(all((w,p[signals[w]]) in wins for w in ws) for p in policies)
            # Independent information-class test from Agency.guaranteed_iff.
            assert sure == all(any(all((w,m) in wins for w in ws if signals[w]==s)
                                   for m in moves) for s in set(signals))
            assert possible >= each >= sure
            totals = [n+int(b) for n,b in zip(totals,[possible,each,sure])]
        assert totals == [15,9,7 if roster=="hidden" else 9]
        print(roster, "roster, 16 tables. Any path / each roster / guaranteed:", *totals)

# Exact attempt history. All applications are submitted at 10. Noon is 12.
# A refusal ends the procedure. A failed debit remains visible.
def history(provider, cash, release_first=True):
    assert cash >= 4
    seq = [(10,"deposit")]
    if provider == "D":
        return seq
    if provider == "C":
        return seq + [(12,"refuse"),(12,"release")]
    assert provider in ("A","B","same")
    seq.append((12,"approve"))
    if provider == "A" or (provider == "same" and release_first):
        seq.append((12 if provider=="A" else 13,"release"))
    balance = cash - 4 + 4 * any(e=="release" for _,e in seq)
    seq.append((13,"paid" if balance>=3 else "rejected"))
    if provider == "B" or (provider == "same" and not release_first):
        seq.append((14 if provider=="B" else 13,"release"))
    return seq

# Declarative queries over the sequence.
def classify(seq):
    has = lambda k,t: any(e==k and at<=t for at,e in seq)
    decision = has("approve",12) or has("refuse",12)
    approval = has("approve",12)
    return decision, approval, not approval or has("paid",13)

# Streaming state at cutoff. Differentiate positive evidence, open
# windows, absence under complete coverage, and gaps in reporting.
def monitor(seq, now, through):
    observed = [e for at,e in seq if at<=min(now,through)]
    if "approve" not in observed:
        if "refuse" in observed:
            return "no fee"
        return "decision overdue" if min(now,through)>12 else "decision open"
    if "paid" in observed:
        return "paid"
    if now<=13:
        return "pending"
    return "fee overdue" if through>=13 else "coverage gap"

# Independently specified contract, peak deposit plus residual demand.
def contract(provider,budget):
    progress,approved,held = dict(A=(True,True,0),B=(True,True,4),
                                  C=(True,False,0),D=(False,False,4))[provider]
    return progress, approved, not approved or budget>=max(4,held+3)

def venue():
    for budget in (4,5,7):
        for provider in "ABCD":
            seq = history(provider,budget)
            verdict = classify(seq)
            assert verdict == contract(provider,budget)
            end = monitor(seq,15,15)
            assert (end!="decision overdue",end in ("paid","fee overdue"),end!="fee overdue")==verdict
            print(provider, budget, *map(int,verdict), end)
    assert monitor(history("B",5),12,12) == "pending"
    assert monitor(history("B",5),14,12) == "coverage gap"
    assert monitor(history("B",5),14,13) == "fee overdue"
    for budget in (4,5,7):
        early,late = [classify(history("same",budget,first))[2] for first in (True,False)]
        assert early and late == (budget>=7)
        print("same instant, release/debit vs debit/release",budget,early,late)

if __name__ == "__main__":
    correlations()
    agency()
    venue()
