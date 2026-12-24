#!/usr/bin/env python3
import sys,unittest
from pathlib import Path
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'tools'))
import tune_rules as t
class Test(unittest.TestCase):
 def test_only_new_entry_is_configurable(self):
  g=t.groups()['bag_egg_entry'];m=g['fields']['mode']
  self.assertEqual(g['file'],'bag_egg_entry.local.json')
  self.assertEqual(m['default'],'place_one')
  self.assertEqual(set(m['choices']),{'place_one','confirm_first'})
  for value in m['choices']:self.assertEqual(t.make(g,['mode='+value]),{'mode':value})
  for bad in ['cross_family','free_egg','0','True']:
   with self.assertRaises(ValueError):t.make(g,['mode='+bad])
  with self.assertRaises(ValueError):t.make(g,['max_count=99'])
if __name__=='__main__':unittest.main()
