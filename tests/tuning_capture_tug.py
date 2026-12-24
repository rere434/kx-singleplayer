from pathlib import Path
import sys,unittest
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import tune_rules as tx
class Contract(unittest.TestCase):
    def test_keyboard_fallback_and_thresholds(self):
        group=tx.groups()['capture_tug'];self.assertEqual(group['file'],'capture_tug.local.json')
        for k,m in group['fields'].items():
            if m['type']=='bool':
                self.assertFalse(tx.make(group,[k+'=false'])[k])
                with self.assertRaises(ValueError):tx.make(group,[k+'=1'])
            else:
                self.assertEqual(tx.make(group,[k+'='+str(m['max'])])[k],m['max'])
                with self.assertRaises(ValueError):tx.make(group,[k+'='+str(m['min']-1)])
if __name__=='__main__': unittest.main()
