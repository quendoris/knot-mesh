import json
import pathlib
import socket
import struct
import subprocess
import sys
import threading
import unittest
from unittest.mock import patch
import stun_probe as stun


def response(tx, addr, port):
    attr = struct.pack('!HHBBHI', 0x0020, 8, 0, 1, port ^ (stun.COOKIE >> 16), int.from_bytes(socket.inet_aton(addr), 'big') ^ stun.COOKIE)
    return stun.HEADER.pack(0x0101, len(attr), stun.COOKIE, tx) + attr


class StunTests(unittest.TestCase):
    def test_rfc5769_ipv4(self):
        raw = bytes.fromhex('0101003c2112a442b7e7a701bc34d686fa87dfae8022000b7465737420766563746f7220002000080001a147e112a643000800142b91f599fd9e90c38c7489f92af9ba53f06be7d780280004c07d4c96')
        self.assertEqual(stun.mapped(raw, raw[8:20]), ('192.0.2.1', 32853))

    def test_wrong_transaction_and_truncation(self):
        tx = b'a'*12
        p = response(tx, '192.0.2.2', 34567)
        for raw, check in [(p, b'b'*12), (p[:-1], tx), (p+b'\0', tx), (p[:4]+b'\0'*4+p[8:], tx), (p[:20]+b'\x00\x20\xff\xff'+p[24:], tx)]:
            with self.assertRaises(ValueError): stun.mapped(raw, check)

    def test_duplicate_and_missing_mapping(self):
        tx=b'a'*12
        attr=response(tx, '192.0.2.2', 34567)[20:]
        for body in (b'',attr+attr):
            with self.assertRaises(ValueError): stun.mapped(stun.HEADER.pack(0x0101,len(body),stun.COOKIE,tx)+body,tx)

    def test_two_processes_same_socket(self):
        server=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
        server.bind(('127.0.0.1',0)); server.settimeout(.1)
        stop=threading.Event(); seen=[]
        def serve():
            while not stop.is_set():
                try: data,src=server.recvfrom(1024)
                except socket.timeout: continue
                if len(data)==20 and data[:8]==bytes.fromhex('000100002112a442'):
                    seen.append(src)
                    server.sendto(response(data[8:],*src),src)
        t=threading.Thread(target=serve); t.start(); ps=[]
        try:
            cmd=[sys.executable,'-B',str(pathlib.Path(__file__).with_name('probe.py')),'--loopback','--stun-only','--stun',f'127.0.0.1:{server.getsockname()[1]}','--seconds','5']
            ps=[subprocess.Popen(cmd,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True) for _ in range(2)]
            tokens=[]
            import probe
            for p in ps:
                for _ in range(4):
                    line=p.stdout.readline()
                    if line.startswith('INVITE='):
                        tokens.append(line.strip());break
                else: self.fail('missing invitation')
            for i,p in enumerate(ps):
                p.stdin.write(tokens[1-i]+'\n');p.stdin.flush()
            self.assertEqual({tuple(probe.parse(t,True)[0]['candidates'][0]) for t in tokens},set(seen))
            for p in ps:
                out,err=p.communicate(timeout=10);self.assertEqual(p.returncode,0,err)
                r=json.loads(out.splitlines()[-1]);self.assertEqual(r['stage'],'R01-B');self.assertEqual(r['matched_pongs'],10)
                print('STUN loopback:',r)
        finally:
            for p in ps:
                if p.poll() is None: p.kill();p.communicate()
            stop.set();t.join();server.close()

if __name__=='__main__': unittest.main()
