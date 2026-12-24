import sys, unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import tune_rules as tr
class MedalTuning(unittest.TestCase):
    def test_two_documented_switches_only(self):
        g=tr.groups()['pet_stat_medals']
        self.assertEqual(g['file'],'pet_stat_medals.local.json')
        self.assertIs(g['fields']['enabled']['default'],True)
        self.assertEqual(g['fields']['rounding']['default'],'floor')
        self.assertEqual(tr.make(g,['enabled=false','rounding=nearest']),dict(enabled=False,rounding='nearest'))
        for bad in ('rounding=ceil','grant_growth=true','per_medal_percent=25'):
            with self.assertRaises(ValueError):tr.make(g,[bad])
if __name__=='__main__':unittest.main()
