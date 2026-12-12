import Membership
import GrantHistory

namespace KnotMesh.A03G

open KnotMesh.A03 (Capability Privileged)
open KnotMesh.A03D

structure Body where
  next : Nat
  active : Nat → Prop
  identity : Nat → Nat
  lineage : Nat → List Nat
  protectedMember : Nat → Prop
  catalog : Catalog
  revoked : Nat → Prop

def grants (b : Body) : State :=
  ⟨b.catalog, b.active, b.revoked⟩

def members (b : Body) : KnotMesh.A03B.State :=
  ⟨b.next, b.active, b.identity, b.lineage,
    fun a c => Entitled (grants b) a c 0⟩

def authority (b : Body) : KnotMesh.A03F.Body :=
  ⟨grants b, b.protectedMember, b.lineage⟩

structure WF (b : Body) : Prop where
  membership : KnotMesh.A03B.WF (members b)
  endpoints : ∀ k, b.catalog.issued k →
    (b.catalog.entry k).issuer < b.next ∧ (b.catalog.entry k).holder < b.next

def join (b : Body) (p i : Nat) : Body :=
  { b with
    next := b.next + 1
    active := fun x => b.active x ∨ x = b.next
    identity := fun x => if x = b.next then i else b.identity x
    lineage := fun x => if x = b.next then p :: b.lineage p else b.lineage x
    protectedMember := fun x => x ≠ b.next ∧ b.protectedMember x }

def administer (b : Body) (op : KnotMesh.A03F.Action) : Body :=
  let g := (KnotMesh.A03F.applyAction (authority b) op).grants
  { b with active := g.active, catalog := g.catalog, revoked := g.revoked }

inductive Action where
  | admit (sponsor approver identity : Nat)
  | govern (op : KnotMesh.A03F.Action)

def Allowed (b : Body) : Action → Prop
  | .admit p a i => KnotMesh.A03B.CanAdmit (members b) p a i
  | .govern op => KnotMesh.A03F.Allowed (authority b) op

def applyAction (b : Body) : Action → Body
  | .admit p _ i => join b p i
  | .govern op => administer b op

theorem chain_all_issued {c : Catalog} {n : Nat} {ps : List Nat}
    (h : Chain c n ps) (k : Nat) (hk : k ∈ ps) : c.issued k := by
  induction h with
  | root hi _ _ =>
    cases hk with
    | head => exact hi
    | tail _ hn => cases hn
  | child _ e ih =>
    cases hk with
    | head => exact e.issued
    | tail _ ht => exact ih ht

theorem join_live_iff (b : Body) (w : WF b) (p i n : Nat) (ps : List Nat) :
    Live (grants (join b p i)) n ps ↔ Live (grants b) n ps := by
  constructor
  · intro h
    refine ⟨h.1, ?_⟩
    intro k hk
    have bounds := w.endpoints k (chain_all_issued h.1 k hk)
    have av := h.2 k hk
    have ha : b.active (b.catalog.entry k).issuer := by
      cases av.1 with
      | inl old => exact old
      | inr eq => exact False.elim (Nat.ne_of_lt bounds.1 eq)
    have hb : b.active (b.catalog.entry k).holder := by
      cases av.2.1 with
      | inl old => exact old
      | inr eq => exact False.elim (Nat.ne_of_lt bounds.2 eq)
    exact ⟨ha, hb, av.2.2⟩
  · intro h
    refine ⟨h.1, ?_⟩
    intro k hk
    have av := h.2 k hk
    exact ⟨Or.inl av.1, Or.inl av.2.1, av.2.2⟩

theorem join_entitlement_iff (b : Body) (w : WF b) (p i a : Nat)
    (c : Capability) (r : Nat) :
    Entitled (grants (join b p i)) a c r ↔ Entitled (grants b) a c r := by
  constructor
  · intro h
    obtain ⟨n, ps, hl, ho, hc, hr⟩ := h
    exact ⟨n, ps, (join_live_iff b w p i n ps).mp hl, ho, hc, hr⟩
  · intro h
    obtain ⟨n, ps, hl, ho, hc, hr⟩ := h
    exact ⟨n, ps, (join_live_iff b w p i n ps).mpr hl, ho, hc, hr⟩

theorem fresh_no_entitlement (b : Body) (w : WF b) (p i : Nat)
    (c : Capability) (r : Nat) :
    ¬ Entitled (grants (join b p i)) b.next c r := by
  intro h
  obtain ⟨n, ps, hl, ho, _, _⟩ := (join_entitlement_iff b w p i b.next c r).mp h
  have bound := (w.endpoints n (KnotMesh.A03E.chain_issued hl.1)).2
  exact Nat.ne_of_lt bound ho

theorem fresh_unprotected (b : Body) (p i : Nat) :
    ¬ (join b p i).protectedMember b.next :=
  fun h => h.1 rfl

