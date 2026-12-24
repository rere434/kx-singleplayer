"""Source-derived gates are not developer switches; local choices are."""
import json, sys, unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
import tune_rules as t

class Followup(unittest.TestCase):
    def test_actual_defaults(self):
        g=t.groups()["cultivation_followup"]
        self.assertEqual(g["file"],"cultivation_followup.local.json")
        self.assertFalse(g["fields"]["local_battle_enabled"]["default"])
        self.assertFalse(g["fields"]["local_link_enabled"]["default"])
        self.assertTrue(g["fields"]["enabled"]["default"])
        self.assertEqual(len(g["fields"]),15)
        for key,meta in g["fields"].items():
            raw=json.dumps(meta["default"],ensure_ascii=False)
            result=t.make(g,[key+"="+raw])
            self.assertTrue(result)
    def test_no_star_or_strict_unlock(self):
        g=t.groups()["cultivation_followup"]
        self.assertEqual(t.make(g,["local_battle_enabled=true","enemy.hp=1000","fox.level=5"]),
                         {"local_battle_enabled":True,"enemy":{"hp":1000},"fox":{"level":5}})
        for k in ("fox.total_stars=99","ignore_predecessor=true","skip_6141=true","allow_missing_body=true",
                  "enemy.hp=0","fox.loyalty=101","local_link_enabled=1"):
            with self.assertRaises(ValueError):t.make(g,[k])
if __name__=="__main__":unittest.main()
