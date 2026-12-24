"""Verify an on-site original shop via a previously tested, clearly labelled stand-in city. No original source/seed is modified."""
import argparse,hashlib,json,os,shutil,subprocess,tempfile
from pathlib import Path
from personal_item_depot_host import locate
def main():
    ap=argparse.ArgumentParser()
    for name in ('fixture','assets','earned-slot','godot'): ap.add_argument('--'+name,required=True,type=Path)
    a=ap.parse_args();project=Path(__file__).resolve().parents[1];original=a.earned_slot.read_bytes();old=json.loads(original)
    assert old['profile']['gold']==666 and old['profile']['wins']==13 and old['world']['logical_arrival']=='1000' and old['world']['cell']==[301,266]
    assert not any(x.startswith(('811','812','840')) for x in old['profile']['inventory'])
    out=Path(tempfile.mkdtemp(prefix="kx-shop0-tools-"));print("PRIVATE_GROCERY_TOOL_HOST",out,flush=True)
    src=out/'fixture';shutil.copytree(a.fixture,src)
    for rel in ['version.dat','ini/EquipImprove.dat','ini/StrRes.ini','ini/sdb_tsv/ItemType.tsv','ani/Control.Ani','ani/ItemMinIcon.Ani']:
        p=src/rel;p.parent.mkdir(exist_ok=True,parents=True);shutil.copyfile(locate(a.assets,rel),p)
    d=out/'data/KXOfflineRPG';d.mkdir(parents=True);slot=d/'slot-01.json';slot.write_bytes(original)
    env=dict(os.environ,HOME=str(out),XDG_DATA_HOME=str(out/'data'),XDG_CONFIG_HOME=str(out/'config'),XDG_CACHE_HOME=str(out/'cache'))
    subprocess.run([str(a.godot.resolve()),'--headless','--path',str(project),'-s','tests/grocery_tool_paid_host.gd','--',str(src)],env=env,timeout=240,check=True)
    now=json.loads(slot.read_bytes());p=now['profile'];b=old['profile'];assert {k for k in set(b)|set(p) if p.get(k)!=b.get(k)}=={'gold','inventory','local_production_tools_v1'}
    assert (p['wins'],p['gold'],now['world']['map'],now['world']['logical_arrival'],now['world']['cell'])==(13,156,'centercity03','1000',[350,165])
    assert p['inventory']==dict(b['inventory'],**{'811010':1,'812020':1})
    f=p['local_production_tools_v1']['families'];assert set(f)=={'811','812'} and f['811']['uid']!=f['812']['uid']
    for k,it,fee,div in [('811','811010',500,1),('812','812020',10,100)]:
        s=f[k];t=s['steps'];assert s['origin']=='shop0' and s['current']==it and len(t)==1 and t[0]['uid']==s['uid'] and t[0]['op']=='shop0' and (t[0]['div'],t[0]['fee'])==(div,fee)
    assert a.earned_slot.read_bytes()==original
    print('GROCERY_TOOL_COLD 7/7',hashlib.sha256(slot.read_bytes()).hexdigest(),flush=True)
if __name__=='__main__':main()
