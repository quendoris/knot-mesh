import GroupHistory

namespace KnotMesh.A03H4

universe u v

-- Abstract typed locations. Keys may include authorization dependencies,
-- epochs and external obligations, not just fields of the visible group.
-- This is a sufficient criterion, not an instantiated A03-G/H2 bridge.
abbrev Store (Key : Type u) (Value : Key → Type v) :=
  (k : Key) → Value k

def SameOn {Key : Type u} {Value : Key → Type v}
    (r : Key → Prop) (s t : Store Key Value) : Prop :=
  ∀ k, r k → s k = t k

structure Op (Key : Type u) (Value : Key → Type v) where
  reads : Key → Prop
  writes : Key → Prop
  valid : Store Key Value → Prop
  run : Store Key Value → Store Key Value
  guardStable : ∀ {s t}, SameOn reads s t → valid s → valid t
  frame : ∀ s k, ¬ writes k → run s k = s k
  resultStable : ∀ {s t}, SameOn reads s t →
    ∀ k, writes k → run s k = run t k

structure Independent {Key : Type u} {Value : Key → Type v}
    (a b : Op Key Value) : Prop where
  aWrite_bRead : ∀ k, a.writes k → ¬ b.reads k
  bWrite_aRead : ∀ k, b.writes k → ¬ a.reads k
  writeWrite : ∀ k, a.writes k → ¬ b.writes k

theorem preserves_reads {Key : Type u} {Value : Key → Type v}
    (a b : Op Key Value)
    (h : ∀ k, a.writes k → ¬ b.reads k)
    (s : Store Key Value) : SameOn b.reads s (a.run s) :=
  fun k hr => (a.frame s k (fun hw => h k hw hr)).symm

theorem mutually_valid {Key : Type u} {Value : Key → Type v}
    (a b : Op Key Value) (h : Independent a b)
    (s : Store Key Value) (ha : a.valid s) (hb : b.valid s) :
    b.valid (a.run s) ∧ a.valid (b.run s) :=
  ⟨b.guardStable (preserves_reads a b h.aWrite_bRead s) hb,
   a.guardStable (preserves_reads b a h.bWrite_aRead s) ha⟩

-- Pointwise equality deliberately avoids function extensionality.
-- Membership in each write footprint is explicitly decidable:
-- no classical choice or implicit excluded middle.
theorem semantic_diamond {Key : Type u} {Value : Key → Type v}
    (a b : Op Key Value) (h : Independent a b)
    (da : ∀ k, Decidable (a.writes k))
    (db : ∀ k, Decidable (b.writes k))
    (s : Store Key Value) :
    ∀ k, b.run (a.run s) k = a.run (b.run s) k := by
  have ab := preserves_reads a b h.aWrite_bRead s
  have ba := preserves_reads b a h.bWrite_aRead s
  intro k
  cases da k with
  | isTrue ha =>
    exact (b.frame (a.run s) k (h.writeWrite k ha)).trans
      (a.resultStable ba k ha)
  | isFalse hna =>
    cases db k with
    | isTrue hb =>
      exact (b.resultStable ab k hb).symm.trans
        (a.frame (b.run s) k hna).symm
    | isFalse hnb =>
      exact ((b.frame (a.run s) k hnb).trans
        (a.frame s k hna)).trans
        ((a.frame (b.run s) k hna).trans
          (b.frame s k hnb)).symm

-- An independent semantic action is NOT an independently finalizable
-- signed transaction. A03-G binds its transaction to one revision.
theorem same_base_not_reusable
    {auth : KnotMesh.A03G.Approval} {s : KnotMesh.A03G.Ledger}
    {b : KnotMesh.A03G.Tx} (a : KnotMesh.A03G.Tx)
    (hb : KnotMesh.A03G.Valid auth s b) :
    ¬ KnotMesh.A03G.Valid auth (KnotMesh.A03G.execute s a) b :=
  fun h => Nat.ne_of_lt (Nat.lt_succ_self s.revision)
    (hb.sameRevision.symm.trans h.sameRevision)

end KnotMesh.A03H4

#print axioms KnotMesh.A03H4.preserves_reads
#print axioms KnotMesh.A03H4.mutually_valid
#print axioms KnotMesh.A03H4.semantic_diamond
#print axioms KnotMesh.A03H4.same_base_not_reusable
