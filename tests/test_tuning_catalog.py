"""Check that every exposed developer parameter has a valid actual default."""
import json,sys,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import tune_rules as t

class Catalog(unittest.TestCase):
    def test_actual_defaults(self):
        groups=t.groups()
        self.assertTrue(groups)
        for name,group in groups.items():
            with self.subTest(group=name):
                items=group["fields"]
                self.assertTrue(items)
                changes=[]
                for key,m in items.items():
                    self.assertEqual(t.val(m,m["default"]),m["default"])
                    raw=str(m["default"]) if m["type"]=="enum" else json.dumps(m["default"],ensure_ascii=False)
                    changes.append(key+"="+raw)
                overlay=t.make(group,changes)
                self.assertTrue(overlay)
    def test_ten_foe_parameter_exposed_without_overflow(self):
        group=t.groups()["sparring"]
        self.assertEqual(group["fields"]["max_enemies"]["default"],10)
        self.assertEqual(t.make(group,["max_enemies=6"]),{"max_enemies":6})
        self.assertEqual(t.make(group,["max_enemies=10"]),{"max_enemies":10})
        with self.assertRaises(ValueError):
            t.make(group,["max_enemies=11"])

    def test_spirit_shop_cross_limit_and_large_potion(self):
        g=t.groups()["local_spirit_shop"]
        self.assertEqual(t.make(g,["award=100","daily_cap=100"]),{"award":100,"daily_cap":100})
        with self.assertRaises(ValueError):t.make(g,["award=121"])
        with self.assertRaises(ValueError):t.make(g,["daily_cap=11"])
        self.assertEqual(t.make(t.groups()["double_experience_potion"],["large_duration_seconds=3600"]),{"large_duration_seconds":3600})

if __name__=="__main__":unittest.main()
