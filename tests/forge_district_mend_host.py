"""Reuse a genuine independently earned worn belt in its existing city domain, not a test-worn item."""
import argparse, tempfile, os, shutil, subprocess, json
from pathlib import Path
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--terrain-fixture',type=Path,required=True);ap.add_argument('--earned-slot',type=Path,required=True);ap.add_argument('--assets',type=Path,required=True);ap.add_argument('--godot',required=True);ap.add_argument('--keep',action='store_true');a=ap.parse_args()
    old=json.loads(a.earned_slot.read_text());p=old['profile'];assert p['wins']==28 and p['gold']==725 and p['singleplayer_item_additions_v1']['pieces']['161004']['wear']==20 and old['world']['logical_arrival']=='1000'
    d=Path(tempfile.mkdtemp(prefix='kx-forge-mend-'));print('PRIVATE_TEST_DIR',d,flush=True)
    try:
        dst=d/'fixture';shutil.copytree(a.terrain_fixture.resolve(),dst);shutil.copytree(a.assets.resolve()/'ini',dst/'ini',dirs_exist_ok=True)
        loc=d/'data/KXOfflineRPG';loc.mkdir(parents=True);s=loc/'slot-01.json';shutil.copyfile(a.earned_slot,s)
        env=dict(os.environ,HOME=str(d),XDG_DATA_HOME=str(d/'data'),XDG_CONFIG_HOME=str(d/'config'),XDG_CACHE_HOME=str(d/'cache'))
        proj=Path(__file__).resolve().parents[1];subprocess.run([a.godot,'--headless','--path',str(proj),'-s','tests/forge_district_mend_host.gd','--',str(dst)],env=env,check=True,timeout=210)
        out=json.loads(s.read_text());now=out['profile'];assert now['gold']==723 and now['singleplayer_item_additions_v1']['pieces']['161004']['wear']==0 and out['world']['cell']==[224,269]
        p['gold']-=2;p['singleplayer_item_additions_v1']['pieces']['161004']['wear']=0;assert p==now
        print('MEND_COLD: only two silver and UID9 wear changed; original inventory, slots, warehouse and entire other profile unchanged.')
    finally:
        if not a.keep:shutil.rmtree(d)
if __name__=='__main__':main()
