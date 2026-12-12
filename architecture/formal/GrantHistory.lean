import Issuance

namespace KnotMesh.A03F

open KnotMesh.A03 (Capability Privileged)
open KnotMesh.A03D

-- The grant catalog is authoritative for rights in this slice.
-- Membership is retirement-only; no admission or governance changes yet.
structure Body where
  grants : State
  protectedMember : Nat → Prop
  ancestors : Nat → List Nat

def policy (b : Body) : KnotMesh.A01.Snapshot :=
  ⟨b.grants.active, b.protectedMember,
    (fun a => Entitled b.grants a .removeBranch 0),
    (fun a => Entitled b.grants a .removeGlobal 0), b.ancestors⟩

-- Proposed ordinary withdrawal policy: issuer or current manager.
-- Privileged roots require a separate governance procedure.
structure CanRevoke (s : State) (a k : Nat) : Prop where
  active : s.active a
  issued : s.catalog.issued k
  fresh : ¬ s.revoked k
  ordinary : ¬ Privileged (s.catalog.entry k).right
  authority : (s.catalog.entry k).issuer = a ∨ Entitled s a .manage 0

inductive Action where
  | issue (actor id parent : Nat) (path : List Nat)
  | revoke (actor id : Nat)
  | retire (actor target : Nat)

def Allowed (b : Body) : Action → Prop
  | .issue a n p ps => KnotMesh.A03E.CanIssue b.grants a n p ps
  | .revoke a k => CanRevoke b.grants a k
  | .retire a t => KnotMesh.A01.CanRemove (policy b) a t

def applyAction (b : Body) : Action → Body
  | .issue _ n _ _ => { b with grants := KnotMesh.A03E.issue b.grants n }
  | .revoke _ k => { b with grants := revoke b.grants k }
  | .retire _ t => { b with grants := retire b.grants t }

theorem no_revocation_authority (s : State) (a k : Nat)
    (hi : (s.catalog.entry k).issuer ≠ a)
    (hm : ¬ Entitled s a .manage 0) : ¬ CanRevoke s a k := by
  intro h
  cases h.authority with
  | inl e => exact hi e
  | inr e => exact hm e

theorem no_privileged_revoke (s : State) (a k : Nat)
    (h : Privileged (s.catalog.entry k).right) : ¬ CanRevoke s a k :=
  fun v => v.ordinary h

theorem body_privilege_back (b : Body) (op : Action) (h : Allowed b op)
    (x : Nat) (c : Capability) (r : Nat) (hp : Privileged c) :
    Entitled (applyAction b op).grants x c r → Entitled b.grants x c r := by
  cases op with
  | issue a n p ps => exact KnotMesh.A03E.no_privileged_gain h x c r hp
  | revoke a k => exact revoke_no_gain b.grants k x c r
  | retire a t => exact retire_no_gain b.grants t x c r

theorem body_revoked (b : Body) (op : Action) (k : Nat)
    (h : b.grants.revoked k) : (applyAction b op).grants.revoked k := by
  cases op with
  | issue a n p ps => exact h
  | revoke a n => exact Or.inl h
  | retire a t => exact h

theorem body_issued (b : Body) (op : Action) (k : Nat)
    (h : b.grants.catalog.issued k) :
    (applyAction b op).grants.catalog.issued k := by
  cases op with
  | issue a n p ps => exact Or.inl h
  | revoke a n => exact h
  | retire a t => exact h

theorem body_active_back (b : Body) (op : Action) (a : Nat) :
    (applyAction b op).grants.active a → b.grants.active a := by
  cases op with
  | issue x n p ps => exact fun h => h
  | revoke x k => exact fun h => h
  | retire x t => exact fun h => h.1

theorem body_catalog_record (b : Body) (op : Action) (k : Nat) :
    (applyAction b op).grants.catalog.entry k = b.grants.catalog.entry k := by
  cases op <;> rfl

theorem body_anchor (b : Body) (op : Action) (k : Nat) :
    (applyAction b op).grants.catalog.anchor k ↔ b.grants.catalog.anchor k := by
  cases op <;> exact ⟨fun h => h, fun h => h⟩

structure Ledger where
  body : Body
  group : Nat
  revision : Nat
  used : Nat → Prop

structure Tx where
  group : Nat
  base : Nat
  nonce : Nat
  action : Action

-- External authentication of the exact state and transaction.
abbrev Approval := Ledger → Tx → Prop

structure Valid (auth : Approval) (s : Ledger) (t : Tx) : Prop where
  groupMatches : t.group = s.group
  baseMatches : t.base = s.revision
  unused : ¬ s.used t.nonce
  permit : Allowed s.body t.action
  signed : auth s t

def execute (s : Ledger) (t : Tx) : Ledger :=
  { s with body := applyAction s.body t.action
           revision := s.revision + 1
           used := fun k => s.used k ∨ k = t.nonce }

def Step (auth : Approval) (s : Ledger) (t : Tx) (u : Ledger) : Prop :=
  Valid auth s t ∧ u = execute s t

