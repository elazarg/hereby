import Law.Book
import Lean.Data.Json

/-! A portable instance of the linked program. Each read refers to the
    latest *preceding* write. This includes the rounds of a recursive
    component and all private registers used by queries over alternatives.
    No syntax, scheduling or interpretation of law is needed by a client. -/
namespace Law.Explore
open Lean (Json toJson)

private def comparison : Comparison → String
  | .lt => "<" | .le => "<=" | .eq => "=" | .ge => ">=" | .gt => ">"

-- Booleans are constants, natural numbers are register addresses. Signed
-- arithmetic travels as decimal strings so a JS reader never rounds it.
private def encode (read : X → Json) : Expr X → Json
  | .lit b => toJson b
  | .var x => read x
  | .neg q => Json.arr #[toJson "!", encode read q]
  | .group op _ f =>
    let tag := match op with
      | .all => #[toJson "&"]
      | .any => #[toJson "|"]
      | .linear c t w => #[toJson (comparison c), toJson (toString t), toJson (w.map toString)]
    Json.arr (tag ++ Array.ofFn fun i => encode read (f i))

private def parameter (uses : Std.HashMap Parameter (Array String)) : Parameter → Json
  | .fixed a v => Json.mkObj [("kind",toJson "fixed"), ("name",toJson a.name),
      ("args",toJson a.args), ("initial",toJson v)]
  | .provision l => Json.mkObj [("kind",toJson "provision"), ("name",toJson l), ("initial",toJson true)]
  | .finding n => Json.mkObj [("kind",toJson "finding"), ("name",toJson n),
      ("uses",toJson (uses.getD (.finding n) #[]))]
  | .pending a => Json.mkObj [("kind",toJson "pending"), ("name",toJson a.text)]
  | .provider k a => Json.mkObj [("kind",toJson "provider"), ("name",toJson a.text), ("key",toJson k.text)]

-- A presentation hint only. The circuit independently checks *all*
-- assumptions, including constraints between several such fields.
private def singleChoice (b : Book) (i : Input) : Bool :=
  b.assumptions.any fun q => match q with
    | .compare .eq (.count x t (.call ⟨name,[.role y]⟩)) (.scalar (.value "1")) =>
      name == i.name && x == y && i.sorts == [t]
    | _ => false

private def program (b : Book) (m : Model) (warning : Option String) : Except String Json := do
  let mut uses : Std.HashMap Parameter (Array String) := ∅
  for (a,e) in b.evidence do
    for p in e.vars.eraseDups do
      let use := match e with
        | .neg (.var _) => "not " ++ a.text
        | _ => a.text
      uses := uses.alter p fun xs => some ((xs.getD #[]).push use)
  let mut ids : Std.HashMap Wire Nat := ∅
  let mut params := #[]
  let roots := m.admissible.vars.map Wire.param ++ m.circuit.flatMap (·.value.vars)
  for k in roots do
    if let .param p := k then
      unless ids.contains k do
        ids := ids.insert k params.size
        params := params.push (parameter uses p)
  let allowed := encode (fun p => toJson (ids[Wire.param p]?)) m.admissible
  let mut code := #[]
  for step in m.circuit do
    let value := encode (fun k => (ids[k]?.map toJson).getD (toJson false)) step.value
    ids := ids.insert step.target (params.size + code.size)
    code := code.push value
  let mut grounds : Std.HashMap Atom (Array Json) := ∅
  for g in m.grounds do
    let some port := ids[Wire.ground g]? | throw s!"missing application of {g.label} to {g.head}"
    let hit := Json.mkObj [("port",toJson port), ("label",toJson g.label),
                           ("witnesses",toJson g.witnesses)]
    grounds := grounds.alter g.head fun xs => some ((xs.getD #[]).push hit)
  let mut rows : Std.HashMap String (Array Json) := ∅
  for a in m.outputs do
    let some port := ids[Wire.cell a]? | throw s!"missing output {a}"
    let row := Json.mkObj [("args",toJson a.args), ("port",toJson port),
                           ("grounds",Json.arr (grounds.getD a #[]))]
    rows := rows.alter a.name fun xs => some ((xs.getD #[]).push row)
  let relations := b.relations.map fun r =>
    Json.mkObj [("name",toJson r.name),("roles",toJson r.roles),("rows",Json.arr (rows.getD r.name #[]))]
  let mut fields := #[]
  for i in b.inputs do
    if singleChoice b i then
      let cells ← b.inputRows i
      let choices := cells.filterMap fun a => ids[Wire.param (.fixed a true)]? <|> ids[Wire.param (.fixed a false)]?
      if !choices.isEmpty && choices.length == cells.length then
        fields := fields.push choices
  return Json.mkObj [("fields",toJson fields), ("version",toJson 1), ("params",Json.arr params), ("code",Json.arr code),
    ("allowed",allowed), ("relations",toJson relations), ("warning",toJson warning)]

/-- Specialization may be essential for stratification. In that case retain
    the original program, explicitly reporting why facts cannot be edited. -/
def ofBook (b : Book) : Except String Json := do
  let (m,warning) ← b.editableModel
  program b m warning

end Law.Explore
