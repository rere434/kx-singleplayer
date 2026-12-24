"""Verify three original venue bindings with tiny authored terrain and private original equipment tables."""
import argparse,json,os,shutil,subprocess,tempfile
from pathlib import Path
from merchant_npc_test import setup
NPC=[('10706','童小灵','等级锻造大师','NPCIco_EquipIco','可提升装备等级','3828',5,2),
     ('10705','华宝真人','品质改良大师','NPCIco_TraitIco','可提升装备品质','6740',6,5),
     ('1006','神工','灰熊神工','material1600','可进行装备追加','6494',7,5)]
FILES=['version.dat','ini/EquipImprove.dat','ini/EquipConvert.ini','ini/StrRes.ini','ini/ItemAdd.ini','ini/ItemAdditionExp.ini','ini/ItemAdditionLimit.ini','ini/WeaponSkillLevelExp.dat','ini/WeaponSkillName.ini','ini/EquipCollect.ini','ini/skin/default/GUI.ini','ani/Control.Ani','ani/ItemMinIcon.Ani','data/interface/DialogBox/DialogBoxBG2.dds','data/interface/DialogBox/FunctionIco.dds']
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--godot',required=True);ap.add_argument('--assets',type=Path,required=True);ap.add_argument('--earned-slot',type=Path,required=True)
    ap.add_argument('--stone-exchange',action='store_true');args=ap.parse_args();assets=args.assets.resolve()
    seed=json.loads(args.earned_slot.read_text())['profile']
    if seed.get('wins')!=35 or seed.get('gold')!=9026:raise ValueError('Select the documented isolated 35-win QA seed, never a player save.')
    with tempfile.TemporaryDirectory(prefix='kx-three-native-smiths-') as temp:
        t=Path(temp);root=t/'fixture';setup(root,assets)
        for rel in FILES+(['ini/Helptxt.ini','ini/EquipOperator.ini','ini/MapDestination.ini'] if args.stone_exchange else []):
            src=assets
            for part in rel.split('/'):src=next(p for p in src.iterdir() if p.name.lower()==part.lower())
            dst=root/rel;dst.parent.mkdir(exist_ok=True,parents=True);shutil.copyfile(src,dst)
        for n,nick,role,icon,tips,q,x,y in NPC:
            for file,text in [('NpcID.dat',f'[{n}]\nNickname={nick}'),('MapFlagNPC.ini',f'[{n}]\nMapID=1000\nPos={x},{y}\nAni={icon}\nTips={tips}'),('Questinfo.dat',f'[Quest_ID:{q}]\nName=工坊现场\nFinishNpcID=[{role} {n} 1000 {x} {y}]')]:
                with (root/'ini'/file).open('a',encoding='utf8') as f:f.write('\n'+text+'\n')
        dst=t/'earned.json';shutil.copyfile(args.earned_slot,dst)
        env=dict(os.environ,HOME=temp,XDG_DATA_HOME=str(t/'data'),XDG_CONFIG_HOME=str(t/'config'),XDG_CACHE_HOME=str(t/'cache'))
        subprocess.run([args.godot,'--headless','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/forge_stone_exchange_host.gd' if args.stone_exchange else 'tests/native_workshop_host.gd','--',str(root),str(assets),str(dst)],env=env,check=True,timeout=800)
if __name__=='__main__':main()
