"""Use an optional copied, earned broken-profile seed and original local data; all visits use tiny QA terrain."""
import argparse, json, os, shutil, subprocess, tempfile
from pathlib import Path
from merchant_npc_test import setup
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--godot',required=True);ap.add_argument('--assets',type=Path,required=True);ap.add_argument('--earned-slot',type=Path,required=True)
    args=ap.parse_args();assets=args.assets.resolve()
    p=json.loads(args.earned_slot.read_text())['profile']
    if p.get('wins')!=34 or p.get('gold')!=9114:raise ValueError('Use a copy of the documented 34-win genuine QA seed only; no live player slot.')
    with tempfile.TemporaryDirectory(prefix='kx-mender-on-site-') as t:
        top=Path(t);root=top/'fixture';setup(root,assets)
        for rel in ['version.dat','ini/EquipImprove.dat','ini/EquipConvert.ini','ini/StrRes.ini']:
            src=assets
            for v in rel.split('/'):src=next(p for p in src.iterdir() if p.name.lower()==v.lower())
            dst=root/rel;dst.parent.mkdir(exist_ok=True,parents=True);shutil.copyfile(src,dst)
        for file,text in [('NpcID.dat','[10800]\nNickname=补天仙'),('MapFlagNPC.ini','[10800]\nmapid=1000\npos=6,2\nani=NPCIco_RepairIco\nTips=可进行特殊修理'),('Questinfo.dat','[quest_id:6718]\nIntention3=与[npc 神匠补天仙 10800 1000 6 2]对话[chk_quest 6718 0 4 1]\n[quest_id:6741]\nName=验收现场\nFinishNpcID=[神匠补天仙 10800 1000 6 2]')]:
            with (root/'ini'/file).open('a') as f:f.write('\n'+text+'\n')
        seed=top/'seed.json';shutil.copyfile(args.earned_slot,seed)
        env=dict(os.environ,HOME=t,XDG_DATA_HOME=str(top/'data'),XDG_CONFIG_HOME=str(top/'config'),XDG_CACHE_HOME=str(top/'cache'))
        subprocess.run([args.godot,'--headless','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/special_mender_site.gd','--',str(root),str(assets),str(seed)],env=env,timeout=420,check=True)
if __name__=='__main__':main()
