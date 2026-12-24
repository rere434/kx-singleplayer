#!/usr/bin/env python3
"""Private read-only evidence join for exact single-item school procurement records.
Never execute original tasks, instantiate NPCs, authorize payments, or modify the game.
"""
from __future__ import annotations
import argparse, collections, csv, hashlib, json, re, sys
from pathlib import Path
from plain_config import choose, fold, linkish
from quest_coverage import sections, endpoint, physical, plain

BOOKS=("ini/Questinfo.dat","ini/QuestInfo2.dat")
LIMIT=8*1024*1024
META={"type":"41","canaccept":"1","rank":"1","auto":"2","first":"1","map":"0","sex":"0","intentamount":"1"}
ENTRY={"name":"师门日常","type":"41","canaccept":"1","rank":"1","first":"1","map":"0","sex":"0"}
ALLOWED=set(META)|{"name","lv_min","lv_max","prequest","profession","beginnpcid","finishnpcid","prize","intentiondesp","intention0","content","synopsis"}
DELIVERY=re.compile(r"^将([^\[\]\r\n]+)带给\[npc ([^\[\]]+)\]\[chk_item 1 ([0-9]{1,9}) 1\]$")
PURCHASE=re.compile(r"^找([^\[\]\r\n]+)\[npc ([^\[\]]+)\]购买([^\[\]\r\n]+)\[chk_item 1 ([0-9]{1,9}) 1\]$")
NUM=re.compile(r"^(?:0|[1-9][0-9]{0,8})$")
PRICES=("uPrice","uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uEmoneyPrice","uIntegralPrice","unExploitPrice")
def sha(p:Path)->str:
    h=hashlib.sha256()
    with p.open("rb") as f:
        for b in iter(lambda:f.read(1024*1024),b""):h.update(b)
    return h.hexdigest()
class Source:
    def __init__(self,path):
        self.root=Path(path).resolve(strict=True)
        if not self.root.is_dir():raise ValueError("源根不是目录")
        self.proofs={};self.cache={}
    def config(self,rel,cap=LIMIT):
        p=choose(self.root,rel)
        if not p or not 0<p.stat().st_size<=cap:raise ValueError("缺原明文配置或超限："+rel)
        b=p.read_bytes()
        if len(b)>cap or b"\0" in b:raise ValueError("配置不是受支持的明文："+rel)
        digest=hashlib.sha256(b).hexdigest()
        if sha(p)!=digest:raise ValueError("配置在读取期间变化："+rel)
        self.proofs[rel]={"path":p.relative_to(self.root).as_posix(),"sha256":digest}
        try:return b.decode("utf-8-sig")
        except UnicodeDecodeError:return b.decode("gb18030",errors="strict")
    def file(self,rel):
        p=self.root
        for part in rel.split("/"):
            if part in ("",".","..") or ":" in part or "\\" in part:return None
            if p not in self.cache:
                names=collections.defaultdict(list)
                try:
                    for c in p.iterdir():names[fold(c.name)].append(c)
                except OSError:return None
                self.cache[p]=names
            got=self.cache[p].get(fold(part),[])
            if len(got)!=1 or linkish(got[0].lstat()):return None
            p=got[0]
        return p if p.is_file() else None
def unique(rows):
    by=collections.defaultdict(list)
    for r in rows:by[r["id"]].append(r)
    return {k:rs[0]["fields"] for k,rs in by.items() if len(rs)==1 and not rs[0]["duplicates"] and not rs[0]["unparsed_lines"]},by
def key(e):
    return (e["domain"],e["cell"][0],e["cell"][1]) if e.get("valid") else None
