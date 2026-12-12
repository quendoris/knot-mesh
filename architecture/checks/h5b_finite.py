"""Independent finite model of A03-D/E/F/G/H5A, not Lean extraction."""
from collections import deque
from itertools import combinations
import json

# parent, issuer, holder, capability, scope, delegable
G = (
    (None, 0, 0, 'manage', {0}, False),
    (None, 1, 1, 'manage', {0}, False),
    (None, 0, 0, 'invite', {10}, True),
    (None, 0, 0, 'invite', {11}, True),
    (None, 0, 0, 'removeGlobal', {0}, False),
    (2, 0, 1, 'invite', {10}, True),
    (3, 0, 1, 'invite', {11}, True),
    (5, 1, 2, 'invite', {10}, False),
    (2, 0, 1, 'invite', {10, 11}, False),
    (3, 0, 1, 'invite', {10, 11}, False),
    (6, 1, 2, 'invite', {10}, False),
    (2, 0, 2, 'invite', {10}, False),
)
P = frozenset(range(3))
ROOTS = frozenset(range(5))
INITIAL = (P, ROOTS, frozenset())
COALITIONS = tuple(frozenset(c) for n in range(4) for c in combinations(P, n))
PRIVILEGED = {'manage', 'governance'}


def path(s, k):
    active, issued, revoked = s
    if k not in issued or k in revoked:
        return None
    p, a, b, c, scope, _ = G[k]
    if a not in active or b not in active:
        return None
    if p is None:
        return (k,) if k in ROOTS else None
    if p >= k:
        return None
    _, _, holder, right, parent_scope, delegation = G[p]
    if not (a == holder and delegation and c == right and c not in PRIVILEGED
            and scope <= parent_scope):
        return None
    prior = path(s, p)
    return (k,) + prior if prior is not None else None


def rights(s):
    return {(b, c, r) for k, (_, _, b, c, scope, _) in enumerate(G)
            if path(s, k) is not None for r in scope}


def transitions(s, rs, mutant=False):
    active, issued, revoked = s
    for k, (p, a, b, c, scope, _) in enumerate(G):
        if (p is None or k in issued or k in revoked or k <= max(issued)
                or a not in active or b not in active or a == b
                or (a, 'manage', 0) not in rs or path(s, p) is None):
            continue
        _, _, holder, right, parent_scope, delegation = G[p]
        if a != holder or not delegation or right != c or c in PRIVILEGED:
            continue
        allowed_scope = ({r for x, cap, r in rs if x == a and cap == c}
                         if mutant else parent_scope)
        if scope <= allowed_scope:
            yield ('issue', a, k), (active, issued | {k}, revoked)
    for k in sorted(issued - revoked):
        _, issuer, _, cap, _, _ = G[k]
        if cap in PRIVILEGED:
            continue
        for a in sorted(active):
            if a == issuer or (a, 'manage', 0) in rs:
                yield ('revoke', a, k), (active, issued, revoked | {k})
    for a in sorted(active):
        if (a, 'removeGlobal', 0) in rs:
            for b in sorted(active - {a}):
                yield ('retire', a, b), (active - {b}, issued, revoked)


def envelope(rs, coalition):
    return {(c, r) for a, c, r in rs if a in coalition}


def check():
    queue = deque([INITIAL])
    seen = {INITIAL}
    edges = checks = imports = 0
    kinds = {'issue': 0, 'revoke': 0, 'retire': 0}
    for_bad = {8, 9, 10}
    while queue:
        s = queue.popleft()
        rs = rights(s)
        for op, t in transitions(s, rs):
            edges += 1
            kind, actor, k = op
            kinds[kind] += 1
            rt = rights(t)
            assert s[1] <= t[1] and s[2] <= t[2] and t[0] <= s[0]
            if kind == 'issue':
                assert k not in for_bad
                p, _, holder, cap, scope, _ = G[k]
                assert path(s, p) is not None
                assert all((actor, cap, r) in rs for r in scope)
                assert rt - rs <= {(holder, cap, r) for r in scope}
                assert rs <= rt
            else:
                assert rt <= rs
            for c in COALITIONS:
                if kind == 'issue' and G[k][2] in c and actor not in c:
                    imports += 1
                    continue
                assert envelope(rt, c) <= envelope(rs, c), (s, op, c)
                checks += 1
            if t not in seen:
                seen.add(t)
                queue.append(t)
    # Negative control: remove single-parent attenuation in the authorizer.
    # The independent path checker must reject the newly issued bad record.
    mutations = [(op, t) for op, t in transitions(INITIAL, rights(INITIAL), True)
                 if op[0] == 'issue' and op[2] in {8, 9}]
    assert len(mutations) == 2
    assert all(path(t, op[2]) is None for op, t in mutations)
    # Positive control: a recipient genuinely gains a new right, then loses
    # it on parent revocation; the other root remains live.
    t = next(t for op, t in transitions(INITIAL, rights(INITIAL)) if op == ('issue', 0, 5))
    u = next(u for op, u in transitions(t, rights(t)) if op == ('revoke', 0, 2))
    assert (1, 'invite', 10) not in rights(INITIAL)
    assert (1, 'invite', 10) in rights(t) and (1, 'invite', 10) not in rights(u)
    assert (0, 'invite', 11) in rights(u)
    return {'states': len(seen), 'edges': edges, 'by_action': kinds,
            'closed_coalition_checks': checks, 'external_import_edges_coalitions': imports,
            'rejected_mutant_records': [op[2] for op, _ in mutations],
            'positive_control': True}


if __name__ == '__main__':
    print(json.dumps(check(), sort_keys=True))
