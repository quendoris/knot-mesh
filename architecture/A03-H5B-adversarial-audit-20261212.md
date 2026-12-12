# A03-H5A acceptance evidence and H5B adversarial witnesses

2026-12-12. Operator screenshot SHA-256:
14be489ee2d1c2baab3e96ff1e5d4970a52bdca604068598c14ba4b10b7db8ad
(original image retained privately). All seven H5A theorem queries and
four definition queries visibly report empty axiom sets; H2 and H4
theorems remain clean in the visible excerpt. Exact HEAD, toolchain and
process exit are outside the screenshot. Cumulative evidence: 193 named
theorem queries with empty axiom sets, excluding definition probes.

## H5B Lean witnesses

Commit dacc790b9cf8797a9d1a15de6663393b53488cb6 adds
architecture/formal/AuthorityAdversarial.lean, 23 named theorem queries.
It constructs an explicit well-formed initial body, two disjoint invite
roots, an initially unentitled recipient, a valid issue, a valid parent
revocation, the two-step ledger history, replay rejection, surviving
unrelated right, and rejection of union scope for either parent.
The recipient-only coalition violates NoImport on the genuine issue.
The all-slots coalition has a nonempty closed history, and scope 12 is
absent both before and after it via H5A. The revoked path witness concerns
the specified path, not arbitrary alternate paths. Approval is an
explicit synthetic two-state whitelist, not authentication. The fixed
initial roots are input assumptions, not a proven genesis procedure.
Lean compilation and axiom audit of H5B are pending operator run.

## Independent finite experiment

Commit 6c781540404f8243f21cd6e274f40d70b9fd3608 adds
architecture/checks/h5b_finite.py. Python standard library only.
Local source SHA-256:
d215e40a718fd30282ec1aed985bf1b4071a075bd190547a77ea3dd78762f5f4

Run without -O: python -B architecture/checks/h5b_finite.py

Observed local output:
```json
{"by_action": {"issue": 212, "retire": 1008, "revoke": 8712}, "closed_coalition_checks": 79032, "edges": 9932, "external_import_edges_coalitions": 424, "positive_control": true, "rejected_mutant_records": [8, 9], "states": 2016}
```

BFS exhausts distinct reachable (active, issued, revoked) tuples for
three fixed members, 12 immutable candidate records, and all eight
coalitions. Counts include actor-distinct transitions to the same state.
All eligible closed coalition edge checks passed. This reduction omits
admission, ledger revision/nonce, signatures, protected members, branch
removal, constitutional operations, and network finality. No claim of
equivalence to Lean or unbounded verification. Mutation permits issuance
from a union of effective scopes; the original chain validator detects
both invalid records rather than granting the mutant effective rights.
Positive control verifies actual recipient gain then loss after source
revocation, while the independent other root survives.

Next: a bidirectional executable authorization refinement; generate
complete dependency footprints for actual operations; explicitly prove
genesis and constitutional transition contracts. Preserve H2/H4/H5A
definitions and prior evidence.

## Operator rerun: H5B

Screenshot SHA-256 (computed from uploaded image):
79b2d71fa442cc6c14a2b92bb4a16fb72252e879cb8d2991ad00b875e9b84e23

22 of 23 H5B theorem queries report empty axiom sets; only
independent_right_survives reports [propext]. No compilation error
visible. The finite checker output matches the recorded counts exactly,
including both negative controls and the positive control. Cumulative
operator evidence: 215 of 216 theorem queries with empty axiom sets.
HEAD, Lean version and explicit exit code are not visible in the excerpt.

Repair 5b7d7e3ec3fff9ccceeb104ff73f5c24e65e5e70 replaces dependent
case elimination on the impossible singleton membership with induction
on membership in an arbitrary list and a primitive List.rec invariant.
The theorem statement and all model definitions are unchanged. Four
dependency probes are added. Source readback verified. Exact origin
of propext is a hypothesis until the rerun; local Lean unavailable.
Do not count the last theorem as strictly accepted yet.
