import Law.Text

/-! The focused calculation is checked against full evaluation of an
    equality for each possible result, including negative values. -/
namespace Tests.Quantity
open Law

private def require (ok : Bool) (message : String) : IO Unit :=
  unless ok do throw (IO.userError message)

private def value (b : Book) (term : String) (o : Options := {}) :=
  Text.measure term >>= fun q => b.value q o

private def compare (b : Book) (term : String) : IO Unit := do
  let q ← IO.ofExcept (Text.measure term)
  let literal := fun (n : Nat) => Quantity.scalar (.value (toString n))
  -- For this book every result lies between -3 and 3. The book itself
  -- contains no representation of negative amounts.
  let checks := (List.range 7).map fun n =>
    let label := "expected" ++ toString n
    let body := Formula.compare .eq (.add q (literal 3)) (literal n)
    Relation.mk label [] [⟨label,[],body⟩] none
  let m ← IO.ofExcept {b with relations := b.relations ++ checks}.build
  for o in [({} : Options),{vary := ["Fee"]},{repeal := ["Fee"]}] do
    let amounts ← IO.ofExcept (b.value q o)
    let ports := checks.map fun r => Wire.cell ⟨r.name,[]⟩
    let (ps,rows) ← IO.ofExcept (m.enumerate ports (fun on state => (on, ports.map state.read)) o)
    let mut reached := []
    for (on,hits) in rows do
      let w := Decision.overlay ps on.contains o.base
      let wanted := hits.zipIdx.filterMap fun (hit,i) => if hit then some ((i:Int) - 3) else none
      let actual := amounts.filterMap fun (n,d) => if d.eval w then some n else none
      require (wanted.length == 1 && wanted == actual) s!"quantity disagreed for {term} at {on}"
      reached := actual ++ reached
    require (amounts.map Prod.fst == reached.eraseDups.mergeSort) s!"spurious amount for {term}"

def check : IO Unit := do
  let source := "type N = 1, 2
input selected(n:N) open
assume count n:N (selected(n)) = 1
define due(n:N)
under Fee if selected(n)
define known(n:N)
under Proof if across every record (due(n))"
  let small ← IO.ofExcept (Text.read source)
  let wide ← IO.ofExcept (Text.read (source ++ "
type People = a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q
input signed(People) open
define complete()
under Everyone if across some record (every p:People (signed(p)))"))
  for term in ["1", "count n:N (selected(n))", "0 - sum n:N (due(n))",
      "count n:N (applies \"Fee\" due(n))", "sum n:N (known(n))",
      "count n:N (across some (selected(n)) (across every record (due(n))))"] do
    compare small term
    for o in [({} : Options),{vary := ["Fee"]},{repeal := ["Fee"]}] do
      let narrow ← IO.ofExcept (value small term o)
      require ((value wide term o).toOption == some narrow) s!"unrelated scope expanded for {term}"
  let .error e := value wide "count n:N (complete())" | throw (IO.userError "missed wide dependency")
  -- Admission also reads both selected amounts.
  require (e.contains "across needs 19") e
  for invalid in ["define bad()\nunder Loop if not bad()", "define bad()\nunder Unknown if unknown()",
      "input missing()\ndefine bad()\nunder Missing if missing()", "assume not some n:N (selected(n))"] do
    let b ← IO.ofExcept (Text.read (source ++ "\n" ++ invalid))
    require ((value b "1").toOption.isNone) s!"skipped book validation for {invalid}"
  IO.println "quantities · focused roots, full equality checks, scopes, amendments and validation"

end Tests.Quantity
