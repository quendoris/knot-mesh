import contextlib, io, json, socket, threading, time, unittest
from types import SimpleNamespace
import probe
from route_state import Path, SILENCE, VALIDITY


class Rebinding:
    def __init__(self, a, b, start):
        self.a, self.b, self.start = a, b, start
    def active(self):
        elapsed = time.monotonic() - self.start
        return self.b if 1.0 <= elapsed < 3.0 else self.a
    def fileno(self): return self.active().fileno()
    def sendto(self, data, dest): return self.active().sendto(data, dest)
    def recvfrom(self, n): return self.active().recvfrom(n)


class Tests(unittest.TestCase):
    def test_challenge(self):
        a,b,c = ('127.0.0.1',1),('127.0.0.1',2),('127.0.0.1',3)
        p = Path(a,0)
        self.assertIsNone(p.observe(b,SILENCE-1))
        n = p.observe(b,SILENCE)
        self.assertIsNotNone(n)
        self.assertFalse(p.confirm(c,n,SILENCE+1))
        self.assertFalse(p.confirm(b,n^1,SILENCE+1))
        self.assertFalse(p.confirm(b,n,SILENCE+VALIDITY))
        n = p.observe(b,SILENCE+VALIDITY)
        self.assertTrue(p.confirm(b,n,SILENCE+VALIDITY+1))
        self.assertFalse(p.confirm(b,n,SILENCE+VALIDITY+2))
        self.assertEqual(p.changes,1)
        self.assertEqual(p.route,b)

    def test_rebinding(self):
        with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as a, socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as b, socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as c:
            for s in (a,b,c):
                s.bind(('127.0.0.1',0)); s.setblocking(False)
            changing = Rebinding(b,c,time.monotonic())
            args=SimpleNamespace(interval_ms=20,seconds=5,connect_timeout=5,loopback=True)
            tag,k1,k2=b'x'*16,b'y'*32,b'z'*32
            out=io.StringIO(); errors=[]
            def run(s,target,keys):
                try: probe.exchange(s,target,keys,args)
                except Exception as e: errors.append(e)
            with contextlib.redirect_stdout(out):
                threads=[threading.Thread(target=run,args=(a,b.getsockname(),(tag,k1,k2))),threading.Thread(target=run,args=(changing,a.getsockname(),(tag,k2,k1)))]
                for t in threads: t.start()
                for t in threads: t.join(15)
            self.assertFalse(any(t.is_alive() for t in threads))
            self.assertFalse(errors,errors)
            rows=[json.loads(x) for x in out.getvalue().splitlines() if x.startswith('{')]
            self.assertEqual(len(rows),2,out.getvalue())
            self.assertEqual(sorted(r['path_changes'] for r in rows),[0,2],rows)
            for row in rows:
                self.assertTrue(row['peer_done'])
                self.assertGreater(row['matched_pongs'],200)
                print(row)

if __name__=='__main__': unittest.main()
