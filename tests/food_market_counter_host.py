"""Uses unmodified 5670 market sources and an existing earned save. Test ground is intentionally synthetic."""
import argparse, json, os, shutil, struct, subprocess, tempfile
from pathlib import Path
from local_map_browser import make
from personal_item_depot_host import locate
FILES=['version.dat','ini/MapDestination.ini','ini/shop.dat','ini/GameMap.dat','ini/map.dat','ini/sdb_tsv/ItemType.tsv','ini/sdb_tsv/CookSkillType.tsv']
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--assets',required=True,type=Path);ap.add_argument('--earned-slot',required=True,type=Path);ap.add_argument('--godot',required=True);ap.add_argument('--keep',action='store_true');a=ap.parse_args()
    seed=json.loads(a.earned_slot.read_text())['profile']
    if (seed.get('gold'),seed.get('wins'),seed.get('inventory',{}).get('4240040'))!=(916,13,1):raise ValueError('Use the earned 13-win / 916-silver / cooked-noodle checkpoint.')
    d=Path(tempfile.mkdtemp(prefix='kx-market-fuzhou-'));print("PRIVATE_TEST_DIR",d,flush=True)
    try:
        dst=d/'fixture';make(dst);width=547;height=553
        # Unavailable Fuzhou terrain isn't reconstructed. Mark all but an explicit patch blocked.
        raw=bytearray(276);struct.pack_into('<I',raw,0,1005);ref=b'map/puzzle/fifth.pul';raw[8:8+len(ref)]=ref;struct.pack_into('<II',raw,268,width,height)
        for y in range(height):
            row=bytearray(b'\x01\x00\x00\x00\x00\x00'*width)
            if 544<=y<=552:
                for x in range(531,544):row[x*6]=0
            raw.extend(row);raw.extend(bytes(4))
        raw.extend(bytes(8));(dst/'map/map/cb-fuzhou.dmap').write_bytes(raw)
        for rel in FILES:
            out=dst/rel;out.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(locate(a.assets.resolve(),rel),out)
        loc=d/'data/KXOfflineRPG';loc.mkdir(parents=True);shutil.copyfile(a.earned_slot,loc/'slot-01.json')
        env=dict(os.environ,HOME=str(d),XDG_DATA_HOME=str(d/'data'),XDG_CONFIG_HOME=str(d/'config'),XDG_CACHE_HOME=str(d/'cache'));proj=Path(__file__).resolve().parents[1]
        for spec,tail in [('tests/food_market_counter_host.gd',[str(dst)]),('tests/food_market_cold_guard.gd',[str(dst),str(loc/'slot-01.json')])]:
            subprocess.run([a.godot,'--headless','--path',str(proj),'-s',spec,'--',*tail],env=env,timeout=150,check=True)
    finally:
        if not a.keep:shutil.rmtree(d)
if __name__=='__main__':main()
