"""Real source census + authored routing fixture with one authorized real C3 group.

The fixture proves generic candidate selection, private cache reuse and rejection.
It is not an actual new client skill or a runtime status contract.
"""
from __future__ import annotations
import argparse
import csv
import json
import os
import pathlib
import struct
import subprocess
import sys
import tempfile

PROJECT=pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0,str(PROJECT/"tools"))
from native_status_candidates import collect
from fx_group_cache import filehash
from fx_prepare import status_dependencies

PHASES=("strIntoneEffect","strIntoneScreenEffect","strAtkEffect","strAtkScreenEffect","strGroundEffect","strGScreenEffect","strDirEffect","strHitEffect","strHitScreenEffect","strBackEffect","strBackScreenEffect")
SOUNDS=("strIntoneSound","strAtkSound","strHitSound","strBackSound")
ACTIONS=("bHasIntone","uIntoneAction","uIntoneDelay","bHasAtk","uAtkAction","uAtkDelay","bHasFly","uFlyIndex","bHasHit","uHitAction","uHitCount","uHitInterval","bHasBack","uBackAction","uTimeDelayBeforeStart","uNextDelay")
STATUS_HEADER=("dwSkillID","strNameEffect","strAddEffect","strStatusEffect","strEventEffect","dwScreen","dwCard","eIsGoodStatus","bShow","dwTurnAmount","strStatusName","strStatusDesc")

def write_table(path,header,rows):
    path.parent.mkdir(parents=True,exist_ok=True)
    with path.open("w",encoding="utf-8",newline="") as f:
        w=csv.DictWriter(f,header,delimiter="\t",lineterminator="\n")
        w.writeheader()
        for row in rows:w.writerow(row)

def spell(root,phase):
    header=("idType","uLevel",*PHASES,*SOUNDS,*ACTIONS)
    r={k:"NULL" for k in (*PHASES,*SOUNDS)}
    r.update({k:"0" for k in ACTIONS})
    r.update(idType="123456",uLevel="1",strAtkEffect=phase)
    write_table(root/"ini/sdb_tsv/MagicType.tsv",header,[r])

def dds(path):
    path.parent.mkdir(parents=True,exist_ok=True)
    fourcc=int.from_bytes(b"DXT3","little")
    header=[124,0x81007,4,4,16,0,0]+[0]*11+[32,4,fourcc,0,0,0,0,0]+[0x1000,0,0,0,0]
    path.write_bytes(b"DDS "+struct.pack("<31I",*header)+b"\xff"*8+struct.pack("<HHI",0xffff,0,0))

def status(rid,*,add="NULL",state="NULL",event="NULL",name="NULL"):
    r={k:"0" for k in STATUS_HEADER}
    r.update(dwSkillID=rid,strNameEffect=name,strAddEffect=add,strStatusEffect=state,strEventEffect=event,strStatusName="Authored",strStatusDesc="Fixture only")
    return r

