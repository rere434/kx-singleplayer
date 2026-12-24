"""Read-only 5670 600006 and GP-meter exact source/cache receipt.
This does not unlock skills, generate GP, or output original media or tables.
"""
import argparse,csv,json,re
from pathlib import Path
from audit_school_visual import route
ID="600006"
PCT=[90,92,94,96,98,100,102,104,106,108,111,115]
def ini_text(path):
    data=path.read_bytes()
    for enc in ("utf-8-sig","gb18030"):
        try:return data.decode(enc)
        except UnicodeError:pass
    raise ValueError("unsupported source text: "+path.name)
def section(path,ident):
    text=ini_text(path)
    matches=re.findall(r"(?m)^\["+re.escape(ident)+r"\][ \t]*\r?\n(.*?)(?=\r?\n\[|\Z)",text,re.S)
    if len(matches)!=1:raise ValueError("missing/duplicate "+path.name+" "+ident)
    out={}
    for line in matches[0].splitlines():
        if "=" not in line or line.startswith(("//",";","#")):continue
        k,v=line.strip().split("=",1)
        if k in out:raise ValueError("duplicate source field "+k)
        out[k]=v
    return out
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--asset-root",type=Path,required=True);p.add_argument("--fx-cache",type=Path,required=True)
    a=p.parse_args();root=a.asset_root.resolve();ini=root/"ini"
    assert (root/"version.dat").read_text().strip()=="5670"
    def tsv(name):
        with (ini/"sdb_tsv"/name).open(encoding="utf-8-sig",newline="") as f:return list(csv.DictReader(f,delimiter="\t"))
    rows=[r for r in tsv("MagicType.tsv") if r["idType"]==ID]
    assert len(rows)==12 and {int(r["uLevel"]) for r in rows}==set(range(1,13))
    fixed=lambda r:{k:v for k,v in r.items() if k!="uLevel"}
    assert all(fixed(r)==fixed(rows[0]) for r in rows)
    assert all(r["strUsrOrPet"]=="U" and r["dwCostMp"]=="70" and r["dwCostGp"]=="300" and r["dwCostHp"]=="0" and r["uTarget"]=="4" and r["uArea"]=="10401" for r in rows)
    r=rows[0];assert [r[k] for k in ["strCameraTrack_0","strCameraTrack_1","strCameraTrack_2","strCameraTrack_3"]]==["Camera11","Camera14","NULL","EnterBattle"]
    assert not any(r["dwSkillID"].startswith(ID) for r in tsv("SkillStatus.tsv"))
    cache=json.loads((a.fx_cache/"effects.json").read_text())
    assert all(cache["routes"].get(f"{ID}:{r['uLevel']}")==route(r) for r in rows)
    magic=section(ini/"MagicExplain.ini",ID);assert magic["Name"]=="雷霆之刃"
    costs=[]
    for n,pct in enumerate(PCT,1):
        t=section(ini/"SkillTree.ini",f"{ID}{n:02}")
        assert t["Level"]=="130" and t["ClanType"]=="6" and t["Precondition0"]=="60000701" and t["Precondition1"]==("0" if n==1 else f"{ID}{n-1:02}") and t["NeedGod"]=="1" and all(t["Crystal"+str(k)]=="0" for k in (1,2,3)) and t["GetType"]=="0"
        assert all(part in magic["Explain"+str(n)] for part in ("70点法力","300点神力","2个敌人",f"{pct}%"))
        costs.append([n,*[int(t[k]) for k in ("Money","EMoney","NeedExp","ClanProffer")]])
    assert costs[0]==[1,500,44,725,180] and all(row[1]==row[4]==0 for row in costs[1:])
    bar="Public_GodPowerPic"
    gp=section(root/"ani/Control.Ani",bar)
    assert gp["FrameAmount"]=="2" and gp["Frame0"].lower()=="data/interface/public/godpowerpic.tga" and gp["Frame1"].lower()=="data/interface/public/godpowerbg.tga"
    gui=section(ini/"skin/default/GUI.ini","503-3906");assert tuple(gui[k] for k in ("x","y","w","h","type","AniSection","BackShowMode","ProgressStyle"))==("212","47","90","8","4",bar,"2","1")
    icon=section(root/"ani/Magic.Ani",ID);assert icon["FrameAmount"]=="3" and [icon["Frame"+str(i)].lower() for i in range(3)]==[f"data/magic/{ID}{suffix}.dds" for suffix in ("","grey","max")]
    for file in [gp["Frame0"],gp["Frame1"],*[icon["Frame"+str(i)] for i in range(3)]]:
        assert (root/file.lower()).is_file() and (root/file.lower()).stat().st_size>0
    print(json.dumps({"id":ID,"actual_exact_routes":len(rows),"state_rows":0,"mana":70,"god_power":300,"targets_text":2,"percent_by_grade":PCT,"tree_cost_fields_money_emoney_exp_contribution":costs,"original_meter":[212,47,90,8],"scope":"source audit only"},ensure_ascii=False))
if __name__=="__main__":main()
