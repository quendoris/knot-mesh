import GroupHistory

namespace KnotMesh.A03H2

-- Typed exact-effect atoms. Scope sets, policy predicates and record
-- provenance will be refined separately; these are not wire tags.
structure GroupId where
  value : Nat
structure ChannelId where
  value : Nat
structure AdmissionId where
  value : Nat
structure RequestId where
  value : Nat
structure GrantId where
  value : Nat
structure EventId where
  value : Nat
inductive MediaKind where
  | voice | video | screen

inductive Effect where
  | inviteIssue (g : GroupId) (q : RequestId)
  | inviteCancelOther (g : GroupId) (q : RequestId)
  | admissionInspect (g : GroupId) (q : RequestId)
  | admissionApprove (g : GroupId) (q : RequestId)
  | membershipRemove (g : GroupId) (a : AdmissionId)
  | groupMetadataEdit (g : GroupId)
  | channelCreate (g : GroupId) (c : ChannelId)
  | channelMetadataEdit (g : GroupId) (c : ChannelId)
  | channelArchive (g : GroupId) (c : ChannelId)
  | channelRead (g : GroupId) (c : ChannelId)
  | channelHistoryRead (g : GroupId) (c : ChannelId) (first last : Nat)
  | messageSend (g : GroupId) (c : ChannelId)
  | attachmentSend (g : GroupId) (c : ChannelId)
  | messageHideOther (g : GroupId) (c : ChannelId) (m : EventId)
  | messagePin (g : GroupId) (c : ChannelId) (m : EventId)
  | voiceReceive (g : GroupId) (c : ChannelId)
  | voiceSend (g : GroupId) (c : ChannelId)
  | videoReceive (g : GroupId) (c : ChannelId)
  | videoSend (g : GroupId) (c : ChannelId)
  | screenReceive (g : GroupId) (c : ChannelId)
  | screenSend (g : GroupId) (c : ChannelId)
  | mediaSuppressOther (g : GroupId) (c : ChannelId) (a : AdmissionId) (k : MediaKind)
  | mediaDisconnectOther (g : GroupId) (c : ChannelId) (a : AdmissionId)
  | grantRevokeOther (g : GroupId) (k : GrantId)

-- A conservative projection of live authority. Budget 0 is use only;
-- issuing a child requires strict budget decrease. No constitutional
-- effects are included. This is not the A03-G concrete grant catalog.
structure State where
  born : Nat → Prop
  active : Nat → Prop
  held : Nat → Effect → Nat → Prop

structure WF (s : State) : Prop where
  activeBorn : ∀ a, s.active a → s.born a
  heldBorn : ∀ a e d, s.held a e d → s.born a

def Envelope (s : State) (C : Nat → Prop) (e : Effect) (d : Nat) : Prop :=
  ∃ a k, C a ∧ s.active a ∧ s.held a e k ∧ d ≤ k

inductive Action where
  | admit (a : Nat)
  | issue (a b : Nat) (e : Effect) (parent child : Nat)
  | withdraw (a : Nat) (e : Effect) (d : Nat)
  | retire (a : Nat)

-- Admission and negative operations are overapproximated, not complete
-- authorizers. In particular True here must never become a runtime API.
def Allowed (s : State) : Action → Prop
  | .admit a => ¬ s.born a
  | .issue a b e p d =>
    s.active a ∧ s.active b ∧ a ≠ b ∧ s.held a e p ∧ d < p
  | .withdraw _ _ _ => True
  | .retire _ => True

-- C covers all controlled slots including aliases not yet born.
-- Excludes fresh grants into C from outside C; does not exclude grants out.
-- Use the primitive recursor explicitly. In particular, do not compile
-- a catch-all Prop-valued match: the generated matcher may use propext.
-- Same four constructor reductions, same authorization semantics.
def Closed (C : Nat → Prop) (op : Action) : Prop :=
  Action.rec (motive := fun _ => Prop)
    (fun _ => True)
    (fun a b _ _ _ => C b → C a)
    (fun _ _ _ => True)
    (fun _ => True)
    op

def execute (s : State) : Action → State
  | .admit a =>
    { s with born := fun x => s.born x ∨ x = a
             active := fun x => s.active x ∨ x = a }
  | .issue _ b e _ d =>
    { s with held := fun x f k =>
        s.held x f k ∨ (x = b ∧ f = e ∧ k = d) }
  | .withdraw a e d =>
    { s with held := fun x f k =>
        s.held x f k ∧ ¬ (x = a ∧ f = e ∧ k = d) }
  | .retire a =>
    { s with active := fun x => s.active x ∧ x ≠ a }

