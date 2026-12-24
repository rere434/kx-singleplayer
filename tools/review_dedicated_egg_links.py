#!/usr/bin/env python3
"""Audit a fixed 5670 no-workshop egg review using private original data and the official CSV ZIP.
Read-only. Does not generate runtime permissions for arbitrary matching names."""
import argparse
import collections
import csv
import hashlib
import io
import json
import pathlib
import zipfile
from check_battle_slots import load
from audit_direct_egg_prices import decode

CATS={"人形系","野鬼系","海洋系","灵兽系"}
COLUMNS=[2,5,8,11,17,14]
STAT_HEADERS=["初始"+s+t for s in ["生命","法力","攻击","防御","敏捷","幸运"] for t in ["下限","上限"]]
LEGACY={"10200600","10202040","10403000","10403100","10201800","10200800"}
CRYSTAL="10109900"
def fields(data):
    return [l.split() for l in data.splitlines() if l.strip() and not l.lstrip().startswith((";","#","["))]
def by(r,idx):
    out=collections.defaultdict(list)
    for row in r:
        if len(row)>idx:out[row[idx]].append(row)
    return out
def one(out):
    return out[0] if len(out)==1 else None
def csv_table(z,name):
    infos=[p for p in z.infolist() if p.filename==name]
    if len(infos)!=1 or not 0<infos[0].file_size<2**20:raise ValueError("ambiguous or oversized private CSV")
    return list(csv.DictReader(io.StringIO(z.read(infos[0]).decode("utf-8-sig"))))
