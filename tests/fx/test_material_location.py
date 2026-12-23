import sys,tempfile, unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from fx_baker.material_location import choose
class FXBinding(unittest.TestCase):
 def test_decode_only_current_group(self):
  with tempfile.TemporaryDirectory() as x:
   group=Path(x)/'role';group.mkdir();model=group/'10.c3';model.touch()
   other=Path(x)/'wrong';other.mkdir();(other/'1.dds').touch()
   self.assertIsNone(choose(group,model,r'C:\assets\1.tga')[0])
   tex=group/'1.DDS';tex.touch();found,why=choose(group,model,r'C:\assets\1.tga');self.assertEqual(found,tex);self.assertNotIn('inferred',why)
   fallback=group/'10.DdS';fallback.touch();self.assertEqual(choose(group,model,'2.tga')[0],fallback);self.assertIn('inferred',choose(group,model,'2.tga')[1])
   dup=group/'1.dds';dup.touch()
   if dup!=tex and len([q for q in group.iterdir() if q.stem=='1'])==2:self.assertIsNone(choose(group,model,'1.tga')[0])
   model2=group/'x.c3';self.assertIsNone(choose(group,model2,'../missing/nobody.tga')[0])
if __name__=='__main__':unittest.main()
