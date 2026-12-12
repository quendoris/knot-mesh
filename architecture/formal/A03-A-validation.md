# A03-A — authority independence: validation

A01/A02: 30 declarations confirmed axiom-free by operator screenshots; see ../A02-validation-20261212.md.

Authority.lean: 16 new theorem declarations, individual #print axioms queries, no sorry or explicit axiom declarations. Lean not installed in authoring container; elaboration and transitive axiom audit pending. Uses A01 policy for removal, but does not extend A02's nonce/epoch model yet. No signature implementation, finality, scoped grant chains, admission, readmission or protected governance transition. The three allowed transitions are deliberately restricted. Approval is a logical premise, not an established authentication theorem.

Run from repository root:

    python -B architecture/formal/check_authority.py

Actual authoring-container output:
    PASS states=4096 observations=32768 proposals=3538944 accepted=12288 deactivations=12288 four_person_scenario=1

SHA-256 of tested Python source:
    43d216519c2f78eef0a0c169732a08508f67f6dcd05f4825cfdcfc2e2efd526a

Git blob: 0cc4268068f73cf1c7e6d53fa047f47b0048311e. Remote content verified equal to tested source. Three admissions; all active masks, all 9 held-right bits (Invite/Manage/Governance), all online masks, actor-target pairs, requested rights, signed and delegated booleans. Accepted proposals may be idempotent. Deactivation tests assume authorization separately. Four-person scenario is a set-based assertion of no manager signatures, not a consensus simulation. No Python/Lean correspondence theorem.

Lean (same toolchain as A01/A02):

    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      lean -o "$tmp/Policy.olean" architecture/formal/Policy.lean
      LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}" lean architecture/formal/Authority.lean
    )

Review 14 imported-policy queries and 16 new queries; A02 already has separate evidence. A successful A03-A run would bring total accepted declarations to 46. No changes to historical proofs.
