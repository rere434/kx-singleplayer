"""Actual old already-paid merchant state; actual viewport equip/unload, no override on money or growth."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    p.add_argument('--resume',type=Path);p.add_argument('--cold',action='store_true');a=p.parse_args()
    raw=a.earned_slot.read_bytes();b=json.loads(raw)['profile'];old=b['local_spirit_shop'];assert (b['wins'],b['gold'],old['balance'],b['inventory']['120000'],b['inventory']['2010030'])==(3,194,91,1,1)
    assert 'wrist' not in b.get('equipment_slots',{})
    assert not a.cold or a.resume
    h=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-fast-backpack-paid-'));assert h.name.startswith('kx-fast-backpack-paid-');loc=h/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw)
        (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
    print('PRIVATE_FAST_BACKPACK',h,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/fast_backpack_ui_host.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=540,check=True)
    c=json.loads(loc.read_bytes())['profile']
    assert c['equipment_slots']==dict(b.get('equipment_slots',{}),wrist='120000') and c.get('equipped')==b.get('equipped')
    assert c['inventory']==b['inventory'] and c['local_spirit_shop']==b['local_spirit_shop'] and c['singleplayer_item_additions_v1']==b['singleplayer_item_additions_v1']
    assert (c['gold'],c['wins'],c['level'],c['xp'],c['pets'])==(b['gold'],b['wins'],b['level'],b['xp'],b['pets'])
    assert a.earned_slot.read_bytes()==raw
    print('FAST_BACKPACK_COLD 4/4 sha256='+hashlib.sha256(loc.read_bytes()).hexdigest())
if __name__=='__main__':run()
