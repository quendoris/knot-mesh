# A01 — membership and scoped authority (candidate v0)

## Objects

GroupID = domain-separated hash of canonical genesis, including random genesis nonce and policy. IdentityID = pinned verification credential, not nickname or address. AdmissionID = unique committed entry instance for an identity in one group. A readmission has a fresh ID. One active admission per identity per group. Sponsor is an immutable reference to an earlier committed admission (genesis roots have none). Every admission has a unique committed birth position; parent strictly earlier. A finite forest follows; an invitation never creates an edge until admission is committed. No reparenting in v0. Retired admissions remain as non-authoritative historical references; no implicit ancestry transfer to a new admission of the same identity.

State: committed revision, admission records, active set, protected governance set, scoped grants, consumed request IDs, explicit identity bans if enabled, policy digest. Online/offline and transport are not authorization inputs.

## Admission

1. Active sponsor with Invite creates one-use request binding group, intended candidate key, sponsor admission, nonce and policy context.
2. Candidate proves key possession and consents by signing the request; nickname is display metadata.
3. Sponsor and authorized approvers see the pending request. Private request text need not be shown to all members. Validators need minimal authenticated proof of authority, not necessarily the display name. Exact disclosure protocol TBD.
4. Approver with Admit signs approval; optionally configurable threshold. Revalidate sponsor, candidate, ban status, request freshness/consumption and approver authority at commit. Reject duplicates. No group keys or history before admission. Sponsor cannot approve merely because they invited, unless separately granted Admit.
5. Commit creates a new admission and changes group epoch. Sponsor scope is assigned by explicit policy, not arbitrary power inheritance.

## Capabilities

Base user: read/send in authorized contexts, voice/video if permitted, own edits, local mute/block, voluntary leave. Invite: introduce candidate only. Admit: approve entry. RemoveBranch: remove ordinary active descendants of the actor's own active admission. RemoveGlobal: remove ordinary members across branches. ModerateChannel: scoped mute/move/voice exclusion, not membership change. BanIdentity/UnbanIdentity: separately authorized and committed; not implied by kick. ManageGrants: propose bounded rights changes, no self elevation. Governance: protected changes to governance set, policy, recovery and dissolution, through agreed authorization and finality. ReadAudit is separate. Relay/mailbox permissions never grant decryption. Administrative UI roles are named bundles of explicit rights, not universal wildcard bypass.

Grants are scoped by group/resource/action/target; delegation must be attenuating, with explicit permission to delegate, no union of grants to manufacture a stronger one, no cycles or self-grant. Grant chain revocation affects dependent grants, not unrelated valid grants; detailed grant transition model TBD. In v0 ordinary branch removal is an explicit default granted at admission (configurable), not the consequence of merely holding Invite. Revoking RemoveBranch disables its use immediately at the relevant committed revision. Protected governance members cannot be removed by either ordinary removal rule; separate governance procedure, no permanent founder bypass.

## Removal rule (single validated committed snapshot)

CanRemove(a,b) iff Active(a) AND Active(b) AND a!=b AND NOT Protected(b) AND (RemoveGlobal(a) OR (RemoveBranch(a) AND StrictAncestor(a,b))).

Example: 1 admits 2 and 3 (sponsor edges); 3 sponsors 4; 4 sponsors 5. If 3 has branch authority only, 3 may remove 4 or 5 individually, not 2, 1 or itself. Removing 4 does NOT remove 5; 3 retains authority over 5 through the historical edge; 4 loses all acting authority. Rejoining 4 gets a fresh admission, does not recover old scope. 5 does not automatically gain 4's powers. A branch-wide action is a separate explicit list of individually authorized targets; no hidden cascade. If 5 is promoted into protected governance, ordinary branch/global removal does not apply.

Remove affects membership prospectively, not old messages or private conversations. Removal invalidates unused invitations by the removed admission and requires cryptographic epoch transition. No retroactive erasure of already decrypted data. Kick is not a permanent identity ban. A removed peer cannot reenter using old invitation; a new admission requires fresh authorization. Voluntary leave is separate; last-governor departure and lost keys are governance recovery issues, not automatic privilege elevation.

## Safety / UX

Local block/mute is immediate and requires no quorum. Group-wide sanctions are authorized proposals until committed. Pending changes visible distinctly from committed membership and installed key epoch. During a pending exclusion, clients can locally quarantine target and stop sending sensitive group data until safe rekey. A sponsor can authorize branch removal without admin permission; any finality witnesses only validate the rule, not substitute their moderation judgment. A member may appeal out of band or via governance; no rollback to a removed admission. Record signed minimal action metadata and optional reason; no compulsory recording of voice. No admin access to private threads.

Decisions requiring user review: no automatic cascade; protected governance; history visibility default proposed from admission onward; approval threshold, governance recovery and ban policy. All are proposals, not implementation.
