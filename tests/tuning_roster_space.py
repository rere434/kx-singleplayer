#!/usr/bin/env python3
import unittest,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import tune_rules as tx
class PetSpaceTuning(unittest.TestCase):
    def test_options(self):
        g=tx.groups()['pet_roster_space']
        self.assertEqual(g['file'],'pet_roster_space.local.json')
        self.assertEqual(g['fields']['new_adventure_mode']['default'],'guide_progression')
        for m in ('guide_progression','legacy_floor'):
            self.assertEqual(tx.make(g,['new_adventure_mode='+m]),{'new_adventure_mode':m})
        for s in ('new_adventure_mode=free_all','initial_total=31','grant=true'):
            with self.assertRaises(ValueError):tx.make(g,[s])
if __name__=='__main__':unittest.main()
