import Std

/-! A diagnostic explains a failure. It never decides which failure occurred.
    Keep the reason, stage and relevant sizes when adding context. -/
namespace Law

inductive Phase where
  | arguments | load | validation | grounding | admission | linking
  | scope | query | comparison | replay | contract | search | diagram | output
  deriving Repr, DecidableEq

def Phase.name : Phase → String
  | .arguments => "arguments" | .load => "load" | .validation => "validation"
  | .grounding => "grounding" | .admission => "admission" | .linking => "linking"
  | .scope => "across" | .query => "query" | .comparison => "comparison"
  | .replay => "replay" | .contract => "contract" | .search => "search"
  | .diagram => "diagram" | .output => "output"

inductive Reason where
  | invalid (message : String)
  | inconsistent
  | limit (resource : String) (requested bound : Nat)
  | timeout (seconds : Nat)
  | incomplete (message : String)
  | rejected (message : String)
  deriving Repr, DecidableEq

def Reason.name : Reason → String
  | .invalid _ => "invalid" | .inconsistent => "inconsistent"
  | .limit .. => "limit" | .timeout _ => "timeout"
  | .incomplete _ => "incomplete" | .rejected _ => "rejected"

structure Failure where
  stage : Phase
  reason : Reason
  context : List String := []
  deriving Repr, DecidableEq

abbrev Evaluation := Except Failure
abbrev Execution := EIO Failure

namespace Failure

def invalid (stage : Phase) (message : String) : Failure := ⟨stage,.invalid message,[]⟩
def limit (stage : Phase) (resource : String) (requested bound : Nat) : Failure :=
  ⟨stage,.limit resource requested bound,[]⟩
def inconsistent : Failure := ⟨.admission,.inconsistent,[]⟩
def rejected (stage : Phase) (message : String) : Failure := ⟨stage,.rejected message,[]⟩
def incomplete (stage : Phase) (message : String) : Failure := ⟨stage,.incomplete message,[]⟩

def under (subject : String) (e : Failure) : Failure := {e with context := subject :: e.context}

def render (e : Failure) : String :=
  let detail := match e.reason with
    | .invalid msg | .rejected msg | .incomplete msg => msg
    | .inconsistent => "no admissible world"
    | .timeout seconds => s!"solver timed out after {seconds} s"
    | .limit resource n bound =>
      if resource == "parameters" then
        let query := e.stage == .query || e.stage == .admission
        let label := if query then "query" else e.stage.name
        let unit := if query then "Boolean parameters" else resource
        s!"{label} needs {n} {unit}, enumeration limit is {bound}"
      else if e.stage == .output && resource == "UTF-8 bytes" then
        s!"output needs at least {n} {resource}, limit is {bound}"
      else s!"{e.stage.name} needs {n} {resource}, limit is {bound}"
  String.intercalate " — " (e.context ++ [detail])

instance : ToString Failure := ⟨render⟩

end Failure

/-- Parsing and validation are still allowed to give a textual explanation.
    The caller supplies the known stage, independently of that text. -/
def Evaluation.validate (stage : Phase) (x : Except String α) : Evaluation α :=
  x.mapError (Failure.invalid stage)

def Evaluation.text (x : Evaluation α) : Except String α := x.mapError Failure.render

theorem Evaluation.text_ok {x : Evaluation α} {v : α} :
    Evaluation.text x = .ok v ↔ x = .ok v := by
  cases x <;> simp [Evaluation.text, Except.mapError]

def Execution.load (stage : Phase) (x : IO α) : Execution α :=
  x.toEIO fun e => Failure.invalid stage e.toString

def Execution.text (x : Execution α) : IO α :=
  x.toIO (IO.userError ∘ Failure.render)

end Law
