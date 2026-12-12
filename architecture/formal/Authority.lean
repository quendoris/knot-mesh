import Policy

namespace KnotMesh.A03

open KnotMesh.A01

inductive Capability where
  | invite | admit | removeBranch | removeGlobal | manage | governance
  deriving DecidableEq

structure State where
  active : AdmissionId → Prop
  held : AdmissionId → Capability → Prop
  online : AdmissionId → Prop
  protectedMember : AdmissionId → Prop
  ancestors : AdmissionId → List AdmissionId
  delegable : AdmissionId → Capability → Prop

def Effective (s : State) (a : AdmissionId) (c : Capability) : Prop :=
  s.active a ∧ s.held a c

def Privileged (c : Capability) : Prop :=
  c = .manage ∨ c = .governance

def policy (s : State) : Snapshot :=
  ⟨s.active, s.protectedMember, (fun a => s.held a .removeBranch),
    (fun a => s.held a .removeGlobal), s.ancestors⟩

structure CanGrant (s : State) (a b : AdmissionId) (c : Capability) : Prop where
  manager : Effective s a .manage
  owns : Effective s a c
  targetActive : s.active b
  distinct : a ≠ b
  delegation : s.delegable a c
  notPrivileged : ¬ Privileged c

def observe (s : State) (p : AdmissionId → Prop) : State :=
  { s with online := p }

def give (s : State) (b : AdmissionId) (r : Capability) : State :=
  { s with held := fun x c => s.held x c ∨ (x = b ∧ c = r) }

def retire (s : State) (b : AdmissionId) : State :=
  { s with active := fun x => s.active x ∧ x ≠ b }

-- Abstract verified authorizations, not a cryptographic implementation.
-- A future refinement must bind the full transaction and predecessor.
structure Approval where
  grant : State → AdmissionId → AdmissionId → Capability → Prop
  remove : State → AdmissionId → AdmissionId → Prop

inductive Step (auth : Approval) : State → State → Prop where
  | presence (s : State) (p : AdmissionId → Prop) :
      Step auth s (observe s p)
  | issue {s : State} {a b : AdmissionId} {c : Capability} :
      CanGrant s a b c → auth.grant s a b c → Step auth s (give s b c)
  | removal {s : State} {a b : AdmissionId} :
      CanRemove (policy s) a b → auth.remove s a b → Step auth s (retire s b)

theorem presence_rights (s : State) (p : AdmissionId → Prop)
    (a : AdmissionId) (c : Capability) :
    Effective (observe s p) a c ↔ Effective s a c :=
  ⟨fun h => h, fun h => h⟩

theorem presence_grant (s : State) (p : AdmissionId → Prop)
    (a b : AdmissionId) (c : Capability) :
    CanGrant (observe s p) a b c ↔ CanGrant s a b c :=
  ⟨fun h => ⟨h.manager, h.owns, h.targetActive, h.distinct, h.delegation, h.notPrivileged⟩,
   fun h => ⟨h.manager, h.owns, h.targetActive, h.distinct, h.delegation, h.notPrivileged⟩⟩

theorem presence_removal (s : State) (p : AdmissionId → Prop)
    (a b : AdmissionId) :
    CanRemove (policy (observe s p)) a b ↔ CanRemove (policy s) a b :=
  ⟨fun h => h, fun h => h⟩

theorem no_self_grant (s : State) (a : AdmissionId) (c : Capability) :
    ¬ CanGrant s a a c :=
  fun h => h.distinct rfl

theorem no_manager_grant (s : State) (a b : AdmissionId) (c : Capability)
    (h : ¬ Effective s a .manage) : ¬ CanGrant s a b c :=
  fun g => h g.manager

theorem no_grant_unowned (s : State) (a b : AdmissionId) (c : Capability)
    (h : ¬ Effective s a c) : ¬ CanGrant s a b c :=
  fun g => h g.owns

theorem no_privileged_grant (s : State) (a b : AdmissionId) (c : Capability)
    (h : Privileged c) : ¬ CanGrant s a b c :=
  fun g => g.notPrivileged h

theorem exact_grant_delta (s : State) (b x : AdmissionId) (r c : Capability)
    (h : Effective (give s b r) x c) :
    Effective s x c ∨ (x = b ∧ c = r) := by
  cases h.2 with
  | inl old => exact Or.inl ⟨h.1, old⟩
  | inr added => exact Or.inr added

