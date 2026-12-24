"""Real backpack UI using an existing private earned slot, then byte-semantic cold diff. No source assets bundled."""
import argparse, hashlib, json, os, shutil, subprocess, tempfile
from pathlib import Path
def run():
    ap=argparse.ArgumentParser()
    for s in ('assets','earned-slot','godot'):ap.add_argument('--'+s,type=Path,required=True)
    ap.add_argument('--resume',type=Path);ap.add_argument('--cold',action='store_true')
    a=ap.parse_args();seed=a.earned_slot.resolve();raw=seed.read_bytes();before=json.loads(raw)
    key='singleplayer_item_additions_v1';p=before['profile'];e=p[key]['pieces']['140030']
    assert (p['wins'],p['gold'],e['uid'],e['rank'],e['socket'])==(35,9026,7,9,{'holes':2,'gem':'8001016','gem2':'8001010','spirit':24000})
    assert not a.cold or a.resume
    d=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-gem-detach-'))
    assert d.name.startswith('kx-gem-detach-');s=d/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        s.parent.mkdir(parents=True);s.write_bytes(raw)
        (s.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':''}),encoding='utf-8')
    print('PRIVATE_DETACH_HOME',d,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(d),XDG_DATA_HOME=str(d/'data'),XDG_CONFIG_HOME=str(d/'cfg'),XDG_CACHE_HOME=str(d/'cache'),KX_PRESENTATION_MODE='fast')
        pr=Path(__file__).resolve().parents[1]
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(pr),'-s','tests/gem_removal_paid_host.gd','--','--asset-root='+str(a.assets.resolve())],env=env,check=True,timeout=400)
    end=json.loads(s.read_bytes());n=end['profile'];out=n[key]['pieces']['140030']
    assert (n['gold'],n['wins'],out['uid'])==(9026,35,7)
    assert out['socket']=={'holes':2,'gem':'8001016','gem2':'','spirit':24000}
    assert n['inventory']==p['inventory'] and n['local_paired_jewelry_v1']==p['local_paired_jewelry_v1']
    cmp=json.loads(raw)['profile'];cmp[key]['pieces']['140030']['socket']['gem2']='';assert n==cmp
    assert end['world']['map']==before['world']['map'] and end['world']['cell']==before['world']['cell']
    assert seed.read_bytes()==raw;print('PAID_DETACH_COLD 7/7',hashlib.sha256(s.read_bytes()).hexdigest())
if __name__=='__main__':run()
