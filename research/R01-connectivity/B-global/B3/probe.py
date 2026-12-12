#!/usr/bin/env python3
"""R01-B.3: process-lived invitations and separate UDP readiness/measurement."""
import argparse
import hmac
import json
import os
from pathlib import Path
import secrets
import select
import shutil
import socket
import statistics
import struct
import subprocess
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'B1'))
import importlib.util
_spec = importlib.util.spec_from_file_location("b1_probe", Path(__file__).resolve().parent.parent / "B1" / "probe.py")
legacy = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(legacy)
from stun_probe import binding, resolve

PREFIX = 'R03.'
HEADER = struct.Struct('!4s16sBQ')
HELLO, READY, PING, PONG, DONE = range(1, 6)


def invitation(endpoint):
    private = legacy.X25519PrivateKey.generate()
    obj = dict(v=2, key=legacy.encode(private.public_key().public_bytes(
        legacy.Encoding.Raw, legacy.PublicFormat.Raw)),
        nonce=legacy.encode(os.urandom(16)), candidates=[list(endpoint)])
    raw = legacy.canonical(obj)
    return private, raw, PREFIX + legacy.encode(raw)


def parse(token, loopback=False):
    token = token.strip().removeprefix('INVITE=').strip()
    if not token.startswith(PREFIX):
        raise ValueError('expected R03 invitation (B.3 on both devices)')
    raw = legacy.decode(token[len(PREFIX):], 4096)
    obj = json.loads(raw)
    if (not isinstance(obj, dict) or set(obj) != {'v', 'key', 'nonce', 'candidates'}
            or type(obj['v']) is not int or obj['v'] != 2 or legacy.canonical(obj) != raw):
        raise ValueError('invalid B.3 invitation')
    # Reuse B1 validation with a synthetic fixed timestamp; no real clock dependency.
    old = dict(obj, v=1, expires=1)
    legacy.parse(legacy.PREFIX + legacy.encode(legacy.canonical(old)), loopback, now=0)
    if len(obj['candidates']) != 1 or ':' in obj['candidates'][0][0]:
        raise ValueError('B.3 requires one IPv4 candidate')
    return obj, raw


def packet(tag, kind, seq, key):
    head = HEADER.pack(b'R03B', tag, kind, seq)
    return head + hmac.digest(key, head, 'sha256')


def unpack(data, tag, key):
    if len(data) != HEADER.size + 32:
        return None
    head, mac = data[:-32], data[-32:]
    if not hmac.compare_digest(hmac.digest(key, head, 'sha256'), mac):
        return None
    magic, session, kind, seq = HEADER.unpack(head)
    return (kind, seq) if magic == b'R03B' and session == tag and 1 <= kind <= 5 else None


def checked_endpoint(ep, loopback, external=False):
    a = legacy.address(ep[0], loopback)
    if a.version != 4 or (external and not a.is_global and not (loopback and a.is_loopback)):
        raise ValueError('invalid IPv4 endpoint for selected mode')
    return str(a), ep[1]


def wait_peer(sock, endpoint, server, args):
    interactive = sys.stdin.isatty() and sys.stdout.isatty()
    backend = args.clipboard
    if backend == 'auto':
        backend = 'termux' if shutil.which('termux-clipboard-set') else 'osc52'
    def copy(token):
        try:
            print(legacy.copy_invitation(token, backend, float('inf')), flush=True)
        except (OSError, ValueError, subprocess.TimeoutExpired) as e:
            print('Copy unavailable:', e, flush=True)
    while True:
        private, raw, token = invitation(endpoint)
        print('INVITE=' + token, flush=True)
        print('WAITING | no clock expiry | Ctrl+C exits', flush=True)
        if interactive:
            print('Enter: copy | paste peer invitation | p: Termux clipboard', flush=True)
            if args.copy:
                copy(token)
        refresh = time.monotonic() + args.keepalive_seconds if server else float('inf')
        while True:
            timeout = max(0, refresh - time.monotonic()) if server else None
            if not select.select([sys.stdin], [], [], timeout)[0]:
                refresh = time.monotonic() + args.keepalive_seconds
                try:
                    current = checked_endpoint(binding(sock, server), args.loopback, True)
                except (OSError, ValueError):
                    print('STUN refresh unavailable; endpoint not revalidated', flush=True)
                    continue
                if current != endpoint:
                    endpoint = current
                    print('Mapping changed: old invitation invalidated; exchange NEW code', flush=True)
                    break
                continue
            line = sys.stdin.readline(4110)
            if not line or not line.endswith('\n'):
                raise ValueError('missing or oversized input')
            line = line.strip()
            if interactive and not line:
                copy(token)
                continue
            try:
                if interactive and line == 'p' and backend == 'termux':
                    line = legacy.clipboard_command('termux-clipboard-get', float('inf')).decode('ascii')
                peer, other = parse(line, args.loopback)
                if peer['key'] == parse(token, args.loopback)[0]['key']:
                    raise ValueError('own invitation')
                tag, tx, rx = legacy.keys(private, raw, peer, other)
                return (tag, tx, rx), tuple(peer['candidates'][0])
            except (ValueError, OSError, subprocess.TimeoutExpired) as e:
                if not interactive:
                    raise
                print('Invitation rejected:', e, flush=True)


