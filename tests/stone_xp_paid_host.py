"""Single paid integration; a synthetic city floor is clearly separated from real 5670 source and earned save."""
from pathlib import Path
import argparse,json,os,shutil,subprocess,tempfile
ap=argparse.ArgumentParser()
for k in ('source','fixture','earned-slot','godot','private-parent'):ap.add_argument('--'+k,type=Path,required=True)
ap.add_argument('--resume',type=Path);a=ap.parse_args();old=json.loads(a.earned_slot.read_text())['profile']
assert (old['gold'],old['level'],old['wins'],old['inventory']['8003010'])==(123,144,28,1)
out=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-stone-xp-paid-',dir=a.private_parent.resolve()))
assert out.parent==a.private_parent.resolve() and out.name.startswith('kx-stone-xp-paid-')
print('PRIVATE_TEST_DIR',out,flush=True);dst=out/'fixture';slot=out/'data/KXOfflineRPG/slot-01.json'
if not a.resume:
 dst.mkdir()
 for rel in ('ini','ani','data','c3','map'):
  shutil.copytree(a.source/rel,dst/rel,dirs_exist_ok=True)
 shutil.copyfile(a.source/'version.dat',dst/'version.dat')
 for rel in ('map/map/centercity03.dmap','ani/fifth.ani','map/puzzle/fifth.pul','data/floor.png','data/moss.png'):
  if (a.fixture/rel).is_file():
   (dst/rel).parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(a.fixture/rel,dst/rel)
 slot.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(a.earned_slot,slot)
env=dict(os.environ,HOME=str(out),XDG_DATA_HOME=str(out/'data'),XDG_CONFIG_HOME=str(out/'config'),XDG_CACHE_HOME=str(out/'cache'))
subprocess.run([str(a.godot.resolve()),'--headless','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/stone_xp_paid_host.gd','--',str(dst)],env=env,timeout=180,check=True)
new=json.loads(slot.read_text());p=new['profile'];assert (p['wins'],p['gold'],p['inventory']['8003010'],p['stone_xp_exchange_v1']['blood'])==(28,75,2,1)
assert new['world']['cell']==[277,218] and new['world']['logical_arrival']=='1000' and p['inventory']==dict(old['inventory'],**{'8003010':2})
changed={k for k in set(old)|set(p) if old.get(k)!=p.get(k)}
print('COLD FULL PROFILE DIFF',sorted(changed),flush=True)
assert changed <= {'gold','inventory','xp','level','singleplayer_item_additions_v1','stone_xp_exchange_v1'}