theorem step_privilege_back {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (a : Nat) (c : Capability) (r : Nat)
    (hp : Privileged c) : Entitled u.body.grants a c r → Entitled s.body.grants a c r := by
  rw [h.2]
  exact body_privilege_back s.body t.action h.1.permit a c r hp

theorem step_revoked {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (k : Nat) (hr : s.body.grants.revoked k) :
    u.body.grants.revoked k := by
  rw [h.2]
  exact body_revoked s.body t.action k hr

theorem step_issued {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (k : Nat) (hi : s.body.grants.catalog.issued k) :
    u.body.grants.catalog.issued k := by
  rw [h.2]
  exact body_issued s.body t.action k hi

theorem step_active_back {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (a : Nat) :
    u.body.grants.active a → s.body.grants.active a := by
  rw [h.2]
  exact body_active_back s.body t.action a

theorem step_used {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (k : Nat) (hu : s.used k) : u.used k := by
  rw [h.2]
  exact Or.inl hu

theorem step_nonce {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) : u.used t.nonce := by
  rw [h.2]
  exact Or.inr rfl

theorem step_revoke_marks {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (a k : Nat) (he : t.action = .revoke a k) :
    u.body.grants.revoked k := by
  rw [h.2]
  change (applyAction s.body t.action).grants.revoked k
  rw [he]
  exact Or.inr rfl

theorem step_retire_marks {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (a b : Nat) (he : t.action = .retire a b) :
    ¬ u.body.grants.active b := by
  rw [h.2]
  change ¬ (applyAction s.body t.action).grants.active b
  rw [he]
  exact fun p => p.2 rfl

inductive History (auth : Approval) : Ledger → Ledger → Prop where
  | nil (s : Ledger) : History auth s s
  | cons {s u v : Ledger} {t : Tx} :
      Step auth s t u → History auth u v → History auth s v

theorem history_privilege_back {auth : Approval} {s u : Ledger}
    (h : History auth s u) (a : Nat) (c : Capability) (r : Nat)
    (hp : Privileged c) : Entitled u.body.grants a c r → Entitled s.body.grants a c r := by
  induction h with
  | nil => exact fun e => e
  | cons st _ ih => exact fun e => step_privilege_back st a c r hp (ih e)

theorem history_revoked {auth : Approval} {s u : Ledger}
    (h : History auth s u) (k : Nat) (hr : s.body.grants.revoked k) :
    u.body.grants.revoked k := by
  induction h with
  | nil => exact hr
  | cons st _ ih => exact ih (step_revoked st k hr)

theorem history_issued {auth : Approval} {s u : Ledger}
    (h : History auth s u) (k : Nat) (hi : s.body.grants.catalog.issued k) :
    u.body.grants.catalog.issued k := by
  induction h with
  | nil => exact hi
  | cons st _ ih => exact ih (step_issued st k hi)

theorem history_active_back {auth : Approval} {s u : Ledger}
    (h : History auth s u) (a : Nat) :
    u.body.grants.active a → s.body.grants.active a := by
  induction h with
  | nil => exact fun e => e
  | cons st _ ih => exact fun e => step_active_back st a (ih e)

theorem history_used {auth : Approval} {s u : Ledger}
    (h : History auth s u) (k : Nat) (hu : s.used k) : u.used k := by
  induction h with
  | nil => exact hu
  | cons st _ ih => exact ih (step_used st k hu)

theorem history_no_revoked_path {auth : Approval} {s u : Ledger}
    (h : History auth s u) (k n : Nat) (ps : List Nat)
    (hr : s.body.grants.revoked k) (hk : k ∈ ps) :
    ¬ Live u.body.grants n ps :=
  fun hl => (hl.2 k hk).2.2 (history_revoked h k hr)

theorem history_no_retired_right {auth : Approval} {s u : Ledger}
    (h : History auth s u) (a : Nat) (c : Capability) (r : Nat)
    (ha : ¬ s.body.grants.active a) : ¬ Entitled u.body.grants a c r := by
  intro e
  obtain ⟨n, ps, hl, ho, _, _⟩ := e
  have av := hl.2 n (chain_head hl.1)
  have active : u.body.grants.active a := ho ▸ av.2.1
  exact ha (history_active_back h a active)

theorem history_replay {auth : Approval} {s u v : Ledger} {t : Tx}
    (h : Step auth s t u) (hs : History auth u v) : ¬ Valid auth v t :=
  fun p => p.unused (history_used hs t.nonce (step_nonce h))

end KnotMesh.A03F

#print axioms KnotMesh.A03F.no_revocation_authority
#print axioms KnotMesh.A03F.no_privileged_revoke
#print axioms KnotMesh.A03F.body_privilege_back
#print axioms KnotMesh.A03F.body_revoked
#print axioms KnotMesh.A03F.body_issued
#print axioms KnotMesh.A03F.body_active_back
#print axioms KnotMesh.A03F.body_catalog_record
#print axioms KnotMesh.A03F.body_anchor
#print axioms KnotMesh.A03F.step_privilege_back
#print axioms KnotMesh.A03F.step_revoked
#print axioms KnotMesh.A03F.step_issued
#print axioms KnotMesh.A03F.step_active_back
#print axioms KnotMesh.A03F.step_used
#print axioms KnotMesh.A03F.step_nonce
#print axioms KnotMesh.A03F.step_revoke_marks
#print axioms KnotMesh.A03F.step_retire_marks
#print axioms KnotMesh.A03F.history_privilege_back
#print axioms KnotMesh.A03F.history_revoked
#print axioms KnotMesh.A03F.history_issued
#print axioms KnotMesh.A03F.history_active_back
#print axioms KnotMesh.A03F.history_used
#print axioms KnotMesh.A03F.history_no_revoked_path
#print axioms KnotMesh.A03F.history_no_retired_right
#print axioms KnotMesh.A03F.history_replay
