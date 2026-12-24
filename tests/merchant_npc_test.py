"""Creates original test terrain and named NPC fixtures; never adds fake original-city geometry to the app."""
import argparse, os, shutil, subprocess, tempfile
from pathlib import Path
from local_map_browser import make
ROWS=[('1','0','杂货商','Grocery','杂货','杂货店老板',16,'3758',4,4),('2','1','武器商','Weapon','武器','武器店老板',56,'3753',8,4),('4','3','饰品商','Jewelry','饰品','饰品店老板',17,'3757',4,7),('3','2','服装商','Dress','服装','服装店老板',24,'3756',7,1),('5','4','防具商','Defend','防具','防具店老板',16,'3755',8,7)]
def setup(root,assets):
    make(root)
    i=root/'ini'; (i/'GameMap.dat').write_text('[1000]\nFile=map/map/fifth.dmap\n[9000]\nFile=map/map/fifth.dmap\n')
    (i/'map.dat').write_text('1000 合成城 [测试] 0\n9000 合成镜图 [测试] 0\n',encoding='utf8')
    (i/'NpcID.dat').write_text(''.join(f'[{n}]\nNickName=合成店主{n}\n' for n,*_ in ROWS),encoding='utf8')
    (i/'MapFlagNPC.ini').write_text(''.join(f'[{n}]\nMapID=1000\nPos={x},{y}\nAni=NPCIco_{icon}Ico\nTips=可购买{"各种" if n=="1" else ""}{cat}\n' for n,sec,name,icon,cat,role,slots,q,x,y in ROWS),encoding='utf8')
    (i/'Questinfo.dat').write_text(''.join(f'[Quest_ID:{q}]\nName=合成核验\nFinishNpcID=[{role} {n} 1000 {x} {y}]\n' for n,sec,name,icon,cat,role,slots,q,x,y in ROWS),encoding='utf8')
    if not assets:
        (i/'shop.dat').write_bytes(''.join(f'[Shop{sec}]\nID={n}\nName={name}\nType=1\nItemAmount={slots}\n'+''.join(f'Item{j}={1000000+j}\n' for j in range(slots)) for n,sec,name,icon,cat,role,slots,q,x,y in ROWS).encode('gbk'))
    else:
        for rel in ['ini/shop.dat','ini/EquipmentName.ini','ini/sdb_tsv/ItemType.tsv','ini/weaponadjustbylook.ini','c3/weapon/420000.c3','c3/weapon/420000.dds','c3/body/1001000100.c3','c3/0001/420/100.c3','c3/0001/420/401.c3']:
            src=assets
            for piece in rel.split('/'):
                src=next(f for f in src.iterdir() if f.name.lower()==piece.lower())
            dest=root/rel;dest.parent.mkdir(exist_ok=True,parents=True);shutil.copyfile(src,dest)
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--godot',default='godot');ap.add_argument('--assets',type=Path);a=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix='kx-merchants-') as t:
        work=Path(t);r=work/'fixture';setup(r,a.assets)
        env=dict(os.environ,HOME=t,XDG_DATA_HOME=str(work/'local'),XDG_CONFIG_HOME=str(work/'config'),XDG_CACHE_HOME=str(work/'cache'))
        subprocess.run([a.godot,'--headless','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/merchant_npc_test.gd','--',str(r),str(a.assets.resolve()) if a.assets else ''],env=env,timeout=420,check=True)
if __name__=='__main__':main()