def parse_shop(text):
    rows=[];cur=None
    for l in text.splitlines():
        s=l.strip()
        if not s or s.startswith((";","//")):continue
        if s.startswith("["):
            m=re.fullmatch(r"\[Shop(\d{1,6})\]",s,re.I)
            cur={"section":str(int(m[1])),"fields":{},"bad":False} if m else None
            if cur is not None:rows.append(cur)
            continue
        if cur is None:continue
        if "=" not in s:cur["bad"]=True;continue
        k,v=(v.strip() for v in s.split("=",1));k=k.casefold()
        if k in cur["fields"]:cur["bad"]=True
        cur["fields"][k]=v
    id_count=collections.Counter(r["fields"].get("id") for r in rows)
    sec_count=collections.Counter(r["section"] for r in rows)
    known=collections.defaultdict(list);all_seen=collections.defaultdict(list);bad=[]
    for r in rows:
        f=r["fields"];id=f.get("id","");amt=f.get("itemamount","")
        raw_ids=[v for k,v in f.items() if re.fullmatch(r"item\d+",k)]
        for sku in set(raw_ids):all_seen[sku].append({"shop":r["section"],"npc_id":id,"type":f.get("type","")})
        valid=not r["bad"] and sec_count[r["section"]]==1 and id_count[id]==1 and NUM.fullmatch(id) and 0<int(id) and NUM.fullmatch(amt) and 1<=int(amt)<=500
        if not valid:bad.append(r["section"]);continue
        ids=[f.get("item"+str(i),"") for i in range(int(amt))]
        if len(ids)!=len(set(ids)) or len(raw_ids)!=len(ids) or not all(NUM.fullmatch(x) and int(x)>0 for x in ids):
            bad.append(r["section"]);continue
        if f.get("type")!="1":continue
        if set(f)!={"id","name","type","itemamount",*(str("item"+str(i)) for i in range(int(amt)))}:
            bad.append(r["section"]);continue
        store={"shop":"Shop"+r["section"],"npc_id":id,"name":f.get("name",""),"type":"1","item_ids":ids}
        for sku in ids:known[sku].append(store)
    return known,all_seen,bad
def read_items(src,wanted,extra_fields=()):
    rel="ini/sdb_tsv/ItemType.tsv";p=choose(src.root,rel)
    if not p or not 0<p.stat().st_size<=128*1024*1024:raise ValueError("缺ItemType.tsv或超限")
    digest=sha(p);found=collections.defaultdict(list);fields=("uID","szName","strTypeDesc",*PRICES,*extra_fields)
    with p.open(encoding="utf-8-sig",newline="",errors="strict") as f:
        rd=csv.DictReader(f,delimiter="\t",quoting=csv.QUOTE_NONE)
        if not rd.fieldnames or any(rd.fieldnames.count(k)!=1 for k in fields):raise ValueError("物品表关键字段缺失或重复")
        for row in rd:
            if row["uID"] in wanted:found[row["uID"]].append({k:row.get(k) for k in fields})
    if sha(p)!=digest:raise ValueError("物品表读取期间变化")
    src.proofs[rel]={"path":p.relative_to(src.root).as_posix(),"sha256":digest}
    return {k:v[0] for k,v in found.items() if len(v)==1}
