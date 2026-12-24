"""Copy a previously earned M100 role. Only regular field payout uses supported QA settings; never alter the profile."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    p.add_argument('--resume',type=Path);p.add_argument('--cold',action='store_true');a=p.parse_args()
    raw=a.earned_slot.read_bytes();b=json.loads(raw)['profile'];w0=b['local_spirit_shop'];receipt=b['local_premium_equipment_v1']
    assert (w0['balance'],b['wins'],b['gold'],receipt['orders'][0]['uid'],receipt['orders'][0]['id'])==(5,3,216,1,'110013')
    assert b['singleplayer_item_additions_v1']['pieces']['110013']=={'uid':1,'points':0,'rank':0,'wear':0} and b['singleplayer_item_additions_v1']['stones']==1
    assert not a.cold or a.resume;h=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-plus8-paid-'));assert h.name.startswith('kx-plus8-paid-');loc=h/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw)
        (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
        (loc.parent/'local_spirit_shop.local.json').write_text(json.dumps(dict(chance_pct=100,award=5500,daily_cap=100000)))
    print('PRIVATE_PLUS8',h,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/spirit_plus8_host.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=560,check=True)
    c=json.loads(loc.read_bytes())['profile'];w=c['local_spirit_shop'];add=c['singleplayer_item_additions_v1']
    assert (c['wins'],w['balance'],w['earned']-w0['earned'],w['spent']-w0['spent'],w['count']-w0['count'])==(4,105,5500,5400,1)
    assert (w['purchase']['id'],w['purchase']['price'])==('2010037',5400) and w['last_win'] in c['claimed'] and w['last_win'] not in b['claimed']
    assert c['local_premium_equipment_v1']==receipt and c['equipped']=='110013' and c['inventory']['110013']==1
    m=add['pieces']['110013'];assert m['uid']==1 and m['rank']==8 and m['points']==0 and add['next']==2
    assert add['stones']==1 and c['inventory']['8003020']==1 and '2010037' not in c['inventory'] and 'addition_grade_supply' not in add
    assert c['gold']>=b['gold'] and add['socket_supply']==b['singleplayer_item_additions_v1']['socket_supply'] and a.earned_slot.read_bytes()==raw
    print('SPIRIT_PLUS8_COLD 6/6 sha256='+hashlib.sha256(loc.read_bytes()).hexdigest())
if __name__=='__main__':run()
