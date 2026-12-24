"""No coin grants. Isolated real-earned slot copy; never replace original. Explicit local conversion opt-in."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    p.add_argument('--resume',type=Path);p.add_argument('--cold',action='store_true');a=p.parse_args()
    seed=a.earned_slot.resolve();raw=seed.read_bytes();old=json.loads(raw);b=old['profile']
    assert (b['wins'],b['level'],b['gold'],b['local_spirit_shop']['balance'],b['local_spirit_shop']['earned'])==(3,193,216,103,200)
    assert '110013' not in b['inventory'] and 'local_premium_equipment_v1' not in b
    assert not a.cold or a.resume;h=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-premium-paid-'));assert h.name.startswith('kx-premium-paid-');loc=h/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw)
        (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
    print('PRIVATE_PREMIUM_GEAR',h,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/premium_equipment_host.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=600,check=True)
    out=json.loads(loc.read_bytes());c=out['profile'];oldw=b['local_spirit_shop'];neww=c['local_spirit_shop'];log=c['local_premium_equipment_v1'];piece=c['singleplayer_item_additions_v1']['pieces']['110013'];ticket=log['orders'][0]
    assert (c['gold'],c['wins'],c['level'],c['xp'])==(b['gold'],b['wins'],b['level'],b['xp'])
    assert neww['balance']==5 and neww['earned']==oldw['earned'] and neww['count']==oldw['count']+1 and neww['spent']==oldw['spent']+98
    assert c['inventory']==dict(b['inventory'],**{'110013':1}) and c['equipped']=='110013'
    assert len(log['orders'])==1 and log['owner']==neww['owner'] and (ticket['id'],ticket['uid'],ticket['price'],ticket['serial'],ticket['ticket'])==('110013',piece['uid'],98,neww['count'],neww['purchase']['uid'])
    assert piece==dict(uid=piece['uid'],rank=0,points=0,wear=0) and c['pets']==b['pets']
    assert raw==seed.read_bytes() and all(c.get(k)==b.get(k) for k in ['singleplayer_school_weapon_receipts_v1','singleplayer_sword_receipts_v1','singleplayer_paid_iron_history_v1','local_personal_item_depot_v1'])
    print('PREMIUM_GEAR_COLD 6/6 sha256='+hashlib.sha256(loc.read_bytes()).hexdigest())
if __name__=='__main__':run()
