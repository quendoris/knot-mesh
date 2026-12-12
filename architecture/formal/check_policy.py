"""Finite independent checks of the proposed single-snapshot removal rule."""
from itertools import product


def lineage(parent, target):
    chain = set()
    while parent[target] is not None:
        target = parent[target]
        assert target not in chain
        chain.add(target)
    return chain


def allowed(parent, active, protected, branch, global_remove, a, b):
    return (a in active and b in active and a != b and b not in protected
            and (a in global_remove or (a in branch and a in lineage(parent, b))))


def main():
    n = 5
    members = range(n)
    checks = forests = 0
    for parent in product(*[(None, *range(i)) for i in members]):
        forests += 1
        for a, b in product(members, repeat=2):
            for aa, bb, pp, br, gr in product((False, True), repeat=5):
                active = ({a} if aa else set()) | ({b} if bb else set())
                protected = {b} if pp else set()
                branch = {a} if br else set()
                global_remove = {a} if gr else set()
                # Independent reference: explicitly walk edges from target.
                current = parent[b]
                ancestor = False
                while current is not None:
                    if current == a:
                        ancestor = True
                    current = parent[current]
                expected = False
                if a != b and aa and bb and not pp:
                    if gr or (br and ancestor):
                        expected = True
                got = allowed(parent, active, protected, branch, global_remove, a, b)
                assert got == expected
                if got:
                    after = active - {b}
                    assert a in after and b not in after
                    assert after == {m for m in active if m != b}
                checks += 1
    parent = (None, 0, 0, 2, 3)
    active = set(members)
    assert allowed(parent, active, set(), {2}, set(), 2, 3)
    assert allowed(parent, active, set(), {2}, set(), 2, 4)
    assert not allowed(parent, active, set(), {2}, set(), 2, 1)
    assert allowed(parent, active - {3}, set(), {2}, set(), 2, 4)
    assert not allowed(parent, active - {2}, set(), {2}, set(), 2, 4)
    assert not allowed(parent, active, {4}, {2}, {2}, 2, 4)
    print(f'PASS forests={forests} cases={checks} examples=6')


if __name__ == '__main__':
    main()
