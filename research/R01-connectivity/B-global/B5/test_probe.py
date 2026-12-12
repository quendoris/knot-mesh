import contextlib, io, json, socket, threading, time, unittest
from types import SimpleNamespace
import probe
from telemetry import Liveness, NS


class GateSocket(socket.socket):
    def sendto(self, data, dest):
        if self.cut_start <= time.monotonic() < self.cut_end:
            raise OSError('synthetic outbound interruption')
        return super().sendto(data, dest)


class Tests(unittest.TestCase):
    def test_gaps(self):
        t = Liveness(0, 5*NS)
        t.reply(NS//2, 20)
        t.tick(2*NS)
        t.reply(2*NS, 300)
        t.reply(3*NS, 20)
        self.assertEqual(t.gaps[0]['duration_ms'], 2500)
        self.assertTrue(t.gaps[0]['recovered'])
        t.finish(5*NS)
        self.assertFalse(t.gaps[1]['recovered'])
        self.assertEqual(t.gaps[1]['duration_ms'], 2000)

    def test_interruption(self):
        with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as a, GateSocket(socket.AF_INET,socket.SOCK_DGRAM) as b:
            for s in (a,b):
                s.bind(('127.0.0.1',0)); s.setblocking(False)
            b.cut_start = time.monotonic()+1.2
            b.cut_end = b.cut_start+1.6
            args=SimpleNamespace(interval_ms=20,seconds=5,connect_timeout=5,loopback=True)
            tag, k1, k2 = b'x'*16,b'y'*32,b'z'*32
            out=io.StringIO()
            errors=[]
            def run(s,target,keys):
                try: probe.exchange(s,target,keys,args)
                except Exception as e: errors.append(e)
            with contextlib.redirect_stdout(out):
                threads=[threading.Thread(target=run,args=(a,b.getsockname(),(tag,k1,k2))),threading.Thread(target=run,args=(b,a.getsockname(),(tag,k2,k1)))]
                for t in threads: t.start()
                for t in threads: t.join(15)
            self.assertFalse(any(t.is_alive() for t in threads))
            self.assertFalse(errors,errors)
            rows=[json.loads(x) for x in out.getvalue().splitlines() if x.startswith('{')]
            self.assertEqual(len(rows),2,out.getvalue())
            for row in rows:
                self.assertTrue(row['peer_done'])
                self.assertTrue(any(g['recovered'] and g['duration_ms']>=1000 for g in row['timely_pong_gaps']),row)
                self.assertGreater(row['matched_pongs'],0)
                print(row)
            self.assertTrue(any(r['send_errors']>0 for r in rows))

if __name__=='__main__': unittest.main()
