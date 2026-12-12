"""Bounded issuance model, abstract approvals and immutable candidates."""
from itertools import product

INVITE, MANAGE, GOVERNANCE = range(3)
PRIV = {MANAGE, GOVERNANCE}

# Record: parent, issuer, holder, capability, scope bits, delegable.
def live(records, issued, active, revoked):
    paths = {}
    for n in sorted(issued):
        p, a, b, c, scope, delegate = records[n]
        if n in revoked or a not in active or b not in active:
            continue
        if p is None:
            if n < 3:  # fixed authorized roots in this fixture
                paths[n] = (n,)
        elif p < n and p in paths:
            _, _, owner, right, upper, can_delegate = records[p]
            if a == owner and can_delegate and c == right and c not in PRIV and not scope & ~upper:
                paths[n] = (n,) + paths[p]
    return paths


def rights(records, paths):
    return {(records[n][2], records[n][3], r) for n in paths
            for r in range(2) if records[n][4] & (1 << r)}


def issue(records, issued, active, revoked, n, signed):
    p, a, b, c, scope, delegate = records[n]
    paths = live(records, issued, active, revoked)
    if (not signed or n in issued or any(k >= n for k in issued)
            or n in revoked or a not in active or b not in active or a == b
            or (a, MANAGE, 0) not in rights(records, paths)
            or p is None or p not in paths or p >= n):
        return None
    _, _, owner, right, upper, can_delegate = records[p]
    if a != owner or not can_delegate or c != right or c in PRIV or scope & ~upper:
        return None
    return issued | {n}


def main():
    counts = dict(states=0, proposals=0, accepted=0, rejected=0, replay=0, withdrawals=0)
    for mask, deny, d, upper in product(range(8), range(16), (False, True), range(1,4)):
        active = {i for i in range(3) if mask & (1 << i)}
        revoked = {i for i in range(4) if deny & (1 << i)}
        roots = [(None,0,1,MANAGE,1,False), (None,0,1,INVITE,upper,d),
                 (None,0,1,INVITE,3,True)]
        issued = {0,1,2}
        counts['states'] += 1
        for p,a,b,c,scope,delegate,signed in product((None,0,1,2),range(3),range(3),range(3),range(1,4),(False,True),(False,True)):
            records = roots + [(p,a,b,c,scope,delegate)]
            before = live(records,issued,active,revoked)
            out = issue(records,issued,active,revoked,3,signed)
            # Direct oracle for the fixed root fixture, independent of path traversal.
            expected = (signed and {0,1,b} <= active and a == 1 and b != 1
                        and 0 not in revoked and 3 not in revoked and c == INVITE
                        and ((p == 1 and 1 not in revoked and d and scope & ~upper == 0)
                             or (p == 2 and 2 not in revoked)))
            assert (out is not None) == expected
            counts['proposals'] += 1
            if out is None:
                counts['rejected'] += 1
                continue
            counts['accepted'] += 1
            after = live(records,out,active,revoked)
            assert after == before | {3:(3,p)}
            assert rights(records,after) == rights(records,before) | {(b,c,r) for r in range(2) if scope & (1 << r)}
            assert issue(records,out,active,revoked,3,True) is None
            counts['replay'] += 1
            assert 3 not in live(records,out,active,revoked | {p})
            counts['withdrawals'] += 1
    # Unissued past slot must not become authoritative out of order.
    records = [(None,0,1,MANAGE,1,False),(None,0,1,INVITE,3,True),
               (1,1,2,INVITE,1,False),(1,1,2,INVITE,1,False)]
    assert issue(records,{0,1,3},{0,1,2},set(),2,True) is None
    print('PASS', ' '.join(f'{k}={v}' for k,v in counts.items()), 'out_of_order=1')


if __name__ == '__main__': main()
