import sys, unittest
from pathlib import Path
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'tools'))
import tune_rules as tx
class TestCityKeeper(unittest.TestCase):
    def test_explicit_policy(self):
        g=tx.groups()['city_pet_keeper']
        self.assertEqual(g['file'],'city_pet_keeper.local.json')
        self.assertEqual({k:v['default'] for k,v in g['fields'].items()},{'allow_offsite_test_counter':False,'allow_selected_batch':True})
        for k in g['fields']:
            self.assertIs(tx.make(g,[k+'=true'])[k],True)
            self.assertIs(tx.make(g,[k+'=false'])[k],False)
            for bad in ('1','"false"','null','{}'):
                with self.assertRaises(ValueError):tx.make(g,[k+'='+bad])
        with self.assertRaises(ValueError):tx.make(g,['slots=3000'])
if __name__=='__main__':unittest.main()
