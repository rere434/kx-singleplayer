import importlib.util,json,math,os,struct,tempfile,unittest
from pathlib import Path
BASE=Path(__file__).resolve().parents[2]
import sys
sys.path.insert(0,str(BASE/'tools'))
spec=importlib.util.spec_from_file_location('kx_asset_scan',BASE/'tools/import_assets.py')
a=importlib.util.module_from_spec(spec);spec.loader.exec_module(a)
def frame(ms=0,lens=45,x=2):
 return struct.pack('<I7f',ms,lens,x,0,0,0,0,0)
def track(*frames):return struct.pack('<I',len(frames))+b''.join(frames)
class CameraDomain(unittest.TestCase):
 def setUp(self):
  self.temp=tempfile.TemporaryDirectory();root=Path(self.temp.name);self.r=root/'root';self.r.mkdir();self.out=root/'data';self.ec=self.r/'EC';self.ec.mkdir()
 def tearDown(self):self.temp.cleanup()
 def put(self,rel,blob):
  p=self.r/rel;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(blob);return p
 def rows(self):
  a.scan(self.r,self.out);return json.loads((self.out/'catalog.json').read_text())['entries']
 def test_positive_and_reading(self):
  self.put('EC/one.EC',track(frame(),frame(91)));self.put('EC/a/read.ec',b'Not an original');self.put('data/other.ec',b'not a camera')
  r=self.rows();self.assertEqual(r['EC/one.EC']['camera'],{'key_count':2,'duration_ms':91});self.assertEqual(r['EC/one.EC']['parse'],'camera_keys');self.assertEqual(r['EC/one.EC']['gameplay'],'unknown')
  for key in ['EC/a/read.ec','data/other.ec']:self.assertEqual(r[key]['kind'],'opaque');self.assertNotIn('sha256',r[key])
 def test_invalid(self):
  for i,b in enumerate([b'',track(),track(frame(3)),track(frame(),frame()),track(frame(),frame(180001)),track(frame(lens=float('nan'))),track(frame(lens=170)),track(frame(x=0)),track(frame(x=200000)),track(frame())+b'!',b'x'*(4+32*4096+1)]):
   p=self.put(f'EC/invalid{i}.ec',b);d=a.camera_probe(p,p.stat());self.assertEqual(d['parse'],'invalid_camera',i);self.assertNotIn('camera',d)
 def test_camera_only_not_playable(self):
  self.put('EC/cam.ec',track(frame()));self.put('data/opts.dat',b'');s=a.scan(self.r,self.out);self.assertFalse(s['ok'])
 def test_negative_remaining_support(self):
  self.put('EC/intro.ec',track(frame()));self.put('c3/body/aa.c3',b'x');s=a.scan(self.r,self.out);self.assertFalse(s['ok'])
if __name__=='__main__':unittest.main()
