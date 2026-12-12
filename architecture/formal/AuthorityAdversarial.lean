import ConcreteEnvelope

namespace KnotMesh.A03H5B

open KnotMesh.A03 (Capability Privileged)
open KnotMesh.A03D

-- Fixed finite candidate universe. Only IDs 0,1,2 are initially issued.
-- 0: manager; 1,2: disjoint invite roots; 3: valid child of 1;
-- 4,5: attempted union, with parent 1 or 2 respectively.
def root (c : Capability) (scope : Nat → Prop) : Grant :=
  ⟨none, 0, 0, c, scope, True⟩

def child (p : Nat) (scope : Nat → Prop) : Grant :=
  ⟨some p, 0, 1, .invite, scope, False⟩

def entry (n : Nat) : Grant :=
  if n = 0 then root .manage (fun r => r = 0)
  else if n = 1 then root .invite (fun r => r = 10)
  else if n = 2 then root .invite (fun r => r = 11)
  else if n = 3 then child 1 (fun r => r = 10)
  else if n = 4 then child 1 (fun r => r = 10 ∨ r = 11)
  else child 2 (fun r => r = 10 ∨ r = 11)

def roots (n : Nat) : Prop := n = 0 ∨ n = 1 ∨ n = 2

def initial : KnotMesh.A03G.Body :=
  { next := 2
    active := fun a => a < 2
    identity := fun a => a
    lineage := fun _ => []
    protectedMember := fun _ => False
    catalog := ⟨entry, roots, roots⟩
    revoked := fun _ => False }

abbrev st := KnotMesh.A03G.grants initial

theorem initial_wf : KnotMesh.A03G.WF initial := by
  constructor
  · constructor
    · intro x hx
      exact hx
    · intro x _ y hy
      cases hy
    · intro x y _ _ he
      exact he
  · intro k hk
    change roots k at hk
    rcases hk with rfl | rfl | rfl
    all_goals exact ⟨(by decide : 0 < 2), (by decide : 0 < 2)⟩

theorem root_live (n : Nat) (hi : roots n)
    (parent : (entry n).parent = none)
    (av : Available st n) : Live st n [n] := by
  refine ⟨Chain.root hi hi parent, ?_⟩
  intro k hk
  cases hk with
  | head => exact av
  | tail _ ht => cases ht

theorem manager_live : Live st 0 [0] :=
  root_live 0 (Or.inl rfl) rfl
    ⟨(by decide : 0 < 2), (by decide : 0 < 2), fun h => h⟩

theorem left_live : Live st 1 [1] :=
  root_live 1 (Or.inr (Or.inl rfl)) rfl
    ⟨(by decide : 0 < 2), (by decide : 0 < 2), fun h => h⟩

theorem right_live : Live st 2 [2] :=
  root_live 2 (Or.inr (Or.inr rfl)) rfl
    ⟨(by decide : 0 < 2), (by decide : 0 < 2), fun h => h⟩

theorem manager_right : Entitled st 0 .manage 0 :=
  ⟨0, [0], manager_live, rfl, rfl, rfl⟩

theorem two_separate_rights : Entitled st 0 .invite 10 ∧ Entitled st 0 .invite 11 :=
  ⟨⟨1, [1], left_live, rfl, rfl, rfl⟩,
   ⟨2, [2], right_live, rfl, rfl, rfl⟩⟩

theorem recipient_initially_empty (c : Capability) (r : Nat) :
    ¬ Entitled st 1 c r := by
  intro he
  obtain ⟨n, ps, hl, holder, _, _⟩ := he
  have hi : roots n := KnotMesh.A03E.chain_issued hl.1
  rcases hi with rfl | rfl | rfl
  all_goals exact (by decide : 0 ≠ 1) holder

