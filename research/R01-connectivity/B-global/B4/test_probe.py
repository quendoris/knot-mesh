import importlib.util, json, subprocess, sys, time, unittest
from pathlib import Path

path = Path(__file__).with_name('probe.py')
spec = importlib.util.spec_from_file_location('b4',path)
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)

class Tests(unittest.TestCase):
    def test_slots(self):
        for now, prev, expected in [(99,-1,None),(100,-1,0),(109,0,None),(110,0,1),(145,1,4),(150,4,None)]:
            self.assertEqual(probe.due_slot(100,now,10,5,prev),expected)

    def test_rates(self):
        for interval in (20,5):
            cmd = [sys.executable,'-B',str(path),'--advertise','127.0.0.1','--loopback','--seconds','5','--interval-ms',str(interval)]
            ps = [subprocess.Popen(cmd,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True) for _ in range(2)]
            try:
                tokens = [p.stdout.readline() for p in ps]
                ps[0].stdin.write(tokens[1]); ps[0].stdin.flush()
                time.sleep(.4)
                ps[1].stdin.write(tokens[0]); ps[1].stdin.flush()
                for p in ps:
                    out,err = p.communicate(timeout=25)
                    r = json.loads(out.splitlines()[-1])
                    self.assertEqual(r['planned'],5000//interval)
                    self.assertEqual(r['attempted']+r['skipped_slots'],r['planned'])
                    self.assertEqual(r['sent']+r['send_errors'],r['attempted'])
                    self.assertEqual(r['matched_pongs']+r['unmatched'],r['sent'])
                    self.assertGreaterEqual(r['attempted'],.95*r['planned'])
                    self.assertTrue(r['peer_done'])
                    self.assertGreater(r['matched_pongs'],0)
                    print(interval,r,flush=True)
            finally:
                for p in ps:
                    if p.poll() is None: p.kill(); p.communicate()

if __name__ == '__main__': unittest.main()
