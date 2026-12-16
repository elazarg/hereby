/-! A finite candidate is represented by the requirements it fails.
    Explanations are inclusion-minimal relative to these fixed rows. -/
namespace Law.Compatibility

variable {α : Type} [DecidableEq α]

def meets (required failed : List α) := required.all (!failed.contains ·)

def possible (rows : List (List α)) (required : List α) := rows.any (meets required)

def irreducible (rows : List (List α)) (core : List α) :=
  !possible rows core && core.all (fun n => possible rows (core.erase n))

/-- No candidate satisfies the whole core. Dropping any one requirement
    admits an actual candidate. Both claims are checked after minimization. -/
theorem irreducible_iff {rows : List (List α)} {core : List α} :
    irreducible rows core = true ↔
    (∀ row ∈ rows, meets core row = false) ∧
    (∀ n ∈ core, ∃ row ∈ rows, meets (core.erase n) row = true) := by
  simp [irreducible, possible, List.all_eq_true, List.any_eq_true]

/-- Every candidate fails a member of the conflict. Each member has a
    witness that fails exactly that one member within the conflict. -/
theorem incompatible {rows : List (List α)} {core : List α}
    (h : irreducible rows core = true) :
    (∀ row ∈ rows, ∃ n ∈ core, n ∈ row) ∧
    (∀ n ∈ core, ∃ row ∈ rows, ∀ m ∈ core, m ∈ row ↔ m = n) := by
  obtain ⟨blocked,dropOne⟩ := irreducible_iff.mp h
  have fails : ∀ row ∈ rows, ∃ n ∈ core, n ∈ row := by
    simpa [meets, List.all_eq_false] using blocked
  refine ⟨fails, ?_⟩
  intro n hn
  obtain ⟨row,hr,meetsRest⟩ := dropOne n hn
  have avoid : ∀ m ∈ core.erase n, m ∉ row := by
    simpa [meets, List.all_eq_true] using meetsRest
  have only : ∀ m ∈ core, m ∈ row → m = n := by
    intro m hm present
    by_cases eq : m = n
    · exact eq
    · exact False.elim (avoid m ((List.mem_erase_of_ne eq).mpr hm) present)
  obtain ⟨k,hk,hk'⟩ := fails row hr
  have hit : n ∈ row := (only k hk hk') ▸ hk'
  exact ⟨row,hr,fun m hm => ⟨only m hm,fun eq => eq.symm ▸ hit⟩⟩

inductive Answer (rows : List (List α)) where
  | witness (present : [] ∈ rows)
  | blocked (core : List α) (verified : irreducible rows core = true)

/-- Greedy deletion gives one explanation. Certificates do not rely on
    trusting the deletion heuristic. -/
def solve (rows : List (List α)) : Except String (Answer rows) := do
  if rows.isEmpty then throw "empty candidate space"
  if h : [] ∈ rows then return .witness h
  let mut core := rows.flatten.eraseDups
  for n in core do
    let smaller := core.erase n
    unless possible rows smaller do core := smaller
  if h : irreducible rows core = true then return .blocked core h
  throw "failed to certify incompatible requirements"

end Law.Compatibility
