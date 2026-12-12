# A03-E — checked grant issuance

Status: separate draft formal slice extending A03-D; not integrated with A03-C. 98 previous named declarations accepted on operator evidence. Existing proof files and network experiments unchanged.

## Model

Use an immutable universe of candidate grant records. Only records in catalog.issued can occur in a valid path. This is a logical abstraction of append-only issuance, not a requirement to preallocate or publish future grants. An executable append-only catalog must later refine it. New issuance must be fresh, strictly later than every issued record, and not already revoked. It must name one existing live source path. The active issuer must be the holder of that source, possess effective Manage on abstract group resource 0, and target a distinct active admission. Source must permit delegation, capability must be identical and ordinary (not Manage or Governance), and scope must be a subset of that source. A source that does not permit delegation cannot produce any child, irrespective of the requested child delegation flag. A new record cannot be an anchor root because it must have a parent. Root creation is not modeled. Group resource 0 is a placeholder, not a chosen wire identifier.

Approval is an abstract premise over exact state, actor and candidate ID; no real signatures, context binding or consensus. Only Step represents authorized issuance. The manager entitlement is checked at issuance; continuous dependence is on the explicitly named source grant path, not on every independent authorization used at creation. Revoking the manager permission alone therefore does not retroactively cancel an unrelated grant already issued lawfully. This is a provisional policy choice for review. No automatic reparenting, no implicit union of sources, no emergency elevation.

The new theorem gain_exact says every effective entitlement after a permitted issue was either already present or is covered by the new record's holder, capability and scope. Together with new_entitlement and entitlement_preserved it bounds the exact change, including idempotent issuance. Existing older paths are preserved in both directions. No fresh privileged entitlement, out-of-order backfill, replay of the same issued slot or unsigned Step. A03-D remains responsible for withdrawal semantics. Full history interleaving, dynamic catalog construction, revocation authorization, membership/epoch/revision binding and actual signature verification are not established here.

## Validation

Issuance.lean: 17 draft named theorem declarations and individual axiom queries; no sorry or explicit axiom declarations. Lean not installed in authoring container; compilation and transitive axiom audit pending. If successful, total accepted named declarations becomes 115.

Actual Python run:
    PASS states=768 proposals=995328 accepted=276 rejected=995052 replay=276 withdrawals=276 out_of_order=1

Finite fixture: three authorized roots (Manage and two independent Invite sources), three admission IDs, two resources, all activity and revocation masks, varying source scopes/delegation, parent/issuer/holder/capability/child scope/child delegation/approval. Direct independent Boolean oracle for this fixed fixture; all accepted proposals checked for exact path and entitlement delta, replay rejection and dependent withdrawal. Separate older-slot backfill rejection. Not a full history exploration or cryptographic proof, no Python/Lean correspondence theorem.

Python SHA-256: faccee845b8b53016017e355e7741e6e36bd7778eeb8a0be96e8d8e57951083b
Python git blob: faf4a708d19cd5c4b4a07bf6358276906a47828f (matches tested source).
Lean git blob: 979b5544bd2a5cb0c95c5c82ff8c8d0f566193e3 (verified published content).

Run from repository root:

    python -B architecture/formal/check_issuance.py
    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      export LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}"
      for module in Policy Authority Delegation; do
        lean -o "$tmp/$module.olean" "architecture/formal/$module.lean"
      done
      lean architecture/formal/Issuance.lean
    )

Require successful exit and all 17 A03E queries reporting no axiom dependencies, no errors or warnings. Next: integrated grant provenance and authorization in the transaction state, including explicit authorized root issuance and withdrawal, then private entitlement noninterference and consensus.
