"""No coin grants. Isolated real-earned slot copy; never replace original. The only test override is the private one-second incubation."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    p.add_argument('--resume',type=Path);p.add_argument('--cold',action='store_true');a=p.parse_args()
    seed=a.earned_slot.resolve();raw=seed.read_bytes();old=json.loads(raw);b=old['profile']
    assert (b['wins'],b['gold'],b['local_spirit_shop']['balance'],b['local_spirit_shop']['earned'])==(3,50216,33,200)
    assert b['local_golden_purse_v1']['opened']==1 and 'local_crystal_parcel_v1' not in b
    assert not a.cold or a.resume;h=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-crystal-paid-'));assert h.name.startswith('kx-crystal-paid-');loc=h/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw)
        (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
    print('PRIVATE_CRYSTAL_BIRTH',h,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/crystal_donor_host.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=600,check=True)
    cold=json.loads(loc.read_bytes());c=cold['profile'];t=c['local_crystal_parcel_v1']['receipts'];o=b['local_spirit_shop'];w=c['local_spirit_shop'];new=[v for k,v in c['pets'].items() if k not in b['pets']]
    assert (c['gold'],c['wins'],w['balance'],w['earned'],w['spent'],w['count'])==(50216,3,6,o['earned'],o['spent']+27,o['count']+1)
    assert len(t)==1 and t[0]['id']=='2001250' and t[0]['price']==27 and t[0]['uid']==w['purchase']['uid']
    assert c['inventory']==b['inventory'] and len(new)==1 and all(c['pets'][k]==v for k,v in b['pets'].items())
    n=new[0];assert (n['type_id'],n['name'],n['avatar'],n['total_stars'],n['deployed'])==('109900','水晶儿','monster_418',0,False)
    assert n['birth6']['acquired']['ordinary_crystal_receipt']==t[0]['uid'] and n['birth6']['acquired']['egg_item_id']=='10109900'
    assert c['local_native_egg_packages']['started']['10109900']==1 and not c['egg_hatch']['job'] and c['level']==b['level'] and c['xp']==b['xp']
    assert old['world']['map']==cold['world']['map'] and old['world']['cell']==cold['world']['cell'] and raw==seed.read_bytes()
    print('CRYSTAL_DONOR_COLD 7/7 sha256='+hashlib.sha256(loc.read_bytes()).hexdigest())
if __name__=='__main__':run()
