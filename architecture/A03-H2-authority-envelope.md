# A03-H2 — typed authority envelope, first formal slice

Status: candidate abstraction, 16 new Lean declarations awaiting operator verification; bounded Python reference executed. Prior 166 accepted declarations unchanged. H0 inventory and H1 ordering boundary remain in force as proposals. This is not the full legal/control kernel and is not an executable refinement of GroupHistory.lean; importing GroupHistory does not establish correspondence.

## Exact effects and delegation ceiling

AuthorityEnvelope.lean enumerates 24 ordinary grantable effect families from H0 (23 ordinary operations in the first four categories, excluding intrinsic message.own_edit, plus grant.revoke_other). GroupId, ChannelId, AdmissionId, RequestId, GrantId and EventId are distinct wrapper types. Each effect has a specific group and typed resource/target as appropriate. These constructors are neither stable wire tags nor complete validity predicates: existence and ownership of resources, branch expansion, valid history intervals, channel kinds, target/actor constraints, and scope sets must be validated separately. No wildcard, role, private decryption, constitutional action or implicit owner grant in the projection.

The remaining six H0 families are not ordinary effects: grant.issue is a checked structural transition; message.own_edit is intrinsic author authority; four constitutional operations require separate policy. Additional intrinsic leave/consent etc. still need specifications.

Proposed experiment: each exact effect is held with a natural-number delegation ceiling. Zero permits use only; a child issuance must cite exactly the same effect and strictly lower budget. This intentionally stronger rule than A03-D/E boolean delegation is a candidate, not adopted product policy; unlimited or nondecreasing delegation would need a separately specified variant. A scope is eventually a set of exact effects; narrowing a scope must be proved, not implemented by arbitrary substitution. An effect includes the exact target where the inventory specifies one. No silent scope or target expansion, even for aliases or newly created resources.

State: born admissions, active admissions, held effect/budget triples. WF requires every active admission and every held record to refer to a born admission. Admission activates a fresh never-born slot, adds no grant. Retirement deactivates without clearing historical held facts. Withdrawal removes one effect/budget triple; duplicate grant provenance is collapsed in this abstraction, so this is not A03-D exact record withdrawal. The model admits arbitrary withdrawal/retirement and fresh admission as an overapproximation of approved negative/identity operations. True in Allowed is deliberately NOT their authorization rule. It makes the positive-power upper bound hold even under arbitrary such reductions; it does not prove any actor may legitimately cause them. A03-G's real path semantics and all actual admission/revocation authorization still require refinement.

## Coalition invariant

Fix C as a predicate over all possible admission slots, including future controlled aliases. No assumption of independent humans per key. Envelope(S,C,e,d) iff an active controlled admission holds e with some budget k >= d. It is an explicit downward closure, not defined using future reachability.

Closed(C,issue(a,b,...)) means C(b) -> C(a). Thus a history with no outside grant into C preserves the envelope; it may issue to outsiders. Outside grants, newly stolen keys (changes to C), root creation, arbitrary changes to effect meaning, and other transitions outside this slice are not covered. Outsiders who collude must be included in C from the start of the analysis; independent authorizers granting new rights are outside this no-inflow result. The model addresses positive use/delegation entitlement, not a full causal envelope of destructive effects or inducing an honest actor to act. E.g. a right to revoke a grant can indirectly remove many rights; effects of executing each atom need their own operational contract. No claim of a full noninterference or coalition escalation theorem for the product.

Proof obligations: WF preservation, no authority in unborn slots, no resurrection of a born inactive slot, admission leaves envelope unchanged, zero/equal-budget delegation rejected, exact source required, one-step and arbitrary finite history envelope nonincrease. 16 named axiom queries. No explicit axioms or sorry. Lean absent in authoring environment; no compilation claim.

## Online ordering: observations are not commit

A sender can stop receiving immediately after submission. Its refusal to receive or acknowledge a competing proposal must not confer priority. It need not receive the final outcome for an already validly finalized decision to remain final. A mere signature/submission neither commits nor proves physical send order. The target has no veto via acknowledgment of delivery unless explicit authorization policy actually requires its consent. Pending authorization must bind parent, context and live exchange; conditions of completion after sender disconnect are open.

Two possible executions: A sends at 0, C at 100; or C at 0, A at 100. B observes A at 150 and C at 200 in both. Network delays are nonnegative in both. With only those observations and no trusted timestamp/other evidence, physical order cannot be recovered. The finite reference checks this witness. This does not establish all distributed impossibility results. Logical causal order is useful but concurrent events need separate finality. No local time, last receive, disappearance, or network manipulation determines winner. Neither target acknowledgment nor all-user receipt defines COMMITTED; finality proof and its fault assumptions remain a separate requirement. A relay can still impede liveness by withholding all traffic on a cut; cannot promise fairness against that without additional assumptions. See Lamport 1978 DOI 10.1145/359545.359563 and FLP 1985 DOI 10.1145/3149.214121.

## Actual finite reference result

PASS states=1201 proposals=223386 accepted=28142 issue=2235 admit=686 withdraw=21618 retire=3603 alias=1 order_counterexample=1

Python checks all eight coalition masks, three admission slots, two exact effects, budgets 0..2, four expansion levels from a fixed two-admission fixture. States deduplicated within each frontier; repeat visits across levels possible. Includes idempotent negative updates; accepted means admitted by the deliberately overapproximating projection, not legally authorized by full group policy. Every accepted transition checks WF, step envelope nonincrease, born monotonicity and no old inactive resurrection; each visited state checked against genesis envelope. Separate alias scenario and two-world ordering witness. No signatures, real network, consensus or Python/Lean correspondence theorem.

Python SHA-256: cb0639fe174b3c7aa072532a4246330e6f886f4da14ba1975034cda958b2195b
Python blob: 96d1ffd2f824b579a001b3135161ce31fb96de30 (published blob verified equal to locally executed file).
Lean blob: af17e90b73c74c2a7886967f32acd794e680db3c (published text verified, not compiled).

Run from repository root:

    python -B architecture/formal/check_authority_envelope.py
    (
      set -eu
      tmp=$(mktemp -d)
      trap 'rm -rf -- "$tmp"' EXIT
      export LEAN_PATH="$tmp${LEAN_PATH:+:$LEAN_PATH}"
      for module in Policy Authority Membership Delegation Issuance GrantHistory GroupHistory; do
        lean -o "$tmp/$module.olean" "architecture/formal/$module.lean"
      done
      lean architecture/formal/AuthorityEnvelope.lean
    )

Acceptance: successful exit, no errors/warnings, 16 A03H2 queries with no dependencies. Until then 166 accepted, 182 total candidate named declarations.

## Next

Build a closed operation-to-effect matrix for all H0 families including intrinsic and constitutional actions, with typed preconditions, exact positive/negative state delta, key effects and conflict footprint. In particular separate removing a member from disabling dependent grant paths, protect constitutional authority from indirect withdrawal, and forbid creation of read/key rights through channel creation. Prove scope-set and dependency refinement against A03-G, then authorization of admission/negative actions, explicit genesis/root policy and complete coalition envelope (including indirect effects). Separately study finality under explicit assumptions; do not select a percentage rule or a central orderer by default. No new runtime dependencies.