def Step (C : Nat → Prop) (s : State) (op : Action) (u : State) : Prop :=
  Allowed s op ∧ Closed C op ∧ u = execute s op

theorem fresh_no_held (s : State) (w : WF s) (a : Nat) (h : ¬ s.born a)
    (e : Effect) (d : Nat) : ¬ s.held a e d :=
  fun hh => h (w.heldBorn a e d hh)

theorem zero_no_issue (s : State) (a b : Nat) (e : Effect) (d : Nat) :
    ¬ Allowed s (.issue a b e 0 d) :=
  fun h => Nat.not_lt_zero d h.2.2.2.2

theorem no_equal_budget (s : State) (a b : Nat) (e : Effect) (d : Nat) :
    ¬ Allowed s (.issue a b e d d) :=
  fun h => Nat.lt_irrefl d h.2.2.2.2

theorem exact_source (s : State) (a b : Nat) (e : Effect) (p d : Nat)
    (h : ¬ s.held a e p) : ¬ Allowed s (.issue a b e p d) :=
  fun v => h v.2.2.2.1

theorem wf_execute (s : State) (w : WF s) (op : Action)
    (h : Allowed s op) : WF (execute s op) := by
  cases op with
  | admit a =>
    constructor
    · intro x hx
      cases hx with
      | inl old => exact Or.inl (w.activeBorn x old)
      | inr eq => exact Or.inr eq
    · intro x e d hx
      exact Or.inl (w.heldBorn x e d hx)
  | issue a b e p d =>
    constructor
    · exact w.activeBorn
    · intro x f k hx
      cases hx with
      | inl old => exact w.heldBorn x f k old
      | inr added =>
        obtain ⟨eq, _, _⟩ := added
        subst x
        exact w.activeBorn b h.2.1
  | withdraw a e d =>
    exact ⟨w.activeBorn, fun x f k hx => w.heldBorn x f k hx.1⟩
  | retire a =>
    exact ⟨fun x hx => w.activeBorn x hx.1, w.heldBorn⟩

theorem born_preserved (s : State) (op : Action) (a : Nat)
    (h : s.born a) : (execute s op).born a := by
  cases op with
  | admit b => exact Or.inl h
  | issue a b e p d => exact h
  | withdraw b e d => exact h
  | retire b => exact h

theorem inactive_born_preserved (s : State) (op : Action) (a : Nat)
    (h : Allowed s op) (hb : s.born a) (hn : ¬ s.active a) :
    ¬ (execute s op).active a := by
  cases op with
  | admit b =>
    intro ha
    cases ha with
    | inl old => exact hn old
    | inr eq =>
      subst b
      exact h hb
  | issue x y e p d => exact hn
  | withdraw x e d => exact hn
  | retire x => exact fun ha => hn ha.1

theorem admit_envelope_iff (s : State) (w : WF s) (C : Nat → Prop)
    (b : Nat) (hf : ¬ s.born b) (e : Effect) (d : Nat) :
    Envelope (execute s (.admit b)) C e d ↔ Envelope s C e d := by
  constructor
  · intro he
    obtain ⟨a, k, hc, ha, hh, hd⟩ := he
    cases ha with
    | inl old => exact ⟨a, k, hc, old, hh, hd⟩
    | inr eq =>
      subst a
      exact False.elim (hf (w.heldBorn b e k hh))
  · intro he
    obtain ⟨a, k, hc, ha, hh, hd⟩ := he
    exact ⟨a, k, hc, Or.inl ha, hh, hd⟩

theorem envelope_back (s : State) (w : WF s) (C : Nat → Prop) (op : Action)
    (h : Allowed s op) (cl : Closed C op) (e : Effect) (d : Nat) :
    Envelope (execute s op) C e d → Envelope s C e d := by
  cases op with
  | admit b => exact (admit_envelope_iff s w C b h e d).mp
  | issue x y f p q =>
    intro he
    obtain ⟨a, k, hc, ha, hh, hd⟩ := he
    cases hh with
    | inl old => exact ⟨a, k, hc, ha, old, hd⟩
    | inr added =>
      obtain ⟨ae, ee, ke⟩ := added
      have hy : C y := Eq.ndrec (motive := fun z => C z) hc ae
      have dq : d ≤ q := Eq.ndrec (motive := fun z => d ≤ z) hd ke
      have src : s.held x e p :=
        Eq.ndrec (motive := fun z => s.held x z p) h.2.2.2.1 ee.symm
      exact ⟨x, p, cl hy, h.1, src,
        Nat.le_trans dq (Nat.le_of_lt h.2.2.2.2)⟩
  | withdraw x f q =>
    intro he
    obtain ⟨a, k, hc, ha, hh, hd⟩ := he
    exact ⟨a, k, hc, ha, hh.1, hd⟩
  | retire x =>
    intro he
    obtain ⟨a, k, hc, ha, hh, hd⟩ := he
    exact ⟨a, k, hc, ha.1, hh, hd⟩

