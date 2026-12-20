import Law.Readings
import Law.Serialization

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

/-- Every instruction consumes at least one character plus its separator.
    Each published application repeats the full label and bindings. This
    lower bound can reject large fan-out before building the JSON object. -/
def checkSize (m : Model) (bound : Nat := Serialization.defaultBytes) : Evaluation Unit := do
  let mut used := 2*m.circuit.length
  Serialization.check bound used
  for g in m.grounds do
    used := used + g.label.utf8ByteSize
    for (name,value) in g.witnesses do
      used := used + name.utf8ByteSize + value.utf8ByteSize
    Serialization.check bound used

/-- Serialize exactly the evaluated program. Snapshots retain settled
    inputs, while the interactive editor can also offer adjustable ones. -/
private def encodeModel (b : Book) (m : Model) (warning : Option String) : Except String Json := do
  let mut uses : Std.HashMap Parameter (Array String) := ∅
  for (a,e) in b.evidence do
    for p in e.vars.eraseDups do
      let use := match e with
        | .neg (.var _) => "not " ++ a.text
        | _ => a.text
      uses := uses.alter p fun xs => some ((xs.getD #[]).push use)
  let mut ids : Std.HashMap Wire Nat := ∅
  let mut params := #[]
  -- Visit variables a step at a time. Flattening the entire circuit here
  -- would keep a temporary list of every read in every replay alive.
  for p in m.admissible.vars do
    let k := Wire.param p
    unless ids.contains k do
      ids := ids.insert k params.size
      params := params.push (parameter uses p)
  for step in m.circuit do
    for k in step.value.vars do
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
    if Readings.singleChoice b i then
      let cells ← b.inputRows i
      let choices := cells.filterMap fun a => ids[Wire.param (.fixed a true)]? <|> ids[Wire.param (.fixed a false)]?
      if !choices.isEmpty && choices.length == cells.length then
        fields := fields.push choices
  return Json.mkObj [("fields",toJson fields), ("version",toJson 1), ("params",Json.arr params), ("code",Json.arr code),
    ("allowed",allowed), ("relations",toJson relations), ("warning",toJson warning)]

def ofModelChecked (b : Book) (m : Model) (warning : Option String := none) : Evaluation Json := do
  checkSize m
  Evaluation.validate .output (encodeModel b m warning)

def ofModel (b : Book) (m : Model) (warning : Option String := none) :=
  Evaluation.text (ofModelChecked b m warning)

/-- Specialization may be essential for stratification. In that case retain
    the original program, explicitly reporting why facts cannot be edited. -/
def ofBook (b : Book) : Except String Json := do
  let (m,warning) ← b.editableModel
  ofModel b m warning

end Law.Explore
