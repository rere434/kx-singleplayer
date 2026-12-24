#!/usr/bin/env python3
"""Private read-only audit of the original school quest use-item/location join.
The reader cannot accept a task, execute an action ID, grant/consume a bottle or pay rewards.
"""
from __future__ import annotations
import argparse,collections,csv,json,re,sys
from pathlib import Path
from plain_config import choose
from quest_coverage import sections,endpoint,physical,plain
from school_procurement import Source,unique,sha,read_items,META,ENTRY,ALLOWED,PRICES,BOOKS,NUM,key

OBJ=re.compile(r"^前往\[map ([^\[\] ]+) ([0-9]{1,9}) ([0-9]{1,4}) ([0-9]{1,4})\]使用空的聚灵瓶，获得满的聚灵瓶\[chk_item 1 ([0-9]{1,9}) 1\]$")
EXTRA=("uIDAction","uAmountLimit","ucUseRule")
SCHOOLS={f"[{i}1]" for i in range(1,6)}
def audit(src):
    rows=[]
    for book in BOOKS:
        for r in sections(src.config(book),True):
            r["book"]=book;rows.append(r)
    _,by=unique(rows)
    maps,_=unique(sections(src.config("ini/GameMap.dat"),False))
    flags,_=unique(sections(src.config("ini/MapFlagNPC.ini"),False))
    def good(r):
        return len(by[r["id"]])==1 and not r["duplicates"] and not r["unparsed_lines"]
    roots=collections.defaultdict(list);direct=[];targets=collections.defaultdict(set);reverse=collections.defaultdict(set);out_targets=collections.defaultdict(set)
    for r in rows:
        f=r["fields"]
        if good(r) and all(f.get(k)==v for k,v in ENTRY.items()) and f.get("auto") in ("2","16") and f.get("intentamount") in ("1","2"):
            n=endpoint(f.get("beginnpcid",""))
            if key(n) and f.get("intention0")==f"与[npc {n['name']} {n['npc']} {n['domain']} {n['cell'][0]} {n['cell'][1]}]对话[chk_quest 4979 0 1 1]":
                roots[(f.get("profession"),key(n),n["npc"])].append({"id":r["id"],"book":r["book"],"prerequisite":f.get("prequest",""),"other_objectives_inert":{k:v for k,v in f.items() if re.fullmatch(r"intention[1-9]\d*",k)}})
        m=OBJ.fullmatch(f.get("intention0",""))
        if f.get("type")!="41" or not m:continue
        target=(m[1],str(int(m[2])),int(m[3]),int(m[4]))
        sku=f.get("useitem","");out=m[5]
        direct.append((r,target,sku,out));targets[sku].add((out,target));reverse[out].add((sku,target));out_targets[(sku,out)].add(target)
    wanted={sku for _,_,sku,_ in direct}|{out for _,_,_,out in direct}
    items=read_items(src,wanted,EXTRA)
    results=[];counts=collections.Counter();blockers=collections.Counter();prices=collections.Counter();pairs=set();points=set();approved_pairs=set();approved_points=set()
    def point(n):
        stem=physical(maps.get(n["domain"],{}).get("file",""))
        return {**n,"physical":stem,"dmap_present":bool(stem and src.file("map/map/"+stem+".dmap")),"terrain":"unprobed"}
    def item_ok(rd,name,action):
        return bool(rd and rd["szName"]==name and rd["strTypeDesc"]=="任务物品" and rd["uIDAction"]==action and rd["uAmountLimit"]=="1" and rd["ucUseRule"]=="0" and all(NUM.fullmatch(str(rd.get(k,""))) for k in PRICES))
    for r,target,sku,out in direct:
        f=r["fields"];school=f.get("profession","");gaps=[]
        counts["type41_exact_use_objective"]+=1
        pairs.add((sku,out));points.add(target)
        n=endpoint(f.get("finishnpcid",""));start=f.get("beginnpcid","")
        p=point({"name":target[0],"domain":target[1],"cell":[target[2],target[3]]})
        row={"id":r["id"],"book":r["book"],"name":f.get("name",""),"profession":school,"input_item":sku,"output_item":out,"point":p,"receiver":point(n) if key(n) else None,"item_rows":{"input":items.get(sku),"output":items.get(out)},"assignment_entry_candidates":[],"original_reward":f.get("prize",""),"supply":"assignment_server_unproved","runtime_admitted":False,"waypoint_status":"not_ready"}
        if not good(r) or set(f)-(ALLOWED|{"useitem"}) or any(f.get(k)!=v for k,v in META.items()) or school not in SCHOOLS or f.get("prequest")!="1" or start!="[xxx 0 0 0 0]" or not NUM.fullmatch(f.get("lv_min","")) or not NUM.fullmatch(f.get("lv_max","")) or int(f["lv_min"])>int(f["lv_max"]):gaps.append("unreviewed_task_shape")
        if not NUM.fullmatch(sku) or int(sku)<1 or not NUM.fullmatch(out) or int(out)<1 or sku==out:gaps.append("invalid_pair_identity")
        if len(targets[sku])!=1 or len(reverse[out])!=1 or len(out_targets[(sku,out)])!=1:gaps.append("pair_or_point_conflict")
        if int(target[1])<=0 or max(target[2:])>8191 or not p["physical"]:gaps.append("unmapped_original_target")
        if not key(n):gaps.append("invalid_receiver")
        else:
            z=flags.get(n["npc"],{})
            if z.get("mapid")!=n["domain"] or z.get("tips")!=n["name"] or z.get("pos","").replace(" ","")!="%d,%d"%tuple(n["cell"]):gaps.append("receiver_flag_mismatch")
            found=roots[(school,key(n),n["npc"])]
            row["assignment_entry_candidates"]=sorted(found,key=lambda x:int(x["id"]))
            if len(found)!=1:gaps.append("school_entry_witness_not_unique")
        i=items.get(sku);o=items.get(out)
        if not (item_ok(i,"空的聚灵瓶","9200000") and item_ok(o,"满的聚灵瓶","0")):gaps.append("source_item_type_name_action_or_count_unproved")
        else:
            counts["exact_input_output_item_rows"]+=1
            prices[(i["uPrice"],o["uPrice"])]+=1
        if not gaps:
            row["waypoint_status"]="exact_original_exchange_waypoint_candidate"
            counts["exact_exchange_candidates"]+=1;approved_pairs.add((sku,out));approved_points.add(target)
        if not p["dmap_present"]:gaps.append("target_original_dmap_missing")
        if not row["receiver"] or not row["receiver"]["dmap_present"]:gaps.append("receiver_original_dmap_missing")
        if p["dmap_present"] and row["receiver"] and row["receiver"]["dmap_present"]:counts["both_original_dmaps_present_not_decoded"]+=1
        gaps.append("original_assignment_supply_turnin_daily_reward_unproved")
        row["gaps"]=gaps;blockers.update(gaps);results.append(row)
    for rel,v in src.proofs.items():
        p=choose(src.root,rel)
        if not p or p.relative_to(src.root).as_posix()!=v["path"] or sha(p)!=v["sha256"]:raise ValueError("原源在审计期间变化："+rel)
    counts.update({"distinct_raw_pairs":len(pairs),"distinct_raw_waypoints":len(points),"reviewed_candidate_pairs":len(approved_pairs),"reviewed_candidate_waypoints":len(approved_points)})
    return {"schema":"kx.school-waypoint-candidate/1","read_only":True,"runtime_admitted":False,"local_rewards":{"enabled":False,"default_amount":None},"source_rows":len(rows),"source_files":src.proofs,"summary":dict(counts),"source_price_pair_counts":[{"input_raw_price":a,"output_raw_price":b,"rows":n} for (a,b),n in sorted(prices.items())],"blockers_nonexclusive":dict(blockers),"records":results,"caution":"原动作ID仅比较，不执行。原物品价不是任务受领收费；原书起点为零占位，任务分配与十环经验、供给、交付公式未证。地图文件在场不等于可走。不给任何师门候选发物或奖。"}
