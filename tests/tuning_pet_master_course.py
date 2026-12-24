import sys, unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import tune_rules as tx
class Contract(unittest.TestCase):
    def test_source_default_and_types(self):
        g=tx.groups()['pet_master_course']
        self.assertEqual(g['file'],'pet_master_course.local.json')
        self.assertEqual({k:v['default'] for k,v in g['fields'].items()},{'allow_local_course':False})
        self.assertEqual(tx.make(g,['allow_local_course=true']),{'allow_local_course':True})
        for bad in [['allow_local_course=1'],['grant_job=true'],['allow_local_course=false','allow_local_course=true']]:
            with self.assertRaises(ValueError):tx.make(g,bad)
if __name__=='__main__':unittest.main()