theorem valid_issue : KnotMesh.A03E.CanIssue st 0 3 1 [1] := by
  refine {
    manager := manager_right
    actorActive := (by decide : 0 < 2)
    source := left_live
    fresh := ?_
    afterAll := ?_
    older := (by decide : 1 < 3)
    notRevoked := fun h => h
    parentMatches := rfl
    issuer := rfl
    ownsSource := rfl
    targetActive := (by decide : 1 < 2)
    distinct := (by decide : 0 ≠ 1)
    canDelegate := True.intro
    sameRight := rfl
    ordinary := ?_
    attenuate := fun _ h => h }
  · intro h
    change roots 3 at h
    rcases h with h | h | h
    · exact (by decide : 3 ≠ 0) h
    · exact (by decide : 3 ≠ 1) h
    · exact (by decide : 3 ≠ 2) h
  · intro k h
    change roots k at h
    rcases h with rfl | rfl | rfl
    all_goals decide
  · intro h
    change Capability.invite = .manage ∨ Capability.invite = .governance at h
    cases h with
    | inl h => cases h
    | inr h => cases h

theorem union_left_rejected : ¬ KnotMesh.A03E.CanIssue st 0 4 1 [1] :=
  fun h => (by decide : 11 ≠ 10) (h.attenuate 11 (Or.inr rfl))

theorem union_right_rejected : ¬ KnotMesh.A03E.CanIssue st 0 5 2 [2] :=
  fun h => (by decide : 10 ≠ 11) (h.attenuate 10 (Or.inl rfl))

def ledger0 : KnotMesh.A03G.Ledger := ⟨initial, 7, 0, fun _ => False⟩
def issueTx : KnotMesh.A03G.Tx := ⟨7, 0, 100, .govern (.issue 0 3 1 [1])⟩
def ledger1 := KnotMesh.A03G.execute ledger0 issueTx
def revokeTx : KnotMesh.A03G.Tx := ⟨7, 1, 101, .govern (.revoke 0 1)⟩
def ledger2 := KnotMesh.A03G.execute ledger1 revokeTx

-- Explicit two-transaction authorization fixture, not signature verification.
def auth : KnotMesh.A03G.Approval := fun s t =>
  (s = ledger0 ∧ t = issueTx) ∨ (s = ledger1 ∧ t = revokeTx)

theorem issue_step : KnotMesh.A03G.Step auth ledger0 issueTx ledger1 :=
  ⟨⟨rfl, rfl, fun h => h, valid_issue, Or.inl ⟨rfl, rfl⟩⟩, rfl⟩

theorem recipient_gains :
    Entitled (KnotMesh.A03G.grants ledger1.body) 1 .invite 10 :=
  KnotMesh.A03E.new_entitlement valid_issue 10 rfl

theorem external_import_detected :
    ¬ KnotMesh.A03H5A.NoImport (fun a => a = 1) initial issueTx.action :=
  fun h => (by decide : 0 ≠ 1) (h 0 3 1 [1] rfl rfl)

theorem revoke_step : KnotMesh.A03G.Step auth ledger1 revokeTx ledger2 := by
  refine ⟨⟨rfl, rfl, ?_, ?_, Or.inr ⟨rfl, rfl⟩⟩, rfl⟩
  · intro h
    change False ∨ 101 = 100 at h
    cases h with
    | inl bad => exact bad
    | inr bad => exact (by decide : 101 ≠ 100) bad
  · refine ⟨(by decide : 0 < 2), Or.inl (Or.inr (Or.inl rfl)),
      (fun h => h), valid_issue.ordinary, Or.inl rfl⟩

theorem real_history : KnotMesh.A03G.History auth ledger0 ledger2 :=
  .cons issue_step (.cons revoke_step (.nil _))

theorem final_wf : KnotMesh.A03G.WF ledger2.body :=
  KnotMesh.A03G.history_wf real_history initial_wf

theorem child_path_revoked :
    ¬ Live (KnotMesh.A03G.grants ledger2.body) 3 [3, 1] :=
  revoke_descendant (KnotMesh.A03G.grants ledger1.body) 1 3 [3, 1]
    (List.Mem.tail 3 (List.Mem.head []))

