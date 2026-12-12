#!/usr/bin/env python3
"""R01-B.6: challenge-confirmed migration from observed peer endpoints."""
import argparse, importlib.util, json, secrets, select, socket, statistics, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "B5"))
from telemetry import Liveness
from route_state import Path as RouteState

spec = importlib.util.spec_from_file_location('b3', Path(__file__).resolve().parent.parent / 'B3' / 'probe.py')
b3 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b3)


def due_slot(start, now, interval, total, previous):
    slot = (now - start) // interval
    return slot if previous < slot < total else None


def exchange(sock, target, keys, args):
    tag, tx, rx = keys
    challenge = secrets.randbits(64)
    accepted = time.monotonic_ns()
    interval = args.interval_ms * 1_000_000
    total = args.seconds * 1000 // args.interval_ms
    start = end = route = learned = None
    next_hello = next_done = accepted
    last_slot = -1
    attempted = sent = errors = control_errors = rejected = 0
    pending, received, samples, lateness = {}, set(), [], []
    peer_done = False
    live = None
    paths = None
    route_events = []

    def send(kind, seq, dest):
        nonlocal errors, control_errors
        try:
            sock.sendto(b3.packet(tag, kind, seq, tx), dest)
            return True
        except OSError:
            if kind == b3.PING: errors += 1
            else: control_errors += 1
            return False

    while True:
        now = time.monotonic_ns()
        if live is not None:
            live.tick(now)
            live.emit()
        if start is None:
            limit = accepted + args.connect_timeout * 1_000_000_000
            if now >= limit: break
            if now >= next_hello:
                for ep in {target, learned} - {None}:
                    send(b3.HELLO, challenge, ep)
                next_hello = now + 250_000_000
            wake = min(limit, next_hello)
        elif now < end:
            slot = due_slot(start, now, interval, total, last_slot)
            if slot is not None:
                last_slot = slot
                attempted += 1
                lateness.append((now - start - slot * interval) / 1e6)
                if send(b3.PING, slot + 1, route):
                    sent += 1
                    pending[slot + 1] = (now, route)
            wake = min(end, start + (last_slot + 1) * interval)
        else:
            limit = end + (3 if peer_done else 15) * 1_000_000_000
            if now >= limit: break
            if now >= next_done:
                send(b3.DONE, sent, route)
                next_done = now + 250_000_000
            wake = min(limit, next_done)
        if not select.select([sock], [], [], max(0, (wake-time.monotonic_ns())/1e9))[0]:
            continue
        try: data, src = sock.recvfrom(2048)
        except (BlockingIOError, OSError): continue
        parsed = b3.unpack(data, tag, rx)
        if parsed is None:
            rejected += 1
            continue
        try: src = b3.checked_endpoint(src, args.loopback)
        except ValueError: continue
        kind, seq = parsed
        if kind == b3.HELLO:
            learned = src
            send(b3.READY, seq, src)
        elif kind == b3.READY and seq == challenge and start is None:
            route = src
            start = time.monotonic_ns()
            end = start + total * interval
            live = Liveness(start, end)
            paths = RouteState(route, start)
            print('LINK CONFIRMED | absolute-slot measurement started', flush=True)
        elif kind == b3.READY and paths is not None:
            observed = time.monotonic_ns()
            if paths.confirm(src, seq, observed):
                route = paths.route
                event = dict(event='PATH_CHANGED', elapsed_ms=round((observed-start)/1e6,3), path_index=paths.changes)
                route_events.append(event)
                print('PATH '+json.dumps(event,sort_keys=True),flush=True)
        elif kind == b3.PING and 1 <= seq <= 24000:
            fresh = seq not in received
            received.add(seq)
            send(b3.PONG, seq, src)
            if fresh and paths is not None:
                nonce = paths.observe(src, time.monotonic_ns())
                if nonce is not None:
                    send(b3.HELLO, nonce, src)
        elif kind == b3.PONG and seq in pending and src == pending[seq][1]:
            observed = time.monotonic_ns()
            rtt = (observed - pending.pop(seq)[0]) / 1e6
            samples.append(rtt)
            if src == route:
                if rtt <= 250:
                    paths.timely(src, observed)
                live.reply(observed, rtt)
        elif kind == b3.DONE and seq <= 24000:
            peer_done = True

    def p95(v):
        return round(sorted(v)[(95*len(v)+99)//100-1],3) if v else None

    result = dict(stage='R01-B.6', status='PASS' if samples and peer_done and total == attempted == sent == len(samples) else 'INCOMPLETE',
                  planned=total, attempted=attempted, sent=sent, skipped_slots=total-attempted,
                  matched_pongs=len(samples), unmatched=sent-len(samples), received_unique_pings=len(received),
                  deadline_misses_250ms=sent-sum(v<=250 for v in samples),
                  readiness_ms=round((start-accepted)/1e6,3) if start is not None else None,
                  elapsed_including_drain_ms=round((time.monotonic_ns()-start)/1e6,3) if start is not None else None,
                  nominal_window_ms=args.seconds*1000, achieved_send_rate_hz=round(sent/args.seconds,3),
                  slot_lateness_ms_p95=p95(lateness), peer_done=peer_done, send_errors=errors,
                  control_send_errors=control_errors, rejected_packets=rejected,
                  rtt_ms_min=round(min(samples),3) if samples else None,
                  rtt_ms_median=round(statistics.median(samples),3) if samples else None,
                  rtt_ms_p95=p95(samples))
    result['timely_pong_gaps'] = live.finish(time.monotonic_ns()) if live else []
    if live: live.emit()
    result['path_changes'] = paths.changes if paths else 0
    result['path_probes'] = paths.probes if paths else 0
    result['path_events'] = route_events
    print(json.dumps(result, sort_keys=True), flush=True)
    return 0 if result['status'] == 'PASS' else 1


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--version', action='version', version='R01-B.6')
    mode = p.add_mutually_exclusive_group(required=True)
    mode.add_argument('--stun')
    mode.add_argument('--advertise')
    p.add_argument('--seconds', type=int, choices=range(5,121), default=60, metavar='5..120')
    p.add_argument('--interval-ms', type=int, choices=(5,20,100,500), default=500)
    p.add_argument('--connect-timeout', type=int, choices=range(5,601), default=120)
    p.add_argument('--keepalive-seconds', type=int, choices=range(1,61), default=15)
    p.add_argument('--clipboard', choices=('auto','termux','osc52','off'), default='auto')
    p.add_argument('--copy', action='store_true')
    p.add_argument('--loopback', action='store_true')
    args = p.parse_args()
    if b3.legacy.CRYPTO_ERROR is not None:
        raise ValueError('cryptography unavailable: ' + str(b3.legacy.CRYPTO_ERROR))
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(('0.0.0.0',0))
        sock.setblocking(False)
        server = b3.resolve(args.stun) if args.stun else None
        endpoint = b3.checked_endpoint(b3.binding(sock,server) if server else (args.advertise,sock.getsockname()[1]),args.loopback,bool(server))
        keys, target = b3.wait_peer(sock,endpoint,server,args)
        print('Invitation consumed | session check:',keys[0].hex()[:16],flush=True)
        return exchange(sock,target,keys,args)


if __name__ == '__main__':
    try: sys.exit(main())
    except KeyboardInterrupt:
        print('\nInterrupted; socket closed.',file=sys.stderr)
        sys.exit(130)
    except (ValueError,OSError,EOFError) as exc:
        print('Probe failed:',exc,file=sys.stderr)
        sys.exit(2)
