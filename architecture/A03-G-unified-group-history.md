# A03-G — unified admission and grant history

Status: draft Lean module and executed bounded Python reference. A03-F operator acceptance is recorded separately (139 previously accepted declarations). No changes to earlier formal modules or transport.

## Single authority source

Body stores birth counter, active admissions, identity mapping, historical lineage, protected-member predicate, grant catalog and revoked markers. No independent mutable effective-rights table. The A03B membership view derives its rights from A03D Entitled at abstract group resource 0; the A03F administrative view derives the same active admissions and lineage. Admission checks the sponsor's Invite, approver's Admit and uniqueness of active identity. The remaining actions use A03F's checked issuance, withdrawal and retirement rules. An admission increments the birth counter, initializes a fresh identity and lineage, clears protection at the new index, and leaves grant records unchanged. No implicit default administrative grants. Explicit grant issuance must be separately authorized. All operations share the same group/revision/nonce and abstract exact-state approval checks.

## Composition counterexample and invariant

Without endpoint bounds, an issued anchored root could name a not-yet-existing admission. It would initially be ineffective, then become effective as an unintended side effect of admitting that index. The executable reference reproduces this counterexample using an already issued Manage root naming admission 2 before its birth.

WF extends the A03B membership invariant with: every issued grant's issuer and holder are strictly below the next admission index. This includes revoked records and inactive admissions. Unissued candidates may reference future admissions but cannot contribute to a valid chain. Every node of a valid chain is issued. Thus no chain gains availability when a new admission is appended: all its endpoints were already historical. The join_entitlement_iff theorem states equality of effective entitlements before/after admission, for every holder, capability and resource. fresh_no_entitlement excludes any effective right for the new admission. Explicit subsequent lawful issue is still possible. Issuance preserves endpoint bounds because both issuer and target must be active and active admissions are historically bounded. No resurrection of historical admissions, no new privileged rights along valid histories starting with WF, and permanent revocation of records. The initial WF must be established separately for genesis and validated snapshots; Lean Step does not independently test WF. The Python reference explicitly rejects malformed input states.

Identity and historical admission ID remain distinct. Reentry with the same identity creates a fresh admission and does not revive the prior admission or its grant paths. Presence and UI locale remain outside the ledger. Protected membership is not inherited from unused indices. No changes to the provisional issuer-or-manager withdrawal policy or the continuous dependency semantics of A03-D.

## Formal audit

GroupHistory.lean: 27 draft theorem declarations and matching individual axiom queries. No explicit axiom or sorry declarations. Lean unavailable in authoring container; compilation and transitive axiom audit pending. Main obligations: chain endpoints, admission noninterference with existing entitlements, fresh admission without rights/protection, membership and endpoint WF preservation, historical inactive admission persistence, privilege nonincrease on WF histories, monotone revoked markers, replay rejection. A03F and A03B results reused via projections. Historical identity/lineage stability tested in Python; a full historical record persistence theorem and exact genesis genealogy remain future obligations. No full refinement proof to earlier independent ledgers, no privileged root creation/revocation, no epoch/key update, actual signatures, canonical encoding, consensus, executable storage or private-thread confidentiality proof. No Python/Lean correspondence proof.

Run from repository root:

    python -B architecture/formal/check_group_history.py
    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      export LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}"
      for module in Policy Authority Membership Delegation Issuance GrantHistory; do
        lean -o "$tmp/$module.olean" "architecture/formal/$module.lean"
      done
      lean architecture/formal/GroupHistory.lean
    )

Require successful exit, no errors or warnings and all 27 new queries reporting no axiom dependencies. Total would then be 166 accepted named declarations.

## Actual Python reference run

PASS states=363 proposals=36120 join=177 issue=134 revoke=1397 retire=389 rejoin=131 negative=8388 final_frontier=549 counterexample=1 readmission=1

Five expansion levels from a fixed two-admission genesis with six issued roots, four candidate records (one malformed future-root counterexample), six capability labels, two resources and three identities. Deduplicated within each frontier. Every proposal evaluated in every visited state; 2,097 accepted and 34,023 rejected. Rejoin counts a subset of accepted admissions; negative counts four invalid variants per accepted action (wrong group, future revision, unsigned, replay nonce with current revision). Checks WF, exact admission path invariance, historical record prefix, old inactivity, privileged entitlement nonincrease, issued/revoked monotonicity, revision and nonce. Explicit counterexample and reentry scenario separate from counts. Python tests use fixed candidate records and abstract approval booleans, not actual signatures. The negative fixture assumes a malformed anchored issued root to demonstrate why WF matters; not an attack against an already validated runtime.

Python SHA-256: 58742558ea6a114569843674ee76430b8f1e733961710ea11578cb1c9e6cfe88
Python Git blob: acc5166135675193fa8337d3b5aa4979bcf620dd (matches locally executed file).
Lean Git blob: 43c558fb242ba5803f8edad6dd02058b54652c05 (published content verified, not compiled).

Next: validated genesis and privileged governance/root authorization with no ambient authority, then agreement and independent private-context entitlement. No emergency elevation, no voting-based replacement of absent administrators.
