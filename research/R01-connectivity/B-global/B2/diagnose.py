"""R01-B.2: opt-in IPv4 STUN diagnostics; no peer packets or keys.
Run --matrix to contact four documented public STUN endpoints.
Public output excludes observed IP addresses and ports.
"""
import argparse
import json
import os
from pathlib import Path
import socket
import struct
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'B1'))
from stun_probe import COOKIE, HEADER, mapped, request

MATRIX = ('stun.l.google.com:19302', 'stun.cloudflare.com:3478',
          'stun.cloudflare.com:53', 'global.stun.twilio.com:3478')


def attempt(sock, endpoint, wait=1.0):
    tx = os.urandom(12)
    row = dict(sent=0, received=0, wrong_source=0, invalid=0, errors=0)
    for _ in range(3):
        try:
            sock.sendto(request(tx), endpoint)
            row['sent'] += 1
        except OSError:
            row['errors'] += 1
            continue
        end = time.monotonic() + wait
        while time.monotonic() < end:
            sock.settimeout(max(0.001, end - time.monotonic()))
            try:
                data, src = sock.recvfrom(2048)
            except socket.timeout:
                break
            except OSError:
                row['errors'] += 1
                break
            row['received'] += 1
            if src != endpoint:
                row['wrong_source'] += 1
                continue
            try:
                observed = mapped(data, tx)
            except ValueError:
                row['invalid'] += 1
                continue
            return dict(row, status='BINDING_OK'), observed
    return dict(row, status='NO_VALID_BINDING'), None


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--matrix', action='store_true', required=True)
    p.add_argument('--show-endpoints', action='store_true')
    args = p.parse_args()
    rows, observed = [], set()
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(('0.0.0.0', 0))
        for spec in MATRIX:
            host, port = spec.rsplit(':', 1)
            try:
                endpoints = list(dict.fromkeys(x[4] for x in socket.getaddrinfo(
                    host, int(port), socket.AF_INET, socket.SOCK_DGRAM)))
            except OSError:
                rows.append(dict(server=spec, status='DNS_ERROR'))
                print(spec, 'DNS_ERROR', file=sys.stderr, flush=True)
                continue
            for i, endpoint in enumerate(endpoints[:2]):
                row, result = attempt(sock, endpoint)
                row.update(server=spec, address_index=i, dns_count=len(endpoints))
                rows.append(row)
                if result:
                    observed.add(result)
                print(spec, row['status'], 'sent=', row['sent'],
                      'received=', row['received'], file=sys.stderr, flush=True)
                if args.show_endpoints and result:
                    print('PRIVATE mapped endpoint:', result, file=sys.stderr)
    print(json.dumps(dict(stage='R01-B.2', rows=rows,
                          distinct_observed_mappings=len(observed)), sort_keys=True))
    return 0 if observed else 1


if __name__ == '__main__':
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(130)