def main(argv=None):
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument("source",nargs="?");ap.add_argument("--asset-root");ap.add_argument("--out-dir",required=True,type=Path);args=ap.parse_args(argv)
    if bool(args.source)==bool(args.asset_root):ap.error("指定一个本机解包根")
    try:
        src=Source(args.source or args.asset_root);dest=args.out_dir.resolve()
        if dest==src.root or src.root in dest.parents:raise ValueError("输出不能写进原资源根")
        if dest.exists() and (not dest.is_dir() or any(dest.iterdir())):raise ValueError("仅接受新建或空输出目录")
        d=audit(src);dest.mkdir(parents=True,exist_ok=True)
        (dest/"school-waypoint.json").write_text(json.dumps(d,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
        fields=("id","book","name","profession","input_item","output_item","point","receiver","assignment_entry_candidates","item_rows","waypoint_status","supply","original_reward","runtime_admitted","gaps")
        with (dest/"school-waypoint.csv").open("w",encoding="utf-8-sig",newline="") as f:
            w=csv.DictWriter(f,fieldnames=fields);w.writeheader()
            for r in d["records"]:w.writerow({k:plain(r.get(k)) for k in fields})
        print(json.dumps({k:v for k,v in d.items() if k!="records"},ensure_ascii=False,sort_keys=True))
        return 0
    except (ValueError,OSError,UnicodeError) as e:print("SOURCE_REFUSED: "+str(e),file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
