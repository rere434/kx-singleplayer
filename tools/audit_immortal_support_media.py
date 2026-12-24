"""Audit registered 5670 immortal/capacity spell ranks, not player access or server logic.
Read local original only. Output counts, exact route names, availability and
version differences, not the input tables, media, or the player's save.
"""
import argparse, csv, json, wave
from pathlib import Path
from audit_school_visual import route
from audit_immortal_thunder import section

SPECS = {
    "200000": (["0","612","0"], ["magic_fz_discharge","magic_200000_screen","magic_200000"], "magic600_2", "sound/skill-pl-yjxs.wav"),
    "200001": (["0","612","0"], ["magic_fz_discharge","magic_200001_screen","magic_200001_hit"], "magic601_2", "sound/skill-pl-lsst.wav"),
    "200115": (["902","612","320"], [], None, "sound/tskill-magic.wav"),
    "300000": (["0","611","320"], ["conjure-xiuluo","magic_300000_screen","magic_300000"], "magic500_2", "sound/skill-xl-xsz.wav"),
    "300001": (["0","611","320"], ["conjure-xiuluo","magic_300001_screen","magic501_1"], "magic501_2", "sound/skill-xl-hmz.wav"),
}
def main():
    if not __debug__: raise RuntimeError("rerun without -O: auditable checks must stay enabled")
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--asset-root",type=Path,required=True)
    ap.add_argument("--fx-cache",type=Path,required=True)
    args=ap.parse_args(); root=args.asset_root.resolve(); cache=args.fx_cache.resolve()
    if (root/"version.dat").read_text().strip()!="5670":raise ValueError("only the verified 5670 format is supported")
    native={}
    for tab in ("MagicType","SkillStatus"):
        with (root/"ini"/"sdb_tsv"/(tab+".tsv")).open(encoding="utf-8-sig",newline="") as f:native[tab]=list(csv.DictReader(f,delimiter="\t"))
    book=json.loads((cache/"effects.json").read_text())
    samples=[]
    for key,(motion,groups,lasting,voice) in SPECS.items():
        rows=sorted((x for x in native["MagicType"] if x["idType"]==key),key=lambda x:int(x["uLevel"]))
        states=[x for x in native["SkillStatus"] if x["dwSkillID"][:-2]==key]
        assert [int(x["uLevel"]) for x in rows]==list(range(1,13))
        assert sorted(int(x["dwSkillID"][-2:]) for x in states)==list(range(1,13))
        all_groups=set()
        for grade,row in enumerate(rows,1):
            rec=route(row); assert rec==book["routes"][f"{key}:{grade}"]
            assert [rec["actions"][k] for k in ("uIntoneAction","uAtkAction","uHitAction")]==motion
            suffix=["","","_2","_2","_3","_3","_4","_4","_5","_5","_5","_5"][grade-1]
            expected=[g+suffix for g in groups]
            if key=="200001" and suffix:expected[-1]=groups[-1]+suffix[1:]  # original hit2, not hit_2
            if key in ("200000","200001"):assert [g["anchor"] for g in rec["groups"]]==["caster","ground" if key=="200000" else "screen","target"]
            assert rec["sounds"]=={"attack":voice} and [g["name"] for g in rec["groups"]]==expected
            all_groups.update(expected)
            assert rec["actions"]["bHasAtk"]=="1" and rec["actions"]["bHasFly"]=="0" and rec["actions"]["bHasHit"]=="1"
            assert rec["actions"]["uHitCount"]=="1" and int(rec["actions"]["uAtkDelay"])==(1000 if key.startswith("3") else 1800)
            state=next(s for s in states if s["dwSkillID"]==key+f"{grade:02}")
            assert state["strEventEffect"]==state["strAddEffect"]=="NULL"
            assert state["strStatusEffect"].lower()==(lasting or "null") and int(state["dwTurnAmount"])==(3 if key=="200115" else [2,2,2,3,3,4,4,5,5,5,5,5][grade-1])
        if key=="200115":
            assert all(x["dwCostGp"]=="500" for x in rows) and [int(x["dwCostMp"]) for x in rows]==[72]+[140]*11
        else:
            assert [int(x["dwCostGp"]) for x in rows]==([500]+[0]*11 if key=="300000" else [0]*12)
        # Compare exact local names case-insensitively. A missing sound entry is
        # not a license to borrow a different school spell's similarly named WAV.
        names={p.name.casefold():p for p in (root/"sound").iterdir() if p.is_file()}
        sound=names.get(Path(voice).name)
        if sound:
            with wave.open(str(sound),'rb') as f: assert f.getnframes()>0 and f.getframerate()>0
        avail={}
        for g in sorted(all_groups|({lasting} if lasting else set())):
            info=book["groups"].get(g,{})
            rel=info.get("src","")
            assert not rel or (Path(rel).parts[:1]==("atlases",) and len(Path(rel).parts)==2)
            avail[g]="atlas present" if rel and (cache/rel).is_file() else info.get("status","no prepared group")
        ico=section(root/"ani/Magic.Ani",key); assert int(ico["FrameAmount"])==3
        samples.append({"id":key,"grades":12,"native_cost_mp":[int(rows[0]["dwCostMp"]),int(rows[-1]["dwCostMp"])],"native_cost_gp":[int(rows[0]["dwCostGp"]),int(rows[-1]["dwCostGp"])],"visual_groups":avail,"original_sound":voice,"original_wav_decoded":bool(sound),"original_icon_frames_on_disk":sum((root/ico["Frame"+str(n)].replace("\\","/").lower()).is_file() for n in range(3)),"two_source_player_bodies_motion_files":{body:{m:(root/"c3"/body/"420"/(m+".c3")).is_file() for m in motion[0:2] if m!="0"} for body in ["0001","0003"]}})
    print(json.dumps({"source_version":"5670","exact_motion_recipes":12*len(SPECS),"exact_state_rows":12*len(SPECS),"samples":samples,"scope":"actual supplied sample media only; no training, GP generation, server or Windows client claim"},ensure_ascii=False))
if __name__=="__main__":main()
