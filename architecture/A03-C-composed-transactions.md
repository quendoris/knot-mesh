# A03-C — composed membership and authority transactions

Status: draft Lean module, tested finite Python reference. A01/A02/A03-A/A03-B accepted in operator-reported runs (65 named declarations); historical files unchanged. The repaired A03-B audit is recorded separately.

One authoritative membership state supplies active admission IDs, identities, historical lineage and capabilities. The A03 authority view is derived from that state; it cannot disagree with a separately stored membership list. Protected and delegable flags are additional governance fields, cleared for the fresh admission index at join even for arbitrary old values at unused indices. Presence is not a field of the committed state. The view's online field is a constant placeholder because A03 authorization does not use it.

Allowed actions: join (A03B CanAdmit), ordinary grant (A03 CanGrant), remove (A01 CanRemove). All are checked against the same predecessor and have a group ID, revision, unused nonce and abstract Approval predicate over the exact state and transaction. execute/applyAction are unchecked mathematical update functions; only Step denotes a validated transition. Joins start with no modeled rights, protection or delegation. Ordinary grants cannot issue Manage or Governance. There is no automatic governance recovery or privileged succession. No admission or grant is justified merely by consensus witness votes. Removal retains historical records; no cascade. Base messaging permissions are not modeled.

A02's logical transaction pattern is generalized here; importing Transactions does not prove a refinement or correspondence theorem to A02. Revision is a number, not a predecessor hash. All three actions increment revision; join/remove increment the abstract membership epoch, ordinary administrative grants do not. The latter is a provisional modeling decision restricted to these administrative capabilities, not a claim about future channel-read grants or real group key transitions. Epoch is not a key. Approval is abstract: real signatures, candidate consent, sponsor and approver signatures, canonical encoding, hash binding and finality remain open. No grant revocation, protected governance transition, scope attenuation beyond A03, full genesis construction, persistence or consensus. WF is inherited from A03B; exact genealogy from arbitrary genesis still open. Future operations must re-establish the invariants.

## Draft formal validation

Composition.lean: 19 named theorem declarations and 19 individual axiom queries; no sorry or explicit axiom declarations. Lean unavailable in authoring container. Compilation and axiom audit pending. Properties: preservation of membership WF, nondecreasing birth index, no old inactive admission resurrection, preservation of historical identity/lineage in each body update, no new effective privileged rights in mixed histories, clean new admission flags, deterministic checked step, nonce retention and replay rejection, abstract epoch update. No formal proof of actual cryptographic confidentiality or finality. No Python/Lean correspondence proof.

Run:
    python -B architecture/formal/check_composition.py
    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      export LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}"
      lean -o "$tmp/Policy.olean" architecture/formal/Policy.lean
      lean -o "$tmp/Transactions.olean" architecture/formal/Transactions.lean
      lean -o "$tmp/Authority.olean" architecture/formal/Authority.lean
      lean -o "$tmp/Membership.olean" architecture/formal/Membership.lean
      lean architecture/formal/Composition.lean
    )

Require successful exit, no diagnostics and all 19 new A03C queries reporting no axiom dependencies. Total would then be 84 named declarations; until then 65 accepted.

## Actual bounded reference run

PASS states=130 proposals=11190 joins=122 grants=744 removals=239 readmissions=69 reject_checks=5525 final_frontier=318 scenario=1

Python authoring-container run from a fixed two-entry genesis, three possible identities, four expansion levels, all actor-target pairs and six capabilities. Equivalent states merged within each frontier; counts across levels may repeat. Accepted grants include idempotent operations. Each accepted transition has five negative checks (unsigned, wrong group, future revision, exact replay, reused nonce with updated revision); some rejection causes overlap. Explicit mixed scenario admits, grants, removes and readmits same identity, then rejects old actor and privileged grant. Exact historical parent-chain check in Python; not a formal correspondence result. The test's signed boolean abstracts all approvals and does not simulate consensus or signatures.

Python SHA-256: 1e83fd8ef5ae0b88e3bcf4d00297e76ef9525b216bf1b6100444de5934058fba
Python Git blob: cc54c0cdc2531994dd36392bfc0086f5dfa224f2 (verified against actual tested file).
Lean Git blob: 9a2aeb9610690572e808074ac7f0494bcabab276 (remote content verified, not compiled).

Next: prove complete genealogy from validated genesis, scope attenuation and dependent revocation; model private-context entitlement separately and prove governance transitions cannot modify it except explicit private authorization. Distinguish entitlement noninterference from actual ciphertext confidentiality and metadata leakage. Do not advance to consensus on unsupported proof claims.
