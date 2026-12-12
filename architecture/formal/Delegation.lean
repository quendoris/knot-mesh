import Authority

namespace KnotMesh.A03D

open KnotMesh.A03 (Capability Privileged)

-- A single source grant is named explicitly; no implicit union of scopes.
-- Catalog entries are immutable within the revocation/retirement slice.
structure Grant where
  parent : Option Nat
  issuer : Nat
  holder : Nat
  right : Capability
  scope : Nat → Prop
  delegable : Prop

structure Catalog where
  entry : Nat → Grant
  issued : Nat → Prop
  anchor : Nat → Prop

structure Edge (c : Catalog) (p n : Nat) : Prop where
  issued : c.issued n
  parentMatches : (c.entry n).parent = some p
  older : p < n
  ownerMatches : (c.entry n).issuer = (c.entry p).holder
  canDelegate : (c.entry p).delegable
  sameRight : (c.entry n).right = (c.entry p).right
  ordinary : ¬ Privileged (c.entry n).right
  attenuate : ∀ r, (c.entry n).scope r → (c.entry p).scope r

-- Root authorization and the immutable catalog are inputs to this slice.
inductive Chain (c : Catalog) : Nat → List Nat → Prop where
  | root {n : Nat} :
      c.issued n → c.anchor n → (c.entry n).parent = none →
      Chain c n [n]
  | child {p n : Nat} {ps : List Nat} :
      Chain c p ps → Edge c p n → Chain c n (n :: ps)

theorem chain_head {c : Catalog} {n : Nat} {ps : List Nat}
    (h : Chain c n ps) : n ∈ ps := by
  cases h with
  | root _ _ _ => exact List.Mem.head []
  | child _ _ => exact List.Mem.head _

theorem chain_root_scope {c : Catalog} {n : Nat} {ps : List Nat}
    (h : Chain c n ps) :
    ∃ root, root ∈ ps ∧ c.anchor root ∧
      (c.entry n).right = (c.entry root).right ∧
      (∀ r, (c.entry n).scope r → (c.entry root).scope r) := by
  induction h with
  | @root n _ ha _ =>
    exact ⟨n, List.Mem.head [], ha, rfl, fun _ hr => hr⟩
  | @child p n ps _ e ih =>
    obtain ⟨root, hm, ha, hr, hs⟩ := ih
    exact ⟨root, List.Mem.tail n hm, ha, e.sameRight.trans hr,
      fun r hscope => hs r (e.attenuate r hscope)⟩

theorem chain_older_or_self {c : Catalog} {n : Nat} {ps : List Nat}
    (h : Chain c n ps) (k : Nat) (hk : k ∈ ps) : k ≤ n := by
  induction h with
  | @root n _ _ _ =>
    cases hk with
    | head => exact Nat.le_refl _
    | tail _ hnil => cases hnil
  | @child p n ps _ e ih =>
    cases hk with
    | head => exact Nat.le_refl _
    | tail _ ht => exact Nat.le_trans (ih ht) (Nat.le_of_lt e.older)

structure State where
  catalog : Catalog
  active : Nat → Prop
  revoked : Nat → Prop

def Available (s : State) (n : Nat) : Prop :=
  s.active (s.catalog.entry n).issuer ∧
  s.active (s.catalog.entry n).holder ∧ ¬ s.revoked n

def Live (s : State) (n : Nat) (ps : List Nat) : Prop :=
  Chain s.catalog n ps ∧ ∀ k, k ∈ ps → Available s k

def Entitled (s : State) (a : Nat) (c : Capability) (r : Nat) : Prop :=
  ∃ n ps, Live s n ps ∧ (s.catalog.entry n).holder = a ∧
    (s.catalog.entry n).right = c ∧ (s.catalog.entry n).scope r

-- These are post-authorization mathematical updates, not public APIs.
def revoke (s : State) (k : Nat) : State :=
  { s with revoked := fun x => s.revoked x ∨ x = k }

def retire (s : State) (a : Nat) : State :=
  { s with active := fun x => s.active x ∧ x ≠ a }

theorem revoke_path_iff (s : State) (k n : Nat) (ps : List Nat) :
    Live (revoke s k) n ps ↔ Live s n ps ∧ k ∉ ps := by
  constructor
  · intro h
    refine ⟨⟨h.1, ?_⟩, ?_⟩
    · intro x hx
      have av := h.2 x hx
      exact ⟨av.1, av.2.1, fun hr => av.2.2 (Or.inl hr)⟩
    · intro hk
      exact (h.2 k hk).2.2 (Or.inr rfl)
  · intro h
    refine ⟨h.1.1, ?_⟩
    intro x hx
    have av := h.1.2 x hx
    refine ⟨av.1, av.2.1, ?_⟩
    intro bad
    cases bad with
    | inl hr => exact av.2.2 hr
    | inr eq => exact h.2 (eq ▸ hx)

theorem revoke_source (s : State) (k : Nat) (ps : List Nat) :
    ¬ Live (revoke s k) k ps := by
  intro h
  have old := (revoke_path_iff s k k ps).mp h
  exact old.2 (chain_head old.1.1)

