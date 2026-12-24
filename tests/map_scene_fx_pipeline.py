"""One offline pipeline test: authored PTCL and DDS -> real baker -> real Godot map sprites. No proprietary files."""
import argparse, hashlib, json, os, struct, subprocess, sys, tempfile
from pathlib import Path
from world_water_test import put, dds
from map_ambient_test import dmap
P=Path(__file__).resolve().parents[1]
def main():
    parser=argparse.ArgumentParser();parser.add_argument('--godot',default='godot');parser.add_argument('--baker-project',type=Path,default=P);args=parser.parse_args()
    baker=args.baker_project.resolve();sys.path.insert(0,str(baker/'tests'))
    from scene_prepare_test import build_group
    with tempfile.TemporaryDirectory(prefix='kx-scene-signed-inputs-') as td:
        t=Path(td);src=t/'source';cache=t/'fx-cache';eq='fixture_exact'
        raw=lambda k,x,y: struct.pack('<I64sii6f',19,k.encode(),x,y,0.,0.,0.,1.,1.,1.)
        file=dmap(src,'fxground',[raw(eq,400,500),raw(eq,464,500),raw('fixture_absent',450,550)])
        pul=bytearray(276);pul[:6]=b'Puzzle';pul[8:17]=b'ani/a.ani';struct.pack_into('<II2H',pul,264,2,1,0,0);put(src,'map/puzzle/a.pul',pul)
        put(src,'ani/a.ani',b'[Puzzle0]\nFrame0=data/a.dds\n');put(src,'data/a.dds',dds(2))
        group=build_group(src,eq);env=dict(os.environ,HOME=td,XDG_DATA_HOME=str(t/'data'),XDG_CONFIG_HOME=str(t/'config'),XDG_CACHE_HOME=str(t/'cache'),KX_SCENE_FX_CACHE=str(cache))
        proc=subprocess.run([sys.executable,str(baker/'tools/scene_prepare.py'),'--root',str(src),'--cache',str(cache),'--maps','fxground'],env=env,check=True,text=True,capture_output=True,timeout=60)
        cat=json.loads((cache/'scene_effects.json').read_text());assert cat['coverage']['ready']==1 and cat['groups'][eq]['frames']==3
        cal=t/'data/KXOfflineRPG/map_scene_fx_calibration.local.json';cal.parent.mkdir(parents=True)
        cal.write_text(json.dumps({'schema':'kx.scene-anchors/1','maps':{'fxground':{'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'anchors':[{'record':0,'key':eq,'world':[16,32]},{'record':1,'key':eq,'world':[80,32]}]}}}))
        def run():
            q=subprocess.run([args.godot,'--headless','--audio-driver','Dummy','--path',str(P),'-s','res://tools/map_objects_probe.gd','--','--source='+str(src),'--maps=fxground'],env=env,check=True,text=True,capture_output=True,timeout=60)
            if 'SCRIPT ERROR' in q.stderr:raise ValueError(q.stderr)
            return json.loads(next(s[12:] for s in q.stdout.splitlines() if s.startswith('MAP_OBJECTS ')))['fxground']['type19_audit']
        row=run();assert row['state']=='checked' and row['shown']==2 and row['groups'][eq]=='ready' and row['not_bound']=={'missing_or_partial_group':1},row
        (group/'1.dds').write_bytes((group/'1.dds').read_bytes()+b'changed');row=run();assert row['shown']==0 and row['groups'][eq]=='invalid_or_changed_sources',row
        print('SCENE_END_TO_END_PASS: authored 3 native-format PTCL frames + exact DDS -> baker -> two Godot map sprites at two distinct anchors; missing third not rendered; changed DDS blocks both.')
if __name__=='__main__':main()
