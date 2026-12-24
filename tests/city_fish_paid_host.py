"""Paid-silver and real earned profile integration; never modifies the client's city or the starting save."""
import argparse, json, os, shutil, struct, subprocess, tempfile
from pathlib import Path
ap=argparse.ArgumentParser()
for k in ('fixture','earned-slot','godot','private-parent'): ap.add_argument('--'+k,type=Path,required=True)
a=ap.parse_args();old=json.loads(a.earned_slot.read_text())
assert old['profile']['wins']==28 and old['profile']['gold']==223 and old['world']['logical_arrival']=='1000' and old['world']['cell']==[258,232]
out=Path(tempfile.mkdtemp(prefix='kx-city-fish-',dir=a.private_parent.resolve()));print('PRIVATE_TEST_DIR',out,flush=True)
dst=out/'fixture';dst.mkdir()
# Non-mutating private copies: only normal client data, previous explicitly authored test ground and its assets.
for rel in ('ini','ani','map/puzzle','data/interface','data/itemminicon'):
    shutil.copytree(a.fixture/rel,dst/rel,dirs_exist_ok=True)
for rel in ('data/floor.png','data/moss.png'):
    if (a.fixture/rel).is_file():shutil.copyfile(a.fixture/rel,dst/rel)
w,h=365,322;dm=bytearray(276+h*(w*6+4)+8);struct.pack_into('<I',dm,0,1005)
ref=b'map/puzzle/fifth.pul';dm[8:8+len(ref)]=ref;struct.pack_into('<II',dm,268,w,h)
(dst/'map/map').mkdir();(dst/'map/map/centercity03.dmap').write_bytes(dm)
slot=out/'data/KXOfflineRPG/slot-01.json';slot.parent.mkdir(parents=True);shutil.copyfile(a.earned_slot,slot)
env=dict(os.environ,HOME=str(out),XDG_DATA_HOME=str(out/'data'),XDG_CONFIG_HOME=str(out/'config'),XDG_CACHE_HOME=str(out/'cache'))
subprocess.run([str(a.godot.resolve()),'--headless','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/city_fish_paid_host.gd','--',str(dst)],env=env,timeout=180,check=True)
new=json.loads(slot.read_text());p=old['profile'];now=new['profile']
assert now['gold']==123 and now['inventory']==dict(p['inventory'],**{'2020164':10})
assert {k for k in set(p)|set(now) if p.get(k)!=now.get(k)}=={'inventory','gold','singleplayer_city_fish_sales_v1'}
l=now['singleplayer_city_fish_sales_v1'];assert l['n']==10 and l['paid']==100 and l['by_stock']=={'2912/2020164':[10,100]}
assert new['world']['cell']==[327,304] and new['world']['logical_arrival']=='1000'
print('CITY_FISH_FINAL: cold full diff, 223 -> 123, 10 fish, no quest/character/other item changes.',flush=True)
