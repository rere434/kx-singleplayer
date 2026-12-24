"""Use the independent full-size visibly authored native-format city fixture, never change original input or real slots."""
import argparse,os,json,subprocess,hashlib,tempfile,struct
from pathlib import Path
def run():
    ap=argparse.ArgumentParser()
    for k in ('assets','fixture','supplement','earned-slot','godot'):ap.add_argument('--'+k,type=Path,required=True)
    ap.add_argument('--resume',type=Path);ap.add_argument('--cold',action='store_true')
    a=ap.parse_args();seed=a.earned_slot.resolve();raw=seed.read_bytes();old=json.loads(raw);p=old['profile'];fx=a.fixture.resolve();src=a.assets.resolve()
    assert (p['wins'],p['gold'],p['level'],old['world']['map'],p['local_online_practice']['id'])==(6,432,72,'bamboo','2001142')
    assert not p.get('local_blessing_double') and not p['inventory'].get('2010014')
    for rel in ['version.dat','ini/MapDestination.ini','ini/MapFlagNPC.ini','ini/NpcID.dat','ini/GameMap.dat','ini/shop.dat','ini/EmoneyShop.dat','ini/statustype_outside_battle.ini','ini/StrRes.ini','ini/sdb_tsv/ItemType.tsv','ani/Control.Ani','map/map/bamboo.dmap']:
        assert (src/rel).read_bytes()==(fx/rel).read_bytes(),rel
    b=(fx/'map/map/centercity03.dmap').read_bytes();w,h=struct.unpack_from('<II',b,268)
    assert not (src/'map/map/centercity03.dmap').exists() and b'qa-city-two-leg-authored' in b[:267] and w>306 and h>260 and struct.unpack_from('<H',b,276+(6*w+4)*260+306*6)[0]==0
    assert not a.cold or a.resume;d=a.resume.resolve() if a.resume else Path(tempfile.mkdtemp(prefix='kx-bless-scroll-'))
    assert d.name.startswith('kx-bless-scroll-');loc=d/'data/KXOfflineRPG/slot-01.json'
    if not a.resume:
        loc.parent.mkdir(parents=True);loc.write_bytes(raw);(loc.parent/'connection.json').write_text(json.dumps({'root':str(fx),'supplement':str(a.supplement.resolve())}),encoding='utf-8')
    print('PRIVATE_BLESS_SCROLL',d,flush=True)
    if not a.cold:
        env=dict(os.environ,HOME=str(d),XDG_DATA_HOME=str(d/'data'),XDG_CACHE_HOME=str(d/'cache'),XDG_CONFIG_HOME=str(d/'cfg'),KX_PRESENTATION_MODE='fast')
        repo=Path(__file__).resolve().parents[1]
        subprocess.run([str(a.godot.resolve()),'--headless','--audio-driver','Dummy','--fixed-fps','20','--path',str(repo),'-s','tests/blessing_counter_scroll_host.gd','--','--asset-root='+str(fx),'--supplement-root='+str(a.supplement.resolve())],env=env,check=True,timeout=660)
    result=json.loads(loc.read_bytes());end=result['profile'];ticket=end['local_blessing_double']
    assert end['gold']==422 and end['wins']==6 and end['level']==72
    assert end['inventory']==p['inventory'] and end['pets']==p['pets'] and end['local_online_practice']['start']==p['local_online_practice']['start'] and end['local_online_practice']['end']==p['local_online_practice']['end']
    assert end['local_spirit_shop']==p['local_spirit_shop'] and ticket['source']==p['local_online_practice']['source'] and ticket['id']=='2001142'
    assert ticket['end']-ticket['start']==3600 and result['world']['logical_arrival']=='1000' and result['world']['map']=='centercity03' and result['world']['cell']==[306,260]
    assert raw==seed.read_bytes();print('BLESS_SCROLL_COLD 7/7',hashlib.sha256(loc.read_bytes()).hexdigest(),flush=True)
if __name__=='__main__':run()
