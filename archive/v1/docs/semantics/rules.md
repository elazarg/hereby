# What can we recover from the compliant histories?

Take a finite alphabet of observable acts and a fixed horizon. Write `C(L)` for the histories satisfying instrument `L`. A query `q` can be answered from that set alone only if

```text
C(L) = C(M)  implies  q(L) = q(M).
```

This gives a test for each proposed query. [Trial 22](../../trials/22/RESULTS.md) already supplies one pair. Barring duration when an end date is present and barring an end date when duration is present accept exactly the same selections. On a selection containing both, they identify different prohibited acts. Which property to remove could matter to a client.

## A transfer that still works

Adapt [Hohfeld’s 1913 landowner example, “Powers and Liabilities”](https://persweb.wabash.edu/facstaff/helmang/phi213-1314S/phi213-txtbrwsr/Hohfeld/Hohfeld1913.html). In a fictional registry, Ada owns parcel P and can transfer it to Ben by filing T. Ada has promised somebody to refrain from T. Consider three instruments. Each forbids the same act. In C the charter also withholds the legal power to change title by T. Assume a separate waiver rule gives only the promisee power to release the promise.

| Instrument | Promisee | Compliant histories before waiver | Owner after T | Can Cy release the promise? |
|---|---|---|---|---|
| A | Cy | Abstain | Ben | Yes |
| B | Di | Abstain | Ben | No |
| C | Cy | Abstain | Ada | Yes |

The one-step history space is exactly `{abstain, T}`. All three give identical compliance bits `(1, 0)`. A and B also agree on title in **every** history. The recipient Ben and the claim holder Cy or Di occupy different slots. A and C separate breach from institutional effect on the same noncompliant history. Adding waiver as a possible intervention or labeling each history with directed positions gives a richer model. Both are legitimate candidates for the next comparison.

## Three alternative meanings for an instrument

1. **A rule maps premises to supported conclusions.** [Makinson and van der Torre, §§2–5](https://icr.uni.lu/leonvandertorre/papers/deon00a.pdf) vary how outputs can feed further inference. Try a typed variant retaining ground support by source. A prohibition can establish that a filing is contested. The observed filing is a separate premise for a breach finding. Test whether an independent second source survives repeal of the first.
2. **An instrument allocates legal positions and specifies how acts change them.** Represent `owes(Ada, Cy, refrain(T))` and `canChange(Ada, T, title(P, Ben))` independently. Derive the correlative claim by reversing bearer and holder. Hohfeld’s distinctions motivate this representation. The waiver rule above is an additional stipulation. Test two simultaneous promises to different parties and a release by just one.
3. **An instrument specifies how a tribunal settles issues.** Fix the filing and two defensible, equally ranked arguments for and against waiver. The illustrative standards in [Gordon, Prakken and Walton, pp. 16–17](https://tfgordon.github.io/publications/GordonPrakkenWalton2007b.pdf) give different answers. Scintilla accepts each side. Best Argument accepts neither. On a graph containing just those two arguments attacking each other, [Dung’s grounded extension](https://cse-robotics.engr.tamu.edu/dshell/cs631/papers/dung95acceptability.pdf) is empty. A separate procedural rule can deny a waiver defense when its proponent fails to establish it. That disposition supplies no finding that waiver never occurred.

## Experiment

Give each model the same facts and interventions. Request compliance, title after breach, authority to release, and disposition on tied evidence. Record which answers follow, which require extra declarations and which distinctions disappear on translation. A history model earns credit for representing counterfactuals and rejected acts. A rules model must explain how competing grounds and changes over time interact. No single representation wins merely by storing the expected answers as labels.
