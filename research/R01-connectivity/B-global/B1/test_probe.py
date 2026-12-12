import subprocess, sys, unittest, json, time, pathlib, base64
import probe
from unittest.mock import patch
import io
from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat

def invitation(key, nonce):
    obj = {'v':1,'key':probe.encode(key.public_key().public_bytes(Encoding.Raw,PublicFormat.Raw)), 'nonce':probe.encode(nonce*16),'expires':int(time.time())+300,'candidates':[['127.0.0.1',12345]]}
    raw=probe.canonical(obj)
    return obj,raw,probe.PREFIX+probe.encode(raw)
class Tests(unittest.TestCase):
    def test_mutual_keys_and_tamper(self):
        a,b=X25519PrivateKey.generate(),X25519PrivateKey.generate()
        ao,ar,at=invitation(a,b'a'); bo,br,bt=invitation(b,b'b')
        self.assertEqual(probe.parse(at,True),(ao,ar))
        ta,ax,ay=probe.keys(a,ar,bo,br); tb,bx,by=probe.keys(b,br,ao,ar)
        self.assertEqual((ta,ax,ay),(tb,by,bx)); self.assertNotEqual(ax,ay)
        p=probe.packet(ta,1,5,ax)
        self.assertEqual(probe.unpack(p,tb,by),(1,5))
        self.assertIsNone(probe.unpack(p,tb,bx)); self.assertIsNone(probe.unpack(p[:-1]+bytes([p[-1]^1]),tb,by))
        changed=dict(bo); changed['candidates']=[['127.0.0.1',12346]]
        self.assertNotEqual(probe.keys(a,ar,changed,probe.canonical(changed))[0],ta)
    def test_invalid_invitation(self):
        a=X25519PrivateKey.generate(); obj,raw,t=invitation(a,b'a')
        for token in ['x', t+'=', t+'!', t]:
            with self.assertRaises(ValueError): probe.parse(token,False)
        with self.assertRaises(ValueError): probe.parse(t,True,now=obj['expires'])
    def test_full_invite_line(self):
        a=X25519PrivateKey.generate(); obj,raw,t=invitation(a,b'a')
        for value in (t, 'INVITE='+t, '  INVITE='+t+'  ', 'INVITE= '+t):
            self.assertEqual(probe.parse(value,True),(obj,raw))
        for value in ('INVITE=INVITE='+t, 'R02.'+t[4:], 'INVITE='+t+'!', 'INVITE='+t+'='):
            with self.assertRaises(ValueError): probe.parse(value,True)
        noncanonical=json.dumps(obj,sort_keys=False).encode('ascii')
        with self.assertRaisesRegex(ValueError,'noncanonical invitation'):
            probe.parse('INVITE='+probe.PREFIX+probe.encode(noncanonical),True)
    def test_osc52_copy(self):
        output = io.StringIO()
        with patch('sys.stdout', output), patch.object(output,'isatty',return_value=True):
            result = probe.copy_invitation('R01.example','osc52',time.monotonic()+10)
        self.assertEqual(output.getvalue(),'\x1b]52;c;'+base64.b64encode(b'R01.example').decode()+'\x07')
        self.assertIn('requested',result)
        with patch('sys.stdout',io.StringIO()):
            with self.assertRaises(ValueError): probe.copy_invitation('R01.example','osc52',time.monotonic()+10)
    def test_termux_copy(self):
        with patch.object(probe,'clipboard_command',return_value=b'') as helper:
            probe.copy_invitation('R01.example','termux',123)
            helper.assert_called_once_with('termux-clipboard-set',123,b'R01.example')
    def test_clipboard_disabled(self):
        with self.assertRaises(ValueError): probe.copy_invitation('R01.example','off',123)
    def test_two_processes(self):
        cmd=[sys.executable,'-B',str(pathlib.Path(__file__).with_name('probe.py')),'--loopback','--advertise','127.0.0.1','--seconds','5']
        ps=[subprocess.Popen(cmd,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True) for _ in range(2)]
        try:
            tokens=[p.stdout.readline().strip().split('=',1)[1] for p in ps]
            for i,p in enumerate(ps): p.stdin.write(('INVITE=' if i==0 else '')+tokens[1-i]+'\n'); p.stdin.flush()
            for p in ps:
                out,err=p.communicate(timeout=10)
                self.assertEqual(p.returncode,0,err)
                self.assertIn('LINK CONFIRMED',out); result=json.loads(out.splitlines()[-1]); self.assertGreater(result['matched_pongs'],0)
                print('loopback result:',result)
        finally:
            for p in ps:
                if p.poll() is None: p.kill(); p.wait()
if __name__=='__main__': unittest.main()