theorem revoke_descendant (s : State) (k n : Nat) (ps : List Nat)
    (hk : k ∈ ps) : ¬ Live (revoke s k) n ps :=
  fun h => ((revoke_path_iff s k n ps).mp h).2 hk

theorem independent_path (s : State) (k n : Nat) (ps : List Nat)
    (h : Live s n ps) (hk : k ∉ ps) : Live (revoke s k) n ps :=
  (revoke_path_iff s k n ps).mpr ⟨h, hk⟩

theorem revoke_no_gain (s : State) (k a : Nat) (c : Capability) (r : Nat) :
    Entitled (revoke s k) a c r → Entitled s a c r := by
  intro h
  obtain ⟨n, ps, hl, ho, hc, hr⟩ := h
  exact ⟨n, ps, ((revoke_path_iff s k n ps).mp hl).1, ho, hc, hr⟩

theorem alternate_survives (s : State) (k a n : Nat) (ps : List Nat)
    (c : Capability) (r : Nat) (h : Live s n ps) (hk : k ∉ ps)
    (ho : (s.catalog.entry n).holder = a)
    (hc : (s.catalog.entry n).right = c) (hr : (s.catalog.entry n).scope r) :
    Entitled (revoke s k) a c r :=
  ⟨n, ps, independent_path s k n ps h hk, ho, hc, hr⟩

def Avoids (s : State) (a : Nat) (ps : List Nat) : Prop :=
  ∀ k, k ∈ ps → (s.catalog.entry k).issuer ≠ a ∧
    (s.catalog.entry k).holder ≠ a

theorem retire_path_iff (s : State) (a n : Nat) (ps : List Nat) :
    Live (retire s a) n ps ↔ Live s n ps ∧ Avoids s a ps := by
  constructor
  · intro h
    refine ⟨⟨h.1, ?_⟩, ?_⟩
    · intro k hk
      have av := h.2 k hk
      exact ⟨av.1.1, av.2.1.1, av.2.2⟩
    · intro k hk
      have av := h.2 k hk
      exact ⟨av.1.2, av.2.1.2⟩
  · intro h
    refine ⟨h.1.1, ?_⟩
    intro k hk
    have av := h.1.2 k hk
    have avoid := h.2 k hk
    exact ⟨⟨av.1, avoid.1⟩, ⟨av.2.1, avoid.2⟩, av.2.2⟩

theorem retire_no_gain (s : State) (a b : Nat) (c : Capability) (r : Nat) :
    Entitled (retire s a) b c r → Entitled s b c r := by
  intro h
  obtain ⟨n, ps, hl, ho, hc, hr⟩ := h
  exact ⟨n, ps, ((retire_path_iff s a n ps).mp hl).1, ho, hc, hr⟩

theorem retired_no_entitlement (s : State) (a : Nat) (c : Capability) (r : Nat) :
    ¬ Entitled (retire s a) a c r := by
  intro h
  obtain ⟨n, ps, hl, ho, _, _⟩ := h
  have av := hl.2 n (chain_head hl.1)
  exact av.2.1.2 ho

theorem entitlement_root_scope (s : State) (a : Nat) (c : Capability) (r : Nat)
    (h : Entitled s a c r) :
    ∃ root, s.catalog.anchor root ∧ (s.catalog.entry root).right = c ∧
      (s.catalog.entry root).scope r ∧ Available s root := by
  obtain ⟨n, ps, hl, _, hc, hr⟩ := h
  obtain ⟨root, hm, ha, he, hs⟩ := chain_root_scope hl.1
  exact ⟨root, ha, he.symm.trans hc, hs r hr, hl.2 root hm⟩

-- Any finite history of post-authorized withdrawals is monotone.
inductive Withdrawals : State → State → Prop where
  | nil (s : State) : Withdrawals s s
  | rev {s u : State} (k : Nat) :
      Withdrawals (revoke s k) u → Withdrawals s u
  | ret {s u : State} (a : Nat) :
      Withdrawals (retire s a) u → Withdrawals s u

theorem history_no_gain {s u : State} (h : Withdrawals s u)
    (a : Nat) (c : Capability) (r : Nat) :
    Entitled u a c r → Entitled s a c r := by
  induction h with
  | nil => exact fun e => e
  | rev k _ ih => exact fun e => revoke_no_gain _ k a c r (ih e)
  | ret b _ ih => exact fun e => retire_no_gain _ b a c r (ih e)

end KnotMesh.A03D

#print axioms KnotMesh.A03D.chain_head
#print axioms KnotMesh.A03D.chain_root_scope
#print axioms KnotMesh.A03D.chain_older_or_self
#print axioms KnotMesh.A03D.revoke_path_iff
#print axioms KnotMesh.A03D.revoke_source
#print axioms KnotMesh.A03D.revoke_descendant
#print axioms KnotMesh.A03D.independent_path
#print axioms KnotMesh.A03D.revoke_no_gain
#print axioms KnotMesh.A03D.alternate_survives
#print axioms KnotMesh.A03D.retire_path_iff
#print axioms KnotMesh.A03D.retire_no_gain
#print axioms KnotMesh.A03D.retired_no_entitlement
#print axioms KnotMesh.A03D.entitlement_root_scope
#print axioms KnotMesh.A03D.history_no_gain
