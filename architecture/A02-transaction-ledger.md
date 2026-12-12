# A02 — per-group authenticated transactional journal

Status: candidate research architecture; no consensus implementation selected. A01 operator validation recorded separately. Transport experiments unchanged.

## Separate ledgers

1. Governance: admission, removal, grants, revocation, protected governance changes, configuration and policy transitions. Require agreed ordering and authenticated finality.
2. Conversation history: signed causal event DAG, deduplication, explicit edits referencing originals; no global total order required for unrelated messages. Access and encryption epoch must be consistent with committed governance; do not silently expose private thread metadata to every group member.
3. Ephemeral traffic: voice, video, presence, route measurements. Never put media frames or IP changes into the governance chain. Do not journal voice. Presence and IP address never define membership.

A group has its own genesis, no global chain, token, mining, PoW or external validator service. Permissioned replication by consenting participants while running the app. Founder offline is not special. Administrator offline need not stop already authorized messaging; changes requiring their specific authority or a quorum may wait. No promise of reachability just because Internet access exists.

## Candidate transaction envelope

Canonical domain-separated bytes: protocol version, GroupID, policy identifier, predecessor block digest, operation, actor admission ID, target/resource, request ID, relevant payload digest and actor signature. Multi-actor operations carry separate approvals. Block commits to ordered transaction list, predecessor digest, height, resulting state digest, and witness configuration. The finality certificate binds group, configuration, height, round/phase and block digest. A hash chain detects alteration relative to a trusted head, does not itself choose between two valid competing branches. Exact wire encoding, hashes, signatures, signature verification and durable storage remain open.

Validation stages: authenticate actor and exact context; validate predecessor; check replay; evaluate each operation against preceding intermediate state; validate final invariant; finalize by appropriate agreement; durably install state and matching cryptographic epoch. Reject invalid batch without publishing partial membership changes. Store pending proposals separately; never accept old signed events simply because signature verifies. Crash atomicity and epoch installation are distinct runtime obligations.

Logical revision/epoch counters in A02 Lean are abstract, not hashes or real keys. In particular two competing valid successors can have the same revision. The finite model demonstrates this. No longest-chain rule, timestamp tie-break, or automatic merge for membership. A02 models only Remove, not Invite/Admit or grants. Inactive admissions cannot resurrect in removal-only histories; future readmission must use new admission ID and preserve tombstones. A02 treats a logical nonce as globally unique within a group; future wire request IDs must bind actor/context and be collision-resistant.

## Agreement and availability

Evaluate established authenticated BFT state machine replication (HotStuff, Tendermint/CometBFT) before selecting any algorithm. Partial synchrony and eventual delivery assumptions must be explicit. Temporary proposer/coordinator does not own group; change of proposer must be safe across views. Quorum intersection alone is not consensus; locking, round change, crash persistence, reconfiguration and liveness are separate obligations. Fixed equal-weight configuration: require 2q-n>f for honest intersection and q<=n-f for availability against f unavailable witnesses. Three witnesses cannot guarantee both for f=1 in this model. Four witnesses can with q=3. Never silently lower quorum when people go offline. Small groups may explicitly choose different assumptions or tolerate waiting. No automatic powers when an administrator disappears. Local mute/block is independent of finality.

MLS (RFC 9420/9750) requires resolving competing epoch commits; consensus ordering must be integrated with epoch installation, not assumed supplied by MLS. Old isolated participants can still possess old keys, so global immediate revocation is impossible. No guarantee of erasing old plaintext.

## Proof ladder

A01: accepted predicate and removal update (operator evidence).
A02: draft authorized transition, logical revision/epoch, nonce monotonicity, removal-only histories, conditional certificate agreement.
A03: validate full admission construction, ancestry, identity uniqueness and scoped grant transitions; prove invariant preservation and readmission separation.
A04: construct quorum intersection theorem and formal agreement protocol with durable locks, view changes and reconfiguration; prove safety under explicit adversary assumptions, liveness separately.
A05: canonical serialization, signatures, hash binding and cryptographic epoch correspondence. Computational security assumptions distinct from Lean axioms.
A06: executable refinement, crash consistency, adversarial simulation and independent review. No deployment claim on proof of abstract model alone.

## Sources
- https://arxiv.org/abs/1803.05069 (HotStuff, partial synchrony)
- https://github.com/cometbft/cometbft/blob/main/spec/consensus/consensus.md (Tendermint-style consensus and locks)
- https://www.rfc-editor.org/rfc/rfc9420.html
- https://www.rfc-editor.org/rfc/rfc9750.html

No protocol selected yet; no production blockchain, crypto implementation, or transport code changes.
