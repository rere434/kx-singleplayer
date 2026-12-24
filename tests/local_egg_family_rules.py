import unittest,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import tune_rules as t
class Test(unittest.TestCase):
 def test_real_section(self):
  g=t.groups()['egg_family_binding']
  self.assertEqual(g['file'],'egg_family_binding.local.json')
  self.assertEqual(g['fields']['mode']['default'],'local_and_reviewed')
  for s in ['reviewed_only','local_and_reviewed']:self.assertEqual(t.make(g,['mode='+s]),{'mode':s})
  for bad in ['false','0','skip_checks','']:
   with self.assertRaises(ValueError):t.make(g,['mode='+bad])
if __name__=='__main__':unittest.main()
