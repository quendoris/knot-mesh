import AuthorityEnvelope
import OperationIndependence

namespace KnotMesh.A03H5A

open KnotMesh.A03 (Capability)
open KnotMesh.A03D

abbrev Body := KnotMesh.A03G.Body
abbrev Action := KnotMesh.A03G.Action
abbrev Ledger := KnotMesh.A03G.Ledger
abbrev Tx := KnotMesh.A03G.Tx
abbrev Approval := KnotMesh.A03G.Approval

-- Concrete coarse-capability envelope, not the typed effects / numeric
-- delegation budgets of H2. Coalition membership covers future slots too.
def Envelope (b : Body) (C : Nat → Prop) (c : Capability) (r : Nat) : Prop :=
  ∃ a, C a ∧ Entitled (KnotMesh.A03G.grants b) a c r

-- A closure assumption on admitted actions, not on an asserted outcome.
-- Incoming issuance from outside C is excluded; outgoing issuance is allowed.
def NoImport (C : Nat → Prop) (b : Body) (op : Action) : Prop :=
  ∀ a n p (ps : List Nat), op = .govern (.issue a n p ps) →
    C (b.catalog.entry n).holder → C a

-- Any newly effective scoped right is backed by the exact live parent
-- held by the actor, not by the manager permission or a union of grants.
theorem issue_source {s : KnotMesh.A03D.State} {a n p : Nat} {ps : List Nat}
    (h : KnotMesh.A03E.CanIssue s a n p ps) (c : Capability) (r : Nat)
    (hc : (s.catalog.entry n).right = c) (hr : (s.catalog.entry n).scope r) :
    Entitled s a c r :=
  ⟨p, ps, h.source, h.ownsSource, h.sameRight.symm.trans hc, h.attenuate r hr⟩

theorem issue_envelope_back {s : KnotMesh.A03D.State} {a n p : Nat} {ps : List Nat}
    (h : KnotMesh.A03E.CanIssue s a n p ps) (C : Nat → Prop)
    (closed : C (s.catalog.entry n).holder → C a)
    (c : Capability) (r : Nat)
    (he : ∃ b, C b ∧ Entitled (KnotMesh.A03E.issue s n) b c r) :
    ∃ b, C b ∧ Entitled s b c r := by
  obtain ⟨b, hb, right⟩ := he
  cases KnotMesh.A03E.gain_exact h b c r right with
  | inl old => exact ⟨b, hb, old⟩
  | inr added =>
    have target : C (s.catalog.entry n).holder :=
      Eq.ndrec (motive := fun x => C x) hb added.1.symm
    exact ⟨a, closed target, issue_source h c r added.2.1 added.2.2⟩

theorem body_envelope_back (b : Body) (w : KnotMesh.A03G.WF b)
    (C : Nat → Prop) (op : Action)
    (h : KnotMesh.A03G.Allowed b op) (closed : NoImport C b op)
    (c : Capability) (r : Nat) :
    Envelope (KnotMesh.A03G.applyAction b op) C c r → Envelope b C c r := by
  intro he
  cases op with
  | admit p i j =>
    obtain ⟨a, ha, right⟩ := he
    exact ⟨a, ha, (KnotMesh.A03G.join_entitlement_iff b w p j a c r).mp right⟩
  | govern g =>
    cases g with
    | issue a n p ps =>
      exact issue_envelope_back h C (closed a n p ps rfl) c r he
    | revoke a k =>
      obtain ⟨x, hx, right⟩ := he
      exact ⟨x, hx, revoke_no_gain (KnotMesh.A03G.grants b) k x c r right⟩
    | retire a t =>
      obtain ⟨x, hx, right⟩ := he
      exact ⟨x, hx, retire_no_gain (KnotMesh.A03G.grants b) t x c r right⟩

def ClosedStep (auth : Approval) (C : Nat → Prop)
    (s : Ledger) (t : Tx) (u : Ledger) : Prop :=
  KnotMesh.A03G.Step auth s t u ∧ NoImport C s.body t.action

theorem step_envelope_back {auth : Approval} {C : Nat → Prop}
    {s u : Ledger} {t : Tx} (h : ClosedStep auth C s t u)
    (w : KnotMesh.A03G.WF s.body) (c : Capability) (r : Nat) :
    Envelope u.body C c r → Envelope s.body C c r := by
  intro he
  exact body_envelope_back s.body w C t.action h.1.1.permit h.2 c r
    (Eq.ndrec (motive := fun z : Ledger => Envelope z.body C c r) he h.1.2)

inductive ClosedHistory (auth : Approval) (C : Nat → Prop) : Ledger → Ledger → Prop where
  | nil (s : Ledger) : ClosedHistory auth C s s
  | cons {s u v : Ledger} {t : Tx} :
    ClosedStep auth C s t u → ClosedHistory auth C u v → ClosedHistory auth C s v

theorem forget_closure {auth : Approval} {C : Nat → Prop} {s u : Ledger}
    (h : ClosedHistory auth C s u) : KnotMesh.A03G.History auth s u := by
  induction h with
  | nil => exact KnotMesh.A03G.History.nil _
  | cons st _ ih => exact KnotMesh.A03G.History.cons st.1 ih

theorem history_envelope_back {auth : Approval} {C : Nat → Prop} {s u : Ledger}
    (h : ClosedHistory auth C s u) (c : Capability) (r : Nat) :
    KnotMesh.A03G.WF s.body → Envelope u.body C c r → Envelope s.body C c r := by
  induction h with
  | nil => exact fun _ he => he
  | cons st _ ih =>
    intro w he
    exact step_envelope_back st w c r (ih (KnotMesh.A03G.step_wf st.1 w) he)

theorem history_no_new_right {auth : Approval} {C : Nat → Prop} {s u : Ledger}
    (h : ClosedHistory auth C s u) (w : KnotMesh.A03G.WF s.body)
    (c : Capability) (r : Nat) (hn : ¬ Envelope s.body C c r) :
    ¬ Envelope u.body C c r :=
  fun he => hn (history_envelope_back h c r w he)

end KnotMesh.A03H5A

#print axioms KnotMesh.A03H5A.Envelope
#print axioms KnotMesh.A03H5A.NoImport
#print axioms KnotMesh.A03H5A.ClosedStep
#print axioms KnotMesh.A03H5A.ClosedHistory
#print axioms KnotMesh.A03H5A.issue_source
#print axioms KnotMesh.A03H5A.issue_envelope_back
#print axioms KnotMesh.A03H5A.body_envelope_back
#print axioms KnotMesh.A03H5A.step_envelope_back
#print axioms KnotMesh.A03H5A.forget_closure
#print axioms KnotMesh.A03H5A.history_envelope_back
#print axioms KnotMesh.A03H5A.history_no_new_right
