import Lean.Data.Json

/-! Version-neutral interchange for the differential test only. All lists
    of bindings are pairs of role names and values or domain names. -/
namespace Exchange
open Lean

abbrev Pairs := List (String × String)
abbrev Cell := String × List String
abbrev Hit := String × Cell × Pairs

inductive Test where
  | ask (sign : Bool) (a : Cell)
  | count (op : String) (n : Nat) (k : String) (a : Cell)
  | total (op : String) (cases : List (Pairs × Nat)) (w k : String) (a : Cell)
  deriving ToJson, FromJson

structure Clause where
  label : String
  head : Cell
  roles : List String
  tests : List Test
  deriving ToJson, FromJson

structure Row where
  facts : List Cell
  expected : List Hit
  deriving ToJson, FromJson

structure Example where
  file : String
  domains : List Cell
  roles : Pairs
  inputs : List Cell
  outputs : List Cell
  rules : List Clause
  rows : List Row
  deriving ToJson, FromJson

end Exchange

namespace Exchange
open Lean

inductive Probe where
  | market (d s effective retainD retainS : Bool)
  | mandate (day : String) (restored : Bool) (grounds : List String) (missing : List Cell)
  | filing (decision arrival deadline : String) (budget : Nat) (wins : Bool)
      (cases : List (String × List String × List (List String)))
  deriving ToJson, FromJson

end Exchange
