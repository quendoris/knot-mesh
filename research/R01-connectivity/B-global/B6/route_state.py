"""Bounded, challenge-confirmed migration to an observed peer endpoint."""
import secrets

SILENCE = 250_000_000
PROBE_PERIOD = 250_000_000
VALIDITY = 1_000_000_000


class Path:
    def __init__(self, route, now):
        self.route = route
        self.last = now
        self.next_probe = now
        self.pending = None
        self.probes = 0
        self.changes = 0

    def timely(self, src, now):
        if src == self.route:
            self.last = now
            self.pending = None

    def observe(self, src, now):
        if src == self.route or now - self.last < SILENCE or now < self.next_probe:
            return None
        if self.pending and now < self.pending[2] and src != self.pending[0]:
            return None
        self.next_probe = now + PROBE_PERIOD
        if not self.pending or now >= self.pending[2]:
            self.pending = (src, secrets.randbits(64), now + VALIDITY)
        self.probes += 1
        return self.pending[1]

    def confirm(self, src, nonce, now):
        if not self.pending:
            return False
        endpoint, challenge, expires = self.pending
        if src != endpoint or nonce != challenge or now >= expires or now - self.last < SILENCE:
            return False
        self.route = src
        self.last = now
        self.pending = None
        self.changes += 1
        return True
