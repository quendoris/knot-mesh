# A01 formal kernel — first candidate

Lean source: Policy.lean, 14 theorem declarations and individual #print axioms queries. No sorry or explicit axiom declarations in the draft. Lean is not installed in the authoring container; compilation and transitive axiom audit are **pending**, not asserted. Target Lean 4.36.0 (existing workstation toolchain), no Mathlib dependency. Run from repository root:

    lean architecture/formal/Policy.lean

If multiple toolchains are present, select Lean 4.36.0 explicitly. Do not count declarations as established theorems until elaboration succeeds and axiom output is reviewed.

Finite independent Python reference:

    python -B architecture/formal/check_policy.py

Local container output: PASS forests=120 cases=96000 examples=6. Tested file SHA-256 5e5e4785c8e35fbfc6a7989ca5955a84e6ce334930f9e4a9b4a0d1a0cbe65ee4. Enumerates all five-node forests in fixed birth order (each parent earlier or absent), actor/target and 32 flag combinations; same-actor cases may repeat equivalent states. Only this bounded rule and non-cascade set update checked. Not an exhaustive state-machine model, independent cryptographic test or Lean proof.

Next obligations: validated construction of ancestry (strictly earlier, acyclic, transitive), admission uniqueness, append-only/replay state, grant attenuation and revocation, policy transition preservation, protected governance/reconfiguration, fixed-config quorum intersection, durable locking and finality, epoch-install correspondence, causal history and runtime refinement. Scope explicitly excludes consensus implementation, crypto primitives, distributed liveness and whole-system security. Proposed decisions subject to review.