theorem grant_privilege_back {s : State} {a b : AdmissionId} {r : Capability}
    (permit : CanGrant s a b r) (x : AdmissionId) (c : Capability)
    (hp : Privileged c) (h : Effective (give s b r) x c) :
    Effective s x c := by
  cases exact_grant_delta s b x r c h with
  | inl old => exact old
  | inr added => exact False.elim (permit.notPrivileged (added.2 ▸ hp))

theorem retired_no_right (s : State) (b : AdmissionId) (c : Capability) :
    ¬ Effective (retire s b) b c :=
  fun h => h.1.2 rfl

theorem step_privilege_back {auth : Approval} {s u : State}
    (hs : Step auth s u) (x : AdmissionId) (c : Capability)
    (hp : Privileged c) : Effective u x c → Effective s x c := by
  intro h
  cases hs with
  | presence => exact h
  | issue permit _ => exact grant_privilege_back permit x c hp h
  | removal _ _ => exact ⟨h.1.1, h.2⟩

theorem step_no_manager_no_gain {auth : Approval} {s u : State}
    (hs : Step auth s u) (hm : ∀ a, ¬ Effective s a .manage)
    (x : AdmissionId) (c : Capability) :
    Effective u x c → Effective s x c := by
  intro h
  cases hs with
  | presence => exact h
  | issue permit _ => exact False.elim (hm _ permit.manager)
  | removal _ _ => exact ⟨h.1.1, h.2⟩

theorem step_no_approval_no_gain {auth : Approval} {s u : State}
    (hs : Step auth s u) (hn : ∀ a b c, ¬ auth.grant s a b c)
    (x : AdmissionId) (c : Capability) :
    Effective u x c → Effective s x c := by
  intro h
  cases hs with
  | presence => exact h
  | issue _ signed => exact False.elim (hn _ _ _ signed)
  | removal _ _ => exact ⟨h.1.1, h.2⟩

inductive History (auth : Approval) : State → State → Prop where
  | nil (s : State) : History auth s s
  | cons {s u v : State} : Step auth s u → History auth u v → History auth s v

theorem history_privilege_back {auth : Approval} {s u : State}
    (hs : History auth s u) (x : AdmissionId) (c : Capability)
    (hp : Privileged c) : Effective u x c → Effective s x c := by
  induction hs with
  | nil => exact fun h => h
  | cons step _ ih =>
    exact fun h => step_privilege_back step x c hp (ih h)

theorem history_no_manager_no_gain {auth : Approval} {s u : State}
    (hs : History auth s u) :
    (∀ a, ¬ Effective s a .manage) →
    ∀ x c, Effective u x c → Effective s x c := by
  induction hs with
  | nil => exact fun _ _ _ h => h
  | cons step _ ih =>
    intro hm x c h
    have mid : ∀ a, ¬ Effective _ a .manage :=
      fun a ha => hm a (step_no_manager_no_gain step hm a .manage ha)
    exact step_no_manager_no_gain step hm x c (ih mid x c h)

theorem history_no_new_manager {auth : Approval} {s u : State}
    (hs : History auth s u) (a : AdmissionId)
    (h : ¬ Effective s a .manage) : ¬ Effective u a .manage :=
  fun g => h (history_privilege_back hs a .manage (Or.inl rfl) g)

end KnotMesh.A03

#print axioms KnotMesh.A03.presence_rights
#print axioms KnotMesh.A03.presence_grant
#print axioms KnotMesh.A03.presence_removal
#print axioms KnotMesh.A03.no_self_grant
#print axioms KnotMesh.A03.no_manager_grant
#print axioms KnotMesh.A03.no_grant_unowned
#print axioms KnotMesh.A03.no_privileged_grant
#print axioms KnotMesh.A03.exact_grant_delta
#print axioms KnotMesh.A03.grant_privilege_back
#print axioms KnotMesh.A03.retired_no_right
#print axioms KnotMesh.A03.step_privilege_back
#print axioms KnotMesh.A03.step_no_manager_no_gain
#print axioms KnotMesh.A03.step_no_approval_no_gain
#print axioms KnotMesh.A03.history_privilege_back
#print axioms KnotMesh.A03.history_no_manager_no_gain
#print axioms KnotMesh.A03.history_no_new_manager
