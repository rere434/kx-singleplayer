import sys,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import tune_rules as tx
class T(unittest.TestCase):
    def test_contract(self):
        g=tx.groups()['pet_master'];self.assertEqual(g['file'],'pet_master.local.json')
        self.assertEqual({k:v['default'] for k,v in g['fields'].items()},{'enabled':True,'allow_local_enrollment':False,'use_offline_rates':False,'initial_pct':1,'levels_per_point':5,'max_pct':5})
        for k,m in g['fields'].items():
            if m['type']=='bool':
                self.assertIs(tx.make(g,[k+'=false'])[k],False)
                with self.assertRaises(ValueError):tx.make(g,[k+'=1'])
            else:
                self.assertEqual(tx.make(g,[k+'='+str(m['max'])])[k],m['max'])
                with self.assertRaises(ValueError):tx.make(g,[k+'='+str(m['max']+1)])
if __name__=='__main__':unittest.main()
