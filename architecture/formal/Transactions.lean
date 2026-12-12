import Policy

namespace KnotMesh.A02

open KnotMesh.A01

-- Abstract logical state; revision is NOT a cryptographic parent digest.
-- Only removal is modeled. Epoch is a logical counter, not a key.
structure State where
  group : Nat
  revision : Nat
  epoch : Nat
  snapshot : Snapshot
  used : Nat → Prop

structure Tx where
  group : Nat
  base : Nat
  nonce : Nat
  actor : AdmissionId
  target : AdmissionId

def Valid (s : State) (t : Tx) : Prop :=
  t.group = s.group ∧ t.base = s.revision ∧ ¬ s.used t.nonce ∧
    CanRemove s.snapshot t.actor t.target

def execute (s : State) (t : Tx) : State :=
  { s with
    revision := s.revision + 1
    epoch := s.epoch + 1
    snapshot := deactivate s.snapshot t.target
    used := fun n => s.used n ∨ n = t.nonce }

-- execute is a mathematical state update, not a public unchecked API.
def Step (s : State) (t : Tx) (u : State) : Prop :=
  Valid s t ∧ u = execute s t

theorem wrong_group (s : State) (t : Tx) (h : t.group ≠ s.group) :
    ¬ Valid s t := fun v => h v.1

theorem wrong_revision (s : State) (t : Tx) (h : t.base ≠ s.revision) :
    ¬ Valid s t := fun v => h v.2.1

theorem reused_nonce (s : State) (t : Tx) (h : s.used t.nonce) :
    ¬ Valid s t := fun v => v.2.2.1 h

theorem authorized_step (s u : State) (t : Tx) (h : Step s t u) :
    CanRemove s.snapshot t.actor t.target :=
  h.1.2.2.2

theorem deterministic (s u v : State) (t : Tx)
    (h : Step s t u) (k : Step s t v) : u = v :=
  h.2.trans k.2.symm

theorem advances (s u : State) (t : Tx) (h : Step s t u) :
    u.revision = s.revision + 1 ∧ u.epoch = s.epoch + 1 := by
  rw [h.2]
  exact ⟨rfl, rfl⟩

theorem nonce_recorded (s u : State) (t : Tx) (h : Step s t u) :
    u.used t.nonce := by
  rw [h.2]
  exact Or.inr rfl

theorem nonce_preserved (s u : State) (t : Tx) (n : Nat)
    (h : Step s t u) (hu : s.used n) : u.used n := by
  rw [h.2]
  exact Or.inl hu

theorem replay_rejected (s u : State) (t : Tx) (h : Step s t u) :
    ¬ Valid u t :=
  reused_nonce u t (nonce_recorded s u t h)

theorem removal_effective (s u : State) (t : Tx) (h : Step s t u) :
    ¬ u.snapshot.active t.target := by
  rw [h.2]
  exact deactivated s.snapshot t.target

theorem other_member_preserved (s u : State) (t : Tx) (x : AdmissionId)
    (h : Step s t u) (hne : x ≠ t.target) :
    u.snapshot.active x ↔ s.snapshot.active x := by
  rw [h.2]
  exact no_cascade s.snapshot t.target x hne

theorem cannot_resurrect (s u : State) (t : Tx) (x : AdmissionId)
    (h : Step s t u) (hx : ¬ s.snapshot.active x) :
    ¬ u.snapshot.active x := by
  rw [h.2]
  exact fun p => hx p.1

-- A block is a sequence of checked transitions, not a consensus certificate.
inductive Steps : State → List Tx → State → Prop where
  | nil (s : State) : Steps s [] s
  | cons {s u v : State} {t : Tx} {ts : List Tx} :
      Step s t u → Steps u ts v → Steps s (t :: ts) v

def ValidBlock (s : State) (ts : List Tx) (u : State) : Prop :=
  ts ≠ [] ∧ Steps s ts u

theorem history_preserves_used {s u : State} {ts : List Tx}
    (h : Steps s ts u) (n : Nat) (hn : s.used n) : u.used n := by
  induction h with
  | nil => exact hn
  | cons hs _ ih => exact ih (nonce_preserved _ _ _ n hs hn)

theorem history_no_resurrection {s u : State} {ts : List Tx}
    (h : Steps s ts u) (x : AdmissionId) (hx : ¬ s.snapshot.active x) :
    ¬ u.snapshot.active x := by
  induction h with
  | nil => exact hx
  | cons hs _ ih => exact ih (cannot_resurrect _ _ _ x hs hx)

theorem history_replay_rejected {s u v : State} {ts : List Tx}
    (t : Tx) (h : Step s t u) (hs : Steps u ts v) : ¬ Valid v t :=
  reused_nonce v t (history_preserves_used hs t.nonce (nonce_recorded s u t h))

-- Conditional certificate safety: the honest intersection and persistent
-- non-equivocation premises must be established by a consensus protocol.
theorem certificate_agreement (left right : Nat) (signs : Nat → Nat → Prop)
    (honest : Nat → Prop)
    (intersection : ∃ w, honest w ∧ signs w left ∧ signs w right)
    (lock : ∀ w a b, honest w → signs w a → signs w b → a = b) :
    left = right := by
  obtain ⟨w, hw, hl, hr⟩ := intersection
  exact lock w left right hw hl hr

end KnotMesh.A02

#print axioms KnotMesh.A02.wrong_group
#print axioms KnotMesh.A02.wrong_revision
#print axioms KnotMesh.A02.reused_nonce
#print axioms KnotMesh.A02.authorized_step
#print axioms KnotMesh.A02.deterministic
#print axioms KnotMesh.A02.advances
#print axioms KnotMesh.A02.nonce_recorded
#print axioms KnotMesh.A02.nonce_preserved
#print axioms KnotMesh.A02.replay_rejected
#print axioms KnotMesh.A02.removal_effective
#print axioms KnotMesh.A02.other_member_preserved
#print axioms KnotMesh.A02.cannot_resurrect
#print axioms KnotMesh.A02.history_preserves_used
#print axioms KnotMesh.A02.history_no_resurrection
#print axioms KnotMesh.A02.history_replay_rejected
#print axioms KnotMesh.A02.certificate_agreement
