"""Minimal RFC 8489 IPv4 Binding diagnostic, not ICE or a STUN security layer."""
import ipaddress
import os
import select
import socket
import struct
import time

COOKIE = 0x2112A442
HEADER = struct.Struct('!HHI12s')


def request(tx):
    return HEADER.pack(0x0001, 0, COOKIE, tx)


def mapped(data, tx):
    if len(data) < 20:
        raise ValueError('short STUN header')
    kind, length, cookie, transaction = HEADER.unpack_from(data)
    if kind != 0x0101 or cookie != COOKIE or transaction != tx or length % 4 or len(data) != 20 + length:
        raise ValueError('unexpected STUN response')
    pos = 20
    result = None
    while pos < len(data):
        if pos + 4 > len(data):
            raise ValueError('short STUN attribute')
        attr, size = struct.unpack_from('!HH', data, pos)
        pos += 4
        end = pos + size
        padded = pos + ((size + 3) & ~3)
        if padded > len(data):
            raise ValueError('truncated STUN attribute')
        if attr == 0x0020:
            if size != 8 or data[pos:pos+2] != b'\x00\x01' or result is not None:
                raise ValueError('invalid IPv4 XOR-MAPPED-ADDRESS')
            port, ip = struct.unpack_from('!HI', data, pos+2)
            port ^= COOKIE >> 16
            ip = ipaddress.IPv4Address(ip ^ COOKIE)
            if not port or ip.is_unspecified or ip.is_multicast or ip.is_link_local or int(ip) == 0xffffffff:
                raise ValueError('invalid mapped endpoint')
            result = (str(ip), port)
        pos = padded
    if result is None:
        raise ValueError('no XOR-MAPPED-ADDRESS')
    return result


def resolve(spec):
    host, sep, port = spec.rpartition(':')
    if not sep or not host or not port.isascii() or not port.isdecimal() or not 1 <= int(port) <= 65535:
        raise ValueError('--stun requires IPv4 host:port')
    return socket.getaddrinfo(host, int(port), socket.AF_INET, socket.SOCK_DGRAM)[0][4]


def binding(sock, endpoint, timeout=3.0):
    """Use the very same socket that will send peer packets; no socket rebind."""
    tx = os.urandom(12)
    payload = request(tx)
    deadline = time.monotonic() + timeout
    for delay in (0.5, 1.0, 1.5):
        sock.sendto(payload, endpoint)
        until = min(deadline, time.monotonic() + delay)
        while time.monotonic() < until:
            ready, _, _ = select.select([sock], [], [], max(0, until-time.monotonic()))
            if not ready:
                break
            try:
                data, src = sock.recvfrom(2048)
            except BlockingIOError:
                continue
            if src != endpoint:
                continue
            try:
                return mapped(data, tx)
            except ValueError:
                continue
        if time.monotonic() >= deadline:
            break
    raise ValueError('STUN binding not observed; check network or explicitly select another server')
