# KnotMesh architecture — A01

Status: research proposal, not accepted protocol or implemented features. This corpus is independent of transport experiments in research/. Existing protocol/persistent-membership-and-private-threads.md remains a historical proposal. R01-B6 establishes feasibility on tested physical networks, not universal connectivity or production E2EE.

Read:
- A01-governance-research.md: comparison and documented failure lessons.
- A01-membership-policy.md: candidate authorization semantics.
- A01-distributed-commit.md: finality, conflicts, cryptographic boundaries.
- formal/README.md: proof obligations and validation status.

Design principle: transport is replaceable; identity, membership, authorization, and cryptographic epoch are distinct. The group is not owned by the founder's running device. Architecture decisions remain provisional until explicitly reviewed. No changes to runnable network probes.
