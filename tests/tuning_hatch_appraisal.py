#!/usr/bin/env python3
import json,sys,unittest
from pathlib import Path
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'tools'))
import tune_rules as tx
class SectionTest(unittest.TestCase):
    def test_live_registration(self):
        g=tx.groups()['hatch_appraisal']
        self.assertEqual(g['file'],'hatch_appraisal.local.json')
        fields=g['fields']
        self.assertEqual(set(fields),set(['assumed_native_gold_per_pet', 'native_gold_per_local_silver']))
        self.assertIn(g['file'],(root/'game/hatch_appraisal.gd').read_text())
        self.assertGreater(len(fields),0)
        target=root/'rules'/'hatch_appraisal.json'
        base=json.loads(target.read_text())
        for k,m in fields.items():
            self.assertEqual(m['default'],base[k])
            if m['type']=='int':
                for x in (m['min'],m['max'],m['default']):
                    self.assertEqual(tx.make(g,[f'{k}={x}'])[k],x)
                for x in (m['min']-1,m['max']+1,'false','"8"',2.5):
                    with self.assertRaises(ValueError):tx.make(g,[f'{k}={x}'])
            elif m['type']=='enum':
                for x in m['choices']:self.assertEqual(tx.make(g,[k+'='+x])[k],x)
                with self.assertRaises(ValueError):tx.make(g,[k+'=force_unverified'])
            else:
                for x in ('true','false'):self.assertIs(type(tx.make(g,[k+'='+x])[k]),bool)
                for x in ('1','"true"'):
                    with self.assertRaises(ValueError):tx.make(g,[k+'='+x])
        with self.assertRaises(ValueError):tx.make(g,['made_up=1'])
if __name__=='__main__':unittest.main()
