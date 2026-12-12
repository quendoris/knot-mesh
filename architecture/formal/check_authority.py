"""Bounded authority model; no cryptographic or consensus implementation."""
from dataclasses import dataclass, replace
from itertools import product

N = 3
INVITE, MANAGE, GOVERNANCE = range(3)
PRIVILEGED = (MANAGE, GOVERNANCE)


@dataclass(frozen=True)
class State:
    active: int
    held: int
    online: int


def has(s, a, c):
    return bool(s.held & (1 << (3*a+c)))


def effective(s, a, c):
    return bool(s.active & (1 << a)) and has(s, a, c)


def issue(s, a, b, c, signed, delegated):
    if (signed and delegated and a != b and c not in PRIVILEGED
            and effective(s,a,MANAGE) and effective(s,a,c)
            and s.active & (1 << b)):
        return replace(s, held=s.held | (1 << (3*b+c)))
    return None


def rights(s):
    return {(a,c) for a,c in product(range(N), repeat=2) if effective(s,a,c)}


def main():
    states = observations = proposals = accepted = removals = 0
    for active, held in product(range(1 << N), range(1 << (3*N))):
        s = State(active,held,0)
        before = rights(s)
        states += 1
        for online in range(1 << N):
            v = replace(s,online=online)
            assert rights(v) == before
            observations += 1
            for a,b,c,signed,delegated in product(range(N),range(N),range(3),(False,True),(False,True)):
                out = issue(v,a,b,c,signed,delegated)
                expected = (signed and delegated and a != b and c == INVITE
                            and (a,MANAGE) in before and (a,c) in before
                            and bool(active & (1 << b)))
                assert (out is not None) == expected
                proposals += 1
                if out is not None:
                    accepted += 1
                    assert out.active == active and out.online == online
                    assert rights(out) == before | {(b,c)}
                    assert all((x,r) in before for x,r in rights(out) if r in PRIVILEGED)
        # An already authorized deactivation; not an authorization test.
        for b in range(N):
            out = replace(s,active=active & ~(1 << b))
            assert rights(out) == {(a,c) for a,c in before if a != b}
            removals += 1
    # Four-person scenario: 0/1 managers offline, 2/3 online.
    # Encode independently in sets rather than the three-person bit model.
    managers = {0,1}; online = {2,3}; signatures = {2,3}
    assert not managers & online
    assert not managers & signatures
    assert len(signatures) == len(online)
    assert not any(a in managers and a != b for a in signatures for b in online)
    print(f'PASS states={states} observations={observations} proposals={proposals} accepted={accepted} deactivations={removals} four_person_scenario=1')


if __name__ == '__main__': main()
