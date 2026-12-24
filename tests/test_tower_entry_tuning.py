import json,sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
import tune_rules as t
class Tower(unittest.TestCase):
    def test_actual_defaults_and_historical_boundary(self):
        g=t.groups()['tower_entry']
        self.assertEqual(g['file'],'tower_entry.local.json')
        self.assertFalse(g['fields']['local_link_enabled']['default'])
        self.assertFalse(g['fields']['local_npc_send_enabled']['default'])
        self.assertEqual(g['fields']['admission_mode']['default'],'actual_5670')
        self.assertEqual(t.make(g,['admission_mode=historical_strict','local_link_enabled=true']),{'admission_mode':'historical_strict','local_link_enabled':True})
        for k in ['admission_mode=ignore','minimum_level=1','grant_contribution=40','force_disaster_eligible=true','allow_fake_pux=true','station_radius=0','hero_xp_divisor=0']:
            with self.assertRaises(ValueError):t.make(g,[k])
        for key,m in g['fields'].items():
            raw=str(m['default']) if m['type']=='enum' else json.dumps(m['default'])
            self.assertTrue(t.make(g,[key+'='+raw]))
if __name__=='__main__':unittest.main()
