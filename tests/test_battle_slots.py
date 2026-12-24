"""No owner data in these negative fixtures."""
import importlib.util, pathlib, tempfile, unittest
import sys
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"tools"))
spec=importlib.util.spec_from_file_location('layout',pathlib.Path(__file__).resolve().parents[1]/'tools/check_battle_slots.py')
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
class Guard(unittest.TestCase):
 def test_rows(self):
  with self.assertRaises(ValueError):m.fields(b'[Cell]\n1\n[Cell]\n2\n')
  with self.assertRaises(ValueError):m.tuples(['2 -1 9999999'],3)
  with self.assertRaises(ValueError):m.tuples(['2 -1'],3)
 def test_input_bounds(self):
  with self.assertRaises(ValueError):m.fields(b'['+b'x'*4097+b']')
  with self.assertRaises(ValueError):m.fields(b'\n'.join(('[sec%d]'%i).encode() for i in range(1025)))
  with self.assertRaises(ValueError):m.fields(b'[x]\n'+b'0\n'*16385)
  for path in ('../unsafe','/absolute','C:/drive','..'+chr(92)+'unsafe',''):
   with self.assertRaises(ValueError):m.load('.',path,80)
 def test_local(self):
  with tempfile.TemporaryDirectory() as d:
   p=pathlib.Path(d);(p/'MAP').mkdir();f=p/'MAP/a';f.write_bytes(b'ok')
   self.assertEqual(m.load(p,'map/A',5),b'ok')
   with self.assertRaises(ValueError):m.load(p,'map/a',1)
   with self.assertRaises(ValueError):m.load(p/'..'/p.name,'map/a',10)
   try:(p/'link').symlink_to(p/'MAP',target_is_directory=True)
   except OSError:return
   with self.assertRaises(ValueError):m.load(p/'link','a',5)
   (p/'MAP/A').write_bytes(b'two')
   if len(list((p/'MAP').iterdir()))==2:
    with self.assertRaises(ValueError):m.load(p,'map/a',10)
if __name__=='__main__':unittest.main()
