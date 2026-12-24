"""No coin grants. Isolated real-earned slot copy; never replace original. Two distinct earned premium accessories plus one legitimately purchased white stone."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    p.add_argument('--resume',type=Path);p.add_argument('--cold',action='store_true');a=p.parse_args()
    seed=a.earned_slot.resolve();raw=seed.read_bytes();old=json.loads(raw);b=old['profile']
    assert (b['wins'],b['level'],b['gold'],b['local_spirit_shop']['balance'],b['local_spirit_shop']['earned'])==(28,282,7099,622,2524)
    assert '141033' not in b['inventory'] and '151023' not in b['inventory'] and b['local_spirit_shop']['purchase']['uid']=='3f2b724a3fe98cc6071f6c79c9b0642a1b2c9d13988638fef78fc6ba49aad76f' and 'local_premium_equipment_v1' not in b
    assert not a.cold or a.resume;h=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-premium-alternates-paid-'));assert h.name.startswith('kx-premium-alternates-paid-');loc=h/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw)
        (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
    print('PRIVATE_PREMIUM_ALTERNATES',h,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/premium_alternate_host.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=600,check=True)
    c=json.loads(loc.read_bytes())['profile'];w=c['local_spirit_shop'];oldw=b['local_spirit_shop'];orders=c['local_premium_equipment_v1']['orders'];pair=c['local_paired_jewelry_v1'];uid1=str(int(orders[0]['uid']));uid2=int(orders[1]['uid'])
    assert (c['gold'],c['wins'],c['level'],c['xp'])==(b['gold']-54,b['wins'],b['level'],b['xp']) and c['pets']==b['pets']
    assert w['balance']==426 and w['earned']==oldw['earned'] and w['count']==oldw['count']+2 and w['spent']==oldw['spent']+196
    assert len(orders)==2 and [o['id'] for o in orders]==['141033','151023'] and all(o['price']==98 for o in orders) and orders[0]['ticket']!=orders[1]['ticket'] and int(uid1)!=uid2
    assert c['inventory']==dict(b['inventory'],**{'151024':1}) and c['equipment_slots']=={'ear':'151024'} and pair['slots']=={'ring':uid1}
    assert pair['pieces'][uid1]['mark']==dict(uid=int(uid1),rank=0,points=0,wear=0) and pair['pieces'][uid1]['id']=='141033'
    assert c['singleplayer_item_additions_v1']['pieces']['151024']==dict(uid=uid2,rank=0,points=0,wear=0) and '151023' not in c['singleplayer_item_additions_v1']['pieces']
    assert raw==seed.read_bytes() and c.get('singleplayer_right_hand')==b.get('singleplayer_right_hand') and w['purchase']['uid']==orders[-1]['ticket']
    print('PREMIUM_ALTERNATES_COLD 7/7 sha256='+hashlib.sha256(loc.read_bytes()).hexdigest())
if __name__=='__main__':run()
