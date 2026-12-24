"""No coin grants. Isolated real-earned slot copy; never replace original. Real owner pays for two spheres. Feed XP and ordinary crystal score are labeled local settings."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    p.add_argument('--resume',type=Path);p.add_argument('--cold',action='store_true');a=p.parse_args()
    seed=a.earned_slot.resolve();raw=seed.read_bytes();old=json.loads(raw);b=old['profile']
    assert (b['wins'],b['level'],b['gold'],b['local_spirit_shop']['balance'],b['local_spirit_shop']['earned'])==(3,193,50216,6,200)
    assert b['local_golden_purse_v1']['opened']==1 and b['pets']['hatched_1']['type_id']=='109900' and 'local_crystal_cultivation_v1' not in b
    assert not a.cold or a.resume;h=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-crystal-dao-'));assert h.name.startswith('kx-crystal-dao-');loc=h/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw)
        (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
    print('PRIVATE_CRYSTAL_DAO',h,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/crystal_cultivation_host.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=600,check=True)
    cold=json.loads(loc.read_bytes());c=cold['profile'];t=c['local_crystal_cultivation_v1'];n=c['pets']['starter'];lost=b['pets']['hatched_1']
    assert c['gold']==50180 and c['wins']==3 and c['level']==193 and c['xp']==b['xp'] and c['local_spirit_shop']==b['local_spirit_shop'] and c['inventory']==b['inventory']
    assert c['local_crystal_parcel_v1']==b['local_crystal_parcel_v1'] and c['local_native_egg_packages']==b['local_native_egg_packages'] and c['egg_hatch']==b['egg_hatch'] and set(c['pets'])=={'starter'}
    assert len(t)==1 and t[0]['donor']==lost['birth6']['uid'] and t[0]['main']==b['pets']['starter']['birth6']['uid'] and t[0]['ticket']==lost['birth6']['acquired']['ordinary_crystal_receipt'] and t[0]['points']==1000
    assert n['birth6']==b['pets']['starter']['birth6'] and n['total_stars']==0 and n['level']==30 and n['pet_feed_daily']['total']==1 and n['fusion_daily']['used']==1 and n['fusion_practice']==10
    assert n['local_pet_core']['points']==0 and n['local_pet_core']['claimed_wins']==0 and t[0]['configured']==1000 and c['local_pet_journal']==b['local_pet_journal']
    assert old['world']['map']==cold['world']['map'] and old['world']['cell']==cold['world']['cell'] and raw==seed.read_bytes()
    print('CRYSTAL_DAO_COLD 6/6 sha256='+hashlib.sha256(loc.read_bytes()).hexdigest())
if __name__=='__main__':run()
