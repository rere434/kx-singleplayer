"""True inventory/UI transactions at original 5670 coordinates; map ground is an explicitly authored QA substitute."""
import argparse,json,os,shutil,struct,subprocess,tempfile
from pathlib import Path
from local_map_browser import make
FILES=['ini/EquipImprove.dat','ini/EquipConvert.ini','ini/shop.dat','version.dat','ini/Helptxt.ini','ini/MapFlagNPC.ini','ini/MapDestination.ini','ini/NpcID.dat','ini/GameMap.dat','ini/EquipmentName.ini','ini/sdb_tsv/ItemType.tsv','ini/skin/default/GUI.ini','ani/Control.Ani','ani/ItemMinIcon.Ani','ini/map.dat','ini/Questinfo.dat','ini/QuestInfo2.dat']
def locate(root,rel):
    path=root
    for part in rel.split('/'):
        variants=[p for p in path.iterdir() if p.name.lower()==part.lower()]
        if len(variants)!=1:raise ValueError('Missing/ambiguous '+rel)
        path=variants[0]
    return path
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--godot',required=True);ap.add_argument('--assets',required=True,type=Path);ap.add_argument('--earned-slot',required=True,type=Path);ap.add_argument('--retain-fixture',action='store_true');ap.add_argument('--window-benchmark',action='store_true');ap.add_argument('--weapon-custody',action='store_true');ap.add_argument('--paid-iron-historical',type=Path);ap.add_argument('--herb-custody',action='store_true');ap.add_argument('--food-custody',action='store_true');ap.add_argument('--capacity-custody',action='store_true');a=ap.parse_args()
    src=a.assets.resolve();seed=json.loads(a.earned_slot.read_text())['profile']
    if a.capacity_custody:
        if (seed.get("wins"),seed.get("local_spirit_shop",{}).get("balance"),seed.get("inventory",{}).get("110010"))!=(3,103,3):raise ValueError("Use the genuine 3-win, 103 earned-stone checkpoint; no funds created.")
    elif a.herb_custody or a.food_custody:
        if seed.get('wins')!=13 or seed.get('gold')!=932 or seed.get('inventory',{}).get('4135103')!=1 or not seed.get('singleplayer_herb_forage',{}).get('last_receipt'):raise ValueError('Use the real 13-win singleplayer field-harvested herb checkpoint.')
    elif a.paid_iron_historical:
        if seed.get('wins')!=5 or seed.get('gold')!=9666 or '420000' in seed.get('inventory',{}):raise ValueError('Use the earlier five-win Shushan earned source, no iron purchase.')
    elif seed.get('wins')!=28 or seed.get('gold')!=725 or seed['singleplayer_item_additions_v1']['pieces']['111010']['uid']!=7:raise ValueError('Use the M95 28-win/725-silver QA seed with real deposited #7.')
    t=Path(tempfile.mkdtemp(prefix='kx-personal-item-depot-'));print('Isolated actual save location',t,flush=True)
    try:
        r=t/'fixture';make(r)
        width,height=365,276; dm=bytearray(276+height*(width*6+4)+8);struct.pack_into('<I',dm,0,1005);ref=b'map/puzzle/fifth.pul';dm[8:8+len(ref)]=ref;struct.pack_into('<II',dm,268,width,height)
        (r/'map/map/centercity03.dmap').write_bytes(dm)
        for rel in FILES+(['ini/StrRes.ini'] if a.herb_custody or a.food_custody or a.capacity_custody else [])+(['ini/sdb_tsv/CookSkillType.tsv'] if a.food_custody else [])+(['ini/WeaponSkillName.ini'] if a.weapon_custody or a.paid_iron_historical else []):
            dst=r/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(locate(src,rel),dst)
        vp=locate(src,'ani/ItemMinIcon.Ani').read_bytes().decode('gb18030','replace')
        for ident in ('111010','110010','133030'):
            import re
            match=re.search(r'^\[Item'+ident+r'\]\s*\r?\nFrameAmount=1\s*\r?\nFrame0=([^\r\n]+)',vp,re.M|re.I)
            if match:
                rel=match.group(1).replace('\\','/');dst=r/rel
                try:original=locate(src,rel)
                except (ValueError,FileNotFoundError):continue
                dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(original,dst)
        location=t/'data/KXOfflineRPG';location.mkdir(parents=True);shutil.copyfile(a.earned_slot,location/'slot-01.json')
        if a.paid_iron_historical:shutil.copyfile(a.paid_iron_historical,location/'historic-iron.json')
        env=dict(os.environ,HOME=str(t),XDG_DATA_HOME=str(t/'data'),XDG_CONFIG_HOME=str(t/'config'),XDG_CACHE_HOME=str(t/'cache'))
        subprocess.run([a.godot,'--headless','--audio-driver','Dummy','--path',str(Path(__file__).resolve().parents[1]),'-s',('tests/personal_depot_capacity_host.gd' if a.capacity_custody else 'tests/personal_depot_food_host.gd' if a.food_custody else 'tests/personal_depot_herb_host.gd' if a.herb_custody else 'tests/personal_depot_paid_iron_host.gd' if a.paid_iron_historical else ('tests/personal_item_depot_weapon_host.gd' if a.weapon_custody else ('tests/personal_item_depot_window_bench.gd' if a.window_benchmark else 'tests/personal_item_depot_host.gd'))),'--',str(r),str(src)],env=env,timeout=900,check=True)
    finally:
        if not a.retain_fixture:shutil.rmtree(t)
if __name__=='__main__':main()
