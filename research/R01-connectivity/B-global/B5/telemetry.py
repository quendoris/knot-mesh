"""Monotonic liveness of matched, timely replies; no addresses or payloads logged."""
import json

NS = 1_000_000_000


class Liveness:
    def __init__(self, start, end, threshold=NS):
        self.start, self.end, self.threshold = start, end, threshold
        self.last = start
        self.gap = False
        self.events = []
        self.gaps = []
        self.seen = False

    def tick(self, now):
        now = min(now, self.end)
        if not self.gap and now - self.last >= self.threshold:
            self.gap = True
            self.events.append(dict(event='NO_TIMELY_PONG', elapsed_ms=round((now-self.start)/1e6,3)))

    def reply(self, now, rtt_ms):
        if now >= self.end or rtt_ms > 250:
            return
        self.tick(now)
        if self.gap:
            self.gaps.append(dict(from_ms=round((self.last-self.start)/1e6,3),
                                  to_ms=round((now-self.start)/1e6,3),
                                  duration_ms=round((now-self.last)/1e6,3),
                                  recovered=True, initial=not self.seen))
            self.events.append(dict(event='TIMELY_PONG_RESUMED',elapsed_ms=round((now-self.start)/1e6,3)))
            self.gap = False
        self.last = now
        self.seen = True

    def finish(self, now):
        now = min(now,self.end)
        self.tick(now)
        if self.gap:
            self.gaps.append(dict(from_ms=round((self.last-self.start)/1e6,3),
                                  to_ms=round((now-self.start)/1e6,3),
                                  duration_ms=round((now-self.last)/1e6,3),
                                  recovered=False, initial=not self.seen))
            self.gap = False
        return self.gaps

    def emit(self):
        for event in self.events:
            print('LIVENESS '+json.dumps(event,sort_keys=True),flush=True)
        self.events.clear()
