# Persistent membership and private threads — research proposal

Status: proposed, not implemented; no cryptographic suite selected. B.6 remains an ephemeral authenticated UDP probe. Goal: users meet once and can reconnect days or months later without manual invitation exchange, subject to availability, valid credentials and membership policy.

## Separate lifetimes

- Invitation: one-use enrollment or introduction, bound to intended peer and context; expires on use or cancellation, not ordinary offline periods. Persistent replay state needed for enrollment across restarts.
- Identity: pinned public verification key (or verified device credentials) with local encrypted private material. Nicknames are display labels, not authority. Consider context-scoped identities to reduce cross-group linkability. Device replacement, revocation and backup/recovery need explicit policies.
- Membership: authenticated group identifier, membership state and roles, independent of network reachability. Disconnect is not leave or removal. A member can invite only if group policy permits; no founding peer required for ordinary operation. Concurrent membership changes and partitions need explicit consistency rules.
- Transport session: fresh authenticated ephemeral key agreement on reconnect, bound to pinned identity and transcript; separate key domains and replay protections. Do not retain B.6 session keys for months or reuse AEAD nonces across restart.
- Path: volatile network endpoint(s), validated using fresh challenge/response and authenticated messages. A signature alone is not proof of return-path reachability. B.6 currently uses HMAC; future AEAD provides confidentiality and keyed integrity, not public signatures.

## Private conversations

A group and an A-B private thread are separate authorization and cryptographic contexts. Group membership alone does not grant access to a private thread. A and B can communicate directly when available, or through a consenting reachable C forwarding opaque ciphertext. The relay cannot decrypt A-B content by virtue of group membership. It may observe routing metadata. Group history can be replicated among authorized group members; private history is readable only by its participants. Optionally an explicitly enabled peer mailbox can hold bounded opaque private envelopes for an offline recipient, with quotas, deduplication, authorization and acknowledged deletion policy. Delivery is not guaranteed when every holder is offline or disappears. No background daemon required: forwarding and synchronization operate only while peers explicitly run the application.

## Reconnection and delayed synchronization

On restart unlock local encrypted state, load pinned credentials and authorized membership state, discover a candidate using cached endpoints, consenting reachable peers or optional discovery providers, establish fresh authenticated session, and reconcile missing events. Stale address hints are not trusted authorization. If all routes and hints are unusable with no reachable discovery path, manual exchange may be necessary; do not describe automatic discovery as guaranteed. A new address is not a new identity.

Event IDs and causal references, not wall-clock timestamps, determine ordering/deduplication and edit provenance. Membership removal must prevent access to future group epochs after the removal is applied; an offline peer may need authenticated state catch-up, rekeying or explicit rejoin if removed. No claim of instant global revocation across partitions. Old decrypted history intentionally retained locally is not protected by transport forward secrecy against subsequent compromise of that local archive. Persistent state needs crash consistency and rollback/replay analysis. Offline private encryption for absent recipients requires appropriate pre-established ratchet state or prekeys; this is not supplied by identity keys alone.

## Standards to evaluate, not adopted yet

- RFC 9000 sections 8–9: challenge-based path validation and connection migration.
- RFC 9420 and RFC 9750: asynchronous group key agreement, epochs, membership changes; MLS requires consistent epoch ordering and is not by itself decentralized delivery or conflict resolution. Offline-member eviction/rejoin policy and post-compromise security need explicit analysis.
- Signal Double Ratchet and Sesame specifications: per-peer message key evolution and asynchronous session management; not selected implementation.

## Proposed next acceptance sequence

1. Two peers, persistent identity pinning, explicit shutdown/restart, fresh transport keys, no manual reinvitation; independent tests reject substituted identities and replayed handshakes. Use an available route first, separate discovery from authentication.
2. Repeat with stale network hints and an authorized reachable peer supplying current candidates; distinguish failure of discovery from failure of trust.
3. Three peers, authorized group admission and creator offline; remaining pair retains membership and can communicate.
4. Offline member returns, receives missing authorized group events without duplicating them; concurrent membership changes and removal tested separately.
5. A-B private thread through C: ciphertext only at C, C cannot decrypt, modified/replayed envelopes rejected, optional bounded store-and-forward tested separately.

Do not use a single shared group secret to protect private threads. Do not implement new cryptographic primitives. Explicit local foreground lifecycle, no hidden services; stable identity is not a persistent network connection.
