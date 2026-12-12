import Authority

namespace KnotMesh.A03B

open KnotMesh.A03

-- Birth positions are admission IDs. Old identities/lineage are retained.
structure State where
  next : Nat
  active : Nat → Prop
  identity : Nat → Nat
  lineage : Nat → List Nat
  rights : Nat → Capability → Prop

structure WF (s : State) : Prop where
  bound : ∀ x, s.active x → x < s.next
  older : ∀ x, x < s.next → ∀ y, y ∈ s.lineage x → y < x
  unique : ∀ x y, s.active x → s.active y →
    s.identity x = s.identity y → x = y

def Effective (s : State) (x : Nat) (r : Capability) : Prop :=
  s.active x ∧ s.rights x r

structure CanAdmit (s : State) (p a i : Nat) : Prop where
  sponsor : Effective s p .invite
  approver : Effective s a .admit
  freshIdentity : ∀ x, s.active x → s.identity x ≠ i

def appendMember (s : State) (p i : Nat) : State :=
  { next := s.next + 1
    active := fun x => s.active x ∨ x = s.next
    identity := fun x => if x = s.next then i else s.identity x
    lineage := fun x => if x = s.next then p :: s.lineage p else s.lineage x
    rights := fun x r => x ≠ s.next ∧ s.rights x r }

def retire (s : State) (b : Nat) : State :=
  { s with active := fun x => s.active x ∧ x ≠ b }

theorem old_identity (s : State) (p i x : Nat) (h : x < s.next) :
    (appendMember s p i).identity x = s.identity x :=
  ite_eq_right (Nat.ne_of_lt h)

theorem old_lineage (s : State) (p i x : Nat) (h : x < s.next) :
    (appendMember s p i).lineage x = s.lineage x :=
  ite_eq_right (Nat.ne_of_lt h)

theorem new_identity (s : State) (p i : Nat) :
    (appendMember s p i).identity s.next = i :=
  ite_eq_left rfl

theorem new_lineage (s : State) (p i : Nat) :
    (appendMember s p i).lineage s.next = p :: s.lineage p :=
  ite_eq_left rfl

theorem new_no_right (s : State) (p i : Nat) (r : Capability) :
    ¬ Effective (appendMember s p i) s.next r :=
  fun h => h.2.1 rfl

theorem old_active (s : State) (p i x : Nat) (h : x < s.next) :
    (appendMember s p i).active x ↔ s.active x := by
  constructor
  · intro ha
    cases ha with
    | inl prev => exact prev
    | inr eq => exact False.elim (Nat.ne_of_lt h eq)
  · exact Or.inl

theorem old_right (s : State) (p i x : Nat) (r : Capability)
    (h : x < s.next) :
    Effective (appendMember s p i) x r ↔ Effective s x r := by
  constructor
  · intro e
    exact ⟨(old_active s p i x h).mp e.1, e.2.2⟩
  · intro e
    exact ⟨Or.inl e.1, Nat.ne_of_lt h, e.2⟩

theorem append_wf {s : State} {p a i : Nat}
    (w : WF s) (c : CanAdmit s p a i) : WF (appendMember s p i) := by
  constructor
  · intro x hx
    change x < s.next + 1
    cases hx with
    | inl old => exact Nat.lt_trans (w.bound x old) (Nat.lt_succ_self _)
    | inr eq => exact eq.symm ▸ Nat.lt_succ_self s.next
  · intro x hx y hy
    change x < s.next + 1 at hx
    have hp : p < s.next := w.bound p c.sponsor.1
    cases Nat.lt_add_one_iff_lt_or_eq.mp hx with
    | inl lt =>
      rw [old_lineage s p i x lt] at hy
      exact w.older x lt y hy
    | inr eq =>
      subst x
      rw [new_lineage] at hy
      cases hy with
      | head => exact hp
      | tail _ h =>
        have hyp : y < p := w.older p hp y h
        exact Nat.lt_trans hyp hp
  · intro x y hx hy heq
    cases hx with
    | inl ox =>
      cases hy with
      | inl oy =>
        rw [old_identity s p i x (w.bound x ox),
            old_identity s p i y (w.bound y oy)] at heq
        exact w.unique x y ox oy heq
      | inr ey =>
        subst y
        rw [old_identity s p i x (w.bound x ox), new_identity] at heq
        exact False.elim (c.freshIdentity x ox heq)
    | inr ex =>
      subst x
      cases hy with
      | inl oy =>
        rw [new_identity, old_identity s p i y (w.bound y oy)] at heq
        exact False.elim (c.freshIdentity y oy heq.symm)
      | inr ey => exact ey.symm

