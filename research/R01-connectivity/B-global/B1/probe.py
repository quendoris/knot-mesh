#!/usr/bin/env python3
"""R01-A: bounded, foreground, authenticated UDP reachability experiment.
Not a production messaging or encryption protocol. External STUN only by explicit opt-in.
"""
import argparse, base64, hashlib, hmac, ipaddress, json, os, selectors, socket, struct, subprocess, sys, time, statistics, select, shutil, signal
try:
    from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey, X25519PublicKey
    from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat
    from cryptography.hazmat.primitives.kdf.hkdf import HKDF
    from cryptography.hazmat.primitives import hashes
    CRYPTO_ERROR = None
except ImportError as exc:
    CRYPTO_ERROR = exc

from stun_probe import binding as stun_binding, resolve as stun_resolve

VERSION = 'R01-B.1'
PREFIX = 'R01.'
TTL = 300
MAX_CANDIDATES = 8
HEADER = struct.Struct('!4s16sBQ')
MAGIC = b'R01A'

def canonical(obj):
    return json.dumps(obj, sort_keys=True, separators=(',', ':'), ensure_ascii=True).encode('ascii')

def encode(raw):
    return base64.urlsafe_b64encode(raw).decode('ascii').rstrip('=')

def decode(s, limit):
    if not isinstance(s, str) or len(s) > limit or not s or any(c not in 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_' for c in s):
        raise ValueError('invalid base64url')
    raw = base64.urlsafe_b64decode(s + '=' * (-len(s) % 4))
    if encode(raw) != s: raise ValueError('noncanonical base64url')
    return raw

def address(s, loopback=False):
    if not isinstance(s, str) or '%' in s: raise ValueError('invalid address')
    a = ipaddress.ip_address(s)
    if a.is_unspecified or a.is_multicast or a.is_link_local or (a.is_loopback and not loopback) or (a.version == 6 and a.ipv4_mapped) or (a.version == 4 and int(a) == 0xffffffff):
        raise ValueError('unsupported address')
    return a

def parse(token, loopback=False, now=None):
    token = token.strip()
    if token.startswith('INVITE='):
        token = token[len('INVITE='):].strip()
    if not token.startswith(PREFIX): raise ValueError('wrong protocol version; expected R01. or INVITE=R01.')
    raw = decode(token[len(PREFIX):], 4096)
    obj = json.loads(raw)
    if not isinstance(obj, dict) or set(obj) != {'v','key','nonce','expires','candidates'} or obj['v'] != 1 or type(obj['v']) is not int:
        raise ValueError('invalid invitation schema')
    if canonical(obj) != raw: raise ValueError('noncanonical invitation; copy the original without editing')
    if len(decode(obj['key'], 64)) != 32 or len(decode(obj['nonce'], 32)) != 16: raise ValueError('bad key or nonce')
    now = int(time.time()) if now is None else now
    if type(obj['expires']) is not int or not now < obj['expires'] <= now + 600: raise ValueError('expired invitation or clock mismatch')
    cs = obj['candidates']
    if not isinstance(cs, list) or not 1 <= len(cs) <= MAX_CANDIDATES: raise ValueError('invalid candidate count')
    seen = set()
    for c in cs:
        if not isinstance(c, list) or len(c) != 2: raise ValueError('invalid candidate')
        a = address(c[0], loopback)
        if str(a) != c[0] or type(c[1]) is not int or not 1 <= c[1] <= 65535 or tuple(c) in seen: raise ValueError('invalid candidate address/port')
        seen.add(tuple(c))
    return obj, raw

def discover(loopback):
    found = set()
    # ip may be unavailable on Android. No shell, and no packet is sent by the UDP route lookup.
    try:
        p = subprocess.run(['ip','-j','address','show','up'], capture_output=True, text=True, timeout=2, check=True)
        for iface in json.loads(p.stdout):
            for info in iface.get('addr_info', []):
                try: found.add(str(address(info['local'], loopback)))
                except (ValueError, KeyError): pass
    except (OSError, subprocess.SubprocessError, ValueError): pass
    for family, dest in [(socket.AF_INET, ('192.0.2.1', 9)), (socket.AF_INET6, ('2001:db8::1', 9, 0, 0))]:
        try:
            with socket.socket(family, socket.SOCK_DGRAM) as s:
                s.connect(dest)
                found.add(str(address(s.getsockname()[0], loopback)))
        except (OSError, ValueError): pass
    if loopback: found.add('127.0.0.1')
    return sorted(found, key=lambda s: (not ipaddress.ip_address(s).is_global, ipaddress.ip_address(s).version, s))

def keys(private, own_raw, peer, peer_raw):
    if own_raw == peer_raw: raise ValueError('own invitation')
    shared = private.exchange(X25519PublicKey.from_public_bytes(decode(peer['key'], 64)))
    ordered = sorted([own_raw, peer_raw])
    transcript = hashlib.sha256(b'R01-A transcript\0' + ordered[0] + b'\0' + ordered[1]).digest()
    material = HKDF(algorithm=hashes.SHA256(), length=64, salt=transcript, info=b'R01-A HMAC directions').derive(shared)
    first, second = material[:32], material[32:]
    return transcript[:16], *((first, second) if own_raw == ordered[0] else (second, first))

def packet(tag, kind, seq, key):
    head = HEADER.pack(MAGIC, tag, kind, seq)
    return head + hmac.digest(key, head, 'sha256')

def unpack(data, tag, key):
    if len(data) != HEADER.size + 32: return None
    head, mac = data[:-32], data[-32:]
    if not hmac.compare_digest(hmac.digest(key, head, 'sha256'), mac): return None
    magic, sess, kind, seq = HEADER.unpack(head)
    if magic != MAGIC or sess != tag or kind not in (1, 2): return None
    return kind, seq

def clipboard_command(command, deadline, value=None):
    executable = shutil.which(command)
    if not executable:
        raise ValueError(command + ' not installed')
    timeout = min(3, deadline - time.monotonic())
    if timeout <= 0:
        raise ValueError('own invitation expired')
    # Own the helper process group; never launch a shell or clipboard watcher.
    with subprocess.Popen([executable], stdin=subprocess.PIPE if value is not None else subprocess.DEVNULL,
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                          start_new_session=True) as proc:
        try:
            out, _ = proc.communicate(value, timeout=timeout)
        except (subprocess.TimeoutExpired, KeyboardInterrupt):
            try: os.killpg(proc.pid, signal.SIGKILL)
            except ProcessLookupError: pass
            proc.communicate()
            raise
        if proc.returncode:
            raise ValueError(command + ' failed')
        return out

def copy_invitation(token, backend, deadline):
    if backend == 'termux':
        clipboard_command('termux-clipboard-set', deadline, token.encode('ascii'))
        return 'Clipboard helper completed; paste to verify.'
    if backend == 'osc52':
        if not sys.stdout.isatty():
            raise ValueError('OSC 52 requires a terminal')
        # Base64 of our own canonical token, never arbitrary terminal escapes.
        sys.stdout.write('\x1b]52;c;' + base64.b64encode(token.encode('ascii')).decode('ascii') + '\x07')
        sys.stdout.flush()
        return 'Copy requested via OSC 52; paste to verify (terminal may deny).'
    raise ValueError('clipboard disabled')

def read_peer(token, deadline, args):
    print('Copy privately; expires in 5 minutes. Paste the other invitation:', flush=True)
    interactive = sys.stdin.isatty() and sys.stdout.isatty()
    if args.copy and not interactive:
        raise ValueError('--copy requires an interactive terminal')
    backend = args.clipboard
    if backend == 'auto':
        backend = 'termux' if shutil.which('termux-clipboard-set') else 'osc52'
    def copy():
        try: print(copy_invitation(token, backend, deadline), flush=True)
        except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
            print('Copy unavailable: ' + str(exc) + '. Select INVITE manually.', flush=True)
    if interactive:
        print('[Enter] Copy my invitation | Paste peer invitation + Enter', flush=True)
        if backend == 'termux': print('[p + Enter] Read peer invitation from clipboard', flush=True)
        if args.copy: copy()
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0: raise ValueError('own invitation expired')
        ready, _, _ = select.select([sys.stdin], [], [], remaining)
        if not ready: raise ValueError('own invitation expired')
        line = sys.stdin.readline(4110)
        if not line or not line.endswith('\n'): raise ValueError('missing or oversized invitation')
        line = line.strip()
        if interactive and not line:
            copy()
            continue
        if interactive and line == 'p' and backend == 'termux':
            try:
                data = clipboard_command('termux-clipboard-get', deadline)
                if len(data) > 4109: raise ValueError('clipboard invitation too long')
                line = data.decode('ascii').strip()
            except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
                print('Paste unavailable: ' + str(exc) + '. Paste manually.', flush=True)
                continue
        try:
            peer, raw = parse(line, args.loopback)
            if peer['key'] == parse(token, args.loopback)[0]['key']:
                raise ValueError('own invitation; paste the other device invitation')
            return peer, raw
        except ValueError as exc:
            if not interactive: raise
            print('Invitation rejected: ' + str(exc) + '. Try again.', flush=True)

def run(args):
    addresses = [] if args.stun_only else sorted(set(str(address(a, args.loopback)) for a in args.advertise)) if args.advertise else discover(args.loopback)
    if len(addresses) > MAX_CANDIDATES: raise ValueError('too many addresses; select with --advertise')
    if args.stun_only and (not args.stun or args.advertise): raise ValueError('--stun-only requires --stun and no --advertise')
    if not addresses and not args.stun: raise ValueError('no address; use --advertise YOUR_LOCAL_IP')
    sockets, candidates = {}, []
    with selectors.DefaultSelector() as sel:
        try:
            for a in addresses:
                v = ipaddress.ip_address(a).version
                if v not in sockets:
                    s = socket.socket(socket.AF_INET if v == 4 else socket.AF_INET6, socket.SOCK_DGRAM)
                    sockets[v] = s
                    if v == 6: s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
                    s.bind(('0.0.0.0' if v == 4 else '::', 0))
                    s.setblocking(False)
                    sel.register(s, selectors.EVENT_READ, v)
                candidates.append([a, sockets[v].getsockname()[1]])
            if args.stun:
                if 4 not in sockets:
                    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                    sockets[4] = s
                    s.bind(('0.0.0.0', 0))
                    s.setblocking(False)
                    sel.register(s, selectors.EVENT_READ, 4)
                endpoint = stun_resolve(args.stun)
                print('STUN opt-in | server: %s:%d | local UDP port: %d' % (*endpoint, sockets[4].getsockname()[1]), flush=True)
                observed = stun_binding(sockets[4], endpoint)
                a = address(observed[0], args.loopback)
                if not a.is_global and not (args.loopback and a.is_loopback):
                    raise ValueError('STUN returned a non-global IPv4 endpoint')
                candidate = [str(a), observed[1]]
                if candidate not in candidates: candidates.append(candidate)
                print('STUN observed endpoint: %s:%d' % observed, flush=True)
                if len(candidates) > MAX_CANDIDATES: raise ValueError('too many candidates; select with --advertise or --stun-only')
            private = X25519PrivateKey.generate()
            public = private.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)
            deadline = time.monotonic() + TTL
            own = {'v':1,'key':encode(public),'nonce':encode(os.urandom(16)),'expires':int(time.time())+TTL,'candidates':candidates}
            raw = canonical(own)
            token = PREFIX + encode(raw)
            print('INVITE=' + token, flush=True)
            print(VERSION + ' | advertised candidates: ' + ', '.join(f'{a}:{p}' if ':' not in a else f'[{a}]:{p}' for a,p in candidates), flush=True)
            peer, peer_raw = read_peer(token, deadline, args)
            del token
            if time.monotonic() >= deadline: raise ValueError('own invitation expired')
            if peer['key'] == own['key']: raise ValueError('own public key')
            tag, tx, rx = keys(private, raw, peer, peer_raw)
            del private, raw, peer_raw, own, public
            print('Invitation consumed for this process. Session check:', tag.hex()[:16], flush=True)
            targets = {(ipaddress.ip_address(a).version, a, port) for a,port in peer['candidates'] if ipaddress.ip_address(a).version in sockets}
            if not targets: raise ValueError('no common address family')
            # Only exchanged candidates or authenticated source endpoints; bounded rate and duration.
            start = time.monotonic(); end = min(start + args.seconds, deadline); next_send = start
            seq = 0; pending = {}; samples = []; received = set(); send_errors = 0; rejected = 0; sent = 0
            confirmed = set()
            while time.monotonic() < end:
                now = time.monotonic()
                if now >= next_send:
                    for v,a,port in sorted(targets):
                        seq += 1
                        try:
                            sockets[v].sendto(packet(tag,1,seq,tx),(a,port))
                            pending[seq] = (time.monotonic(),v,a,port); sent += 1
                        except OSError: send_errors += 1
                    next_send = now + .5
                for key,_ in sel.select(max(0,min(.1,end-time.monotonic(),next_send-time.monotonic()))):
                    s,v = key.fileobj,key.data
                    try: data,src = s.recvfrom(2048)
                    except (BlockingIOError, OSError): continue
                    parsed = unpack(data,tag,rx)
                    if parsed is None: rejected += 1; continue
                    kind,n = parsed
                    try: a = str(address(src[0], args.loopback))
                    except ValueError: continue
                    ep = (v,a,src[1])
                    if kind == 1:
                        if n in received or len(received) >= 8192: continue
                        received.add(n)
                        if len(targets) < MAX_CANDIDATES * 2: targets.add(ep)
                        try: s.sendto(packet(tag,2,n,tx),src)
                        except OSError: send_errors += 1
                    elif n in pending:
                        t,pv,pa,pp = pending.pop(n)
                        samples.append((time.monotonic()-t)*1000)
                        if len(samples) == 1:
                            print(f'LINK CONFIRMED | IPv{v} | RTT {samples[-1]:.3f} ms', flush=True)
                        confirmed.add((pv,pa,pp,v,a,src[1]))
                        if len(targets) < MAX_CANDIDATES * 2: targets.add(ep)
            vals = sorted(samples)
            # RTT includes scheduling and application processing. Not one-way audio latency.
            result = {'stage':'R01-B' if args.stun else 'R01-A','discovery':'stun' if args.stun else 'none','status':'PASS' if vals else 'NO_ROUTE_OBSERVED','sent':sent,'matched_pongs':len(vals),'received_unique_pings':len(received),'send_errors':send_errors,'rejected_packets':rejected,'confirmed_path_count':len(confirmed),'rtt_ms_min':round(vals[0],3) if vals else None,'rtt_ms_median':round(statistics.median(vals),3) if vals else None,'rtt_ms_p95':round(vals[max(0,(95*len(vals)+99)//100-1)],3) if vals else None}
            print(json.dumps(result,sort_keys=True),flush=True)
            return 0 if vals else 1
        finally:
            for s in sockets.values(): s.close()

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--version', action='version', version=VERSION)
    p.add_argument('--advertise',action='append',default=[],metavar='IP',help='explicit IP candidate; repeat for more; uses the actual bound UDP port')
    p.add_argument('--seconds',type=int,default=60,choices=range(5,121),metavar='5..120')
    p.add_argument('--loopback',action='store_true',help='allow loopback for local tests only')
    p.add_argument('--clipboard', choices=['auto','termux','osc52','off'], default='auto', help='explicit copy backend; auto prefers Termux helper')
    p.add_argument('--copy', action='store_true', help='request copy immediately at interactive startup')
    p.add_argument('--stun', metavar='HOST:PORT', help='explicit IPv4 STUN Binding request on peer UDP socket; discloses source endpoint to server')
    p.add_argument('--stun-only', action='store_true', help='advertise only STUN-observed IPv4 endpoint; no host candidates')
    p.add_argument('--check', action='store_true', help='check crypto locally; no sockets')
    args = p.parse_args()
    if CRYPTO_ERROR is not None:
        print('Crypto dependency unavailable: ' + str(CRYPTO_ERROR), file=sys.stderr)
        print('See README.md: Termux CFFI repair. No socket opened.', file=sys.stderr)
        return 2
    try:
        if args.check:
            a,b = X25519PrivateKey.generate(), X25519PrivateKey.generate()
            if a.exchange(b.public_key()) != b.exchange(a.public_key()): raise ValueError('X25519 self-check failed')
            print('X25519: OK'); return 0
        return run(args)
    except KeyboardInterrupt: print('\nInterrupted; sockets closed.',file=sys.stderr); return 130
    except (ValueError, OSError, EOFError) as e: print('Probe failed: '+str(e),file=sys.stderr); return 2
if __name__ == '__main__': sys.exit(main())
