"""Optional read-only local original cave audit; needs the authorized loose files, not committed here.
The source sample has no relevant scene meshes/textures; this proves positions and honest non-rendering only.
"""
from pathlib import Path
import argparse, json, os, subprocess, tempfile
P = Path(__file__).resolve().parents[1]
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--source', type=Path, required=True);ap.add_argument('--godot', default='godot');a=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix='kx-scene-original-') as tmp:
        t=Path(tmp); env={**os.environ,'HOME':tmp,'XDG_DATA_HOME':str(t/'data'),'XDG_CONFIG_HOME':str(t/'cfg'),'XDG_CACHE_HOME':str(t/'cache'),'KX_SCENE_FX_CACHE':str(t/'empty-cache')}; (t/'empty-cache').mkdir()
        rules=t/'data/KXOfflineRPG/map_scene_effects.local.json';rules.parent.mkdir(parents=True)
        def run():
            p=subprocess.run([a.godot,'--headless','--audio-driver','Dummy','--path',str(P),'-s','res://tools/map_objects_probe.gd','--','--maps=5topure05-01','--source='+str(a.source.resolve())],text=True,capture_output=True,timeout=100,env=env,check=True)
            if 'SCRIPT ERROR' in p.stderr:raise RuntimeError(p.stderr)
            return json.loads(next(s[12:] for s in p.stdout.splitlines() if s.startswith('MAP_OBJECTS ')))['5topure05-01']
        a0=run();rows=a0['type19_records']
        assert a0['type19_audit']['state']=='unverified_placement' and not a0['type19_rendered'] and len(rows)==151 and len(a0['type19_keys'])==31
        assert sum(0<=r['xy'][0]<2048 and 0<=r['xy'][1]<1920 for r in rows)==0
        rules.write_text('{"mode":"preview_cave"}');b=run()
        assert b['type19_records']==rows and b['type19_audit']['state']=='missing_catalog' and b['type19_audit']['within']==150 and b['type19_audit']['outside']==1 and b['type19_rendered']==0
        assert [(r['record'],r['key']) for r in rows if not(0<=r['xy'][0]-1920<2048 and 0<=r['xy'][1]-512<1920)]==[(125,'maincity002')]
        assert b['runtime_sprites_with_exact_bindings']==a0['runtime_sprites_with_exact_bindings']==48
        rules.write_text('{"mode":"off"}');assert run()['type19_audit']['state']=='off'
        print('ORIGINAL_SCENE_AUDIT_PASS: 151 placements / 31 keys, direct inside 0, optional centered 150 inside/1 outside (-4px); no cache draws 0; 48 independently bound covers unchanged')
if __name__=='__main__':main()