theorem join_wf (b : Body) (w : WF b) (p a i : Nat)
    (h : KnotMesh.A03B.CanAdmit (members b) p a i) : WF (join b p i) := by
  have wm := KnotMesh.A03B.append_wf w.membership h
  refine ⟨⟨wm.bound, wm.older, wm.unique⟩, ?_⟩
  intro k hk
  have old := w.endpoints k hk
  exact ⟨Nat.lt_trans old.1 (Nat.lt_succ_self _),
    Nat.lt_trans old.2 (Nat.lt_succ_self _)⟩

theorem administer_wf (b : Body) (w : WF b) (op : KnotMesh.A03F.Action)
    (h : KnotMesh.A03F.Allowed (authority b) op) : WF (administer b op) := by
  cases op with
  | issue a n p ps =>
    refine ⟨⟨w.membership.bound, w.membership.older, w.membership.unique⟩, ?_⟩
    intro k hk
    cases hk with
    | inl old => exact w.endpoints k old
    | inr eq =>
      subst k
      have ha := w.membership.bound a h.actorActive
      have hb := w.membership.bound _ h.targetActive
      exact ⟨h.issuer.symm ▸ ha, hb⟩
  | revoke a k =>
    exact ⟨⟨w.membership.bound, w.membership.older, w.membership.unique⟩, w.endpoints⟩
  | retire a t =>
    exact ⟨⟨fun x hx => w.membership.bound x hx.1,
      w.membership.older, fun x y hx hy he => w.membership.unique x y hx.1 hy.1 he⟩,
      w.endpoints⟩

theorem body_wf (b : Body) (w : WF b) (op : Action) (h : Allowed b op) :
    WF (applyAction b op) := by
  cases op with
  | admit p a i => exact join_wf b w p a i h
  | govern op => exact administer_wf b w op h

theorem body_bound (b : Body) (op : Action) :
    b.next ≤ (applyAction b op).next := by
  cases op with
  | admit p a i => exact Nat.le_succ _
  | govern op => exact Nat.le_refl _

theorem body_old_inactive (b : Body) (op : Action) (x : Nat)
    (hx : x < b.next) (hn : ¬ b.active x) :
    ¬ (applyAction b op).active x := by
  cases op with
  | admit p a i =>
    intro h
    cases h with
    | inl old => exact hn old
    | inr eq => exact Nat.ne_of_lt hx eq
  | govern op =>
    exact fun h => hn (KnotMesh.A03F.body_active_back (authority b) op x h)

theorem body_privilege_back (b : Body) (w : WF b) (op : Action)
    (h : Allowed b op) (a : Nat) (c : Capability) (r : Nat)
    (hp : Privileged c) :
    Entitled (grants (applyAction b op)) a c r → Entitled (grants b) a c r := by
  cases op with
  | admit p q i => exact (join_entitlement_iff b w p i a c r).mp
  | govern op => exact KnotMesh.A03F.body_privilege_back (authority b) op h a c r hp

theorem body_revoked (b : Body) (op : Action) (k : Nat)
    (h : b.revoked k) : (applyAction b op).revoked k := by
  cases op with
  | admit p a i => exact h
  | govern op => exact KnotMesh.A03F.body_revoked (authority b) op k h

theorem body_issued (b : Body) (op : Action) (k : Nat)
    (h : b.catalog.issued k) : (applyAction b op).catalog.issued k := by
  cases op with
  | admit p a i => exact h
  | govern op => exact KnotMesh.A03F.body_issued (authority b) op k h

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

abbrev Approval := Ledger → Tx → Prop

structure Valid (auth : Approval) (s : Ledger) (t : Tx) : Prop where
  sameGroup : t.group = s.group
  sameRevision : t.base = s.revision
  unused : ¬ s.used t.nonce
  permit : Allowed s.body t.action
  signed : auth s t

def execute (s : Ledger) (t : Tx) : Ledger :=
  { s with
    body := applyAction s.body t.action
    revision := s.revision + 1
    used := fun k => s.used k ∨ k = t.nonce }

def Step (auth : Approval) (s : Ledger) (t : Tx) (u : Ledger) : Prop :=
  Valid auth s t ∧ u = execute s t