theorem independent_right_survives :
    Entitled (KnotMesh.A03G.grants ledger2.body) 0 .invite 11 := by
  refine alternate_survives (KnotMesh.A03G.grants ledger1.body) 1 0 2 [2]
    .invite 11 (KnotMesh.A03E.live_preserved st 3 2 [2] right_live) ?_ rfl rfl rfl
  -- Avoid dependent case elimination on the impossible index 1 ∈ [2].
  -- Induct on membership in an arbitrary list instead, with a
  -- primitive recursive invariant saying every element is 2.
  have member_eq : ∀ {a : Nat} {xs : List Nat}, a ∈ xs →
      List.rec (motive := fun _ : List Nat => Prop) True
        (fun x _ rest => x = 2 ∧ rest) xs → a = 2 := by
    intro a xs hm
    induction hm with
    | head => exact fun hall => hall.1
    | tail _ _ ih => exact fun hall => ih hall.2
  intro h
  exact (by decide : 1 ≠ 2) (member_eq h ⟨rfl, True.intro⟩)

theorem replay_rejected : ¬ KnotMesh.A03G.Valid auth ledger2 issueTx :=
  KnotMesh.A03G.history_replay issue_step (.cons revoke_step (.nil _))

-- Test H5A itself on a nonempty closed history, with a missing scoped right.
theorem closed_history :
    KnotMesh.A03H5A.ClosedHistory auth (fun _ => True) ledger0 ledger2 :=
  .cons ⟨issue_step, fun _ _ _ _ _ _ => True.intro⟩
    (.cons ⟨revoke_step, fun _ _ _ _ _ _ => True.intro⟩ (.nil _))

theorem absent_scope_initial :
    ¬ KnotMesh.A03H5A.Envelope initial (fun _ => True) .invite 12 := by
  intro he
  obtain ⟨a, _, n, ps, hl, _, _, scope⟩ := he
  have hi : roots n := KnotMesh.A03E.chain_issued hl.1
  rcases hi with rfl | rfl | rfl
  · exact (by decide : 12 ≠ 0) scope
  · exact (by decide : 12 ≠ 10) scope
  · exact (by decide : 12 ≠ 11) scope

theorem absent_scope_final :
    ¬ KnotMesh.A03H5A.Envelope ledger2.body (fun _ => True) .invite 12 :=
  KnotMesh.A03H5A.history_no_new_right closed_history initial_wf .invite 12 absent_scope_initial

end KnotMesh.A03H5B

-- Dependency probes for the independent-right witness.
#print axioms List.Mem.rec
#print axioms List.rec
#print axioms KnotMesh.A03D.alternate_survives
#print axioms KnotMesh.A03E.live_preserved

#print axioms KnotMesh.A03H5B.initial_wf
#print axioms KnotMesh.A03H5B.root_live
#print axioms KnotMesh.A03H5B.manager_live
#print axioms KnotMesh.A03H5B.left_live
#print axioms KnotMesh.A03H5B.right_live
#print axioms KnotMesh.A03H5B.manager_right
#print axioms KnotMesh.A03H5B.two_separate_rights
#print axioms KnotMesh.A03H5B.recipient_initially_empty
#print axioms KnotMesh.A03H5B.valid_issue
#print axioms KnotMesh.A03H5B.union_left_rejected
#print axioms KnotMesh.A03H5B.union_right_rejected
#print axioms KnotMesh.A03H5B.issue_step
#print axioms KnotMesh.A03H5B.recipient_gains
#print axioms KnotMesh.A03H5B.external_import_detected
#print axioms KnotMesh.A03H5B.revoke_step
#print axioms KnotMesh.A03H5B.real_history
#print axioms KnotMesh.A03H5B.final_wf
#print axioms KnotMesh.A03H5B.child_path_revoked
#print axioms KnotMesh.A03H5B.independent_right_survives
#print axioms KnotMesh.A03H5B.replay_rejected
#print axioms KnotMesh.A03H5B.closed_history
#print axioms KnotMesh.A03H5B.absent_scope_initial
#print axioms KnotMesh.A03H5B.absent_scope_final