theorem retire_wf (s : State) (b : Nat) (w : WF s) : WF (retire s b) :=
  ⟨fun x h => w.bound x h.1, w.older,
    fun x y hx hy eq => w.unique x y hx.1 hy.1 eq⟩

theorem retired (s : State) (b : Nat) : ¬ (retire s b).active b :=
  fun h => h.2 rfl

theorem retire_lineage (s : State) (b x : Nat) :
    (retire s b).lineage x = s.lineage x := rfl

theorem no_self_ancestor (s : State) (w : WF s) (x : Nat)
    (hx : x < s.next) : x ∉ s.lineage x :=
  fun h => Nat.lt_irrefl x (w.older x hx x h)

-- Abstract authorization: signatures and consensus not implemented.
structure Approval where
  admission : State → Nat → Nat → Nat → Prop
  removal : State → Nat → Prop

inductive Step (auth : Approval) : State → State → Prop where
  | join {s : State} {p a i : Nat} :
      CanAdmit s p a i → auth.admission s p a i →
      Step auth s (appendMember s p i)
  | remove {s : State} {b : Nat} :
      auth.removal s b → Step auth s (retire s b)

theorem step_wf {auth : Approval} {s u : State}
    (h : Step auth s u) (w : WF s) : WF u := by
  cases h with
  | join c _ => exact append_wf w c
  | remove _ => exact retire_wf _ _ w

theorem step_bound {auth : Approval} {s u : State}
    (h : Step auth s u) : s.next ≤ u.next := by
  cases h with
  | join _ _ => exact Nat.le_succ _
  | remove _ => exact Nat.le_refl _

theorem step_old_inactive {auth : Approval} {s u : State}
    (h : Step auth s u) (x : Nat) (hx : x < s.next)
    (inactive : ¬ s.active x) : ¬ u.active x := by
  cases h with
  | join _ _ => exact fun p => inactive ((old_active _ _ _ x hx).mp p)
  | remove _ => exact fun p => inactive p.1

theorem step_right_back {auth : Approval} {s u : State}
    (h : Step auth s u) (x : Nat) (r : Capability) :
    Effective u x r → Effective s x r := by
  intro e
  cases h with
  | join _ _ =>
    cases e.1 with
    | inl old => exact ⟨old, e.2.2⟩
    | inr eq => exact False.elim (e.2.1 eq)
  | remove _ => exact ⟨e.1.1, e.2⟩

inductive History (auth : Approval) : State → State → Prop where
  | nil (s : State) : History auth s s
  | cons {s u v : State} : Step auth s u → History auth u v → History auth s v

theorem history_wf {auth : Approval} {s u : State}
    (h : History auth s u) (w : WF s) : WF u := by
  induction h with
  | nil => exact w
  | cons st _ ih => exact ih (step_wf st w)

theorem history_old_inactive {auth : Approval} {s u : State}
    (h : History auth s u) (x : Nat) :
    x < s.next → (¬ s.active x) → ¬ u.active x := by
  induction h with
  | nil => exact fun _ inactive => inactive
  | cons st _ ih =>
    intro hx inactive
    exact ih (Nat.lt_of_lt_of_le hx (step_bound st))
      (step_old_inactive st x hx inactive)

theorem history_right_back {auth : Approval} {s u : State}
    (h : History auth s u) (x : Nat) (r : Capability) :
    Effective u x r → Effective s x r := by
  induction h with
  | nil => exact fun e => e
  | cons st _ ih => exact fun e => step_right_back st x r (ih e)

end KnotMesh.A03B

#print axioms KnotMesh.A03B.old_identity
#print axioms KnotMesh.A03B.old_lineage
#print axioms KnotMesh.A03B.new_identity
#print axioms KnotMesh.A03B.new_lineage
#print axioms KnotMesh.A03B.new_no_right
#print axioms KnotMesh.A03B.old_active
#print axioms KnotMesh.A03B.old_right
#print axioms KnotMesh.A03B.append_wf
#print axioms KnotMesh.A03B.retire_wf
#print axioms KnotMesh.A03B.retired
#print axioms KnotMesh.A03B.retire_lineage
#print axioms KnotMesh.A03B.no_self_ancestor
#print axioms KnotMesh.A03B.step_wf
#print axioms KnotMesh.A03B.step_bound
#print axioms KnotMesh.A03B.step_old_inactive
#print axioms KnotMesh.A03B.step_right_back
#print axioms KnotMesh.A03B.history_wf
#print axioms KnotMesh.A03B.history_old_inactive
#print axioms KnotMesh.A03B.history_right_back
