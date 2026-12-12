"""Finite reference exploration; not a cryptographic or consensus implementation."""
from dataclasses import dataclass, replace
from itertools import product, combinations


@dataclass(frozen=True)
class State:
    group: int
    revision: int
    epoch: int
    active: frozenset
    protected: frozenset
    branch: frozenset
    global_remove: frozenset
    parent: tuple
    used: frozenset


@dataclass(frozen=True)
class Tx:
    group: int
    base: int
    nonce: int
    actor: int
    target: int


def ancestor(s, a, b):
    p = s.parent[b]
    while p is not None:
        if p == a:
            return True
        p = s.parent[p]
    return False


def step(s, t):
    a, b = t.actor, t.target
    if not (t.group == s.group and t.base == s.revision and t.nonce not in s.used
            and a in s.active and b in s.active and a != b and b not in s.protected
            and (a in s.global_remove or (a in s.branch and ancestor(s, a, b)))):
        return None
    return replace(s, revision=s.revision + 1, epoch=s.epoch + 1,
                   active=s.active - {b}, used=s.used | {t.nonce})


def block(s, txs):
    if not txs:
        return None
    for t in txs:
        s = step(s, t)
        if s is None:
            return None
    return s


def main():
    counts = dict(forests=0, states=0, proposals=0, accepted=0, rejected=0,
                  adversarial=0, atomic_batches=0, quorum_pairs=0, quorum_configs=0)
    nodes = frozenset(range(5))
    def visit(s):
        counts['states'] += 1
        for a, b in product(range(5), repeat=2):
            t = Tx(s.group, s.revision, s.revision, a, b)
            out = step(s, t)
            counts['proposals'] += 1
            # Independent ancestry oracle via historical path list.
            path = []
            p = s.parent[b]
            while p is not None:
                path.append(p); p = s.parent[p]
            expected = (a in s.active and b in s.active and a != b and b not in s.protected
                        and (a in s.global_remove or (a in s.branch and a in path)))
            assert (out is not None) == expected
            if out is None:
                counts['rejected'] += 1
                continue
            counts['accepted'] += 1
            assert out.active == s.active - {b} and out.parent == s.parent
            assert out.protected == s.protected and out.branch == s.branch
            assert out.global_remove == s.global_remove
            assert out.revision == s.revision + 1 and out.epoch == s.epoch + 1
            assert out.used == s.used | {t.nonce} and out.group == s.group
            for bad in (replace(t, group=2), replace(t, base=s.revision+1),
                        replace(t, base=s.revision-1)):
                assert step(s, bad) is None; counts['adversarial'] += 1
            for bad in (t, replace(t, base=out.revision),
                        Tx(s.group,out.revision,t.nonce,0,next(iter(out.active)))):
                assert step(out,bad) is None; counts['adversarial'] += 1
            assert block(s, (t, t)) is None and block(s, (t,)) == out
            assert block(s, ()) is None and b in s.active
            counts['atomic_batches'] += 1
            visit(out)
    for parent in product(*[(None,*range(i)) for i in range(5)]):
        counts['forests'] += 1
        # vary branch grants while holding protected root and global moderator fixed
        for mask in range(16):
            branch=frozenset(i for i in range(1,5) if mask & (1<<(i-1)))
            visit(State(1,0,0,nodes,frozenset({0}),branch,frozenset({0}),parent,frozenset()))
    # Concrete conflict, replay and atomicity vectors on 1->3->4->5.
    s = State(1,0,0,nodes,frozenset({0}),frozenset({2,3}),frozenset({0}),
              (None,0,0,2,3),frozenset())
    kick4 = Tx(1,0,10,2,3)
    kick5 = Tx(1,1,11,3,4)
    valid5 = Tx(1,1,11,2,4)
    u = step(s,kick4)
    assert u is not None and step(u,kick5) is None
    assert step(u,valid5) is not None
    assert step(u,replace(valid5,nonce=10)) is None
    assert block(s,(kick4,kick5)) is None and s.active == nodes
    assert block(s,(kick4,valid5)) == step(u,valid5)
    fork = step(s,replace(valid5,base=0))
    assert fork is not None and fork.revision == u.revision and fork != u
    counts['scenario_vectors'] = 6
    # Exhaust every pair of equally sized quorums for n=2..8.
    for n in range(2,9):
        for q in range(1,n+1):
            quorums=[set(x) for x in combinations(range(n),q)]
            minimum=n
            for a,b in product(quorums, repeat=2):
                intersection=len(a&b)
                assert intersection>=max(0,2*q-n)
                minimum=min(minimum,intersection)
                counts['quorum_pairs']+=1
            assert minimum==max(0,2*q-n)
            for f in range(n):
                assert (minimum>f)==(2*q-n>f)
                counts['quorum_configs']+=1
    assert not any(2*q-3>1 and q<=2 for q in range(1,4))
    assert 2*3-4>1 and 3<=4-1
    print('PASS', ' '.join(f'{k}={v}' for k,v in counts.items()))


if __name__=='__main__': main()
