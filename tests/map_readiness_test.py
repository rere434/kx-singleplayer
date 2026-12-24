"""An explicitly authored grid verifies the offline report, not live original player travel."""
import argparse,json,os,shutil,struct,subprocess,tempfile
from pathlib import Path
from local_map_browser import png
P=Path(__file__).resolve().parents[1]
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--godot',default='godot');a=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix='kx-world-readiness-') as td:
        base=Path(td);d=base/'client'
        for k in ('map/map','map/puzzle','ini','ani','data'):(d/k).mkdir(parents=True,exist_ok=True)
        def put(k,s):(d/k).write_text(s,encoding='utf-8')
        dm=bytearray(276+7*(6*7+4)+12);struct.pack_into('<I',dm,0,1005);s=b'map/puzzle/f.pul';dm[8:8+len(s)]=s;struct.pack_into('<II',dm,268,7,7)
        def newmap(k): (d/f'map/map/{k}.dmap').write_bytes(dm)
        for k in ['city','first','second']:newmap(k)
        pul=bytearray(274);pul[:6]=b'PUZZLE';pul[8:17]=b'ani/f.ani';struct.pack_into('<IIH',pul,264,1,1,0);(d/'map/puzzle/f.pul').write_bytes(pul)
        put('ani/f.ani','[Puzzle0]\nFrame0=data/test.png\n');(d/'data/test.png').write_bytes(png((22,66,33,255)))
        put('ini/GameMap.dat',''.join('[%s]\nFile=map/map/%s.dmap\n'%(x,v) for x,v in [('1000','city'),('11237','first'),('11238','second'),('11316','second')]))
        put('ini/map.dat','1000 AuthoredGrid\n');put('ini/MapFlagNPC.ini','[1744]\nMapID=1000\nPos=4,1\nTips=引路仙子\n[1100]\nMapID=1000\nPos=0,0\nTips=自制路标\n');put('ini/NpcID.dat','[1744]\nNickName=QA\n')
        put('ini/Questinfo.dat','[quest_id:3752]\nName=Authored route\nType=1\nLv_min=1\nLv_max=300\nCanAccept=1\nRank=1\nAuto=8\nFirst=1\nMap=0\nSex=0\nBeginNpcID=[xxx 0 0 0 0]\nFinishNpcID=[引路仙子 1744 1000 4 1]\nIntentAmount=1\nIntention0=与[npc 引路仙子 1744 1000 4 1]对话[chk_quest 3752 0 7 1]\nContent=Fixture\nPrize=None\n');put('ini/QuestInfo2.dat',';empty\n')
        put('ini/MapRelationInfo.ini','[11237-0]\nCellx=3\nCelly=3\nRouteAmount=1\nMapID0=11238\nRouteIndex0=0\n[11238-0]\nCellx=1\nCelly=2\nRouteAmount=1\nMapID0=11237\nRouteIndex0=0\n')
        put('ini/Chgmap.ini','11237 3 3 0 0 0\n11238 1 2 0 0 0\n')
        env=dict(os.environ,HOME=td,XDG_DATA_HOME=str(base/'data'),XDG_CONFIG_HOME=str(base/'config'),XDG_CACHE_HOME=str(base/'cache'))
        def fetch():
            p=subprocess.run([a.godot,'--headless','--audio-driver','Dummy','--path',str(P),'-s','res://tools/map_readiness.gd','--',f'--source={d}'],env=env,check=True,text=True,capture_output=True,timeout=90)
            return json.loads(next(s.removeprefix('MAP_READINESS ') for s in p.stdout.splitlines() if s.startswith('MAP_READINESS ')))
        r=fetch();c=r['city'];assert c['visit_possible_without_reward'] and c['flags_reachable_from_spawn']==2 and c['terrain']['decoded_distinct']==1
        assert all(g['source_data_ready'] and g['not_live_player_test'] for g in r['paired_gates']) and r['paired_gates'][0]['target_logical_aliases']==['11238','11316']
        (d/'map/map/second.dmap').unlink();r=fetch();assert r['city']['visit_possible_without_reward'] and all(g['paired_source_tables'] and not g['source_data_ready'] for g in r['paired_gates'])
        newmap('second');b=bytearray(dm);struct.pack_into('<H',b,276+(7*6+4)+4*6,1);(d/'map/map/city.dmap').write_bytes(b)
        r=fetch();assert not r['city']['visit_possible_without_reward'] and r['city']['flags_reachable_from_spawn']==1 and all(g['source_data_ready'] for g in r['paired_gates'])
        assert not list((base/'data').rglob('slot-01.json'))
        print('MAP_READINESS_PASS: city/flags/2 doors; missing one door; blocked city contact; no slot.')
if __name__=='__main__':main()
