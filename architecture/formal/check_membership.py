"""Bounded admission/retirement model; no signatures or consensus implementation."""
from dataclasses import dataclass, replace
from itertools import product


@dataclass(frozen=True)
class Entry:
    identity: int
    lineage: tuple
    rights: frozenset
    active: bool = True


def admit(s, sponsor, approver, identity, approvals):
    if not (all(approvals) and s[sponsor].active and s[approver].active
            and 'invite' in s[sponsor].rights and 'admit' in s[approver].rights
            and not any(e.active and e.identity == identity for e in s)):
        return None
    return s + (Entry(identity, (sponsor,) + s[sponsor].lineage, frozenset()),)


def retire(s, target):
    # Authorization of removal is a separate premise in this slice.
    return s[:target] + (replace(s[target], active=False),) + s[target+1:]


def check(s):
    ids = [e.identity for e in s if e.active]
    assert len(ids) == len(set(ids))
    for i, e in enumerate(s):
        assert all(a < i for a in e.lineage)
        assert len(e.lineage) == len(set(e.lineage))
        if e.lineage:
            p = e.lineage[0]
            assert e.lineage == (p,) + s[p].lineage


def main():
    genesis = (Entry(0, (), frozenset({'invite','admit','manage'})),
               Entry(1, (0,), frozenset({'invite','removeBranch'})))
    counts = dict(states=0, proposals=0, admitted=0, retired=0, readmitted=0)
    frontier = {genesis}
    for depth in range(5):
        next_frontier = set()
        for s in frontier:
            check(s)
            counts['states'] += 1
            for a,b,i,flags in product(range(len(s)),range(len(s)),range(4),product((False,True),repeat=3)):
                out = admit(s,a,b,i,flags)
                counts['proposals'] += 1
                expected = (flags == (True,True,True) and s[a].active and s[b].active
                            and 'invite' in s[a].rights and 'admit' in s[b].rights
                            and i not in {e.identity for e in s if e.active})
                assert (out is not None) == expected
                if out is not None:
                    check(out)
                    assert out[:-1] == s and out[-1].rights == frozenset()
                    assert out[-1].lineage == (a,) + s[a].lineage
                    counts['admitted'] += 1
                    counts['readmitted'] += int(any(e.identity == i for e in s))
                    next_frontier.add(out)
            for t,e in enumerate(s):
                if e.active:
                    out = retire(s,t)
                    check(out)
                    assert all(x == y for j,(x,y) in enumerate(zip(s,out)) if j != t)
                    assert out[t] == replace(e,active=False)
                    counts['retired'] += 1
                    next_frontier.add(out)
        frontier = next_frontier
    for s in frontier:
        check(s)
    # Retired sponsor's lineage survives; rejoining gets a new slot and no rights.
    s = admit(genesis,1,0,2,(True,True,True))
    assert s is not None
    s = retire(s,1)
    assert s[2].lineage == (1,0) and s[2].active
    out = admit(s,0,0,1,(True,True,True))
    assert out is not None and out[3].rights == frozenset() and 3 not in out[2].lineage
    assert admit(s,1,0,3,(True,True,True)) is None
    assert admit(s,0,0,2,(True,True,True)) is None
    print('PASS', ' '.join(f'{k}={v}' for k,v in counts.items()), f'final_frontier={len(frontier)} scenario=1')


if __name__ == '__main__':
    main()
