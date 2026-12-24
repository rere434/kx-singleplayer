"""One isolated copy of prior earned-role receipts; actual viewport interactions, no funding or profile edits."""
import argparse,hashlib,json,os,subprocess,tempfile
from pathlib import Path
def run():
    p=argparse.ArgumentParser()
    for k in ('assets','supplement','earned-slot','godot'):p.add_argument('--'+k,type=Path,required=True)
    p.add_argument('--resume',type=Path);p.add_argument('--cold',action='store_true');a=p.parse_args()
    raw=a.earned_slot.read_bytes();b=json.loads(raw)['profile'];old=b['local_spirit_shop']
    assert (b['wins'],b['level'],b['gold'],old['balance'],old['earned'],old['count'])==(3,193,216,103,200,3)
    assert not any(i in b['inventory'] for i in ('120000','1001000','2010030','2010037','110013'))
    assert not a.cold or a.resume;h=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-fast-vendor-paid-'));assert h.name.startswith('kx-fast-vendor-paid-');loc=h/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw)
        (loc.parent/'connection.json').write_text(json.dumps({'root':str(a.assets.resolve()),'supplement':str(a.supplement.resolve())}))
    print('PRIVATE_FAST_VENDOR',h,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/'data'),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'),KX_PRESENTATION_MODE='fast')
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/fast_merchant_ui_host.gd','--','--asset-root='+str(a.assets.resolve()),'--supplement-root='+str(a.supplement.resolve())],env=env,timeout=600,check=True)
    c=json.loads(loc.read_bytes())['profile'];w=c['local_spirit_shop']
    assert (c['wins'],c['level'],c['xp'],c['gold'],c['pets'])==(b['wins'],b['level'],b['xp'],194,b['pets'])
    assert c['inventory']==dict(b['inventory'],**{'120000':1,'1001000':1,'2010030':1})
    assert (w['balance'],w['earned'],w['spent'],w['count'])==(91,old['earned'],old['spent']+12,old['count']+1)
    assert (w['purchase']['id'],w['purchase']['price'])==('2010030',12)
    assert c['singleplayer_item_additions_v1']['packs']==1 and c['singleplayer_item_additions_v1']['stones']==b['singleplayer_item_additions_v1']['stones']
    assert a.earned_slot.read_bytes()==raw and c.get('equipped')==b.get('equipped') and c.get('equipment_slots')==b.get('equipment_slots')
    print('FAST_VENDOR_COLD 6/6 sha256='+hashlib.sha256(loc.read_bytes()).hexdigest())
if __name__=='__main__':run()
