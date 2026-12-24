"""Two native NPC services; use a disposable city fixture, the user's own original resources and a copied earned save."""
import argparse, os, shutil, subprocess, tempfile, json, re
from pathlib import Path
from merchant_npc_test import setup
from native_workshop_host import FILES
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--power-gems',action='store_true');ap.add_argument('--gem-worker',action='store_true');ap.add_argument('--assets',type=Path,required=True);ap.add_argument('--earned-slot',type=Path,required=True);ap.add_argument('--godot',required=True);a=ap.parse_args()
    assets=a.assets.resolve();seed=json.loads(a.earned_slot.read_text())['profile']
    if (seed.get('wins'),seed.get('gold'))!=(35,9026):raise ValueError('Requires the documented, disposable earned QA slot.')
    with tempfile.TemporaryDirectory(prefix='kx-socket-native-') as tmp:
        t=Path(tmp);r=t/'fixture';setup(r,assets)
        for rel in FILES+['ini/Helptxt.ini','ini/MapDestination.ini','data/interface/equip/amalgamation/nimbusfusebg.dds']:
            src=assets
            for part in rel.split('/'):src=next(f for f in src.iterdir() if f.name.lower()==part.lower())
            dst=r/rel;dst.parent.mkdir(exist_ok=True,parents=True);shutil.copyfile(src,dst)
        dest=r/'ini/MapDestination.ini';data=dest.read_bytes().decode('gbk')
        for sect,xy in [('装备灵气','6,2'),('装备开洞','7,5'),('宝石镶嵌','6,5')]:
            data,n=re.subn(r'(\['+sect+r'\][^\[]*?\bpos=)\d+,\d+',lambda m:m[1]+xy,data,count=1)
            assert n==1
        dest.write_bytes(data.encode('gbk'))
        for nid,who,ic,tip,x,y,quest in [
            ('1668','灵宝仙','material1600','装备灵气开洞',5,2,'[Quest_ID:6747]\nFinishNpcID=[灵宝仙 1668 1000 5 2]'),
            ('1688','齐大师','NPCIco_WeaponPunchIco','武器开洞',7,4,'[Quest_ID:9134]\nIntention0=将礼物送到[npc 玲珑巧手仙 1688 1000 0007 0004][chk_quest 9134 0 7 1]手中。')]:
            for name,note in [('NpcID.dat',f'[{nid}]\nNickname={who}'),('MapFlagNPC.ini',f'[{nid}]\nMapID=1000\nPos={x},{y}\nAni={ic}\nTips={tip}'),('Questinfo.dat',quest)]:
                with (r/'ini'/name).open('a',encoding='utf-8') as f:f.write('\n'+note+'\n')
        if a.gem_worker or a.power_gems:
            for name,note in [('NpcID.dat','[8298]\nNickname=鲁广智'),('MapFlagNPC.ini','[8298]\nMapID=1000\nPos=6,4\nAni=material1600\nTips=宝石工匠')]:
                with (r/'ini'/name).open('a',encoding='utf-8') as out:out.write('\n'+note+'\n')
        f=t/'earned.json';shutil.copyfile(a.earned_slot,f)
        env=dict(os.environ,HOME=tmp,XDG_DATA_HOME=str(t/'data'),XDG_CONFIG_HOME=str(t/'config'),XDG_CACHE_HOME=str(t/'cache'))
        subprocess.run([a.godot,'--headless','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/power_gem_economy.gd' if a.power_gems else 'tests/gem_worker_host.gd' if a.gem_worker else 'tests/socket_artisan_host.gd','--',str(r),str(assets),str(f)],env=env,check=True,timeout=650)
if __name__=='__main__':main()
