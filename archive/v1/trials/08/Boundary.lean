import Law.Endpoints
import Law.Probes
open Law.Certification Law.Endpoints Law.Probes

def require (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def accept (who kind : String) (x : Point) : Bool :=
  let receive := match who with
    | "Tal" => x.tal
    | "Noa" => x.noa
    | "Both" => x.tal && x.noa
    | _ => x.tal || x.noa
  let p := x.timing
  receive && match kind with
    | "strict all" => p.allLater
    | "inclusive all" => p.allAtLeast
    | "strict some" => p.someLater
    | "inclusive some" => p.someAtLeast
    | "intersection" => p.allAtLeast && p.someLater
    | _ => p.allAtLeast || p.someLater

def clauses (who : String) := match who with
  | "Either" => [["Tal"],["Noa"]]
  | "Both" => [["Tal","Noa"]]
  | name => [[name]]

def trial (who kind : String) : IO Unit := do
  let f := accept who kind
  let qs := boundary points le f
  require (checkMono f && covers points le f qs) "not certified"
  let observed := points.map f
  let indexes := qs.map points.idxOf
  for q in qs do
    require (checkMono (flip f q)) "missing neighboring interpretation"
  if !["intersection","union"].contains kind then
    let m : Draft := ⟨who,kind.startsWith "strict",kind.endsWith "all"⟩
    let .ok d := Law.Earliest.load (spec m (clauses who)).render | throw (IO.userError "load")
    for (t,n) in people do
      for times in samples do
        let scenario := Example.mk t n times
        let .ok r := Law.Rel.readRecord scenario.record | throw (IO.userError "scenario")
        let .ok [row] := Law.Earliest.evaluate d r | throw (IO.userError "execution")
        require (f ⟨t,n,profile 3 times⟩ == Law.Rel.anyFor succeeds.name row) "program"
    require (qs.length == (if ["Tal","Noa"].contains who then 3 else 4)) "count"
  IO.println (who ++ " " ++ kind ++ "\t" ++ vector observed ++ "\t" ++ toString indexes)

def main : IO Unit := do
  let openers := ["Tal","Noa","Either","Both"]
  let times := ["strict all","inclusive all","strict some","inclusive some","intersection","union"]
  require (points.eraseDups.length == 24) "points"
  let funcs := times.map (fun k => accept "Tal" k)
  for f in funcs do
    for g in funcs do
      for op in [(fun a b : Bool => a && b),(fun a b : Bool => a || b)] do
        require (funcs.any fun h => points.all fun p => h p == op (f p) (g p)) "closure"
  let old := examples.map fun e => Point.mk e.tal e.noa (profile 3 e.times)
  for (simple,compound,witness) in [("strict all","intersection",[3,4]),("inclusive some","union",[2,3])] do
    let a := accept "Tal" simple
    let b := accept "Tal" compound
    let x := Point.mk true false (profile 3 witness)
    require (old.all (fun p => a p == b p) && a x != b x) "omitted example"
  for who in openers do
    for kind in times do trial who kind

#print axioms Law.Certification.necessary
#print axioms Law.Endpoints.certify
