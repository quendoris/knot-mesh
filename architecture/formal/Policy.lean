import Lean

namespace KnotMesh.A01

abbrev AdmissionId := Nat

-- A single already validated group snapshot. Ancestry and admission
-- uniqueness are premises of this layer, not established by this file.
structure Snapshot where
  active : AdmissionId → Prop
  protectedMember : AdmissionId → Prop
  branchRemove : AdmissionId → Prop
  globalRemove : AdmissionId → Prop
  ancestors : AdmissionId → List AdmissionId

def CanRemove (s : Snapshot) (a b : AdmissionId) : Prop :=
  s.active a ∧ s.active b ∧ a ≠ b ∧ ¬ s.protectedMember b ∧
    (s.globalRemove a ∨ (s.branchRemove a ∧ a ∈ s.ancestors b))

theorem inactive_actor (s : Snapshot) (a b : AdmissionId)
    (h : ¬ s.active a) : ¬ CanRemove s a b :=
  fun p => h p.1

theorem inactive_target (s : Snapshot) (a b : AdmissionId)
    (h : ¬ s.active b) : ¬ CanRemove s a b :=
  fun p => h p.2.1

theorem no_self_removal (s : Snapshot) (a : AdmissionId) :
    ¬ CanRemove s a a :=
  fun p => p.2.2.1 rfl

theorem protected_target (s : Snapshot) (a b : AdmissionId)
    (h : s.protectedMember b) : ¬ CanRemove s a b :=
  fun p => p.2.2.2.1 h

theorem outside_branch (s : Snapshot) (a b : AdmissionId)
    (hg : ¬ s.globalRemove a) (ha : a ∉ s.ancestors b) :
    ¬ CanRemove s a b := by
  intro p
  cases p.2.2.2.2 with
  | inl g => exact hg g
  | inr r => exact ha r.2

theorem no_removal_grant (s : Snapshot) (a b : AdmissionId)
    (hg : ¬ s.globalRemove a) (hr : ¬ s.branchRemove a) :
    ¬ CanRemove s a b := by
  intro p
  cases p.2.2.2.2 with
  | inl g => exact hg g
  | inr r => exact hr r.1

theorem branch_sufficient (s : Snapshot) (a b : AdmissionId)
    (ha : s.active a) (hb : s.active b) (hne : a ≠ b)
    (hp : ¬ s.protectedMember b) (hr : s.branchRemove a)
    (hl : a ∈ s.ancestors b) : CanRemove s a b :=
  ⟨ha, hb, hne, hp, Or.inr ⟨hr, hl⟩⟩

theorem global_sufficient (s : Snapshot) (a b : AdmissionId)
    (ha : s.active a) (hb : s.active b) (hne : a ≠ b)
    (hp : ¬ s.protectedMember b) (hg : s.globalRemove a) :
    CanRemove s a b :=
  ⟨ha, hb, hne, hp, Or.inl hg⟩

-- A child's validated historical lineage is the parent's ID
-- followed by the parent's historical lineage.
def childLineage (parent : AdmissionId) (prior : List AdmissionId) :=
  parent :: prior

theorem direct_sponsor (p : AdmissionId) (prior : List AdmissionId) :
    p ∈ childLineage p prior := by
  exact List.Mem.head prior

theorem inherited_ancestry (a p : AdmissionId) (prior : List AdmissionId)
    (h : a ∈ prior) : a ∈ childLineage p prior := by
  exact List.Mem.tail p h

-- Membership-only transition. Caller must separately establish
-- authorization and finality. Not an admission or grant transition.
def deactivate (s : Snapshot) (b : AdmissionId) : Snapshot :=
  { s with active := fun x => s.active x ∧ x ≠ b }

theorem deactivated (s : Snapshot) (b : AdmissionId) :
    ¬ (deactivate s b).active b :=
  fun h => h.2 rfl

theorem no_cascade (s : Snapshot) (b x : AdmissionId) (h : x ≠ b) :
    (deactivate s b).active x ↔ s.active x :=
  ⟨fun p => p.1, fun p => ⟨p, h⟩⟩

theorem removed_cannot_act (s : Snapshot) (b x : AdmissionId) :
    ¬ CanRemove (deactivate s b) b x :=
  inactive_actor (deactivate s b) b x (deactivated s b)

theorem ancestry_unchanged (s : Snapshot) (b x : AdmissionId) :
    (deactivate s b).ancestors x = s.ancestors x := rfl

end KnotMesh.A01

#print axioms KnotMesh.A01.inactive_actor
#print axioms KnotMesh.A01.inactive_target
#print axioms KnotMesh.A01.no_self_removal
#print axioms KnotMesh.A01.protected_target
#print axioms KnotMesh.A01.outside_branch
#print axioms KnotMesh.A01.no_removal_grant
#print axioms KnotMesh.A01.branch_sufficient
#print axioms KnotMesh.A01.global_sufficient
#print axioms KnotMesh.A01.direct_sponsor
#print axioms KnotMesh.A01.inherited_ancestry
#print axioms KnotMesh.A01.deactivated
#print axioms KnotMesh.A01.no_cascade
#print axioms KnotMesh.A01.removed_cannot_act
#print axioms KnotMesh.A01.ancestry_unchanged
