"""Bounded mixed histories; abstract authorization, not consensus or crypto."""
from dataclasses import dataclass, replace
from itertools import product

I, A, B, G, M, V = range(6)
PRIV = {M, V}


@dataclass(frozen=True)
class Entry:
    identity: int
    lineage: tuple
    rights: frozenset
    delegable: frozenset = frozenset()
    protected: bool = False
    active: bool = True


@dataclass(frozen=True)
class State:
    members: tuple
    revision: int = 0
    epoch: int = 0
    used: frozenset = frozenset()
    group: int = 1


@dataclass(frozen=True)
class Tx:
    group: int
    base: int
    nonce: int
    op: tuple
    signed: bool = True


def effective(s, a, r):
    e = s.members[a]
    return e.active and r in e.rights


def step(s, t):
    if t.group != s.group or t.base != s.revision or t.nonce in s.used or not t.signed:
        return None
    kind, a, b, *rest = t.op
    es = s.members
    if kind == 'join':
        i = rest[0]
        if not (effective(s,a,I) and effective(s,b,A) and
                all(not e.active or e.identity != i for e in es)):
            return None
        new = es + (Entry(i,(a,)+es[a].lineage,frozenset()),)
    elif kind == 'grant':
        r = rest[0]
        if not (a != b and es[b].active and effective(s,a,M) and effective(s,a,r)
                and r in es[a].delegable and r not in PRIV):
            return None
        new = es[:b] + (replace(es[b],rights=es[b].rights | {r}),) + es[b+1:]
    elif kind == 'remove':
        if not (a != b and es[a].active and es[b].active and not es[b].protected
                and (effective(s,a,G) or (effective(s,a,B) and a in es[b].lineage))):
            return None
        new = es[:b] + (replace(es[b],active=False),) + es[b+1:]
    else:
        return None
    return replace(s,members=new,revision=s.revision+1,
                   epoch=s.epoch+int(kind!='grant'),used=s.used|{t.nonce})


def check(s):
    ids = [e.identity for e in s.members if e.active]
    assert len(ids) == len(set(ids))
    for i,e in enumerate(s.members):
        assert all(p<i for p in e.lineage)
        if e.lineage:
            p=e.lineage[0]
            assert e.lineage==(p,)+s.members[p].lineage


def main():
    genesis=State((Entry(0,(),frozenset(range(6)),frozenset(range(6)),True),
                   Entry(1,(0,),frozenset({I,B}))))
    counts=dict(states=0,proposals=0,joins=0,grants=0,removals=0,readmissions=0,reject_checks=0)
    frontier={genesis}
    for depth in range(4):
        nxt=set()
        for s in frontier:
            counts['states']+=1
            check(s)
            for a,b in product(range(len(s.members)),repeat=2):
                for op in ([('join',a,b,i) for i in range(3)] +
                           [('grant',a,b,r) for r in range(6)] + [('remove',a,b)]):
                    t=Tx(s.group,s.revision,s.revision,op)
                    counts['proposals']+=1
                    u=step(s,t)
                    if u is None:
                        continue
                    check(u)
                    kind=op[0]
                    counts[{'join':'joins','grant':'grants','remove':'removals'}[kind]]+=1
                    assert u.revision==s.revision+1 and u.used==s.used|{t.nonce}
                    assert u.epoch==s.epoch+int(kind!='grant') and u.group==s.group
                    for j,e in enumerate(s.members):
                        v=u.members[j]
                        assert (v.identity,v.lineage,v.protected,v.delegable)==(e.identity,e.lineage,e.protected,e.delegable)
                        assert not v.active or e.active
                        assert not v.active or (v.rights & PRIV) <= (e.rights & PRIV)
                    if kind=='join':
                        assert u.members[:-1]==s.members
                        e=u.members[-1]
                        assert not e.rights and not e.delegable and not e.protected
                        counts['readmissions']+=int(any(x.identity==e.identity for x in s.members))
                    elif kind=='grant':
                        assert u.members[b].rights==s.members[b].rights|{op[3]}
                        assert all(v==e for j,(v,e) in enumerate(zip(u.members,s.members)) if j!=b)
                    else:
                        assert u.members[b]==replace(s.members[b],active=False)
                        assert all(v==e for j,(v,e) in enumerate(zip(u.members,s.members)) if j!=b)
                    for st,bad in ((s,replace(t,signed=False)),(s,replace(t,group=2)),
                                   (s,replace(t,base=s.revision+1)),(u,t),
                                   (u,replace(t,base=u.revision))):
                        assert step(st,bad) is None
                        counts['reject_checks']+=1
                    nxt.add(u)
        frontier=nxt
    # Explicit mixed scenario: join, grant, remove, rejoin, stale authority.
    s=genesis
    def run(op):
        nonlocal s
        u=step(s,Tx(1,s.revision,s.revision,op))
        assert u is not None
        s=u
    run(('join',1,0,2)); run(('grant',0,2,I)); run(('remove',1,2))
    run(('join',1,0,2))
    assert not s.members[2].active and not s.members[3].rights
    assert step(s,Tx(1,s.revision,99,('join',2,0,2))) is None
    assert step(s,Tx(1,s.revision,99,('grant',0,3,M))) is None
    print('PASS', ' '.join(f'{k}={v}' for k,v in counts.items()),f'final_frontier={len(frontier)} scenario=1')


if __name__=='__main__': main()