def audit(src):
    rows=[]
    for book in BOOKS:
        for r in sections(src.config(book),True):r["book"]=book;rows.append(r)
    _,by=unique(rows)
    maps,_=unique(sections(src.config("ini/GameMap.dat"),False))
    flags,flag_rows=unique(sections(src.config("ini/MapFlagNPC.ini"),False))
    names,name_rows=unique(sections(src.config("ini/NpcID.dat"),False))
    shops,seen,bad_shops=parse_shop(src.config("ini/shop.dat"))
    locs=collections.defaultdict(set);purchases=collections.defaultdict(list);direct=[];entries=collections.defaultdict(list)
    for r in rows:
        f=r["fields"];ident=r["id"]
        good=len(by[ident])==1 and not r["duplicates"] and not r["unparsed_lines"]
        found=[]
        for k in ("beginnpcid","finishnpcid"):found.append(endpoint(f.get(k,"")))
        for k,v in f.items():
            if k.startswith("intention"):
                found.extend(endpoint("["+x+"]") for x in re.findall(r"\[npc ([^\[\]]+)\]",v))
        for e in found:
            if key(e):locs[e["npc"]].add(key(e))
        if good and all(f.get(k)==v for k,v in ENTRY.items()) and f.get("auto") in ["2","16"] and f.get("intentamount") in ["1","2"]:
            e=endpoint(f.get("beginnpcid",""))
            if key(e) and f.get("intention0")==f"与[npc {e['name']} {e['npc']} {e['domain']} {e['cell'][0]} {e['cell'][1]}]对话[chk_quest 4979 0 1 1]":
                entries[(f.get("profession"),key(e),e["npc"])].append({"id":ident,"book":r["book"],"prerequisite":f.get("prequest",""),"objective_count":f["intentamount"],"other_objectives_inert":{k:v for k,v in f.items() if re.fullmatch(r"intention[1-9]\d*",k)}})
        m=PURCHASE.fullmatch(f.get("intention0",""))
        if good and m:
            e=endpoint("["+m[2]+"]")
            # A route witness must itself point to a real ordinary shelf
            # carrying this specific SKU; no generic same-name merchant guess.
            if key(e) and e["name"]=="货郎" and any(x["npc_id"]==e["npc"] and x["name"]=="货郎" for x in shops[m[4]]):
                purchases[e["npc"]].append({"quest":ident,"book":r["book"],"place":m[1],"item":m[4],"name":m[3],"point":e})
        m=DELIVERY.fullmatch(f.get("intention0",""))
        if f.get("type")=="41" and m:direct.append((r,m,good))
    wanted={m[3] for _,m,_ in direct}|{w["item"] for group in purchases.values() for w in group}
    items=read_items(src,wanted)
    results=[];count=collections.Counter();blockers=collections.Counter();prices=collections.Counter()
    def point(e):
        stem=physical(maps.get(e["domain"],{}).get("file",""))
        return {**e,"physical":stem,"dmap_present":bool(stem and src.file("map/map/"+stem+".dmap")),"terrain":"unprobed"}
    for r,m,good in direct:
        f=r["fields"];qid=r["id"];name,sku=m[1],m[3];gaps=[];count["type41_exact_single_delivery"]+=1
        end=endpoint(f.get("finishnpcid",""));goal=endpoint("["+m[2]+"]")
        professor=f.get("profession","")
        row={"id":qid,"book":r["book"],"name":f.get("name",""),"profession":professor,"prerequisite":f.get("prequest",""),"original_begin":f.get("beginnpcid",""),"original_reward":f.get("prize",""),"sku":sku,"item_name":name,"receiver":point(end) if key(end) else None,"shop_candidates":[{"shop":a["shop"],"npc_id":a["npc_id"],"name":a["name"]} for a in shops[sku]],"vendor":None,"assignment_entry_candidates":[],"item":items.get(sku),"waypoint_status":"not_ready","reward_status":"original_formula_unresolved","runtime_admitted":False}
        if not good or set(f)-ALLOWED or any(f.get(k)!=v for k,v in META.items()) or not re.fullmatch(r"\[(?:11|21|31|41|51)\]",professor) or f.get("prequest")!="1":gaps.append("unknown_task_fields_or_assignment")
        if f.get("beginnpcid")!="[xxx 0 0 0 0]":gaps.append("unreviewed_acceptance_endpoint")
        if not key(end) or end!=goal:gaps.append("delivery_endpoint_mismatch")
        else:
            flag=flags.get(end["npc"],{})
            if flag.get("mapid")!=end["domain"] or flag.get("tips")!=end["name"] or str(flag.get("pos","")).replace(" ","")!="%d,%d"%tuple(end["cell"]):gaps.append("receiver_flag_mismatch")
            roots=entries.get((professor,key(end),end["npc"]),[])
            row["assignment_entry_candidates"]=sorted(roots,key=lambda x:int(x["id"]))
            if len(roots)!=1:gaps.append("school_entry_witness_not_unique")
        i=items.get(sku)
        if not i or i["szName"]!=name or i["strTypeDesc"]!="任务物品" or not all(NUM.fullmatch(str(i.get(k,""))) for k in PRICES) or int(i["uPrice"])<1 or any(int(i[k])!=0 for k in PRICES[1:]):gaps.append("item_type_name_or_ordinary_price_unproved")
        if seen[sku]:count["in_any_shop"]+=1
        if len(seen[sku])==1:count["one_shop_record"]+=1
        if len(shops[sku])!=1 or len(seen[sku])!=1:gaps.append("ordinary_shelf_not_unique")
        else:
            count["unique_ordinary_shelf"]+=1
            store=shops[sku][0];vendor=store["npc_id"]
            if vendor in flags and vendor in names:count["unique_shelf_with_flag_and_nickname"]+=1
            witnesses=purchases[vendor]
            # Exclude a witness if this exact original purchase's own item name
            # fails the ItemType join. Never use a blank price as a proof.
            witnesses=[w for w in witnesses if (a:=items.get(w["item"])) and a["szName"]==w["name"] and a["strTypeDesc"]=="任务物品" and NUM.fullmatch(str(a.get("uPrice",""))) and int(a["uPrice"])>0]
            if witnesses:count["unique_shelf_with_purchase_witness"]+=1
            positions=set(locs[vendor])
            if vendor in flags:
                a=flags[vendor];mp=str(a.get("mapid",""));xy=str(a.get("pos","")).replace(" ","").split(",")
                if NUM.fullmatch(mp) and len(xy)==2 and all(NUM.fullmatch(v) for v in xy):positions.add((mp,int(xy[0]),int(xy[1])))
                else:gaps.append("vendor_flag_invalid")
            elif vendor in flag_rows:gaps.append("vendor_flag_ambiguous")
            if vendor in name_rows and vendor not in names:gaps.append("vendor_nickname_ambiguous")
            row["vendor"]={"npc_id":vendor,"shop":store["shop"],"name":store["name"],"positions":[list(z) for z in sorted(positions)],"purchase_witnesses":witnesses,"flag_present":vendor in flags,"nickname_present":vendor in names,"point":None}
            if not witnesses or len(positions)!=1:gaps.append("vendor_coordinate_unproved_or_conflicting")
            else:
                count["unique_vendor_coordinate_with_witness"]+=1
                places={w["place"] for w in witnesses}
                if len(places)!=1 or next(iter(places)) not in f.get("content","") or name not in f.get("content","") or "货郎" not in f.get("content",""):gaps.append("task_text_does_not_bind_same_place_item")
                else:
                    count["task_text_same_place_item"]+=1
                    evidence_kind="exact_same_sku_purchase" if any(w["item"]==sku and w["name"]==name for w in witnesses) else "same_unique_vendor_shelf_and_place"
                    count[evidence_kind]+=1
                    row["vendor"]["evidence_kind"]=evidence_kind
                    row["vendor"]["point"]=point(witnesses[0]["point"])
        if not gaps:
            row["waypoint_status"]="exact_original_task_waypoint_candidate"
            count["exact_waypoint_candidates"]+=1
            prices[str(i["uPrice"])]+=1
        for p in (row["receiver"],row.get("vendor",{}).get("point") if row.get("vendor") else None):
            if not p or not p.get("dmap_present"):gaps.append("original_physical_map_missing_or_unproved")
        if row["waypoint_status"]=="exact_original_task_waypoint_candidate" and row["receiver"]["dmap_present"] and row["vendor"]["point"]["dmap_present"]:
            count["both_original_dmap_files_present_not_decoded"]+=1
        gaps.append("original_school_assignment_and_reward_curve_unproved")
        row["gaps"]=list(dict.fromkeys(gaps));blockers.update(row["gaps"]);results.append(row)
    # Check every source after the full join; a changing tree cannot be certified.
    for rel,v in src.proofs.items():
        p=choose(src.root,rel)
        if not p or p.relative_to(src.root).as_posix()!=v["path"] or sha(p)!=v["sha256"]:raise ValueError("原源在审计期间变化："+rel)
    return {"schema":"kx.school-procurement-candidate/1","read_only":True,"runtime_admitted":False,"local_rewards":{"enabled":False,"default_amount":None,"reason":"原师门环数、按等级奖励、贡献度、额外物品计算式未证，不默认发放任何本机新增数值。"},"source_files":src.proofs,"source_rows":len(rows),"summary":dict(count),"exact_waypoint_original_prices":dict(prices),"blockers_nonexclusive":dict(blockers),"rejected_shop_sections":bad_shops,"records":results,"caution":"精确任务路标证据不等于生成原NPC模型、确定服务器刷点、实际地图连通、已接任务或原奖励。仅本机检查；不出原资源目录之外的共享请求。"}
