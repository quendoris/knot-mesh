# A01 — comparative governance research

Scope: primary documentation and documented failure cases, not an exhaustive review of every messenger or a claim of novelty. Accessed 2026-12-12.

| System | Relevant mechanism | Lesson / limitation |
| --- | --- | --- |
| Discord | Role hierarchy for moderation; channel-specific overrides; powerful Administrator bypass | Separate capability and target scope. Multiple overrides make effective permissions harder to reason about; avoid an implicit omnipotent role. |
| Telegram | Per-admin rights; invitations with optional usage limits and approval; join requests | An introduction is not an admission. |
| Signal | Admin removal, optional join approval and controls over group actions | Simple defaults are useful; do not expose every internal authorization primitive to users. |
| Matrix | State-event authorization and distributed state resolution | Local authorization checks alone do not establish correct conflict resolution. |
| MLS | Epoch-based group key changes, application-defined authorization | Group cryptography is not a governance or distributed agreement algorithm. |
| SPKI / Zanzibar | Delegation / relationship-based authorization with causal consistency | Treat relationships and rights as separate typed data; tie access decisions to the relevant state. Zanzibar relies on infrastructure we do not assume. |

## Documented failures and risk patterns

Matrix Project Hydra (August 2025) reports real state resets, including named public rooms. CVE-2025-49090 concerned incorrect state resolution before 2.1; CVE-2025-54315 concerned insufficient cryptographic uniqueness of the room creation event. Room v12 addresses these. The report explicitly distinguishes state corruption from disclosure of conversation history. KnotMesh should bind group identity to a canonical genesis and never resurrect revoked admissions or rights via stale state. A signed old event is still old.

Discord's official raid and scam guidance recognizes abusive joins and compromise of privileged accounts; this is a documented risk pattern, not a claim of a specific Discord protocol vulnerability or an independently measured incident. Limit delegated authority, provide local mute/block and emergency quarantine, and avoid making every inviter a global moderator.

MLS architecture RFC 9750 discusses competing commits, inconsistent views, invalid commits and recovery that may undermine post-compromise security. Do not pick an epoch merely because it has the largest number or was received first. A peer delivery network alone is not an ordering protocol.

Zanzibar addresses causal authorization/content ordering (including the new-enemy problem). A content event cannot safely be authorized using a stale permission snapshot that predates a relevant removal. It is a useful reference, not a directly reusable decentralized implementation.

## Primary sources
- Discord: https://support.discord.com/hc/en-us/articles/214836687-Discord-Roles-and-Permissions
- Discord API: https://github.com/discord/discord-api-docs/blob/main/developers/topics/permissions.mdx
- Discord raids: https://support.discord.com/hc/en-us/articles/10989121220631-How-to-Protect-Your-Server-from-Raids-101
- Discord scams: https://discord.com/safety/protecting-users-from-scams-on-discord
- Telegram: https://core.telegram.org/api/invites
- Signal: https://support.signal.org/hc/en-us/articles/360007319331-Group-chats
- Matrix: https://spec.matrix.org/latest/server-server-api/
- Hydra: https://matrix.org/blog/2025/08/project-hydra-improving-state-res/
- MLS: https://www.rfc-editor.org/rfc/rfc9420.html ; https://www.rfc-editor.org/rfc/rfc9750.html
- SPKI: https://datatracker.ietf.org/doc/html/rfc2693
- Zanzibar: https://www.usenix.org/conference/atc19/presentation/pang
- Partition tradeoff: https://groups.csail.mit.edu/tds/papers/Gilbert/Brewer2.pdf (see also Gilbert/Lynch original CAP work; exact model matters).

Open research: compare moderation UX and recovery in real small groups; study decentralized authorization and Byzantine agreement protocols before choosing a final protocol. No claim that all products fail or lack sponsor-like extensions.
