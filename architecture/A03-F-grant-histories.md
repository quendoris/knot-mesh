# A03-F — mixed grant transaction histories

Status: draft Lean module; bounded Python reference executed. A03-E operator validation accepted separately (115 named declarations). Prior proof files and network experiments unchanged.

## Composition

Use the A03-D grant catalog as the authority source and A03-E checked issuance. Derive A01 removal policy from effective scoped RemoveBranch / RemoveGlobal grants at abstract group resource 0. Membership activity, historical ancestors and protected-member predicate are inputs; only retirement, not admission, is modeled. This is not yet a full refinement of A03-C. There is no second mutable table of effective grants in this slice. Candidate records are immutable, roots are externally authorized, and issuance marks a fresh ID strictly above every issued ID. The fixed candidate ordering is a research abstraction; executable allocation and dynamic catalog construction remain open.

Three actions: issue, revoke, retire. Issue reuses CanIssue, including active manager, live named source and scope attenuation. Revoke requires an active actor, issued unrevoked ordinary grant, and either original issuer or effective Manage at resource 0. It may revoke a currently ineffective ordinary record, permanently marking it. Neither Manage nor Governance grants are directly revocable by this ordinary operation. Retire uses A01 CanRemove and invalidates all paths that contain the retired admission as issuer or holder. No cascade of membership removal. The proposed issuer-or-manager revocation policy, including ability to revoke other issuers' ordinary grants, is subject to review; privileged governance changes need their own explicitly authorized procedure. An issuer can revoke its own ordinary grant even after losing Manage if still active. No dependence on online state, votes or clocks.

Ledger wraps each typed action in group, base revision and nonce, checks exact-state abstract Approval and Allowed, increments revision and retains used nonces. No actual signature or consensus validation is implemented. Revision is not a predecessor hash; no fork finality. No epoch or key installation in this slice. A03-C integration and future transitions must re-establish the stated invariants; no claim about arbitrary extended histories.

## Formal obligations

GrantHistory.lean: 24 draft named theorems and 24 individual axiom queries. No sorry or explicit axiom declarations. Lean unavailable in authoring environment; compilation and axiom audit pending. Reuses A01/A03-D/A03-E results. Includes unauthorized and privileged revocation rejection; preservation of issued and revoked markers, immutable record data and anchor predicate for each body update; nonincrease of effective privileged entitlements and active admissions; permanent absence of a live path through an already revoked grant; no entitlement for an already inactive admission; nonce retention and replay rejection in arbitrary finite histories of the three modeled operations. No admission, root creation, governance reconfiguration, consensus, cryptographic proof or executable correspondence.

## Actual bounded Python run

PASS states=960 proposals=99840 issue=227 revoke=6096 retire=1808 rejected=91709 negative=40655 final_frontier=792 scenario=1

Fixed four-admission fixture, six authorized roots and five candidate records, two resources, five capability labels (one unused), six expansion levels. Deduplication within each frontier; counts across levels may repeat. Tests all actor/target proposals in each visited state. Each accepted transition checks exact path delta, monotonic markers, privilege nonincrease, and five negative transaction variants. Negative causes may overlap. Explicit two-source scenario preserves one dependent child after withdrawing the other source, then retires the common intermediary. It also checks grant replay, protected capability withdrawal rejection and unauthorized withdrawal. No independent implementation/refinement proof; no actual signatures, hashes, storage, consensus or keys.

Python SHA-256: fcc62db8449648b50d123d09bcf2ca13e090704e6d8d1300f626f3bf1cc02df2
Python Git blob: e372b2b5f4d71137b81f7bf75c9551419544fc55 (verified against executed source).
Lean Git blob: 7c8f8de6d3341ba11e61cc3a2526db134eb542bc (verified published source, not compiled).

Run from repository root:

    python -B architecture/formal/check_grant_history.py
    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      export LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}"
      for module in Policy Authority Delegation Issuance; do
        lean -o "$tmp/$module.olean" "architecture/formal/$module.lean"
      done
      lean architecture/formal/GrantHistory.lean
    )

Acceptance requires successful exit and all 24 A03F queries with no axiom dependencies, no errors or warnings. Total would be 139 accepted named declarations.

Next: compose with validated membership and fresh admission construction, define explicit privileged governance and root authorization without emergency takeover, model private-context entitlement independence. Then study authenticated agreement and canonical wire representation. Preserve historical evidence.
