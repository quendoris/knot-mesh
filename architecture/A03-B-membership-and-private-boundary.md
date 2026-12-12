# A03-B — historical admissions and confidentiality boundary

Status: draft formal slice. Accepted A01/A02/A03-A preserved. Membership.lean uses A03 Capability but is a separate transition system; composition with A02/A03-A is not yet established.

Admission ID is the next birth index in a validated group history, distinct from identity ID. Each append creates a fresh position; at most one active position per identity. Sponsor and approver must have effective Invite and Admit respectively; candidate identity must not be active. Admission approval is abstract and must eventually bind the candidate consent, sponsor and approver signatures, group, predecessor, request ID and policy. Sponsor and approver may be the same if authorized. No admission merely from an invitation. Historical ancestry is derived from sponsor position and its stored lineage; older positions are unchanged. A removed position cannot become active again even when its identity is readmitted. New admission has no management or other modeled capabilities; ordinary messaging rights and explicitly authorized default grants remain separate future transitions. Retirement does not cascade. The old sponsor cannot act through its new admission merely because its identity is the same.

WF: active positions below next; every listed ancestor strictly older than its admission; unique active identity. This excludes self ancestry and age-increasing cycles, but does not by itself prove complete genealogy for arbitrary initial snapshots. Python checks parent consistency and no duplicate lineage in histories from a concrete genesis; formal derivation of exact parent-chain correspondence from validated genesis remains open. No canonical hashing, replay checks, real signature verification, grant changes, consensus, genesis validation or cryptographic epoch installation in this slice. Removal approval is abstract; no integrated A01 removal predicate in this transition yet.

## Independent private contexts

Group governance, including every possible administrator capability and consensus witness role, MUST NOT itself confer decryption rights to a private thread. Thread admission and message keys use independent cryptographic context and explicitly authorized endpoint identities; do not derive private keys from shared group secrets or make group membership a substitute for private-thread consent. A relay transports opaque authenticated ciphertext and may drop, delay or replay it; recipient must verify and deduplicate. No relay plaintext access by design. Relay and observers may still learn metadata (timing, lengths, routing identifiers, associations); encrypted payload confidentiality is not traffic-analysis immunity. Endpoint compromise and voluntary plaintext disclosure remain outside this guarantee. An abstract noninterference proof of governance state versus private key entitlement is a future obligation, followed by a cryptographic security argument and runtime conformance. No such proof is claimed in A03-B.

## Validation

Local Python actual output:
    PASS states=247 proposals=134720 admitted=256 retired=656 readmitted=162 final_frontier=362 scenario=1

Five expansion levels from a two-entry genesis, four possible identities, all existing sponsor/approver pairs, eight approval-flag combinations, authorized retirement abstracted as possible for any active entry. Deduplicated states within each frontier, counts across levels may repeat. Includes explicit retired sponsor and readmission scenario. Tested SHA-256: a679bed22fd3f68056af3cdb04b5138e6c00b77beccdddc79d2829a7854ee43d. Git blob a7c774584eaa6a92e195db23214c6b69eef200a0 matches tested file. Python/Lean refinement not proven.

Membership.lean: 19 draft declarations and axiom queries. Lean absent in authoring container; compilation and axiom audit pending. Arithmetic proof uses omega; verify its actual axiom output rather than assuming empty dependencies.

Run from repository root:
    python -B architecture/formal/check_membership.py

    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      export LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}"
      lean -o "$tmp/Policy.olean" architecture/formal/Policy.lean
      lean -o "$tmp/Authority.olean" architecture/formal/Authority.lean
      lean architecture/formal/Membership.lean
    )

Next: exact genealogy invariant, admission request replay and scoped delegation/revocation, compose transition relations and prove cross-plane isolation. Keep previously accepted files immutable.
