"""Generate unseen histories. The reference model moves individually labelled tokens."""
import json, random, secrets, sys
from pathlib import Path

def draw(r):
    people, assets = "ABC", "xy"
    tokens = {a:[r.choice(people) for _ in range(6)] for a in assets}
    opening = {a:[tokens[a].count(p) for p in people] for a in assets}
    events = []
    for i in range(r.randrange(3,11)):
        sender,receiver = r.sample(people,2)
        events.append([str(i),r.choice(assets),sender,receiver,r.randint(1,4),r.choice("pqr"),r.randrange(5)!=0])
    r.shuffle(events)
    accepted, rejected, snapshots = [],[],[]
    for clock in "pqr":
        for asset,owners in tokens.items():
            # Reserve concrete token indices before updating any owner.
            assignments = {}
            for sender in people:
                pool = [j for j,p in enumerate(owners) if p == sender]
                batch = [e for e in events if e[1:3] == [asset,sender] and e[5:] == [clock,True]]
                proposed = [(e[0],e[3]) for e in batch for _ in range(e[4])]
                if len(proposed)>len(pool):
                    rejected.extend(e[0] for e in batch)
                else:
                    accepted.extend(e[0] for e in batch)
                    for j,(_,who) in zip(pool,proposed):
                        assignments[j] = who
            for j,who in assignments.items():
                owners[j] = who
            snapshots.extend([[asset,p,clock,str(owners.count(p))] for p in people])
    return dict(opening=opening,events=events,balances=snapshots,accepted=accepted,rejected=rejected)

if __name__ == "__main__":
    seed = sys.argv[1] if len(sys.argv)>1 else secrets.token_hex(16)
    r = random.Random(seed)
    json.dump(dict(seed=seed,cases=[draw(r) for _ in range(80)]),sys.stdout,separators=(',',':'))
    print()