theorem step_wf {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (w : WF s.body) : WF u.body := by
  rw [h.2]
  exact body_wf s.body w t.action h.1.permit

theorem step_bound {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) : s.body.next ≤ u.body.next := by
  rw [h.2]
  exact body_bound s.body t.action

theorem step_old_inactive {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (x : Nat) (hx : x < s.body.next)
    (hn : ¬ s.body.active x) : ¬ u.body.active x := by
  rw [h.2]
  exact body_old_inactive s.body t.action x hx hn

theorem step_privilege_back {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (w : WF s.body) (a : Nat) (c : Capability) (r : Nat)
    (hp : Privileged c) :
    Entitled (grants u.body) a c r → Entitled (grants s.body) a c r := by
  rw [h.2]
  exact body_privilege_back s.body w t.action h.1.permit a c r hp

theorem step_revoked {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (k : Nat) (hr : s.body.revoked k) : u.body.revoked k := by
  rw [h.2]
  exact body_revoked s.body t.action k hr

theorem step_used {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) (k : Nat) (hu : s.used k) : u.used k := by
  rw [h.2]
  exact Or.inl hu

theorem step_nonce {auth : Approval} {s u : Ledger} {t : Tx}
    (h : Step auth s t u) : u.used t.nonce := by
  rw [h.2]
  exact Or.inr rfl

inductive History (auth : Approval) : Ledger → Ledger → Prop where
  | nil (s : Ledger) : History auth s s
  | cons {s u v : Ledger} {t : Tx} :
      Step auth s t u → History auth u v → History auth s v

theorem history_wf {auth : Approval} {s u : Ledger}
    (h : History auth s u) (w : WF s.body) : WF u.body := by
  induction h with
  | nil => exact w
  | cons st _ ih => exact ih (step_wf st w)

theorem history_privilege_back {auth : Approval} {s u : Ledger}
    (h : History auth s u) (a : Nat) (c : Capability) (r : Nat)
    (hp : Privileged c) :
    WF s.body → Entitled (grants u.body) a c r → Entitled (grants s.body) a c r := by
  induction h with
  | nil => exact fun _ e => e
  | cons st _ ih =>
    intro w e
    exact step_privilege_back st w a c r hp (ih (step_wf st w) e)

theorem history_old_inactive {auth : Approval} {s u : Ledger}
    (h : History auth s u) (x : Nat) :
    x < s.body.next → (¬ s.body.active x) → ¬ u.body.active x := by
  induction h with
  | nil => exact fun _ hn => hn
  | cons st _ ih =>
    intro hx hn
    exact ih (Nat.lt_of_lt_of_le hx (step_bound st)) (step_old_inactive st x hx hn)

theorem history_revoked {auth : Approval} {s u : Ledger}
    (h : History auth s u) (k : Nat) (hr : s.body.revoked k) : u.body.revoked k := by
  induction h with
  | nil => exact hr
  | cons st _ ih => exact ih (step_revoked st k hr)

theorem history_no_revoked_path {auth : Approval} {s u : Ledger}
    (h : History auth s u) (k n : Nat) (ps : List Nat)
    (hr : s.body.revoked k) (hk : k ∈ ps) : ¬ Live (grants u.body) n ps :=
  fun hl => (hl.2 k hk).2.2 (history_revoked h k hr)

theorem history_used {auth : Approval} {s u : Ledger}
    (h : History auth s u) (k : Nat) (hu : s.used k) : u.used k := by
  induction h with
  | nil => exact hu
  | cons st _ ih => exact ih (step_used st k hu)

theorem history_replay {auth : Approval} {s u v : Ledger} {t : Tx}
    (h : Step auth s t u) (hs : History auth u v) : ¬ Valid auth v t :=
  fun p => p.unused (history_used hs t.nonce (step_nonce h))

end KnotMesh.A03G

#print axioms KnotMesh.A03G.chain_all_issued
#print axioms KnotMesh.A03G.join_live_iff
#print axioms KnotMesh.A03G.join_entitlement_iff
#print axioms KnotMesh.A03G.fresh_no_entitlement
#print axioms KnotMesh.A03G.fresh_unprotected
#print axioms KnotMesh.A03G.join_wf
#print axioms KnotMesh.A03G.administer_wf
#print axioms KnotMesh.A03G.body_wf
#print axioms KnotMesh.A03G.body_bound
#print axioms KnotMesh.A03G.body_old_inactive
#print axioms KnotMesh.A03G.body_privilege_back
#print axioms KnotMesh.A03G.body_revoked
#print axioms KnotMesh.A03G.body_issued
#print axioms KnotMesh.A03G.step_wf
#print axioms KnotMesh.A03G.step_bound
#print axioms KnotMesh.A03G.step_old_inactive
#print axioms KnotMesh.A03G.step_privilege_back
#print axioms KnotMesh.A03G.step_revoked
#print axioms KnotMesh.A03G.step_used
#print axioms KnotMesh.A03G.step_nonce
#print axioms KnotMesh.A03G.history_wf
#print axioms KnotMesh.A03G.history_privilege_back
#print axioms KnotMesh.A03G.history_old_inactive
#print axioms KnotMesh.A03G.history_revoked
#print axioms KnotMesh.A03G.history_no_revoked_path
#print axioms KnotMesh.A03G.history_used
#print axioms KnotMesh.A03G.history_replay