def report(root,codex):
    get=lambda n,c:decode(load(root,n,c))
    if get("version.dat",128).strip()!="5670":raise ValueError("unsupported client")
    buys=fields(get("ini/BuyEggType.ini",1<<20));buy_names=by(buys,0);buy_ids=by(buys,1)
    syn=fields(get("ini/SynPetEgg.ini",1<<20));syn_egg=by(syn,3);syn_type=by(syn,0)
    trade=fields(get("ini/PetBuyPriceInfo.dat",2<<20));trade_names=by(trade,1);trade_ids=by(trade,0)
    rows=[r.split("\t") for r in get("ini/EudemonType.ini",8<<20).splitlines()]
    species=by(rows,0)
    items=collections.defaultdict(list)
    for row in csv.DictReader(io.StringIO(get("ini/sdb_tsv/ItemType.tsv",24<<20)),delimiter="\t"):
        items[row["uID"]].append(row)
    faces=collections.defaultdict(list);sections=collections.Counter();look=""
    for ln in get("ani/EudemonFace.ani",8<<20).splitlines():
        ln=ln.strip().lower()
        if ln.startswith("["):
            look=ln[5:-1] if ln.startswith("[face") and ln.endswith("]") else ""
            sections[look]+=1
        elif look and ln.startswith("frame0="):faces[look].append(ln[7:].replace("\\","/"))
    with zipfile.ZipFile(codex) as z:
        official=csv_table(z,"01_幻兽总表.csv");bounds=csv_table(z,"02_初始属性上下限.csv")
    pids=collections.Counter(r["PID"] for r in official)
    o=collections.defaultdict(list);ob=collections.defaultdict(list)
    for r in official:o[r["幻兽名称"]].append(r)
    for r in bounds:ob[r["PID"]].append(r)
    identity={};candidates={};flagged={};review={}
    for egg, b in buy_ids.items():
        if len(b)!=1 or egg in LEGACY or egg in syn_egg or len(b[0])!=3:continue
        name,e,price=b[0]
        if len(buy_names[name])!=1:continue
        x=one(o[name]);t=one(trade_names[name])
        if not x or not t or len(t)!=5 or t[0] in syn_type or len(trade_ids[t[0]])!=1 or pids[x["PID"]]!=1 or x["类别"] not in CATS:continue
        c=one(species[t[0]]);bb=one(ob[x["PID"]])
        if not c or len(c)<81 or c[1]!=name or c[79]!=c[80] or not bb or bb["幻兽名称"]!=name or bb["类别"]!=x["类别"]:continue
        vals=[int(c[i+j]) for i in COLUMNS for j in (0,1)]
        if vals!=[int(bb[k]) for k in STAT_HEADERS] or vals[1]<=0 or any(vals[i]<0 or vals[i]>vals[i+1] or vals[i+1]>100000 for i in range(0,12,2)):continue
        matching=[p for p in rows if len(p)>80 and p[1]==name and [p[i+j] for i in COLUMNS for j in (0,1)]==[c[i+j] for i in COLUMNS for j in (0,1)]]
        if len(matching)!=1:continue
        look=c[79];face=one(faces[look])
        if not face or sections[look]!=1 or not face.startswith("data/eudemonface/") or not face.endswith(".dds"):continue
        try:raw=load(root,face,1<<20)
        except (OSError,ValueError):continue
        if len(raw)<128 or raw[:4]!=b"DDS ":continue
        record={"type":t[0],"name":name,"look":look,"pid":int(x["PID"]),"family":x["类别"],"bounds_proof":hashlib.sha256(",".join(map(str,vals)).encode()).hexdigest()}
        identity[e]=record
        item=one(items[e])
        eq={"szName":name+"蛋","strTypeDesc":"宠物蛋","strDesc":"无","uIDAction":"0","uGodBillPrice":"0","uPrice":"0","uEmoneyPrice":price,"ucPackNumLimit":"0","unMonopoly":"16","ucUseRule":"0","usRequiredLevel":"0","ucRequiredProfession":"0","ucRequiredSex":"0","unReqStatus":"0"}
        if not item or not price.isascii() or not price.isdigit() or not 0<int(price)<=1000000 or any(item.get(k)!=v for k,v in eq.items()):continue
        if item.get("uAmountLimit")=="1":
            if len(c)!=86 or any(item.get(k)!="0" for k in ("uIntegralPrice","unArenaTLPrice","unMedalPrice","unContributionPrice","unExploitPrice","ucOnSale")):continue
            mount=c[84]
            if not mount.isascii() or not mount.isdigit():continue
            kind="premium_hold" if int(price)!=3 else ("ordinary" if mount=="0" else "riding")
            flagged[e]={**record,"mount":mount,"price":int(price),"kind":kind}
            continue
        if item.get("uAmountLimit")!="0":continue
        candidates[e]=record
        if e!=CRYSTAL:review[e]=record
    return {"identity_candidates":len(identity),"positive_flag0":len(candidates),"flag1_still_locked":len(flagged),"flag1_ids":sorted(flagged),"flag1_rows":dict(sorted(flagged.items())),"crystal_preserved":CRYSTAL in candidates,"rows":dict(sorted(review.items()))}
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--asset-root",required=True,type=pathlib.Path);p.add_argument("--codex-zip",required=True,type=pathlib.Path);p.add_argument("--check",type=pathlib.Path);p.add_argument("--check-amount1",type=pathlib.Path)
    args=p.parse_args();r=report(args.asset_root,args.codex_zip)
    if args.check:
        expected=json.loads(args.check.read_text("utf-8"))
        r["exact_review_match"]=expected=={"schema":"kx.reviewed-dedicated-egg-links/1","client":"5670","rows":r["rows"]}
    if args.check_amount1:
        expected=json.loads(args.check_amount1.read_text("utf-8"))
        r["exact_amount1_match"]=expected=={"schema":"kx.reviewed-amount1-egg-links/1","client":"5670","rows":r["flag1_rows"]}
    print(json.dumps(r,ensure_ascii=False,indent=2))
    if (args.check and not r["exact_review_match"]) or (args.check_amount1 and not r["exact_amount1_match"]):raise SystemExit(1)
if __name__=="__main__":main()
