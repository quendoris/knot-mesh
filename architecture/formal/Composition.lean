import Membership
import Transactions

namespace KnotMesh.A03C

open KnotMesh.A03 (Capability)

-- Membership is the single source of active IDs, identities, lineage and rights.
-- Presence is not stored in the committed state.
structure Body where
  members : KnotMesh.A03B.State
  protectedMember : Nat → Prop
  delegable : Nat → Capability → Prop

def view (b : Body) : KnotMesh.A03.State :=
  ⟨b.members.active, b.members.rights, (fun _ => False),
    b.protectedMember, b.members.lineage, b.delegable⟩

inductive Action where
  | join (sponsor approver identity : Nat)
  | grant (actor target : Nat) (right : Capability)
  | remove (actor target : Nat)

def Allowed (b : Body) : Action → Prop
  | .join p a i => KnotMesh.A03B.CanAdmit b.members p a i
  | .grant a t r => KnotMesh.A03.CanGrant (view b) a t r
  | .remove a t => KnotMesh.A01.CanRemove (KnotMesh.A03.policy (view b)) a t

def applyAction (b : Body) : Action → Body
  | .join p _ i =>
    { members := KnotMesh.A03B.appendMember b.members p i
      protectedMember := fun x => x ≠ b.members.next ∧ b.protectedMember x
      delegable := fun x r => x ≠ b.members.next ∧ b.delegable x r }
  | .grant _ t r =>
    { b with members := { b.members with
        rights := fun x c => b.members.rights x c ∨ (x = t ∧ c = r) } }
  | .remove _ t => { b with members := KnotMesh.A03B.retire b.members t }

def Effective (b : Body) (x : Nat) (r : Capability) : Prop :=
  KnotMesh.A03B.Effective b.members x r

theorem body_wf (b : Body) (op : Action)
    (w : KnotMesh.A03B.WF b.members) (h : Allowed b op) :
    KnotMesh.A03B.WF (applyAction b op).members := by
  cases op with
  | join p a i => exact KnotMesh.A03B.append_wf w h
  | grant a t r => exact ⟨w.bound, w.older, w.unique⟩
  | remove a t => exact KnotMesh.A03B.retire_wf b.members t w

theorem body_bound (b : Body) (op : Action) :
    b.members.next ≤ (applyAction b op).members.next := by
  cases op with
  | join p a i => exact Nat.le_succ _
  | grant a t r => exact Nat.le_refl _
  | remove a t => exact Nat.le_refl _

theorem body_old_inactive (b : Body) (op : Action) (x : Nat)
    (hx : x < b.members.next) (hn : ¬ b.members.active x) :
    ¬ (applyAction b op).members.active x := by
  cases op with
  | join p a i =>
    exact fun h => hn ((KnotMesh.A03B.old_active b.members p i x hx).mp h)
  | grant a t r => exact hn
  | remove a t => exact fun h => hn h.1

theorem body_old_record (b : Body) (op : Action) (x : Nat)
    (hx : x < b.members.next) :
    (applyAction b op).members.identity x = b.members.identity x ∧
    (applyAction b op).members.lineage x = b.members.lineage x := by
  cases op with
  | join p a i =>
    exact ⟨KnotMesh.A03B.old_identity b.members p i x hx,
      KnotMesh.A03B.old_lineage b.members p i x hx⟩
  | grant a t r => exact ⟨rfl, rfl⟩
  | remove a t => exact ⟨rfl, rfl⟩

theorem body_privilege_back (b : Body) (op : Action) (h : Allowed b op)
    (x : Nat) (c : Capability) (hp : KnotMesh.A03.Privileged c) :
    Effective (applyAction b op) x c → Effective b x c := by
  intro e
  cases op with
  | join p a i =>
    cases e.1 with
    | inl old => exact ⟨old, e.2.2⟩
    | inr eq => exact False.elim (e.2.1 eq)
  | grant a t r => exact KnotMesh.A03.grant_privilege_back h x c hp e
  | remove a t => exact ⟨e.1.1, e.2⟩

theorem new_clean (b : Body) (p a i : Nat) (r : Capability) :
    ¬ Effective (applyAction b (.join p a i)) b.members.next r ∧
    ¬ (applyAction b (.join p a i)).protectedMember b.members.next ∧
    ¬ (applyAction b (.join p a i)).delegable b.members.next r :=
  ⟨KnotMesh.A03B.new_no_right b.members p i r,
    fun h => h.1 rfl, fun h => h.1 rfl⟩

structure State where
  body : Body
  group : Nat
  revision : Nat
  epoch : Nat
  used : Nat → Prop

structure Tx where
  group : Nat
  base : Nat
  nonce : Nat
  action : Action

-- Authentication/finality are abstract inputs, not implementations.
abbrev Approval := State → Tx → Prop

structure Valid (auth : Approval) (s : State) (t : Tx) : Prop where
  sameGroup : t.group = s.group
  sameRevision : t.base = s.revision
  unused : ¬ s.used t.nonce
  permit : Allowed s.body t.action
  signed : auth s t

def epochDelta : Action → Nat
  | .join _ _ _ => 1
  | .grant _ _ _ => 0
  | .remove _ _ => 1

