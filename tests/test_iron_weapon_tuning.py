import importlib.util, json, subprocess, sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("kx_tune_iron",ROOT/"tools/tune_rules.py")
tune=importlib.util.module_from_spec(spec);spec.loader.exec_module(tune)
class IronTuning(unittest.TestCase):
    def test_list_matches_project(self):
        g=tune.main(["list","--section","iron_weapon"])["sections"]["iron_weapon"]
        expected=json.loads((ROOT/"rules/iron_weapon_policy.json").read_text())
        self.assertEqual(expected,{k:v["default"] for k,v in g["fields"].items()})
        self.assertEqual(g["file"],"iron_weapon.local.json")
        self.assertTrue(all(v.get("source") for v in g["fields"].values()))
    def test_readonly_preview_and_export(self):
        with tempfile.TemporaryDirectory() as t:
            args=["--section","iron_weapon","--set","rounding=floor","--set","initial_sword_skill=0"]
            prev=tune.main(["preview",*args])
            self.assertEqual(prev["overlay"],{"rounding":"floor","initial_sword_skill":0})
            self.assertFalse(list(Path(t).iterdir()))
            tune.main(["export",*args,"--out-dir",t]);target=Path(t)/prev["file"]
            self.assertEqual(json.loads(target.read_text()),prev["overlay"])
            with self.assertRaises(FileExistsError):tune.main(["export",*args,"--out-dir",t])
    def test_fake_source_fields(self):
        for setting in ("pct=4","flat=10","ID=420010","required_skill=0","price=0","initial_sword_skill=true","initial_sword_skill=1.0","initial_sword_skill=2","rounding=turbo","apply_order=guess"):
            with self.subTest(setting=setting), self.assertRaises(ValueError):
                tune.main(["preview","--section","iron_weapon","--set",setting])
if __name__=="__main__":unittest.main()
