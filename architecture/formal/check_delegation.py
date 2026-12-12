"""Bounded single-parent grant paths; not a cryptographic implementation."""
from itertools import product

# Each record: (parent, issuer, holder, scope mask, delegable).
# All records carry the same ordinary capability in this finite slice.

def paths(records, active, revoked):
    out = {}
    for i, (p, a, b, scope, delegate) in enumerate(records):
        if i in revoked or a not in active or b not in active:
            continue
        if p is None:
            out[i] = (i,)
        elif p in out:
            _, _, owner, upper, can_delegate = records[p]
            if a == owner and can_delegate and scope & ~upper == 0:
                out[i] = (i,) + out[p]
    return out


def rights(records, live):
    return {(records[i][2], r) for i in live for r in range(2)
            if records[i][3] & (1 << r)}


def main():
    # Two independent roots grant to holder 1; each later grant chooses
    # a single source. Invalid scope expansion and nondelegable roots included.
    counts = dict(catalogs=0, states=0, revocations=0, retirements=0, alternate=0)
    for s0, s1, d0, d1, p2, p3, s2, s3, d2 in product(
            range(1,4), range(1,4), (False,True), (False,True),
            range(2), range(3), range(1,4), range(1,4), (False,True)):
        records = [(None,0,1,s0,d0),(None,0,1,s1,d1),
                   (p2,1,2,s2,d2),(p3,2 if p3 == 2 else 1,0,s3,False)]
        counts['catalogs'] += 1
        for mask, deny in product(range(8), range(16)):
            active = {a for a in range(3) if mask & (1 << a)}
            revoked = {g for g in range(4) if deny & (1 << g)}
            live = paths(records,active,revoked)
            before = rights(records,live)
            counts['states'] += 1
            for k in range(4):
                after = paths(records,active,revoked|{k})
                assert after == {g:p for g,p in live.items() if k not in p}
                assert rights(records,after) <= before
                counts['revocations'] += 1
                for g,p in after.items():
                    if any(k in q and records[h][2] == records[g][2]
                           and records[h][3] & records[g][3] for h,q in live.items()):
                        counts['alternate'] += 1
            for a in range(3):
                after = paths(records,active-{a},revoked)
                assert after == {g:p for g,p in live.items()
                                 if all(a not in records[h][1:3] for h in p)}
                assert rights(records,after) <= before
                counts['retirements'] += 1
            for g,p in live.items():
                assert all(records[g][3] & ~records[h][3] == 0 for h in p)
    # Independent root survives, but a child tied to the revoked root does not.
    records = [(None,0,1,3,True),(None,0,1,3,True),(0,1,2,1,False)]
    live = paths(records,{0,1,2},{0})
    assert live == {1:(1,)} and rights(records,live) == {(1,0),(1,1)}
    print('PASS', ' '.join(f'{k}={v}' for k,v in counts.items()), 'scenario=1')


if __name__ == '__main__':
    main()
