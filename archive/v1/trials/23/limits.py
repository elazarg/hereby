"""Where a bounded book stops. No edited source is used by the scored corpus."""
from pathlib import Path
from tempfile import TemporaryDirectory
from check import HERE, execute, require, verify

LIMITS = HERE / "limits"


def family():
    # Preserve the original rules. Add a predeceased son's son's child to the evidence.
    src = (HERE / "traditions/inheritance.book").read_text().split('\n\nReading "', 1)[0]
    return (src.replace('"Ruth", "Eli"', '"Ruth", "Eli", "Li"') +
            '\nYes "son" for "Gad", "Li"\n\nReading "deeper"\n'
            'Yes "alive" for "Li"\nYes "alive" for "Leah"\n')


def unfold(steps):
    src = (LIMITS / "liberty.attempt").read_text()
    before, after = src.split("In each reading\n")
    sections = ['  "near 0" for "stone"', '    under "Direct" if "touches empty point"']
    for i in range(1, steps+1):
        sections.extend([f'  "near {i}" for "stone"',
                         f'    under "Stay {i}" if "near {i-1}"',
                         f'    under "Step {i}" for some "neighbor"\n'
                         f'      if "adjacent same color" and "near {i-1}" using "neighbor" as "stone"'])
    return before + "In each reading\n" + "\n".join(sections) + "\n\nEvidence\n" + after.split("Evidence\n")[1]


def values(result, case, pred):
    require(result["recovery"] is None, "failed recovery for finite case")
    return {h[-1] for h in result["rows"][case] if h[1] == pred}


def main():
    verify(HERE / "language.sha256")
    paths = [LIMITS / "descent.attempt", LIMITS / "liberty.attempt"]
    with TemporaryDirectory() as d:
        for i, text in enumerate([family(), unfold(1), unfold(2)]):
            p = Path(d) / f"probe{i}.book"
            p.write_text(text)
            paths.append(p)
        descent, liberty, heirs, one, two = execute(paths)
    for result, pred in [(descent, "living issue"), (liberty, "has liberty")]:
        require(result.get("stage") == "build" and f'unknown or unavailable "{pred}"' in result["error"],
                f"unexpected result for {pred} {result}")
        print(result["error"])
    require(values(heirs, "deeper", "inherits") == {"Leah"}, "bounded inheritance behavior changed")
    print("Third generation outside the scope. Bounded book gives Leah, unrestricted branch requires Li.")
    for n, run, expected in [(1, one, {"B", "C"}), (2, two, {"A", "B", "C"})]:
        require(values(run, "only far end open", f"near {n}") == expected, "wrong reach")
        require(not values(run, "none open", f"near {n}"), "invented liberty")
        print(f"{n} steps from vacancy", sorted(expected))


if __name__ == "__main__":
    main()
