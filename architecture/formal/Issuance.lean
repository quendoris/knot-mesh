import Delegation

namespace KnotMesh.A03E

open KnotMesh.A03 (Capability Privileged)
open KnotMesh.A03D

-- Immutable universe of candidate records; only issued records have authority.
-- A future executable append-only catalog must refine this abstraction.
structure CanIssue (s : State) (a n p : Nat) (ps : List Nat) : Prop where
  manager : Entitled s a .manage 0
  actorActive : s.active a
  source : Live s p ps
  fresh : ¬ s.catalog.issued n
  afterAll : ∀ k, s.catalog.issued k → k < n
  older : p < n
  notRevoked : ¬ s.revoked n
  parentMatches : (s.catalog.entry n).parent = some p
  issuer : (s.catalog.entry n).issuer = a
  ownsSource : (s.catalog.entry p).holder = a
  targetActive : s.active (s.catalog.entry n).holder
  distinct : a ≠ (s.catalog.entry n).holder
  canDelegate : (s.catalog.entry p).delegable
  sameRight : (s.catalog.entry n).right = (s.catalog.entry p).right
  ordinary : ¬ Privileged (s.catalog.entry n).right
  attenuate : ∀ r, (s.catalog.entry n).scope r → (s.catalog.entry p).scope r

def issue (s : State) (n : Nat) : State :=
  { s with catalog := { s.catalog with issued := fun k => s.catalog.issued k ∨ k = n } }

abbrev Approval := State → Nat → Nat → Prop

def Step (auth : Approval) (s : State) (a n p : Nat) (ps : List Nat) (u : State) : Prop :=
  CanIssue s a n p ps ∧ auth s a n ∧ u = issue s n

theorem chain_issued {c : Catalog} {n : Nat} {ps : List Nat}
    (h : Chain c n ps) : c.issued n := by
  cases h with
  | root hi _ _ => exact hi
  | child _ e => exact e.issued

theorem chain_preserved (s : State) (n : Nat) {k : Nat} {ps : List Nat}
    (h : Chain s.catalog k ps) : Chain (issue s n).catalog k ps := by
  induction h with
  | root hi ha hp => exact Chain.root (Or.inl hi) ha hp
  | child _ e ih =>
    exact Chain.child ih
      ⟨Or.inl e.issued, e.parentMatches, e.older, e.ownerMatches,
        e.canDelegate, e.sameRight, e.ordinary, e.attenuate⟩

theorem live_preserved (s : State) (n k : Nat) (ps : List Nat)
    (h : Live s k ps) : Live (issue s n) k ps :=
  ⟨chain_preserved s n h.1, h.2⟩

theorem chain_back_below (s : State) (n : Nat) {k : Nat} {ps : List Nat}
    (h : Chain (issue s n).catalog k ps) :
    k < n → Chain s.catalog k ps := by
  induction h with
  | @root k hi ha hp =>
    intro hk
    cases hi with
    | inl old => exact Chain.root old ha hp
    | inr eq => exact False.elim (Nat.ne_of_lt hk eq)
  | @child p k ps _ e ih =>
    intro hk
    have hp : p < n := Nat.lt_trans e.older hk
    have old : s.catalog.issued k := by
      cases e.issued with
      | inl hi => exact hi
      | inr eq => exact False.elim (Nat.ne_of_lt hk eq)
    exact Chain.child (ih hp)
      ⟨old, e.parentMatches, e.older, e.ownerMatches, e.canDelegate,
        e.sameRight, e.ordinary, e.attenuate⟩

theorem old_live_iff (s : State) (n k : Nat) (ps : List Nat) (hk : k < n) :
    Live (issue s n) k ps ↔ Live s k ps :=
  ⟨fun h => ⟨chain_back_below s n h.1 hk, h.2⟩,
    live_preserved s n k ps⟩

theorem new_live {s : State} {a n p : Nat} {ps : List Nat}
    (h : CanIssue s a n p ps) : Live (issue s n) n (n :: ps) := by
  have e : Edge (issue s n).catalog p n :=
    ⟨Or.inr rfl, h.parentMatches, h.older,
      h.issuer.trans h.ownsSource.symm, h.canDelegate, h.sameRight,
      h.ordinary, h.attenuate⟩
  refine ⟨Chain.child (chain_preserved s n h.source.1) e, ?_⟩
  intro k hk
  cases hk with
  | head =>
    exact ⟨h.issuer.symm ▸ h.actorActive, h.targetActive, h.notRevoked⟩
  | tail _ ht => exact h.source.2 k ht