theorem step_wf {C : Nat → Prop} {s u : State} {op : Action}
    (h : Step C s op u) (w : WF s) : WF u := by
  exact Eq.ndrec (motive := fun z => WF z)
    (wf_execute s w op h.1) h.2.2.symm

theorem step_envelope_back {C : Nat → Prop} {s u : State} {op : Action}
    (h : Step C s op u) (w : WF s) (e : Effect) (d : Nat) :
    Envelope u C e d → Envelope s C e d := by
  intro he
  exact envelope_back s w C op h.1 h.2.1 e d
    (Eq.ndrec (motive := fun z => Envelope z C e d) he h.2.2)

inductive History (C : Nat → Prop) : State → State → Prop where
  | nil (s : State) : History C s s
  | cons {s u v : State} {op : Action} :
    Step C s op u → History C u v → History C s v

theorem history_wf {C : Nat → Prop} {s u : State}
    (h : History C s u) : WF s → WF u := by
  induction h with
  | nil => exact fun w => w
  | cons st _ ih => exact fun w => ih (step_wf st w)

theorem history_envelope_back {C : Nat → Prop} {s u : State}
    (h : History C s u) (e : Effect) (d : Nat) :
    WF s → Envelope u C e d → Envelope s C e d := by
  induction h with
  | nil => exact fun _ he => he
  | cons st _ ih =>
    intro w he
    exact step_envelope_back st w e d (ih (step_wf st w) he)

theorem history_no_new_effect {C : Nat → Prop} {s u : State}
    (h : History C s u) (w : WF s) (e : Effect) (d : Nat)
    (hn : ¬ Envelope s C e d) : ¬ Envelope u C e d :=
  fun he => hn (history_envelope_back h e d w he)

theorem step_born {C : Nat → Prop} {s u : State} {op : Action}
    (h : Step C s op u) (a : Nat) (hb : s.born a) : u.born a := by
  exact Eq.ndrec (motive := fun z : State => z.born a)
    (born_preserved s op a hb) h.2.2.symm

theorem history_inactive_born {C : Nat → Prop} {s u : State}
    (h : History C s u) (a : Nat) :
    s.born a → (¬ s.active a) → ¬ u.active a := by
  induction h with
  | nil => exact fun _ hn => hn
  | cons st _ ih =>
    intro hb hn
    exact ih (step_born st a hb)
      (Eq.ndrec (motive := fun z : State => ¬ z.active a)
        (inactive_born_preserved _ _ a st.1 hb hn) st.2.2.symm)

end KnotMesh.A03H2

-- Definition-level probes: distinguish inherited dependencies from proofs.
#print axioms KnotMesh.A03H2.Action.rec
#print axioms KnotMesh.A03H2.Allowed
#print axioms KnotMesh.A03H2.Closed
#print axioms KnotMesh.A03H2.execute
#print axioms KnotMesh.A03H2.Envelope
#print axioms KnotMesh.A03H2.Step
#print axioms KnotMesh.A03H2.History

#print axioms KnotMesh.A03H2.fresh_no_held
#print axioms KnotMesh.A03H2.zero_no_issue
#print axioms KnotMesh.A03H2.no_equal_budget
#print axioms KnotMesh.A03H2.exact_source
#print axioms KnotMesh.A03H2.wf_execute
#print axioms KnotMesh.A03H2.born_preserved
#print axioms KnotMesh.A03H2.inactive_born_preserved
#print axioms KnotMesh.A03H2.admit_envelope_iff
#print axioms KnotMesh.A03H2.envelope_back
#print axioms KnotMesh.A03H2.step_wf
#print axioms KnotMesh.A03H2.step_envelope_back
#print axioms KnotMesh.A03H2.history_wf
#print axioms KnotMesh.A03H2.history_envelope_back
#print axioms KnotMesh.A03H2.history_no_new_effect
#print axioms KnotMesh.A03H2.step_born
#print axioms KnotMesh.A03H2.history_inactive_born
