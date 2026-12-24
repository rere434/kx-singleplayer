import json,sys,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import tune_rules as t
class Twins(unittest.TestCase):
    def test_actual_checked_defaults_and_frontend(self):
        group=t.groups()["paired_jewelry"]
        self.assertEqual(group["file"],"paired_jewelry.local.json")
        self.assertEqual(group["fields"]["capacity"]["default"],32)
        self.assertIs(group["fields"]["enabled"]["default"],True)
        self.assertEqual(t.make(group,["capacity=2","enabled=false"]),{"capacity":2,"enabled":False})
        for key in ["capacity=1","capacity=129","capacity=true","enabled=1","enabled=0","capacity=3.5","capacity=3","unknown=1"]:
            if key=="capacity=3":
                with self.assertRaises(ValueError):t.make(group,[key,key])
            else:
                with self.assertRaises(ValueError):t.make(group,[key])
if __name__=="__main__":unittest.main()
