"""Bounded mixed grant histories; abstract authorization, no crypto/consensus."""
from dataclasses import dataclass, replace
from itertools import product

I, M, G, B, V = range(5)
PRIV = {M, V}
# parent, issuer, holder, capability, resource mask, delegable
R = ((None,0,0,M,1,False), (None,0,1,M,1,False),
     (None,0,0,I,3,True), (None,0,0,I,3,True),
     (None,0,0,G,1,False), (None,0,1,B,1,False),
     (2,0,1,I,3,True), (3,0,1,I,1,True),
     (6,1,2,I,1,False), (7,1,2,I,1,False), (8,2,3,I,1,False))
ANCESTORS = ((), (0,), (1,0), (1,0))
PROTECTED = {0}


@dataclass(frozen=True)
class State:
    issued: frozenset = frozenset(range(6))
    revoked: frozenset = frozenset()
    active: frozenset = frozenset(range(4))
    used: frozenset = frozenset()
    revision: int = 0
    group: int = 1


@dataclass(frozen=True)
class Tx:
    op: str
    actor: int
    target: int
    base: int
    nonce: int
    group: int = 1
    signed: bool = True


def paths(s):
    out = {}
    for k in sorted(s.issued):
        p,a,b,c,r,d = R[k]
        if k in s.revoked or not {a,b} <= s.active:
            continue
        if p is None and k < 6:
            out[k] = (k,)
        elif p in out and p < k:
            _,_,owner,right,upper,delegable = R[p]
            if a == owner and c == right and c not in PRIV and delegable and not r & ~upper:
                out[k] = (k,) + out[p]
    return out


def rights(ps):
    return {(R[k][2],R[k][3],r) for k in ps for r in range(2) if R[k][4] & (1 << r)}


def step(s,t):
    a,k = t.actor,t.target
    if not t.signed or t.group != s.group or t.base != s.revision or t.nonce in s.used or a not in s.active:
        return None
    ps = paths(s)
    e = rights(ps)
    if t.op == 'issue':
        p,issuer,b,c,r,_ = R[k]
        if (k in s.issued or k in s.revoked or any(j >= k for j in s.issued)
                or issuer != a or b == a or b not in s.active or (a,M,0) not in e
                or p not in ps or p >= k):
            return None
        _,_,owner,right,upper,delegable = R[p]
        if owner != a or c != right or c in PRIV or not delegable or r & ~upper:
            return None
        u = replace(s,issued=s.issued | {k})
    elif t.op == 'revoke':
        if k not in s.issued or k in s.revoked or R[k][3] in PRIV or (R[k][1] != a and (a,M,0) not in e):
            return None
        u = replace(s,revoked=s.revoked | {k})
    elif t.op == 'retire':
        if k not in s.active or k == a or k in PROTECTED or not ((a,G,0) in e or ((a,B,0) in e and a in ANCESTORS[k])):
            return None
        u = replace(s,active=s.active - {k})
    else:
        return None
    return replace(u,revision=s.revision+1,used=s.used | {t.nonce})


def main():
    start = State()
    privileged = {e for e in rights(paths(start)) if e[1] in PRIV}
    counts = dict(states=0,proposals=0,issue=0,revoke=0,retire=0,rejected=0,negative=0)
    frontier = {start}
    for depth in range(6):
        nxt = set()
        for s in frontier:
            counts['states'] += 1
            before = paths(s)
            old = rights(before)
            for a in range(4):
                for op,targets in [('issue',range(len(R))),('revoke',range(len(R))),('retire',range(4))]:
                    for k in targets:
                        t = Tx(op,a,k,s.revision,s.revision)
                        counts['proposals'] += 1
                        u = step(s,t)
                        if u is None:
                            counts['rejected'] += 1
                            continue
                        counts[op] += 1
                        after = paths(u)
                        new = rights(after)
                        assert u.issued >= s.issued and u.revoked >= s.revoked and u.active <= s.active
                        assert u.revision == s.revision+1 and u.used == s.used | {t.nonce}
                        assert {e for e in new if e[1] in PRIV} <= privileged
                        assert all(e[0] in u.active for e in new)
                        assert not any(j in u.revoked for p in after.values() for j in p)
                        if op == 'issue':
                            p = R[k][0]
                            assert after == before | {k:(k,) + before[p]}
                            assert new == old | rights({k:()})
                        elif op == 'revoke':
                            assert after == {j:p for j,p in before.items() if k not in p}
                        else:
                            assert after == {j:p for j,p in before.items() if all(k not in R[g][1:3] for g in p)}
                        for v,bad in ((s,replace(t,signed=False)),(s,replace(t,group=2)),
                                      (s,replace(t,base=s.revision+1)),(u,t),(u,replace(t,base=u.revision))):
                            assert step(v,bad) is None
                            counts['negative'] += 1
                        nxt.add(u)
        frontier = nxt
    s = start
    for op,a,k in [('issue',0,6),('issue',0,7),('issue',1,8),('issue',1,9),('revoke',0,6)]:
        s = step(s,Tx(op,a,k,s.revision,s.revision))
        assert s is not None
    assert 8 not in paths(s) and 9 in paths(s) and (2,I,0) in rights(paths(s))
    assert step(s,Tx('issue',0,6,s.revision,99)) is None
    assert step(s,Tx('revoke',0,1,s.revision,99)) is None
    assert step(s,Tx('revoke',2,7,s.revision,99)) is None
    s = step(s,Tx('retire',0,1,s.revision,99))
    assert s is not None and 9 not in paths(s) and (1,M,0) not in rights(paths(s))
    assert step(s,Tx('issue',1,10,s.revision,100)) is None
    print('PASS', ' '.join(f'{k}={v}' for k,v in counts.items()), f'final_frontier={len(frontier)} scenario=1')


if __name__ == '__main__': main()
