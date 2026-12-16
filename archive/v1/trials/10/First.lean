import Law.Framework
open Law.Rel

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def fixtures (raw : String) : List (String × String) :=
  let other := fun (s : String × String) => raw.replace "Take \"question\"" ("Take \"different " ++ s.1 ++ "\" from \"" ++ s.2 ++ "\"\nTake \"question\"")
  [("original",raw),
   ("no priority filter", (raw.splitOn "\nUnder \"Earlier flare\"").headD "" ++
    "\nUnder \"Matching answer\"" ++ ((raw.splitOn "\nUnder \"Matching answer\"").getLast?.getD "")),
   ("inclusive tie",raw.replace "\"entry\" precedes \"flare\"" "\"entry\" is no later than \"flare\""),
   ("any quay",(other ("quay","quays")).replace "\"flare at\" for \"entry\", \"quay\"" "\"flare at\" for \"entry\", \"different quay\""),
   ("any channel",(other ("channel","channels")).replace "\"white flash at\" for \"entry\", \"quay\", \"channel\""
      "\"white flash at\" for \"entry\", \"quay\", \"different channel\"")]

def main (args : List String) : IO Unit := do
  let dir :: mode := args | throw (IO.userError "supply field directory")
  let rules ← IO.FS.readFile "trials/10/quay.rules"
  let window ← IO.FS.readFile "trials/10/quay.window"
  for (name,src) in fixtures rules do
    if !mode.isEmpty && name != "original" then continue
    for i in [1:10] do
      let f ← IO.FS.readFile s!"{dir}/{i}.fields"
      let doc ← get (Law.Framework.pack src f window)
      let reports ← get (doc.run 9 9)
      for r in reports do
        let some hits := r.results | throw (IO.userError "gap in a closed watch")
        let values := fun label => ((hits.filter (·.label == label)).flatMap (·.conclusion.args)).eraseDups.mergeSort
        let digits := r.evidence.selected.map fun (k,vs) =>
          let xs := ((doc.source.evidence.fields.find? (·.name == k)).map Law.Fields.Field.people).getD []
          toString (xs.idxOf (vs.headD "") + 1)
        IO.println (String.intercalate "|" [name,toString i,String.join digits,String.join (values "Lead"),
          String.join (values "Silence"),String.join (values "Earn")])
