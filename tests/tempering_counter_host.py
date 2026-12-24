"""Private stand-in city, unchanged original data files and an actual prior 28-win owner.
Resume from a paid run with --resume <private root>; cold mode never opens the game."""
import argparse, json, os, tempfile, subprocess, hashlib
from pathlib import Path
def sig(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def run():
    ap=argparse.ArgumentParser()
    for k in ('fixture','assets','earned-slot','godot'):ap.add_argument('--'+k,type=Path,required=True)
    ap.add_argument('--resume',type=Path);ap.add_argument('--cold',action='store_true')
    a=ap.parse_args();f=a.fixture.resolve();seed=a.earned_slot.resolve();oldbytes=seed.read_bytes();old=json.loads(oldbytes);base=old['profile']
    for path in ('version.dat','ini/GameMap.dat','ini/EquipOperator.ini','ini/EquipmentName.ini','ini/MapDestination.ini','ini/StrRes.ini','ini/Helptxt.ini','ini/skin/default/GUI.ini','ini/sdb_tsv/ItemType.tsv','ini/NpcID.dat','ani/Control.Ani','ani/ItemMinIcon.Ani'):
        assert sig(f/path)==sig(a.assets/path),path
    assert base['gold']==723 and base['wins']==28 and base['inventory']['8003010']==1 and '8003070' not in base['inventory'] and old['world']['logical_arrival']=='1000'
    if a.cold:assert a.resume
    out=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix="kx-tempering-counter-"))
    assert out.name.startswith('kx-tempering-counter-');print("PRIVATE_TEMPER_HOST",out,flush=True)
    loc=out/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:loc.parent.mkdir(parents=True);loc.write_bytes(oldbytes)
    assert loc.is_file();project=Path(__file__).resolve().parents[1]
    if not a.cold:
        env=dict(os.environ,HOME=str(out),XDG_DATA_HOME=str(out/'data'),XDG_CONFIG_HOME=str(out/'config'),XDG_CACHE_HOME=str(out/'cache'))
        subprocess.run([str(a.godot.resolve()),'--headless','--path',str(project),'-s','tests/tempering_counter_host.gd','--',str(f),str(seed)],env=env,timeout=320,check=True)
    end=json.loads(loc.read_bytes());p=end['profile'];key='singleplayer_item_additions_v1';item='110024'
    assert (p['gold'],p['wins'],end['world']['logical_arrival'],end['world']['cell'])==(669,28,'1000',[231,274])
    assert {k for k in set(base)|set(p) if base.get(k)!=p.get(k)}=={'gold','inventory',key}
    inv=dict(base['inventory']);del inv['8003010'];assert p['inventory']==inv
    a0=json.loads(json.dumps(base[key]));a1=json.loads(json.dumps(p[key]));x=a0['pieces'][item];y=a1['pieces'][item]
    assert y['uid']==4 and (y['rank'],y['dragon']['rank'],y['socket']['holes'])==(9,2,2)
    assert y['soul']['material']=='8003010' and 'soul_offer' not in y and x['soul']['material']=='8003000' and y['refine']['rank'] in (3,4)
    for z in [x,y]:del z['soul'];del z['refine']
    assert x==y; assert a1.get('refine_stones',0)==0
    if 'refine_stones' not in a0:a1.pop('refine_stones',None)
    del a0['socket_supply']['stock']['8003010']
    assert a1.get('socket_supply',{}).get('stock',{})==a0['socket_supply']['stock']
    if not a0['socket_supply']['stock'] and 'stock' not in a1['socket_supply']:del a0['socket_supply']['stock']
    assert a1==a0 and seed.read_bytes()==oldbytes
    print("NATIVE_TEMPER_COLD 10/10",sig(loc),"rank",p[key]['pieces'][item]['refine']['rank'],flush=True)
if __name__=='__main__':run()
