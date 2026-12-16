import Law.Hebrew
import Law.Quantification
import Law.Weights.Divide

open Law.Book Law.Rel Law.Draft Law.Weights

private def get (e : Except String α) : IO α := do
  match e with
  | .ok v => return v
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (why : String) : IO Unit :=
  unless b do throw (IO.userError why)

private def Law.Weights.Limit.text (l : Limit) : String :=
  if l.den == 1 then toString l.num else s!"{l.num}/{l.den}"

private def span (r : Limit × Limit) : String :=
  if r.1.text == r.2.text then r.1.text else r.1.text ++ " to " ++ r.2.text

private def Law.Weights.Limit.is (l : Limit) (num den : Nat) : Bool := l.num * den == num * l.den

private def everywhere : Event := fun _ => true

/-- Depth and Ira's note, with the weights of the first check. Ira is right
    four times in five and the gate is deep one day in three. -/
private def weights : List Nat := [4,1,2,8]

private def names := ["available","unavailable","deep enough","affirmation","passage.conflicting evidence",
  "priority.accepted"]

def main : IO Unit := do
  let src ← IO.FS.readFile "experiments/reports/passage.book"
  let header := (src.splitOn "\n\nReading ").headD ""
  let cases := [("3","affirms"),("3","denies"),("2","affirms"),("2","denies")]
  let readings := cases.zipIdx.map fun ((depth,sign),i) => String.intercalate "\n"
    ["Reading " ++ quote (toString (i + 1)),"Yes " ++ (Atom.mk "depth observed" ["East",depth]).text,
     "Yes " ++ (Atom.mk "filed" ["N1","Ira","East"]).text,"Yes " ++ (Atom.mk sign ["N1"]).text]
  let d ← get (Surface.read (String.intercalate "\n\n" (header :: readings)))
  let columns ← names.mapM fun name => do
    let column := ((← get (d.query ⟨name,["East"]⟩)).map (·.2.verdict)).toArray
    return fun (r : Nat) => column.getD r .pending
  let parts ← get (divide cases.length columns)
  -- The second and third readings leave both outcomes of the cautious policy unsettled.
  expect (parts.parent == [0,1,1,1,1,2,2,2,2,3]) "ten parts"
  let n := parts.n
  let model ← get (parts.weights "Tide table and Ira's record" weights)
  let pick := fun (i : Nat) => (columns.getD i fun _ => .pending,parts.result i)
  let (_,available) := pick 0
  let (_,unavailable) := pick 1
  let (_,deep) := pick 2
  let (_,said) := pick 3
  let (_,conflict) := pick 4
  let kind := fun (js : List Judgment) (h : Threshold) (event within : Event) => do
    get (← get (h.problem n js event within)).kind
  -- With exact weights and a settled observation this is the weighted tally of the first check.
  let noted ← get (range n model available said)
  let refused ← get (range n model unavailable said)
  expect (span noted == "2/3 to 1" && span refused == "0 to 1/3") "the range of the first check"
  expect ((← kind model ⟨.atLeast,3,4⟩ available said) == Kind.open &&
    (← kind model ⟨.above,1,2⟩ available said) == .always) "the thresholds of the first check"
  let mut tallied := 0
  for i in List.range names.length do
    for seen in [none,some 2,some 3,some 5] do
      let (verdict,event) := pick i
      let (holds,within) : (Nat → Bool) × Event := match seen with
        | none => (fun _ => true,everywhere)
        | some j => (fun r => (pick j).1 r == .yes,(pick j).2)
      let votes : Family Verdict :=
        (weights.zipIdx.filter fun (_,r) => holds r).map fun (w,r) => (w,verdict r)
      let counted := tally votes
      let found ← get (range n model event within)
      expect (found.1.is counted.lower counted.total && found.2.is counted.upper counted.total)
        s!"tally and search differ on {names.getD i ""}"
      tallied := tallied + 1
  IO.println (s!"Unsettled · after Ira's note the divided readings give available {span noted}" ++
    s!" and unavailable {span refused} · the weighted tally agrees on {tallied} ranges")
  -- A judgment about the unsettled policy does what the tally cannot.
  let practice ← get (Judgment.share "available in at most one conflict in ten" "Harbour practice" n
    available conflict .atMost 1 10)
  let narrowed ← get (range n (model ++ [practice]) available said)
  -- The judgment covers conflicts after either note. The whole allowance may fall on this one.
  expect (span narrowed == "2/3 to 43/60") "a judgment inside the unsettled readings"
  expect ((← kind (model ++ [practice]) ⟨.atLeast,3,4⟩ available said) == .never) "the open threshold is settled"
  IO.println (s!"Policy · available in at most 1/10 of conflicts narrows this to {span narrowed}" ++
    " · at least 3/4 was open and is now No")
  -- An observation that is itself unsettled. The search is compared with
  -- the envelope formula, which needs the least and greatest weight of
  -- each conjunction and nothing else.
  let weigh := fun (keep : Nat → Bool) => ((weights.zipIdx.filter fun (_,r) => keep r).map Prod.fst).sum
  let mut enveloped := 0
  for i in List.range names.length do
    for j in List.range names.length do
      let ((a,event),(b,within)) := (pick i,pick j)
      let sure := weigh fun r => a r == .yes && b r == .yes
      let against := weigh fun r => a r != .yes && b r != .no
      let possible := weigh fun r => a r != .no && b r != .no
      let excluded := weigh fun r => a r == .no && b r == .yes
      if i != j && sure + against > 0 && possible + excluded > 0 then
        let found ← get (range n model event within)
        expect (found.1.is sure (sure + against) && found.2.is possible (possible + excluded))
          s!"envelope and search differ on {names.getD i ""} given {names.getD j ""}"
        enveloped := enveloped + 1
  let supposed ← get (range n model deep available)
  expect (span supposed == "2/3 to 1") "deep given an unsettled observation"
  -- Intersecting with the observation and renormalizing counts every
  -- unsettled reading as observed. It returns one number inside the range.
  let plausible := weigh fun r => (pick 0).1 r != .no
  let kept := weigh fun r => (pick 0).1 r != .no && (pick 2).1 r != .no
  let lost := weigh fun r => (pick 0).1 r != .no && (pick 2).1 r != .yes
  expect (kept * 7 == 5 * plausible && (plausible - lost) * 7 == 5 * plausible) "the other rule"
  expect (supposed.1.num * 7 < 5 * supposed.1.den && 5 * supposed.2.den < supposed.2.num * 7)
    "the other rule falls strictly inside"
  IO.println (s!"Observation · deep given available is {span supposed} by the search" ++
    s!" and by the envelope formula on {enveloped} pairs · intersecting and renormalizing gives 5/7")
  -- The division treats two unsettled results as unrelated until told otherwise.
  let both : Event := fun part => available part && unavailable part
  let neither : Event := fun part => !available part && !unavailable part && conflict part
  let loose ← get (range n model both everywhere)
  let one ← get (Judgment.share "never both available and unavailable" "One policy, one outcome" n
    both everywhere .atMost 0 1)
  let tight ← get (range n (model ++ [one]) both everywhere)
  expect (span loose == "0 to 1/5" && span tight == "0") "a relation between two unsettled results"
  expect (span (← get (range n (model ++ [one]) available said)) == span noted) "the relation costs nothing here"
  expect (span (← get (range n (model ++ [one]) neither everywhere)) == "0 to 1/5") "neither stays possible"
  IO.println (s!"Relation · available and unavailable together reach {span loose}" ++
    " until a judgment says never both")