def prepare(root,extra,cache,*mode):
    args=[sys.executable,"-B",str(PROJECT/"tools/fx_prepare.py"),"--root",str(root),"--extra-fx",str(extra),"--cache",str(cache),*mode]
    p=subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,encoding="utf-8",errors="replace")
    if p.returncode:
        raise RuntimeError(f"prepare failed {p.returncode}:\n"+p.stdout[-4000:])
    return json.loads((cache/"effects.json").read_text(encoding="utf-8")),p.stdout

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--root",type=pathlib.Path,required=True)
    p.add_argument("--extra-fx",type=pathlib.Path,required=True)
    a=p.parse_args();root=a.root.resolve();extra=a.extra_fx.resolve()
    checks=0
    def ck(value,label):
        nonlocal checks
        assert value,label
        checks+=1
    actual=collect(root)
    ck(actual["state"]=="read" and actual["raw_rows"]==actual["valid_rows"]==2236,"actual source 2236 unique")
    ck(actual["rows_with_media"]==1586 and len(actual["groups"])==116 and actual["state_event_groups"]==87,"actual raw media census")
    ck(actual["field_group_counts"]=={"strAddEffect":30,"strStatusEffect":79,"strEventEffect":11},"actual exact independent fields")
    old_verified_status=status_dependencies(root,set())
    ck(len(old_verified_status)>=457 and len({v for seq in old_verified_status.values() for v in seq})>=30,"old exact runtime status contract remains present")
    ck({r["raw_skill_id"] for r in actual["groups"]["lock_appear"]}=={"610113201","611013201","618013301"} and all(r["field"]=="strAddEffect" for r in actual["groups"]["lock_appear"]),"actual lock_appear original add refs")
    ck(len(actual["groups"]["bloodknife"])==9 and all(r["field"]=="strAddEffect" for r in actual["groups"]["bloodknife"]),"actual bloodknife original add refs")
    original=extra/"magic/lock_appear"
    ck(original.is_dir() and len(list(original.glob("*.c3")))==8 and len(list(original.glob("*.dds")))==8,"authorized actual supplemental lock_appear files")
    with tempfile.TemporaryDirectory(prefix="kx-authored-status-candidate-") as t:
        top=pathlib.Path(t);fixture=top/"source";fixture.mkdir();(fixture/"c3/effect").mkdir(parents=True)
        spell(fixture,"toy_missing_phase")
        # Ordinary table intentionally contains a conflicting old candidate;
        # exactly the authoritative plaintext overlay must be selected.
        write_table(fixture/"ini/sdb_tsv/SkillStatus.tsv",STATUS_HEADER,[status("99999001",add="wrong_old_table")])
        overlay=fixture/"ini_明文/sdb_tsv/SkillStatus.tsv"
        rows=[
            status("99999101",add="lock_appear",name="not_a_phase"),
            status("99999201",state="toy_dds_status"),
            status("99999301",event="duplicate_a"),
            status("99999301",event="duplicate_b"),
            status("99999401",add="../invalid"),
        ]
        write_table(overlay,STATUS_HEADER,rows)
        dds(fixture/"c3/effect/toy_dds_status/1.dds")
        selected=collect(fixture)
        ck(selected["state"]=="read_with_rejected_rows" and selected["raw_rows"]==5 and selected["valid_rows"]==2,"fixture strict unique raw rows")
        ck(selected["duplicate_ids"]==["99999301"] and selected["invalid_rows"][0]["field"]=="strAddEffect","duplicate and invalid path fail closed")
        ck(set(selected["groups"])=={"lock_appear","toy_dds_status"} and selected["actual_path"].startswith("ini_明文/") and selected["name_field_rows_not_selected"]==1,"actual overlay, independent name not prepared")
        cache=top/"full-cache";first,_=prepare(fixture,extra,cache)
        report=first["rawStatusCandidates"];summary=report["summary"]
        ck(set(first["groups"])=={"toy_missing_phase"} and first["coverage"]["requestedGroups"]==1 and first["statusDependencies"]=={},"raw candidates do not widen runtime groups or status contract")
        ck(summary["candidate_only_groups"]==2 and summary["candidate_only_actual_atlases"]==1 and summary["candidate_only_unique_atlas_bytes"]>0 and not summary["runtime_authority"],"private actual candidate baked")
        r=report["receipts"]["lock_appear"]
        ck(r["actual_atlas_generated"] and r["source"]=="extra-fx/magic/lock_appear" and r["status"] in ("ready","partial"),"actual original part5 geometry and material decoded")
        atlas=cache/r["private_work_atlas"]
        ck(atlas.read_bytes()[:4]==b"RIFF" and filehash(atlas)==r["private_work_atlas_sha256"],"real private content-addressed candidate atlas")
        d=report["receipts"]["toy_dds_status"]
        ck(d["status"]=="source_texture_only_no_c3" and not d["actual_atlas_generated"] and "private_work_atlas" not in d,"DDS-only does not make dynamic animation")
        second,_=prepare(fixture,extra,cache)
        ck(second["incremental"]["groups_baked"]==0 and second["incremental"]["groups_reused"]==1,"second full cache reuses unchanged raw candidate")
        ck(second["rawStatusCandidates"]["receipts"]["lock_appear"]["private_work_atlas_sha256"]==r["private_work_atlas_sha256"],"same exact real candidate atlas")
        partial,_=prepare(fixture,extra,top/"explicit-cache","--skills","123456","--portable")
        ck(partial["rawStatusCandidates"]["state"]=="not_selected" and set(partial["groups"])=={"toy_missing_phase"} and partial["incremental"]["groups_baked"]==0,"explicit skill selection unaffected")
        admitted,_=prepare(fixture,extra,top/"admitted-cache","--admitted-only","--portable")
        ck(admitted["rawStatusCandidates"]["state"]=="not_selected" and "lock_appear" not in admitted["groups"] and admitted["incremental"]["groups_baked"]==0,"admitted-only selection unaffected")
        # Author only: now a formerly candidate-only group is deliberately
        # selected by an ordinary phase. This proves safe reuse, not gameplay.
        spell(fixture,"lock_appear")
        promoted,_=prepare(fixture,extra,cache)
        ck("lock_appear" in promoted["groups"] and promoted["groups"]["lock_appear"]["src"]==r["private_work_atlas"],"later explicit source selection reuses actual work atlas")
        ck(promoted["incremental"]["groups_reused"]==1 and promoted["incremental"]["groups_baked"]==0 and promoted["rawStatusCandidates"]["summary"]["candidate_only_groups"]==1,"no repeat bake after candidate becomes selected")
        # Source removed: private prior work may remain content-addressed, but
        # no current route or candidate receipt advertises the removed raw row.
        spell(fixture,"toy_missing_phase");write_table(overlay,STATUS_HEADER,[rows[1]])
        removed,_=prepare(fixture,extra,cache,"--portable")
        ck("lock_appear" not in removed["groups"] and "lock_appear" not in removed["rawStatusCandidates"]["receipts"],"removed raw source cannot advertise a stale candidate")
    print("RAW_STATUS_CANDIDATE_GUARD "+json.dumps({"passed":checks,"actual_raw_rows":actual["raw_rows"],"actual_groups":len(actual["groups"]),"actual_old_status_dependencies":len(old_verified_status),"authored_route_fixture":True,"real_group":"lock_appear","real_c3_dds":16},ensure_ascii=True))

if __name__=="__main__":main()
