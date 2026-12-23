"""Verify the outside-the-editor tuning schema agrees with runtime ranges."""
import importlib.util
from pathlib import Path
import unittest

path = Path(__file__).resolve().parents[1] / "tools" / "tune_rules.py"
spec = importlib.util.spec_from_file_location("kx_tune", path)
tune = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tune)

class PetArtRankPolicy(unittest.TestCase):
    def test_source_and_local_economy_are_separate(self):
        section = tune.main(["list", "--section", "pet_art_ranks"])["sections"]["pet_art_ranks"]
        self.assertEqual(section["file"], "pet_art_ranks.local.json")
        self.assertEqual({k: v["default"] for k, v in section["fields"].items()},
                         {"enabled": True, "second_fee": 30, "extra_fee": 12, "wins_per_step": 1})
        probe = tune.main(["preview", "--section", "pet_art_ranks", "--set", "second_fee=25", "--set", "wins_per_step=2"])
        self.assertEqual(probe["overlay"], {"second_fee": 25, "wins_per_step": 2})
        for setting in ("second_fee=-1", "extra_fee=50001", "wins_per_step=1001", "wins_per_step=true", "percent=49"):
            with self.subTest(setting=setting), self.assertRaises(ValueError):
                tune.main(["preview", "--section", "pet_art_ranks", "--set", setting])

if __name__ == "__main__":
    unittest.main()