def main(argv=None):
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("source",nargs="?");ap.add_argument("--asset-root");ap.add_argument("--out-dir",required=True,type=Path)
    a=ap.parse_args(argv)
    if bool(a.source)==bool(a.asset_root):ap.error("指定一个本机解包根")
    try:
        src=Source(a.source or a.asset_root);dest=a.out_dir.resolve()
        if dest==src.root or src.root in dest.parents:raise ValueError("输出不能置于原资源根")
        if dest.exists() and (not dest.is_dir() or any(dest.iterdir())):raise ValueError("只写新建或空报告目录")
        data=audit(src);dest.mkdir(parents=True,exist_ok=True)
        (dest/"school-procurement.json").write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
        fields=("id","book","name","profession","prerequisite","original_begin","assignment_entry_candidates","sku","item_name","item","receiver","shop_candidates","vendor","waypoint_status","original_reward","reward_status","runtime_admitted","gaps")
        with (dest/"school-procurement.csv").open("w",encoding="utf-8-sig",newline="") as f:
            wr=csv.DictWriter(f,fieldnames=fields);wr.writeheader()
            for r in data["records"]:wr.writerow({k:plain(r.get(k)) for k in fields})
        print(json.dumps({k:v for k,v in data.items() if k not in ["records","rejected_shop_sections"]},ensure_ascii=False,sort_keys=True))
        return 0
    except (ValueError,OSError,UnicodeError) as e:
        print("SOURCE_REFUSED: "+str(e),file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
