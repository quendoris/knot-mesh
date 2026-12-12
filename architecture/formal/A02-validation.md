# A02 — validation status

Transactions.lean imports accepted Policy.lean. 16 theorem declarations with individual axiom queries. No sorry or explicit axiom declarations. Lean compilation pending; not installed in authoring container. The certificate agreement theorem assumes honest intersection and non-equivocation; it does not derive either. Steps models a sequence of valid removal transitions, not durable atomic commit or consensus.

Run from repository root using the same Lean toolchain as A01:

    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      lean -o "$tmp/Policy.olean" architecture/formal/Policy.lean
      LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}" lean architecture/formal/Transactions.lean
    )

No generated files intended inside repository; temporary directory removed on shell exit. Review all 30 axiom queries.

Finite executable reference:

    python -B architecture/formal/check_transactions.py

Actual local output:
    PASS forests=120 states=188528 proposals=4713200 accepted=186608 rejected=4526592 adversarial=1119648 atomic_batches=186608 quorum_pairs=17567 quorum_configs=203 scenario_vectors=6

SHA-256 of tested Python source: fddef5d191f0b9dc59b39a081c369855c05550755b744fbc4063a20a116de644.

Five-node birth-ordered forests, 16 branch-grant masks per forest, fixed global moderator and protected node 0. Enumerates all ordered removal histories in that bounded model; repeated equivalent states counted per visit, not unique. 25 actor-target proposals per visit. Adversarial checks include wrong group, stale/future revision, replay; some rejection causes overlap. One scenario specifically reuses nonce with otherwise valid removal. Batch checks cover rejected repeat and mixed valid/invalid operations, pure immutable state only. Six scenario assertions include competing successors at same revision. Quorum enumeration covers all ordered pairs of equally sized subsets for n=2..8 and 203 (n,q,f) configurations, not a network or protocol simulation. Python/Lean correspondence not proved. No claim of cryptographic verification, runtime crash atomicity, full consensus safety or liveness.
