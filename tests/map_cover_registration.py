"""Original-only integration/opt-out checks; expects optional user-supplied unencrypted 5670 cave files."""
from pathlib import Path
import argparse, json, os, subprocess, tempfile
P=Path(__file__).resolve().parents[1]
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--source',type=Path,required=True);ap.add_argument('--godot',default='godot');a=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix='kx-floor-reg-') as tmp:
        t=Path(tmp);env=dict(os.environ,HOME=tmp,XDG_DATA_HOME=str(t/'data'),XDG_CONFIG_HOME=str(t/'config'),XDG_CACHE_HOME=str(t/'cache'))
        cfg=t/'data/KXOfflineRPG/map_cover_registration.local.json';cfg.parent.mkdir(parents=True)
        def run():
            args=[a.godot,'--headless','--audio-driver','Dummy','--path',str(P),'-s','res://tools/map_objects_probe.gd','--','--source='+str(a.source.resolve()),'--maps=5topure05-01,hou-pk01']
            p=subprocess.run(args,env=env,capture_output=True,check=True,text=True,timeout=90);return json.loads(next(s[12:] for s in p.stdout.splitlines() if s.startswith('MAP_OBJECTS ')))
        v=run();c=v['5topure05-01']
        assert c['runtime_sprites_with_exact_bindings']==48 and all(f['local_registration']['offset_y']==16 and f['local_registration']['mean_rgb_error_after'] < .2*f['local_registration']['mean_rgb_error_before'] for f in c['first_examples'])
        assert all(not f['local_registration'] for f in v['hou-pk01']['first_examples'])
        for text in ['{"enabled":false}','{"enabled":"false"}','bad-JSON']:
            cfg.write_text(text);c2=run()['5topure05-01'];assert c2['runtime_sprites_with_exact_bindings']==48 and all(not f['local_registration'] for f in c2['first_examples'])
            assert [(z['cell'],z['pivot'],z['material']) for z in c['first_examples']]==[(z['cell'],z['pivot'],z['material']) for z in c2['first_examples']]
        print('ORIGINAL_MAP_REGISTRATION_PASS: two reviewed sprites; anchors unchanged; unrelated map unchanged; opt-out and invalid overrides leave native sprites intact.')
if __name__=='__main__':main()
