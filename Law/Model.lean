import Law.Program

/-! A stratum is a simultaneous definition. A ground application is a
    first-class output, even when another application gives the same tuple. -/
namespace Law

structure Atom where
  name : String
  args : List String := []
  deriving Repr, DecidableEq, Hashable

/-- An atom printed in a report can be asked again. A leading backslash
    in a name would otherwise be consumed as a lexical escape. -/
def Atom.text (a : Atom) :=
  let word := fun (s : String) => if s.startsWith "\\" then "\\" ++ s else s
  word a.name ++ "(" ++ String.intercalate ", " (a.args.map word) ++ ")"
instance : ToString Atom := ⟨Atom.text⟩

abbrev Binding := List (String × String)

structure Ground where
  label : String
  head : Atom
  witnesses : Binding := []
  deriving Repr, DecidableEq, Hashable

/-- Identity is global within a book. A coverage key may guard several
    distinct answers, so its name alone cannot identify a missing answer. -/
inductive Parameter where
  | finding (name : String)
  | pending (cell : Atom)
  /-- A settled input left adjustable by a client, shared across all alternatives. -/
  | fixed (cell : Atom) (initial : Bool)
  | provision (label : String)
  | provider (key subject : Atom)
  deriving Repr, DecidableEq, Hashable

def Parameter.isFinding : Parameter → Bool
  | .finding _ | .pending _ => true
  | _ => false

instance : ToString Parameter where
  toString
    | .finding n => "?" ++ n
    | .pending a => s!"awaiting {a}"
    | .fixed a _ => s!"fixed {a}"
    | .provision l => "§" ++ l
    | .provider k a => s!"{a} awaiting {k}"

inductive Wire where
  | cell (a : Atom)
  | ground (g : Ground)
  | param (p : Parameter)
  | copy (scope : Nat) (on : List Parameter) (source : Wire)
  deriving Repr, DecidableEq, Hashable

structure Rule where
  origin : Ground
  body : Expr Atom

structure Definition where
  head : Atom
  rules : List Rule
  coverage : Option Atom := none

abbrev Circuit := Program Wire

namespace Definition

def application (d : Definition) (r : Rule) : Assignment Wire :=
  let guard := d.coverage.toList.map fun k => Expr.var (Wire.cell k)
  let body := r.body.subst fun k => .var (.cell k)
  let on := Expr.var (Wire.param (.provision r.origin.label))
  ⟨.ground r.origin, .all (on :: body :: guard)⟩

def applications (d : Definition) := d.rules.map d.application

def publish (d : Definition) : Assignment Wire :=
  let hits := d.rules.map fun r => Expr.var (Wire.ground r.origin)
  let unknown := d.coverage.toList.map fun key =>
    Expr.all [.neg (.var (.cell key)),.var (.param (.provider key d.head))]
  ⟨.cell d.head, .any (hits ++ unknown)⟩

end Definition

/-- In a positive component each round that changes the extension gains
    a tuple. A final read records every supported application, including
    alternative grounds that first become available at convergence. -/
def stratum (ds : List Definition) (recursive : Bool) : Circuit :=
  let apps := ds.flatMap Definition.applications
  let step := apps ++ ds.map Definition.publish
  if recursive then
    let empty := ds.map fun d => Assignment.mk (Wire.cell d.head) (.lit false)
    empty ++ (List.replicate ds.length step).flatten ++ apps
  else step

structure Model where
  circuit : Circuit
  outputs : List Atom
  grounds : List Ground
  admissible : Expr Parameter := .lit true
  /-- A focused build retains the names of provisions outside the slice so
      irrelevant interventions remain valid without exporting fake grounds. -/
  provisions : List String := []

namespace Model

def input : Wire → Expr Parameter
  | .param p => .var p
  | _ => .lit false

def run (m : Model) (w : Parameter → Bool) : State Wire Bool :=
  Program.run m.circuit (fun k => (input k).eval w)

def compile (m : Model) : State Wire (Expr Parameter) :=
  Program.compile m.circuit input

theorem correct (m : Model) (w : Parameter → Bool) (port : Wire) :
    (m.compile port).eval w = m.run w port := by
  unfold compile run
  rw [Program.compile_correct, Program.run_correct]

/-- This includes each witness binding, even for already supported heads. -/
theorem grounds_correct (m : Model) (w : Parameter → Bool) :
    m.grounds.filter (fun g => (m.compile (.ground g)).eval w) =
      m.grounds.filter (fun g => m.run w (.ground g)) := by
  simp [correct]

end Model
end Law
