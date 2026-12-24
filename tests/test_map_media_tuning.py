"""Tuning UI/CLI and player-facing JSON endpoints agree, no original assets or personal save."""
import importlib.util, tempfile, unittest, json
from pathlib import Path
home=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("tune",home/"tools/tune_rules.py");tune=importlib.util.module_from_spec(spec);spec.loader.exec_module(tune)
class Media(unittest.TestCase):
    def test_export(self):
        for section,field,n,default,lo,hi in [('map_water','ms_per_frame',160,100,33,2000),('map_ambient','local_gain_db',-32.5,-24,-80,0)]:
            group=tune.groups()[section];self.assertEqual(group['file'],section+'.local.json')
            d=group['fields'][field];self.assertEqual((d['default'],d['min'],d['max']),(default,lo,hi));self.assertIn('单机',d['source'])
            with tempfile.TemporaryDirectory() as t:
                tune.main(['export','--section',section,'--set','enabled=false','--set',field+'='+str(n),'--out-dir',t])
                self.assertEqual(json.loads((Path(t)/group['file']).read_text()),{'enabled':False,field:n})
            for bad in [lo-1,hi+1]:
                with self.assertRaises(ValueError):tune.main(['preview','--section',section,'--set',field+'='+str(bad)])
if __name__=='__main__':unittest.main()
