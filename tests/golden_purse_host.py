"""No coin grants. Isolated real-earned slot copy; never replace original. Explicit local conversion opt-in."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    p.add_argument('--resume',type=Path);p.add_argument('--cold',action='store_true');a=p.parse_args()
    seed=a.earned_slot.resolve();raw=seed.read_bytes();old=json.loads(raw);b=old['profile']
    assert (b['wins'],b['gold'],b['local_spirit_shop']['balance'],b['local_spirit_shop']['earned'])==(3,216,103,200)
    assert '2010024' not in b['inventory'] and 'local_golden_purse_v1' not in b
    assert not a.cold or a.resume;h=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-purse-paid-'));assert h.name.startswith('kx-purse-paid-');loc=h/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw)
        (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
    print('PRIVATE_GOLDEN_PURSE',h,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/golden_purse_host.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=600,check=True)
    cold=json.loads(loc.read_bytes());c=cold['profile'];s=c['local_golden_purse_v1'];o=b['local_spirit_shop'];w=c['local_spirit_shop']
    assert (c['gold'],c['wins'],w['balance'],w['earned'],w['spent'],w['count'])==(50216,3,33,o['earned'],o['spent']+70,o['count']+1)
    assert s['owner']==w['owner'] and s['issued']==s['opened']==1 and w['purchase']['uid']==s['ticket']['uid'] and w['purchase']['price']==70 and w['purchase']['id']=='2010024'
    assert s['ticket']['payout']==50000 and s['ticket']['divisor']==100 and c['inventory']==b['inventory'] and c['pets']==b['pets']
    assert c['created_role']==b['created_role'] and c['level']==b['level'] and c['xp']==b['xp']
    assert old['world']['map']==cold['world']['map'] and old['world']['cell']==cold['world']['cell'] and raw==seed.read_bytes()
    print('GOLDEN_PURSE_COLD 6/6 sha256='+hashlib.sha256(loc.read_bytes()).hexdigest())
if __name__=='__main__':run()