def exchange(sock, target, keys, args):
    tag, tx, rx = keys
    challenge = secrets.randbits(64)
    accepted = time.monotonic()
    ready_at = None
    next_hello = accepted
    next_ping = accepted
    next_done = accepted
    route = None
    learned = None
    sent = 0
    total = args.seconds * 1000 // args.interval_ms
    pending = {}
    received = set()
    samples = []
    errors = rejected = 0
    last_send = peer_done = None
    interval = args.interval_ms / 1000
    def send(kind, seq, dest):
        nonlocal errors
        try:
            sock.sendto(packet(tag, kind, seq, tx), dest)
            return True
        except OSError:
            errors += 1
            return False
    while True:
        now = time.monotonic()
        if ready_at is None and now >= accepted + args.connect_timeout:
            break
        if ready_at is not None and last_send is None and now >= ready_at + args.seconds + 15:
            break
        if last_send is not None and now >= last_send + 3 and (peer_done is not None or now >= last_send + 15):
            break
        if now >= next_hello and ready_at is None:
            for ep in {target, learned} - {None}:
                send(HELLO, challenge, ep)
            next_hello = now + .25
        if ready_at is not None and sent < total and now >= next_ping:
            sent += 1
            if send(PING, sent, route):
                pending[sent] = now
            next_ping = now + interval
            if sent == total:
                last_send = now
        if last_send is not None and now >= next_done:
            send(DONE, sent, route)
            next_done = now + .25
        if not select.select([sock], [], [], min(.02, interval / 2))[0]:
            continue
        try:
            data, src = sock.recvfrom(2048)
        except (BlockingIOError, OSError):
            continue
        parsed = unpack(data, tag, rx)
        if parsed is None:
            rejected += 1
            continue
        try:
            src = checked_endpoint(src, args.loopback)
        except ValueError:
            continue
        kind, seq = parsed
        if kind == HELLO:
            learned = src
            send(READY, seq, src)
        elif kind == READY and seq == challenge and ready_at is None:
            route = src
            ready_at = next_ping = time.monotonic()
            print('LINK CONFIRMED | measurement started', flush=True)
        elif kind == PING and 1 <= seq <= 24000:
            received.add(seq)
            send(PONG, seq, src)
        elif kind == PONG and seq in pending and src == route:
            samples.append((time.monotonic() - pending.pop(seq)) * 1000)
        elif kind == DONE and seq <= 24000:
            peer_done = time.monotonic()
    vals = sorted(samples)
    result = dict(stage='R01-B.3', status='PASS' if vals and sent == total else 'INCOMPLETE',
                  readiness_ms=round((ready_at-accepted)*1000, 3) if ready_at is not None else None,
                  planned=total, sent=sent, matched_pongs=len(vals), received_unique_pings=len(received),
                  unmatched=sent-len(vals), deadline_misses_250ms=sent-sum(v<=250 for v in vals),
                  peer_done=peer_done is not None, send_errors=errors, rejected_packets=rejected,
                  rtt_ms_min=round(vals[0],3) if vals else None,
                  rtt_ms_median=round(statistics.median(vals),3) if vals else None,
                  rtt_ms_p95=round(vals[(95*len(vals)+99)//100-1],3) if vals else None)
    print(json.dumps(result, sort_keys=True), flush=True)
    return 0 if result['status'] == 'PASS' else 1


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--version', action='version', version='R01-B.3')
    mode = p.add_mutually_exclusive_group(required=True)
    mode.add_argument('--stun', metavar='HOST:PORT')
    mode.add_argument('--advertise', metavar='IPv4')
    p.add_argument('--seconds', type=int, choices=range(5,121), default=60, metavar='5..120')
    p.add_argument('--interval-ms', type=int, choices=(5,20,100,500), default=500)
    p.add_argument('--connect-timeout', type=int, choices=range(5,601), default=120, metavar='5..600')
    p.add_argument('--keepalive-seconds', type=int, choices=range(1,61), default=15, metavar='1..60')
    p.add_argument('--clipboard', choices=('auto','termux','osc52','off'), default='auto')
    p.add_argument('--copy', action='store_true')
    p.add_argument('--loopback', action='store_true')
    args = p.parse_args()
    if legacy.CRYPTO_ERROR is not None:
        raise ValueError('cryptography unavailable: ' + str(legacy.CRYPTO_ERROR))
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(('0.0.0.0', 0))
        sock.setblocking(False)
        server = resolve(args.stun) if args.stun else None
        endpoint = checked_endpoint(binding(sock, server) if server else
                                    (args.advertise, sock.getsockname()[1]), args.loopback, bool(server))
        keys, target = wait_peer(sock, endpoint, server, args)
        print('Invitation consumed | session check:', keys[0].hex()[:16], flush=True)
        return exchange(sock, target, keys, args)


if __name__ == '__main__':
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        print('\nInterrupted; socket closed.', file=sys.stderr)
        sys.exit(130)
    except (ValueError, OSError, EOFError) as exc:
        print('Probe failed:', exc, file=sys.stderr)
        sys.exit(2)
