import importlib.util, json, tempfile, unittest
from pathlib import Path
P=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("kx_tune",P/"tools/tune_rules.py")
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
class Rules(unittest.TestCase):
    def test_defaults(self):
        v=mod.groups()
        self.assertGreater(len(v["battle"]["fields"]),30)
        self.assertEqual(v["battle"]["fields"]["fusion_rate"]["default"],.75)
        self.assertIn("用户确认",v["battle"]["fields"]["fusion_rate"]["source"])
        self.assertEqual(v["hunt"]["fields"]["fish_stats.hp"]["default"],360)
    def test_partial_fees_expand(self):
        self.assertEqual(mod.main(["preview","--section","school","--set","fees.200022=5"])["overlay"],{"fees":{"200022":5,"200005":20}})
    def test_validate(self):
        g=mod.groups()
        for k,vs in [("music",["gain_db=1"]),("music",["gain_db=NaN"]),("music",["enabled=1"]),("hunt",["scales_per_victory=0"]),("hunt",["fish_stats.hp=true"]),("hunt",["entry_policy=unlock_all"]),("battle",["hp_wave_min=900001"]),("battle",["hp_wave_min=600","hp_wave_max=400"]),("battle",["fusion_rate=0.7","fusion_rate=0.9"]),("alchemy",["new=1"])]:
            with self.subTest(k=k,vs=vs),self.assertRaises(ValueError):mod.make(g[k],vs)
    def test_no_existing_file_touched(self):
        with tempfile.TemporaryDirectory() as tmp:
            args=["export","--section","hunt","--set","scales_per_victory=4","--out-dir",tmp]
            self.assertEqual(mod.main(args)["overlay"],{"scales_per_victory":4});p=next(Path(tmp).iterdir());before=p.read_bytes()
            with self.assertRaises(OSError):mod.main(args)
            self.assertEqual(p.read_bytes(),before)
    def test_reject_unknown(self):
        with self.assertRaises(ValueError):mod.main(["list","--section","secret"])
        with self.assertRaises(ValueError):mod.main(["preview","--section","music"])
if __name__=="__main__":unittest.main()
