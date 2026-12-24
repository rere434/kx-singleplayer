"""Verify the crystal refinery and pet-food path with tiny authored terrain and private original equipment tables."""
import argparse,json,os,shutil,subprocess,tempfile
from pathlib import Path
from merchant_npc_test import setup
NPC=[('1009','花儿','圣兽魔晶提炼师','material1100','可提炼圣兽魔晶','3748',5,2)]
FILES=['ini/EudemonType.ini','version.dat','ini/EquipImprove.dat','ini/EquipConvert.ini','ini/StrRes.ini','ini/ItemAdd.ini','ini/ItemAdditionExp.ini','ini/ItemAdditionLimit.ini','ini/WeaponSkillLevelExp.dat','ini/WeaponSkillName.ini','ini/EquipCollect.ini','ini/skin/default/GUI.ini','ani/Control.Ani','ani/ItemMinIcon.Ani','data/interface/DialogBox/DialogBoxBG2.dds','data/interface/DialogBox/FunctionIco.dds']
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--godot',required=True);ap.add_argument('--assets',type=Path,required=True);ap.add_argument('--earned-slot',type=Path,required=True)
    group=ap.add_mutually_exclusive_group();group.add_argument('--top-grade',action='store_true',help='Verify three original grade-label ranges, a terminal family and explicit top-piece destruction.');group.add_argument('--double-hole',action='store_true',help='Continue the earned post-3300 35-win QA slot to test both empty holes.');group.add_argument('--marked',action='store_true',help='Exercise an actual +3 one-hole physical item instead of the three unmarked grades.');ap.add_argument('--qa-copy-to',type=Path,help='Save the final QA slot at a NEW path (never overwrite).')
    args=ap.parse_args();assets=args.assets.resolve()
    seed=json.loads(args.earned_slot.read_text())['profile']
    if seed.get('wins')!=35 or seed.get('gold')!=(8418 if args.double_hole else 9026):raise ValueError('Select the documented isolated 35-win QA seed, never a player save.')
    with tempfile.TemporaryDirectory(prefix='kx-crystal-journey-') as temp:
        t=Path(temp);root=t/'fixture';setup(root,assets)
        for rel in FILES:
            src=assets
            for part in rel.split('/'):src=next(p for p in src.iterdir() if p.name.lower()==part.lower())
            dst=root/rel;dst.parent.mkdir(exist_ok=True,parents=True);shutil.copyfile(src,dst)
        for n,nick,role,icon,tips,q,x,y in NPC:
            for file,text in [('NpcID.dat',f'[{n}]\nNickname={nick}'),('MapFlagNPC.ini',f'[{n}]\nMapID=1000\nPos={x},{y}\nAni={icon}\nTips={tips}'),('Questinfo.dat',f'[Quest_ID:{q}]\nName=工坊现场\nFinishNpcID=[{role} {n} 1000 {x} {y}]')]:
                with (root/'ini'/file).open('a',encoding='utf8') as f:f.write('\n'+text+'\n')
        dst=t/'earned.json';shutil.copyfile(args.earned_slot,dst)
        env=dict(os.environ,HOME=temp,XDG_DATA_HOME=str(t/'data'),XDG_CONFIG_HOME=str(t/'config'),XDG_CACHE_HOME=str(t/'cache'))
        subprocess.run([args.godot,'--headless','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/terminal_grade_refinery_host.gd' if args.top_grade else 'tests/double_hole_refinery_host.gd' if args.double_hole else 'tests/marked_crystal_refinery_host.gd' if args.marked else 'tests/crystal_refinery_host.gd','--',str(root),str(assets),str(dst)],env=env,check=True,timeout=800)
        if args.qa_copy_to:
            out=t/'data'/'KXOfflineRPG'/'slot-01.json'
            with args.qa_copy_to.open('xb') as target:target.write(out.read_bytes())
if __name__=='__main__':main()