def execute (s : State) (t : Tx) : State :=
  { s with
    body := applyAction s.body t.action
    revision := s.revision + 1
    epoch := s.epoch + epochDelta t.action
    used := fun n => s.used n ∨ n = t.nonce }

def Step (auth : Approval) (s : State) (t : Tx) (u : State) : Prop :=
  Valid auth s t ∧ u = execute s t

theorem deterministic {auth : Approval} {s u v : State} {t : Tx}
    (h : Step auth s t u) (k : Step auth s t v) : u = v :=
  h.2.trans k.2.symm

theorem step_wf {auth : Approval} {s u : State} {t : Tx}
    (h : Step auth s t u) (w : KnotMesh.A03B.WF s.body.members) :
    KnotMesh.A03B.WF u.body.members := by
  rw [h.2]
  exact body_wf s.body t.action w h.1.permit

theorem step_bound {auth : Approval} {s u : State} {t : Tx}
    (h : Step auth s t u) : s.body.members.next ≤ u.body.members.next := by
  rw [h.2]
  exact body_bound s.body t.action

theorem step_old_inactive {auth : Approval} {s u : State} {t : Tx}
    (h : Step auth s t u) (x : Nat) (hx : x < s.body.members.next)
    (hn : ¬ s.body.members.active x) : ¬ u.body.members.active x := by
  rw [h.2]
  exact body_old_inactive s.body t.action x hx hn

theorem step_privilege_back {auth : Approval} {s u : State} {t : Tx}
    (h : Step auth s t u) (x : Nat) (r : Capability)
    (hp : KnotMesh.A03.Privileged r) :
    Effective u.body x r → Effective s.body x r := by
  rw [h.2]
  exact body_privilege_back s.body t.action h.1.permit x r hp

theorem step_nonce {auth : Approval} {s u : State} {t : Tx}
    (h : Step auth s t u) : u.used t.nonce := by
  rw [h.2]
  exact Or.inr rfl

theorem step_used {auth : Approval} {s u : State} {t : Tx}
    (h : Step auth s t u) (n : Nat) (hn : s.used n) : u.used n := by
  rw [h.2]
  exact Or.inl hn

theorem step_epoch {auth : Approval} {s u : State} {t : Tx}
    (h : Step auth s t u) :
    u.epoch = s.epoch + epochDelta t.action := by
  rw [h.2]
  rfl

inductive History (auth : Approval) : State → State → Prop where
  | nil (s : State) : History auth s s
  | cons {s u v : State} {t : Tx} :
      Step auth s t u → History auth u v → History auth s v

theorem history_wf {auth : Approval} {s u : State}
    (h : History auth s u) (w : KnotMesh.A03B.WF s.body.members) :
    KnotMesh.A03B.WF u.body.members := by
  induction h with
  | nil => exact w
  | cons st _ ih => exact ih (step_wf st w)

theorem history_old_inactive {auth : Approval} {s u : State}
    (h : History auth s u) (x : Nat) :
    x < s.body.members.next → (¬ s.body.members.active x) →
    ¬ u.body.members.active x := by
  induction h with
  | nil => exact fun _ hn => hn
  | cons st _ ih =>
    intro hx hn
    exact ih (Nat.lt_of_lt_of_le hx (step_bound st))
      (step_old_inactive st x hx hn)

theorem history_privilege_back {auth : Approval} {s u : State}
    (h : History auth s u) (x : Nat) (r : Capability)
    (hp : KnotMesh.A03.Privileged r) :
    Effective u.body x r → Effective s.body x r := by
  induction h with
  | nil => exact fun e => e
  | cons st _ ih => exact fun e => step_privilege_back st x r hp (ih e)

theorem history_used {auth : Approval} {s u : State}
    (h : History auth s u) (n : Nat) (hn : s.used n) : u.used n := by
  induction h with
  | nil => exact hn
  | cons st _ ih => exact ih (step_used st n hn)

theorem history_replay {auth : Approval} {s u v : State} {t : Tx}
    (h : Step auth s t u) (hs : History auth u v) : ¬ Valid auth v t :=
  fun p => p.unused (history_used hs t.nonce (step_nonce h))

end KnotMesh.A03C

#print axioms KnotMesh.A03C.body_wf
#print axioms KnotMesh.A03C.body_bound
#print axioms KnotMesh.A03C.body_old_inactive
#print axioms KnotMesh.A03C.body_old_record
#print axioms KnotMesh.A03C.body_privilege_back
#print axioms KnotMesh.A03C.new_clean
#print axioms KnotMesh.A03C.deterministic
#print axioms KnotMesh.A03C.step_wf
#print axioms KnotMesh.A03C.step_bound
#print axioms KnotMesh.A03C.step_old_inactive
#print axioms KnotMesh.A03C.step_privilege_back
#print axioms KnotMesh.A03C.step_nonce
#print axioms KnotMesh.A03C.step_used
#print axioms KnotMesh.A03C.step_epoch
#print axioms KnotMesh.A03C.history_wf
#print axioms KnotMesh.A03C.history_old_inactive
#print axioms KnotMesh.A03C.history_privilege_back
#print axioms KnotMesh.A03C.history_used
#print axioms KnotMesh.A03C.history_replay
