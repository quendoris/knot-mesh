# A03-D — scoped delegation and dependent withdrawal

Status: candidate independent formal slice, not yet integrated into Composition.lean. Prior 84 named declarations accepted on operator evidence; historical proofs unchanged.

## Proposed semantics

A grant is a record with a unique grant ID, issuer and holder admission IDs, one capability, resource scope, delegation flag and optional parent grant ID. Root grants need explicit authorized anchors (not ordinary self-issued rights). Each derived grant names exactly one source grant; it must refer to an older record, be issued by the source holder, have the same ordinary capability, have a subset of its source scope and require the source to allow delegation. Manage/Governance are excluded from derived grants here. The right to issue or revoke a record must separately satisfy governance policy; this module models validation of paths in an immutable catalog and post-authorized withdrawal, not a grant issuance or revocation authorization procedure. No bypass of A03-A's manager requirements is implied. The proposed future issuance rule must preserve all previous authority boundaries and prevent amplifying delegation flags. Resource IDs are abstract and must later be group/context bound.

A live path runs from a grant to an explicitly authorized root and requires all participating issuers and holders to have active membership (not online presence), and no revoked record along the path. Effective entitlement exists if at least one live path covers the requested holder, capability and resource. Two independently issued grants can support the same entitlement. Revoking one grant invalidates precisely the paths containing that grant; other paths remain valid. No implicit reparenting or combining sources to manufacture a wider delegated grant. Example: roots A and B both grant participant 3 moderation; participant 3 grants participant 4 from A. Revoke A: 3 still has B, 4 loses the dependent grant unless independently authorized. No automatic restoration by B. Removing a membership invalidates every path containing that admission as issuer or holder. This is a provisional continuous-dependency rule; it removes rights, not memberships of downstream holders. Membership ancestry and grant ancestry are separate. Ordinary offline presence never triggers this update. Returning with a new admission ID does not restore the old grant path.

No role names, online votes, clocks or IPs in this layer. Root anchor validity, immutable append-only construction, context, signatures, nonces, revocation authority and finality require the integrated transaction layer. No general proof of grant issuance, full resource taxonomy, protected governance changes or cryptographic access. Private thread decryption is not a grant capability in this model.

## Formal validation

Delegation.lean: 14 draft theorem declarations and individual axiom queries; no sorry or explicit axiom declarations. Lean unavailable in authoring environment; compilation and axiom audit pending. Properties include older-or-self path positions, scope containment at an anchored source, exact path survival under revoke and retire, independent witness preservation, no new entitlement from withdrawal and arbitrary finite withdrawal histories. The catalog is fixed over those histories; no joins, new grants or anchor changes modeled. No Python/Lean correspondence proof.

Run from repository root:
    python -B architecture/formal/check_delegation.py
    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      export LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}"
      lean -o "$tmp/Policy.olean" architecture/formal/Policy.lean
      lean -o "$tmp/Authority.olean" architecture/formal/Authority.lean
      lean architecture/formal/Delegation.lean
    )
Require successful Lean exit and all 14 A03D queries with empty axiom dependencies, no errors or warnings. If confirmed, total accepted named declarations becomes 98.

## Actual bounded Python run

PASS catalogs=3888 states=497664 revocations=1990656 retirements=1492992 alternate=48384 scenario=1

Enumerates 3,888 four-record catalogs with two independent roots, a single parent for each later record, three nonempty two-resource masks, varying delegation flags, all 8 active masks and 16 revocation masks. All roots are assumed authorized, one ordinary capability, fixed holder/issuer structure. Includes scope expansions and blocked delegation. For each state checks every single grant revocation and every admission retirement, exact path filtering and entitlement nonincrease. Alternate counter counts surviving grant witnesses with overlapping resource scope and same holder as a removed path, not unique users or states. Explicit independent-root scenario confirms dependent child fails despite alternate source surviving. Not a simulation of actual signatures, authorization of withdrawal, consensus, arbitrary dynamic catalog construction or encryption.

Python SHA-256: 33b276f5c0052b225ad3de9fcfe56f10d115d4034f7d2e9753c4d3d29ddac2e7
Python blob: 59765a9b36ae5d6844ad37433f420666db77c43f (remote verified against actual tested file).
Lean blob: 6976a3fcb114390202d0d8ef0a7915cd94eabb52 (remote content verified; not compiled).

Next: integrate immutable grant records with admission IDs and the composed transaction state, authorize grant/withdraw operations, preserve prior proofs, and establish private-context entitlement noninterference independently of actual ciphertext security.
