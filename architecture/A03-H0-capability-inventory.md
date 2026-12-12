# A03-H0 — atomic capability inventory and authority closure (proposal)

Status: design review, not adopted policy or Lean proof. Based on main cb6f40fe6f8f2f3f0e9cf58ac29a20e38d766b94 and accepted A01–A03-G (166 declarations on operator evidence). Existing Capability = Invite/Admit/RemoveBranch/RemoveGlobal/Manage/Governance remains unchanged. The following is a candidate complete v1 operation inventory for the presently intended group/chat/voice/video product; future features require explicit inventory extension and review. No hidden wildcard, no runtime changes.

## Threat model and semantic separation

A coalition may control arbitrarily many identities/admissions and all keys of compromised members, cooperate, create new identities, and hold pending signed requests. Key uniqueness is not person uniqueness. Distinct actor and target IDs prevent accidental self-grant, not coalition escalation. Do not count ordinary members or administrators as independent trust domains merely because their keys differ. No presence, timeout, IP, invitation ancestry, headcount or majority creates authority. Authorization is distinct from ordering/finality; no claim that permission rules solve network partitions or Byzantine agreement. Explicit external authorization from an uncompromised, previously authorized source may lawfully expand a coalition's rights; that is outside the no-ambient-gain theorem.

## Candidate inventory

Each item is an operation family, not a role or bundle. Scope is a typed immutable group/channel/admission/grant/invitation/event ID or validated historical branch. Group resources and channel resources are disjoint types. Scope changes must not enlarge authority silently. Stable numeric wire tags, actual encoding and data/key epochs are deferred.

Group membership (5):
- invite.issue — create a request/invitation, not membership.
- invite.cancel_other — cancel another issuer's pending invitation within scope.
- admission.inspect — view pending requests within scope; own invitations/requests have separate intrinsic visibility.
- admission.approve — authorize an exact admission, candidate consent and valid sponsor invitation separately required.
- membership.remove — retire a target within exact historical branch or group scope; no self removal and no protected governance seat through this action.

Group and channel structure (4):
- group.metadata.edit — change name/description only, not policy or identity.
- channel.create — allocate fresh channel, no implicit read/management/grant rights; initial ACL/key entitlements require explicit lawful plan.
- channel.metadata.edit — edit name/description only; no changing resource identity or access policy.
- channel.archive — stop future ordinary use; history and key semantics separate, no global erasure claim.

Content (7):
- channel.read — receive future channel text events/keys according to authorized epoch, not past plaintext automatically.
- channel.history.read — authorized access to explicit historical range; requires legitimate availability of corresponding keys.
- message.send — submit new text event to scoped channel, subject to membership/access policy.
- attachment.send — submit attachment; message admission/access prerequisites and quotas separate.
- message.hide_other — append a moderation visibility event targeting someone else's message, never rewrite signed original.
- message.pin — add/remove a shared pin as a scoped operation; pin is not read authorization.
- message.own_edit — propose edit/tombstone of one's own signed event; intrinsic author-only operation, not transferable authority; listed here for coverage.

Realtime media (8):
- voice.receive — receive/decrypt scoped live voice, no recording entitlement.
- voice.send — publish own voice stream, not others' device access.
- video.receive — receive/decrypt scoped camera video.
- video.send — publish own camera video.
- screen.receive — receive/decrypt scoped screen stream.
- screen.send — publish own screen stream.
- media.suppress_other — block acceptance/forwarding of a specified participant's stream type in scope, not remotely control microphone/camera.
- media.disconnect_other — remove a participant from a specified media session/channel, not group membership.

Grant control (2):
- grant.issue — derived from explicitly named live delegable source and, if retained after review, a separate exact capability/scope gate; source holder must possess the exercised capability for the whole scope. Recommended v1 removes generic Manage and uses source delegation authority itself as the ordinary issuance gate. No generic transferable GrantAll. Child scope subset, right unchanged, child delegation cannot exceed parent, holder and issuer active, fresh ID, exact context, no ordinary creation of constitutional authority.
- grant.revoke_other — explicit withdrawal authority restricted to a named ordinary record or scope with policy protecting root/constitutional records; issuer's own ordinary grant withdrawal is intrinsic conditional authority if adopted. No implicit permission to rewrite/reparent a record or to revoke all rights via a role. Exact negative effects are part of threat model.