theorem new_entitlement {s : State} {a n p : Nat} {ps : List Nat}
    (h : CanIssue s a n p ps) (r : Nat) (hr : (s.catalog.entry n).scope r) :
    Entitled (issue s n) (s.catalog.entry n).holder (s.catalog.entry n).right r :=
  ⟨n, n :: ps, new_live h, rfl, rfl, hr⟩

theorem entitlement_preserved (s : State) (n a : Nat) (c : Capability) (r : Nat)
    (h : Entitled s a c r) : Entitled (issue s n) a c r := by
  obtain ⟨k, ps, hl, ho, hc, hr⟩ := h
  exact ⟨k, ps, live_preserved s n k ps hl, ho, hc, hr⟩

theorem gain_exact {s : State} {a n p : Nat} {ps : List Nat}
    (h : CanIssue s a n p ps) (b : Nat) (c : Capability) (r : Nat)
    (he : Entitled (issue s n) b c r) :
    Entitled s b c r ∨ ((s.catalog.entry n).holder = b ∧
      (s.catalog.entry n).right = c ∧ (s.catalog.entry n).scope r) := by
  obtain ⟨k, ks, hl, ho, hc, hr⟩ := he
  have hi : s.catalog.issued k ∨ k = n := chain_issued hl.1
  cases hi with
  | inl old =>
    exact Or.inl ⟨k, ks, (old_live_iff s n k ks (h.afterAll k old)).mp hl, ho, hc, hr⟩
  | inr eq =>
    subst k
    exact Or.inr ⟨ho, hc, hr⟩

theorem no_privileged_gain {s : State} {a n p : Nat} {ps : List Nat}
    (h : CanIssue s a n p ps) (b : Nat) (c : Capability) (r : Nat)
    (hp : Privileged c) (he : Entitled (issue s n) b c r) : Entitled s b c r := by
  cases gain_exact h b c r he with
  | inl old => exact old
  | inr added => exact False.elim (h.ordinary (added.2.1.symm ▸ hp))

theorem no_manager (s : State) (a n p : Nat) (ps : List Nat)
    (h : ¬ Entitled s a .manage 0) : ¬ CanIssue s a n p ps :=
  fun v => h v.manager

theorem no_nondelegable (s : State) (a n p : Nat) (ps : List Nat)
    (h : ¬ (s.catalog.entry p).delegable) : ¬ CanIssue s a n p ps :=
  fun v => h v.canDelegate

theorem no_scope_expansion (s : State) (a n p : Nat) (ps : List Nat) (r : Nat)
    (hn : (s.catalog.entry n).scope r) (hp : ¬ (s.catalog.entry p).scope r) :
    ¬ CanIssue s a n p ps :=
  fun v => hp (v.attenuate r hn)

theorem no_self_issue {s : State} {a n p : Nat} {ps : List Nat}
    (h : (s.catalog.entry n).holder = a) : ¬ CanIssue s a n p ps :=
  fun v => v.distinct h.symm

theorem revoked_source (s : State) (a n p : Nat) (ps : List Nat)
    (h : s.revoked p) : ¬ CanIssue s a n p ps :=
  fun v => (v.source.2 p (chain_head v.source.1)).2.2 h

theorem replay_rejected (s : State) (a n p : Nat) (ps : List Nat) :
    ¬ CanIssue (issue s n) a n p ps :=
  fun v => v.fresh (Or.inr rfl)

theorem unsigned_rejected (auth : Approval) (s u : State) (a n p : Nat) (ps : List Nat)
    (h : ¬ auth s a n) : ¬ Step auth s a n p ps u :=
  fun v => h v.2.1

end KnotMesh.A03E

#print axioms KnotMesh.A03E.chain_issued
#print axioms KnotMesh.A03E.chain_preserved
#print axioms KnotMesh.A03E.live_preserved
#print axioms KnotMesh.A03E.chain_back_below
#print axioms KnotMesh.A03E.old_live_iff
#print axioms KnotMesh.A03E.new_live
#print axioms KnotMesh.A03E.new_entitlement
#print axioms KnotMesh.A03E.entitlement_preserved
#print axioms KnotMesh.A03E.gain_exact
#print axioms KnotMesh.A03E.no_privileged_gain
#print axioms KnotMesh.A03E.no_manager
#print axioms KnotMesh.A03E.no_nondelegable
#print axioms KnotMesh.A03E.no_scope_expansion
#print axioms KnotMesh.A03E.no_self_issue
#print axioms KnotMesh.A03E.revoked_source
#print axioms KnotMesh.A03E.replay_rejected
#print axioms KnotMesh.A03E.unsigned_rejected
