"""Actual previously earned account only. Terrain fixture is labelled; no supplied asset/saved role in git."""
import argparse, json, os, shutil, subprocess, tempfile
from pathlib import Path
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--assets',type=Path,required=True);ap.add_argument('--terrain-fixture',type=Path,required=True);ap.add_argument('--earned-slot',type=Path,required=True);ap.add_argument('--godot',required=True);ap.add_argument('--private-parent',type=Path);ap.add_argument('--resume',type=Path);ap.add_argument('--cold',action='store_true');ap.add_argument('--keep',action='store_true');a=ap.parse_args()
    old=json.loads(a.earned_slot.read_text());p=old['profile'];assert p['wins']==28 and p['gold']==723 and old['world']['cell']==[224,269] and old['world']['logical_arrival']=='1000'
    d=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-city-eggs-',dir=a.private_parent));assert d.name.startswith('kx-city-eggs-');print('PRIVATE_TEST_DIR',d,flush=True)
    slot=d/'data/KXOfflineRPG/slot-01.json';dst=d/'fixture'
    if a.cold and not a.resume:raise ValueError('cold verification requires the existing completed save')
    if not a.resume:
        shutil.copytree(a.terrain_fixture.resolve(),dst)
        for rel in ('ani','ini','data/eudemonface','data/npcface','data/interface','data/itemminicon','c3/monster'):
            path=a.assets.resolve()/rel
            if path.is_dir():shutil.copytree(path,dst/rel,dirs_exist_ok=True)
        slot.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(a.earned_slot,slot)
    env=dict(os.environ,HOME=str(d),XDG_DATA_HOME=str(d/'data'),XDG_CONFIG_HOME=str(d/'config'),XDG_CACHE_HOME=str(d/'cache'))
    proj=Path(__file__).resolve().parents[1];subprocess.run([a.godot,'--headless','--path',str(proj),'-s',('tests/city_egg_paid_cold.gd' if a.cold else 'tests/city_egg_paid_host.gd'),'--',str(dst)],env=env,check=True,timeout=260)
    out=json.loads(slot.read_text());c=out['profile'];assert c['gold']==223 and c['wins']==28 and out['world']['cell']==[258,232]
    rec=c['singleplayer_city_coin_eggs'];assert rec['spent']==500 and [(x['box'],int(x['before']),int(x['after']),int(x['price'])) for x in rec['receipts']]==[('2001213',723,473,250),('2001215',473,223,250)]
    assert c['inventory']==p['inventory'] and c['pets'].keys()>=p['pets'].keys() and all(c['pets'][k]==v for k,v in p['pets'].items())
    ns=[v for k,v in c['pets'].items() if k not in p['pets']];assert {v['type_id'] for v in ns}=={'101400','400400'} and len(ns)==2 and len({v['birth6']['uid'] for v in ns})==2
    assert {v['birth6']['acquired']['city_coin_receipt'] for v in ns}=={r['uid'] for r in rec['receipts']}
    assert not any(v['deployed'] for v in ns) and not c['family_incubator_v1']['slots']
    allowed={'gold','singleplayer_city_coin_eggs','local_native_egg_packages','family_incubator_v1','pets','local_pet_journal','capture'}
    unexpected={k for k in set(c)|set(p) if p.get(k)!=c.get(k)}-allowed
    assert not unexpected,unexpected
    assert c['capture']==p.get('capture',{'version':1,'serial':0,'cages':{}})
    journal=c['local_pet_journal'];prior=p['local_pet_journal'];assert journal['seen']==prior['seen'] and all(journal['individuals'][k]==v for k,v in prior['individuals'].items()) and set(journal['individuals'])-set(prior['individuals'])=={v['birth6']['uid'] for v in ns}
    print('CITY_EGG_COLD: two real purchases/two distinct native births; previous inventory, roster, wallet and original slot preserved.',flush=True)
    if not a.keep and not a.resume:shutil.rmtree(d)
if __name__=='__main__':main()
