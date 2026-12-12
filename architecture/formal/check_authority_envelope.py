"""Finite projection of H2; no signatures, finality or complete policy."""
from dataclasses import dataclass, replace
from itertools import product

# Two distinct typed effects and three delegation budgets.
EFFECTS = (('remove', 0, 1), ('voice_receive', 0, 1))
N = 3

@dataclass(frozen=True)
class State:
    born: frozenset
    active: frozenset
    held: frozenset


def envelope(s, coalition):
    return {(e, d) for a, e, k in s.held if a in s.active and a in coalition
            for d in range(k + 1)}


def wf(s):
    return s.active <= s.born and all(a in s.born for a, _, _ in s.held)


def step(s, op, coalition):
    kind, *args = op
    if kind == 'admit':
        a, = args
        if a in s.born:
            return None
        return replace(s, born=s.born | {a}, active=s.active | {a})
    if kind == 'issue':
        a, b, e, p, d = args
        if (a not in s.active or b not in s.active or a == b or d >= p
                or (a, e, p) not in s.held or (b in coalition and a not in coalition)):
            return None
        return replace(s, held=s.held | {(b, e, d)})
    if kind == 'withdraw':
        a, e, d = args
        return replace(s, held=s.held - {(a, e, d)})
    if kind == 'retire':
        a, = args
        return replace(s, active=s.active - {a})
    raise ValueError(kind)


def main():
    counts = dict(states=0, proposals=0, accepted=0, issue=0, admit=0, withdraw=0, retire=0)
    ops = [('admit', a) for a in range(N)] + [('retire', a) for a in range(N)]
    ops += [('withdraw', a, e, d) for a, e, d in product(range(N), EFFECTS, range(3))]
    ops += [('issue', a, b, e, p, d) for a, b, e, p, d in product(range(N), range(N), EFFECTS, range(3), range(3))]
    for mask in range(1 << N):
        c = frozenset(a for a in range(N) if mask & (1 << a))
        start = State(frozenset({0, 1}), frozenset({0, 1}),
                      frozenset({(0, EFFECTS[0], 2), (1, EFFECTS[1], 1)}))
        bound = envelope(start, c)
        frontier = {start}
        for _ in range(4):
            nxt = set()
            for s in frontier:
                assert wf(s) and envelope(s, c) <= bound
                counts['states'] += 1
                for op in ops:
                    counts['proposals'] += 1
                    u = step(s, op, c)
                    if u is None:
                        continue
                    assert wf(u) and envelope(u, c) <= envelope(s, c)
                    assert s.born <= u.born
                    assert not ((s.born - s.active) & u.active)
                    counts['accepted'] += 1
                    counts[op[0]] += 1
                    nxt.add(u)
            frontier = nxt
    # A new coalition-controlled alias cannot acquire an effect not held by C.
    c = frozenset({0, 2})
    s = State(frozenset({0, 1}), frozenset({0, 1}), frozenset({(0, EFFECTS[0], 2)}))
    u = step(s, ('admit', 2), c)
    assert u is not None and envelope(u, c) == envelope(s, c)
    assert step(u, ('issue', 0, 2, EFFECTS[1], 2, 0), c) is None
    assert step(u, ('issue', 0, 2, EFFECTS[0], 2, 2), c) is None
    assert step(u, ('issue', 0, 2, EFFECTS[0], 2, 1), c) is not None
    # Two send histories, same receiver observations, opposite physical order.
    world1 = {'A': (0, 150), 'C': (100, 200)}
    world2 = {'A': (100, 150), 'C': (0, 200)}
    observe = lambda w: tuple(sorted((arrival, a) for a, (_, arrival) in w.items()))
    assert observe(world1) == observe(world2)
    assert min(world1, key=lambda a: world1[a][0]) != min(world2, key=lambda a: world2[a][0])
    print('PASS', ' '.join(f'{k}={v}' for k, v in counts.items()), 'alias=1 order_counterexample=1')


if __name__ == '__main__':
    main()
