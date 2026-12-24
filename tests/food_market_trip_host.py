"""Isolated real purchase, two clearly marked QA terrain components and an unchanged earned origin slot."""
import argparse, json, os, shutil, struct, subprocess, tempfile
from pathlib import Path
def visible_floor(dst):
    # Component fixture grid anchors ~550 cells from origin. An unrelated 2×2 texture sheet
    # cannot cover those world-space feet. Extend ONLY fabricated test ground, not an original map.
    cols,rows=32,152
    q=bytearray(272+2*cols*rows);q[:6]=b"PUZZLE";ref=b"ani/fifth.ani";q[8:8+len(ref)]=ref
    struct.pack_into("<II",q,264,cols,rows)
    (dst/"map/puzzle/fifth.pul").write_bytes(q)
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--market-fixture',type=Path,required=True);ap.add_argument('--origin-fixture',type=Path,required=True);ap.add_argument('--earned-slot',type=Path,required=True);ap.add_argument('--godot',required=True);ap.add_argument('--keep',action='store_true');ap.add_argument('--paid-slot',type=Path,help='Recheck a genuine prior 250-silver purchase and no duplicate payment.');a=ap.parse_args()
    raw=json.loads(a.earned_slot.read_text());p=raw['profile']
    assert (p['wins'],p['gold'],p['inventory'].get('4240040'),raw['world'].get('logical_arrival'))==(13,916,1,'1000')
    d=Path(tempfile.mkdtemp(prefix='kx-market-trip-'));print('PRIVATE_TEST_DIR',d,flush=True)
    try:
        dst=d/'fixture';shutil.copytree(a.market_fixture,dst)
        shutil.copyfile(a.origin_fixture/'map/map/centercity03.dmap',dst/'map/map/centercity03.dmap');visible_floor(dst)
        loc=d/'data/KXOfflineRPG';loc.mkdir(parents=True);shutil.copyfile(a.paid_slot or a.earned_slot,loc/'slot-01.json')
        if a.paid_slot:
            paid=json.loads(a.paid_slot.read_text());lp=paid['profile'];assert paid['world']==raw['world'] and lp['gold']==666 and lp['inventory']['4222010']==1 and lp['singleplayer_food_market_v1']['n']==1
            assert {k for k in (lp.keys()|p.keys()) if lp.get(k)!=p.get(k)}=={'inventory','gold','singleplayer_food_market_v1'}
            assert {k for k in (lp['inventory'].keys()|p['inventory'].keys()) if lp['inventory'].get(k)!=p['inventory'].get(k)}=={'4222010'}
        env=dict(os.environ,HOME=str(d),XDG_DATA_HOME=str(d/'data'),XDG_CONFIG_HOME=str(d/'config'),XDG_CACHE_HOME=str(d/'cache'));project=Path(__file__).resolve().parents[1]
        for script,args in [('food_market_trip_host.gd',[str(dst)]+(['--paid-readback'] if a.paid_slot else [])),('food_market_cold_guard.gd',[str(dst),str(loc/'slot-01.json')])]:
            subprocess.run([a.godot,'--headless','--path',str(project),'-s','tests/'+script,'--',*args],env=env,timeout=170,check=True)
        data=json.loads((loc/'slot-01.json').read_text());assert data['world']==raw['world'] and data['profile']['wins']==13
        print('TRIP_COLD_ORIGIN: exact original world restored',flush=True)
    finally:
        if not a.keep:shutil.rmtree(d)
if __name__=='__main__':main()
