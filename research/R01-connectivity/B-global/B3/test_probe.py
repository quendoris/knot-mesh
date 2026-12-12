import json
import pathlib
import socket
import signal
import struct
import subprocess
import sys
import time
import unittest
from unittest.mock import patch
import probe


class Tests(unittest.TestCase):
    def test_invitation_without_clock(self):
        _, raw, token = probe.invitation(('127.0.0.1', 12345))
        with patch('time.time', return_value=0):
            a = probe.parse(token, True)
        with patch('time.time', return_value=10**12):
            b = probe.parse('INVITE='+token, True)
        self.assertEqual(a, b)
        self.assertNotIn('expires', a[0])
        self.assertEqual(a[1], raw)
        with self.assertRaises(ValueError):
            probe.parse('R01.'+token[4:], True)

    def test_authenticated_phases(self):
        tag, key = b'a'*16, b'b'*32
        for kind in range(1, 6):
            data = probe.packet(tag, kind, 9, key)
            self.assertEqual(probe.unpack(data, tag, key), (kind, 9))
            self.assertIsNone(probe.unpack(data[:-1]+bytes([data[-1]^1]), tag, key))
            self.assertIsNone(probe.unpack(data, tag, b'c'*32))

    def test_waiting_stun_refresh_and_rotation(self):
        from stun_probe import COOKIE, HEADER
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as server:
            server.bind(('127.0.0.1', 0))
            server.settimeout(6)
            cmd = [sys.executable, '-B', str(pathlib.Path(__file__).with_name('probe.py')),
                   '--stun', f'127.0.0.1:{server.getsockname()[1]}', '--loopback',
                   '--keepalive-seconds', '1']
            p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                 stderr=subprocess.PIPE, text=True)
            try:
                sources = []
                for port in (12345, 12345, 12346):
                    req, src = server.recvfrom(1024)
                    sources.append(src)
                    attr = struct.pack('!HHBBHI', 0x0020, 8, 0, 1,
                                       port ^ (COOKIE >> 16), 0x7f000001 ^ COOKIE)
                    server.sendto(HEADER.pack(0x0101, len(attr), COOKIE, req[8:20])+attr, src)
                time.sleep(.2)
                p.send_signal(signal.SIGINT)
                out, err = p.communicate(timeout=5)
                self.assertEqual(p.returncode, 130, err)
                self.assertEqual(len(set(sources)), 1)
                invites = [probe.parse(x, True)[0] for x in out.splitlines() if x.startswith('INVITE=')]
                self.assertEqual(len(invites), 2, out)
                self.assertEqual([x['candidates'][0][1] for x in invites], [12345, 12346])
                self.assertNotEqual(invites[0]['key'], invites[1]['key'])
                self.assertIn('Mapping changed', out)
            finally:
                if p.poll() is None:
                    p.kill(); p.communicate()

    def test_skew(self):
        cmd = [sys.executable, '-B', str(pathlib.Path(__file__).with_name('probe.py')),
               '--advertise','127.0.0.1','--loopback','--seconds','5','--interval-ms','100']
        ps = [subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                               stderr=subprocess.PIPE, text=True) for _ in range(2)]
        try:
            tokens = [p.stdout.readline().strip() for p in ps]
            ps[0].stdin.write(tokens[1]+'\n'); ps[0].stdin.flush()
            time.sleep(2)
            ps[1].stdin.write(tokens[0]+'\n'); ps[1].stdin.flush()
            for i,p in enumerate(ps):
                out, err = p.communicate(timeout=15)
                self.assertEqual(p.returncode, 0, err)
                r = json.loads(out.splitlines()[-1])
                self.assertEqual(r['matched_pongs'], 50)
                self.assertEqual(r['received_unique_pings'], 50)
                self.assertTrue(r['peer_done'])
                self.assertEqual(r['deadline_misses_250ms'], 0)
                if i == 0: self.assertGreaterEqual(r['readiness_ms'], 1700)
                print(r)
        finally:
            for p in ps:
                if p.poll() is None:
                    p.kill(); p.communicate()


if __name__ == '__main__':
    unittest.main()
