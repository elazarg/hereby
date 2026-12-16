import Law.Indexed.Footprint

/-! The join sees positive rows. The raw lookup also distinguishes
    explicit negative findings from cells on which no one has reported. -/
namespace Law.Indexed
open Law.Rel

/-- Positive rows for joins. Presence alone does not license a negative
    read. The store checks the footprint of each call before pruning. -/
abbrev Tables := Std.HashMap String (Std.HashSet Names)

def domain (p : Program) (f : Frame) (x : String) : Option Names := do
  f.domains.lookup (← p.roles.lookup x)

/-- Keep both signs for open relations. The positive rows alone drive
    joins. Derived relations and closed inputs have total membership. -/
structure Store where
  tables : Tables := {}
  explicit : Std.HashMap String (Std.HashSet Names) := {}

def Store.add (s : Store) (name : String) (rows : List Names)
    (supplied : Option (Std.HashSet Names) := none) : Store :=
  let explicit := match supplied with
    | none => s.explicit.erase name
    | some cells => s.explicit.insert name cells
  ⟨s.tables.insert name (Std.HashSet.ofList rows),explicit⟩

def Store.lookup (s : Store) : Lookup := fun a => do
  let some rows := s.tables[a.name]? | throw ("unknown table " ++ a.name)
  if let some cells := s.explicit[a.name]? then
    unless cells.contains a.args do throw s!"no finding for {a.text}"
  return rows.contains a.args

/-- Validate each call before positive joins prune the search. A view
    can make additional reads outside the call's repeated positions. -/
def Store.covers (s : Store) (p : Program) (f : Frame) (a : Atom) : Bool :=
  let signed := match s.explicit[a.name]? with
    | none => true
    | some cells => (Footprint.columns (domain p f) a).any fun cs => Footprint.covers cs a cells
  signed && (s.tables[a.name]?).any fun rows =>
    (p.views.find? (·.relation == a.name)).isNone ||
      rows.all fun row => !Bindings.fits a.args row ||
        (viewed p f s.lookup ⟨a.name,row⟩).toOption.isSome

private theorem Store.known {s : Store} {a : Atom} {rows : Std.HashSet Names}
    (present : s.tables[a.name]? = some rows)
    (known : ∀ cells, s.explicit[a.name]? = some cells → a.args ∈ cells) :
    s.lookup a = .ok (rows.contains a.args) := by
  unfold lookup
  cases h : s.explicit[a.name]? with
  | none => simp [present,pure,Except.pure]
  | some cells =>
    have hit := Std.HashSet.contains_iff_mem.mpr (known cells h)
    simp [present,hit,pure,Except.pure]

/-- Every typed grounding of a covered call can be evaluated. In
    particular a view can discard a positive tuple but cannot create
    one. This licenses using raw positive sets to prune assignments. -/
theorem Store.covers_viewed {s : Store} {p : Program} {f : Frame} {a : Atom}
    {cs : Order.Columns} {env : Env} {row : Names}
    (ok : Footprint.columns (domain p f) a = some cs)
    (nd : Order.Distinct cs)
    (typed : ∀ cells, s.explicit[a.name]? = some cells →
      ∀ r ∈ cells, Footprint.Typed cs a r)
    (covered : s.covers p f a)
    (hit : ground env a = .ok {a with args := row}) (valid : Footprint.Typed cs a row) :
    ∃ rows b, s.tables[a.name]? = some rows ∧
      viewed p f s.lookup {a with args := row} = .ok b ∧ (b → row ∈ rows) := by
  obtain ⟨signed,views⟩ := (Bool.and_eq_true ..).mp covered
  obtain ⟨rows,present,check⟩ := (Option.any_eq_true ..).mp views
  have raw : s.lookup {a with args := row} = .ok (rows.contains row) := by
    apply Store.known (a := {a with args := row}) present
    intro cells he
    change s.explicit[a.name]? = some cells at he
    simp only [he,ok,Option.any_some] at signed
    exact Footprint.covers_read ok nd (typed cells he) signed hit valid
  cases hr : rows.contains row with
  | false =>
    refine ⟨rows,false,present,?_,by simp⟩
    rw [hr] at raw
    simp [viewed,raw,Bind.bind,Except.bind,pure,Except.pure]
  | true =>
    have mem := Std.HashSet.contains_iff_mem.mp hr
    rcases (Bool.or_eq_true ..).mp check with absent|tested
    · refine ⟨rows,true,present,?_,fun _ => mem⟩
      rw [hr] at raw
      have noview := Option.isNone_iff_eq_none.mp absent
      simp [viewed,raw,noview,Bind.bind,Except.bind,pure,Except.pure]
    · have yes := Std.HashSet.all_eq_true_iff_forall_mem.mp tested row mem
      have fits := (Bindings.fits_iff_ground ..).mpr ⟨env,hit⟩
      simp only [fits,Bool.not_true,Bool.false_or] at yes
      cases h : viewed p f s.lookup {a with args := row} with
      | error e => simp [h,Except.toOption] at yes
      | ok b => exact ⟨rows,b,present,rfl,fun _ => mem⟩

end Law.Indexed
