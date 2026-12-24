"""Two on-site original shops, one previously earned and paid genuine slot; only map surfaces are fabricated."""
import argparse, os, shutil, subprocess, json, tempfile
from pathlib import Path
from personal_item_depot_host import locate
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--assets',required=True,type=Path);ap.add_argument('--terrain-fixture',required=True,type=Path);ap.add_argument('--earned-slot',required=True,type=Path);ap.add_argument('--godot',required=True);ap.add_argument('--keep',action='store_true');a=ap.parse_args()
    p0=json.loads(a.earned_slot.read_text())['profile']; assert (p0['wins'],p0['gold'],p0['inventory'].get('4222010')) in ((13,666,1),(13,166,3))
    tmp=Path(tempfile.mkdtemp(prefix='kx-forge-district-')); print('PRIVATE_TEST_DIR',tmp,flush=True)
    try:
        dst=tmp/'fixture';shutil.copytree(a.terrain_fixture,dst)
        for rel in ['ini/Questinfo.dat','ini/MapFlagNPC.ini','ini/NpcID.dat','ini/EquipmentName.ini','ani/Control.Ani','ani/ItemMinIcon.Ani','data/interface/shop/DialogNpcBuy.dds']:
            f=dst/rel;f.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(locate(a.assets.resolve(),rel),f)
        home=tmp/'data/KXOfflineRPG';home.mkdir(parents=True);s=home/'slot-01.json';shutil.copyfile(a.earned_slot,s)
        env=dict(os.environ,HOME=str(tmp),XDG_DATA_HOME=str(tmp/'data'),XDG_CONFIG_HOME=str(tmp/'config'),XDG_CACHE_HOME=str(tmp/'cache'))
        project=Path(__file__).resolve().parents[1];subprocess.run([a.godot,'--headless','--path',str(project),'-s','tests/forge_district_host.gd','--',str(dst)],env=env,timeout=240,check=True)
        out=json.loads(s.read_text());p=out['profile'];old=dict(p0['inventory']);old.update({'4222010':3,'1000000':1})
        assert p['inventory']==old and p['wins']==13 and p['gold']<166 and out['world']['cell']==[224,269] and out['world']['logical_arrival']=='1000'
        for key in p0:
            if key not in ('gold','inventory','singleplayer_food_market_v1'):assert p0[key]==p[key],key
        assert p['singleplayer_food_market_v1']['by_stock']['6977/4222010']==[3,750] and p['singleplayer_food_market_v1']['last']['qty']==2
        print('COLD_OK: exact original role, one legitimate 500-silver wheat order plus one medicine, all unrelated receipts identical.')
    finally:
        if not a.keep:shutil.rmtree(tmp)
if __name__=='__main__':main()