Constitutional operations (4, not ordinary delegable capabilities):
- constitution.root.issue — explicitly authorized creation of a bounded ordinary root; cannot mint constitutional seats through this action.
- constitution.root.revoke — explicitly authorized root withdrawal with exact target and effect; ordinary and constitutional root types distinct.
- constitution.seat.change — separate proposed protected procedure for changing constitutional trust keys; recommended v1 disable and fix seats at genesis until a safe reconfiguration model is proved. Ordinary role/admin appointment is not seat appointment.
- constitution.seat.renounce — exact holder consent to irreversibly surrender own constitutional seat, if implemented; no new seat and no automatic threshold lowering. Voluntary departure semantics must not bypass protections/finality.

Total 30 operation families above, including intrinsic own edit and four constitutional operations. Count is a design inventory, not claim all 30 must be individually grantable. Granularity of pin/unpin, hide/unhide, media type and resource scope requires review; no implementation yet.

## Intrinsic actions, not assignable group rights

Create independent local identity or unrelated group; own admission consent; withdraw own pending request/invitation; signed voluntary leave (constitutional seat handling separate); choose own display preferences; edit own nickname within protocol limits; read permitted membership directory fields; locally mute/block; decline relay; change local language; stop own stream; local deletion; explicitly consent to private thread/device/keys. Private thread membership, key distribution and history access require separate endpoint authority, not group control. Group revocation cannot erase previously decrypted data or control a remote device; no global deletion, compulsory relay, surveillance or master decryption. Group history synchronization is a transport procedure that checks recipient's existing entitlement, not an unrestricted read right. Group creation does not authorize other groups.

## Scope and authority closure

A capability is an operation type + typed scope + allowed targets + delegation ceiling + constraints. Scope includes future resource creation only when explicitly specified as a policy over that namespace, not a side effect of rename/move/create. Reject cross-group or cross-plane substitution; role labels are presentation presets expanded to explicit grants, never mutable references that silently expand existing rights. No generic policy editor, wildcard authorization or ordinary permission to change verification logic. Protection of constitutional seats derived from the committed constitution, not ordinary moderator title. A01 branch lineage stays historical and does not imply removal rights.

Use an authority envelope A(S,C) for a coalition C (not just one key). It includes direct effects, grantable effects, revocation/removal effects, permitted resource creation, seat/policy effects and data/key entitlement. Include effects attainable through coalition-controlled identities, pending approvals and all legally composed actions. Explicitly distinguish authority at issuance vs continuously live dependency (A03-D/E policy). If no fresh independent outside authorization is introduced, every permitted transition should keep coalition-controlled effects inside an initial abstract envelope, including newly created identities. Formalize a computable conservative upper bound E with inductive preservation, not a tautological definition as all reachable effects. Grant authority is not identical to direct execution: a non-executing HR can cause another holder to act, so the grantable effect belongs in HR's threat envelope. Restrict ordinary issuance to source possession + delegation as above, not merely target != actor. A coalition may still distribute its existing lawful powers; no claim of preventing all collusion.

Negative power: ability to retire an issuer or revoke a grant may disable dependent rights and can indirectly freeze governance; bound protected seats and root paths and review impact separately from positive gain. No automatic protection for ordinary channel moderators. Avoid hidden privilege through channel creation, ownership, move/rename, role template edits, archive restoration, key rotation or admission. No automatic recovery or election even if all constitutional keys are unavailable; ordinary previously authorized actions may continue if their separate finality requirements can be met. Existing previously obtained secrets cannot be recalled by policy.

## Required adversarial review before Lean A03-H

HR can assign admin to another account; compromised member can invite 100 identities; alternate identity can return after retirement; two distinct accounts sign an allegedly independent operation; ordinary moderator can delete/alter evidence; root grant's issuer can be retired; resource creator gains key/read unexpectedly; reclassification/role edit silently changes permissions; nondelegable source plus a different grant gate is combined; scope crosses group/channel; old pending proposal after revocation; user with revoke can disable last administrator indirectly; grant/seat authority can be created by granting its own type; self-leave vs disconnection; stale fork finality. Each needs a minimal witness and expected policy before implementation.

Formal milestones: (1) explicit operation-to-effect table with necessary/sufficient predicates; (2) independent bounded coalition reachability and counterexamples; (3) inductive envelope invariants in Lean for arbitrary valid histories, genesis proof and typed scopes; (4) independent finality and key epoch contracts; (5) executable refinement and UI role expansion checks. No new theorem count claimed.

References (background, not adopted designs): NIST RBAC https://csrc.nist.gov/projects/role-based-access-control/faqs ; NIST separation of duties and least privilege https://nvlpubs.nist.gov/nistpubs/SpecialPublications/800-171r3/NIST.SP.800-171r3.html ; distributed consensus safety/liveness https://sre.google/sre-book/managing-critical-state/ . 
