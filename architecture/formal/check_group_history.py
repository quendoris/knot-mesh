"""Bounded A03-G model; no actual signature or consensus implementation."""
from dataclasses import dataclass, replace
from itertools import product

I, A, M, B, G, V = range(6)
PRIV = {M, V}
# parent, issuer, holder, capability, scope mask, delegable
R = ((None,0,0,I,3,True), (None,0,0,A,1,False),
     (None,0,0,M,1,False), (None,0,0,G,1,False),
     (None,0,1,B,1,False), (None,0,1,I,1,False),
     (0,0,2,I,1,False), (0,0,3,I,1,False),
     (0,0,4,I,1,False), (None,0,2,M,1,False))
ROOTS = frozenset(range(6)) | {9}

@dataclass(frozen=True)
class State:
    identity: tuple = (0,1)
    lineage: tuple = ((),(0,))
    active: frozenset = frozenset({0,1})
    issued: frozenset = frozenset(range(6))
    revoked: frozenset = frozenset()
    revision: int = 0
    used: frozenset = frozenset()
    group: int = 1


def paths(s):
    out = {}
    for k in sorted(s.issued):
        p,a,b,c,r,d = R[k]
        if k in s.revoked or not {a,b} <= s.active:
            continue
        if p is None and k in ROOTS:
            out[k] = (k,)
        elif p in out and p < k:
            _,_,owner,right,upper,delegable = R[p]
            if a == owner and c == right and c not in PRIV and delegable and not r & ~upper:
                out[k] = (k,) + out[p]
    return out


def rights(ps):
    return {(R[k][2],R[k][3],r) for k in ps for r in range(2) if R[k][4] & (1 << r)}


def wf(s):
    n = len(s.identity)
    return (len(s.lineage) == n and all(0 <= a < n for a in s.active)
            and len({s.identity[a] for a in s.active}) == len(s.active)
            and all(all(0 <= p < x for p in chain) for x,chain in enumerate(s.lineage))
            and all(0 <= R[k][1] < n and 0 <= R[k][2] < n for k in s.issued))


def step(s, op, group, base, nonce, signed=True):
    if not wf(s) or not signed or group != s.group or base != s.revision or nonce in s.used:
        return None
    kind,a,b,*rest = op
    if a not in s.active:
        return None
    ps = paths(s)
    e = rights(ps)
    if kind == 'join':
        i = rest[0]
        if (a,I,0) not in e or (b,A,0) not in e or any(s.identity[x] == i for x in s.active):
            return None
        u = replace(s,identity=s.identity+(i,),lineage=s.lineage+((a,)+s.lineage[a],),active=s.active|{len(s.identity)})
    elif kind == 'issue':
        p,issuer,holder,c,r,_ = R[b]
        if (b in s.issued or b in s.revoked or any(k >= b for k in s.issued)
                or a != issuer or a == holder or holder not in s.active or (a,M,0) not in e
                or p not in ps or p >= b):
            return None
        _,_,owner,right,upper,delegable = R[p]
        if a != owner or c != right or c in PRIV or not delegable or r & ~upper:
            return None
        u = replace(s,issued=s.issued|{b})
    elif kind == 'revoke':
        if b not in s.issued or b in s.revoked or R[b][3] in PRIV or (R[b][1] != a and (a,M,0) not in e):
            return None
        u = replace(s,revoked=s.revoked|{b})
    elif kind == 'retire':
        if b not in s.active or b == a or b == 0 or not ((a,G,0) in e or ((a,B,0) in e and a in s.lineage[b])):
            return None
        u = replace(s,active=s.active-{b})
    else:
        return None
    return replace(u,revision=s.revision+1,used=s.used|{nonce})


def main():
    genesis = State()
    frontier = {genesis}
    privileged = {v for v in rights(paths(genesis)) if v[1] in PRIV}
    counts = dict(states=0,proposals=0,join=0,issue=0,revoke=0,retire=0,rejoin=0,negative=0)
    for depth in range(5):
        nxt = set()
        for s in frontier:
            assert wf(s)
            counts['states'] += 1
            n = len(s.identity)
            before = paths(s)
            for a in range(n):
                ops = [('join',a,b,i) for b,i in product(range(n),range(3))]
                ops += [(k,a,b) for k in ('issue','revoke') for b in range(len(R))]
                ops += [('retire',a,b) for b in range(n)]
                for op in ops:
                    counts['proposals'] += 1
                    u = step(s,op,1,s.revision,s.revision)
                    if u is None:
                        continue
                    counts[op[0]] += 1
                    assert wf(u) and u.identity[:n] == s.identity and u.lineage[:n] == s.lineage
                    assert u.active & (set(range(n))-s.active) == set()
                    assert u.issued >= s.issued and u.revoked >= s.revoked
                    assert u.used == s.used|{s.revision} and u.revision == s.revision+1
                    after = paths(u)
                    assert {v for v in rights(after) if v[1] in PRIV} <= privileged
                    assert all(not set(p)&u.revoked for p in after.values())
                    if op[0] == 'join':
                        assert after == before and not any(v[0] == n for v in rights(after))
                        counts['rejoin'] += int(op[3] in s.identity)
                    for group,base,nonce,signed in ((2,s.revision,s.revision,True),(1,s.revision+1,s.revision,True),(1,s.revision,s.revision,False)):
                        assert step(s,op,group,base,nonce,signed) is None
                        counts['negative'] += 1
                    assert step(u,op,1,u.revision,s.revision) is None
                    counts['negative'] += 1
                    nxt.add(u)
        frontier = nxt
    # Counterexample without historical endpoint bounds: dormant privileged root.
    bad = replace(genesis,issued=genesis.issued|{9})
    assert not wf(bad) and (2,M,0) not in rights(paths(bad))
    unchecked = replace(bad,identity=(0,1,2),lineage=((),(0,),(0,)),active=bad.active|{2})
    assert (2,M,0) in rights(paths(unchecked))
    assert step(bad,('join',0,0,2),1,0,0) is None
    s = genesis
    for op in [('join',0,0,2),('issue',0,6),('retire',0,2),('join',0,0,2)]:
        s = step(s,op,1,s.revision,s.revision)
        assert s is not None
    assert 2 not in s.active and 3 in s.active and s.identity[2] == s.identity[3]
    assert not any(v[0] in (2,3) for v in rights(paths(s)))
    print('PASS', ' '.join(f'{k}={v}' for k,v in counts.items()), f'final_frontier={len(frontier)} counterexample=1 readmission=1')


if __name__ == '__main__':
    main()
