import Law.Across

/-! A directed action has a subject, optional target, subject matter and
    optional event time. Its status is part of its identity. -/
namespace Law.Book
open Law.Rel Law.Draft

inductive Status where
  | intends | may | must | forbidden | did
  deriving Repr, DecidableEq

def Status.word : Status → String
  | .intends => "intends to"
  | .may => "may"
  | .must => "must"
  | .forbidden => "must not"
  | .did => "did"

structure Action where
  status : Status
  actor : String
  verb : String
  target : Option String
  matter : String
  time : Option String
  deriving Repr, DecidableEq

namespace Action

def statuses := [Status.intends,.may,.must,.forbidden,.did]

def phrase (a : Action) (op : String) :=
  quote a.actor ++ " " ++ op ++ " " ++ quote a.verb ++
  (a.target.map (fun x => " towards " ++ quote x)).getD "" ++
  " concerning " ++ quote a.matter ++
  (a.time.map (fun x => " at " ++ quote x)).getD ""

def text (a : Action) := a.phrase a.status.word

/-- The relation interpreter uses the same positional convention for every
    status. Mark both optional slots so that equal arity cannot conflate them. -/
def atom (a : Action) : Atom :=
  ⟨"[" ++ a.status.word ++ (if a.target.isSome then " →" else "") ++
    (if a.time.isSome then " @" else "") ++ "] " ++ a.verb,
   [a.actor] ++ a.target.toList ++ [a.matter] ++ a.time.toList⟩

def parse? (s : String) : Option Action := do
  let "" :: who :: op :: verb :: more := s.splitOn "\"" | none
  let status ← statuses.find? (fun x => op == " " ++ x.word ++ " ")
  let (target,tail) := match more with
    | " towards " :: x :: xs => (some x,xs)
    | xs => (none,xs)
  let " concerning " :: matter :: rest := tail | none
  let time ← match rest with
    | [""] => some none
    | [" at ",t,""] => some (some t)
    | _ => none
  let a : Action := ⟨status,who,verb,target,matter,time⟩
  guard ((verb :: a.atom.args).all validName && a.text == s)
  return a

/-- Plain predicate names cannot acquire action semantics when a helper
    supplies the missing argument slots. Reserve precisely the four headers. -/
def reserved (name : String) := statuses.any fun s =>
  ["", " →", " @", " → @"].any fun slots => name.startsWith ("[" ++ s.word ++ slots ++ "] ")

def ofAtom? (sig : Atom) : Option Action := do
  let who :: rest := sig.args | none
  let status ← statuses.find? fun x => sig.name.startsWith ("[" ++ x.word ++ "] ") ||
    sig.name.startsWith ("[" ++ x.word ++ " →") || sig.name.startsWith ("[" ++ x.word ++ " @")
  let op :: verb := sig.name.splitOn "] " | none
  let (target,tail) := if op.contains "→" then (rest.head?,rest.drop 1) else (none,rest)
  let matter :: extra := tail | none
  let a : Action := ⟨status,who,String.intercalate "] " verb,target,matter,extra.head?⟩
  guard (validName a.verb && a.atom == sig)
  return a

end Action

def signatureText (sig : Atom) := ((Action.ofAtom? sig).map Action.text).getD sig.text

def signature? (s : String) : Option Atom := do
  if let some a := Action.parse? s then return a.atom
  let a ← atom? s
  guard (!Action.reserved a.name)
  return a

end Law.Book
