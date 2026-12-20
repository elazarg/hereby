import Law.Failure
import Lean.Data.Json

/-! Limit the UTF-8 payload of one compact JSON value. The caller already
    has a JSON tree. Reject oversized output before building its final
    string and let Lean's printer own the actual wire representation. -/
namespace Law.Serialization

open Lean (Json JsonNumber)

def defaultBytes : Nat := 16 * 1024 * 1024

def check (bound used : Nat) : Evaluation Unit := do
  if used > bound then throw (.limit .output "UTF-8 bytes" used bound)

/-- Lean's JSON printer escapes only ASCII characters. Ask it for the
    additional bytes of each spelling, including the control characters. -/
private def extra : Array Nat := Array.ofFn fun i : Fin 128 =>
  (Json.escape (String.singleton (Char.ofNat i.val))).utf8ByteSize - 1

private def quoted (bound used : Nat) (s : String) : Nat := Id.run do
  let mut total := used + 2 + s.utf8ByteSize
  if total > bound then return total
  for c in s do
    if h : c.toNat < extra.size then
      total := total + extra[c.toNat]
      if total > bound then return total
  return total

private def number (bound used : Nat) (n : JsonNumber) : Nat :=
  -- Each ten binary places imply at least three decimal places. Avoid
  -- converting enormous integers when even this lower bound cannot fit.
  let least := n.mantissa.natAbs.log2 / 10 * 3 + 1 - n.exponent
  if used + least > bound then used + least else used + (toString n).utf8ByteSize

/-- Each frame points to the next child of a container. No sibling list is
    copied, even for a wide array, and deep values use an explicit stack.
    Charge both brackets on the first child, a comma on subsequent ones,
    and a colon per field. Empty containers cost two bytes. -/
private partial def visit (bound used : Nat) (todo : List (Json × Nat)) : Evaluation Unit := do
  check bound used
  let (j,i) :: rest := todo | return
  let descend := fun size child =>
    (child,0) :: (if i+1 < size then (j,i+1) :: rest else rest)
  let punctuation := if i == 0 then 2 else 1
  match j with
  | .null | .bool true => visit bound (used+4) rest
  | .bool false => visit bound (used+5) rest
  | .num n => visit bound (number bound used n) rest
  | .str s => visit bound (quoted bound used s) rest
  | .arr xs =>
    if i == 0 then check bound (used + 2*xs.size + 1)
    if h : i < xs.size then
      visit bound (used + punctuation) (descend xs.size xs[i])
    else visit bound (used+2) rest
  | .obj fields =>
    if i == 0 then check bound (used + 5*fields.size + 1)
    match fields.entryAtIdx? i with
    | some (key,value) =>
      visit bound (quoted bound (used + punctuation + 1) key) (descend fields.size value)
    | none => visit bound (used+2) rest

/-- The bound is inclusive and excludes line endings added by a caller.
    A rejection reports the bytes known to be necessary at the first
    failed check. Successful payloads use the standard compact printer. -/
def render (json : Json) (bound : Nat := defaultBytes) : Evaluation String := do
  visit bound 0 [(json,0)]
  let text := json.compress
  check bound text.utf8ByteSize
  return text

def text (json : Json) : Except String String := Evaluation.text (render json)

def write (json : Json) : IO Unit := do
  IO.println (← IO.ofExcept (text json))

end Law.Serialization
