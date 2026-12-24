#!/usr/bin/env python3
"""Report dedicated original egg-price evidence. Does not grant, import or bind pets."""
from __future__ import annotations
import argparse, collections, csv, io, json, re, struct, sys
from check_battle_slots import load

ID = re.compile(r"[1-9][0-9]{0,8}\Z")
PRICE = re.compile(r"(?:0|[1-9][0-9]{0,7})\Z")
FACE = re.compile(r"data/eudemonface/[0-9]{1,8}\.dds\Z", re.I)
ITEM = ("uID","szName","strTypeDesc","uEmoneyPrice","uPrice","uGodBillPrice","uIDAction")
STATS = (2,5,8,11,17,14)
def decode(raw):
    if b"\x00" in raw: raise ValueError("不读取有空字节的表")
    try:return raw.decode("utf-8-sig")
    except UnicodeDecodeError:return raw.decode("gb18030","strict")
def splitrows(text, sep=None):
    for i,ln in enumerate(text.splitlines(),1):
        if i>150000 or len(ln)>65536: raise ValueError("数据表超限")
        if not ln.strip() or ln.lstrip().startswith((";","#","[")):continue
        yield ln.split(sep) if sep else ln.split()
def one(seq):return seq[0] if len(seq)==1 else None
def catalog(buy_text, syn_text, item_text, pet_text, face_text, portrait):
    listings=collections.defaultdict(list); malformed=0; unkeyed_bridge=0
    for c in splitrows(buy_text):
        if len(c)>=2 and ID.fullmatch(c[1]): listings[c[1]].append(c)
        else: malformed+=1
    if len(listings)>10000:raise ValueError("购蛋行过多")
    by_egg=collections.defaultdict(list); by_type=collections.Counter()
    for c in splitrows(syn_text):
        # Register both ID occurrences even when a following attribute is invalid.
        if len(c)>=4 and ID.fullmatch(c[3]):
            by_egg[c[3]].append(c)
            if ID.fullmatch(c[0]):by_type[c[0]]+=1
        else:unkeyed_bridge+=1
    items=collections.defaultdict(list); reader=csv.DictReader(io.StringIO(item_text),delimiter="\t"); hdr=reader.fieldnames or []
    if any(hdr.count(col)!=1 for col in ITEM): raise ValueError("物品表关键表头有缺失或重复")
    for i,row in enumerate(reader,1):
        if i>150000:raise ValueError("物品表行数超限")
        if row["uID"] in listings:items[row["uID"]].append(row)
    types=collections.defaultdict(list)
    for c in splitrows(pet_text,"\t"):
        if c[0] in by_type:types[c[0]].append(c)
    faces=collections.defaultdict(list); section=""; seen_sections=collections.Counter()
    for i,ln in enumerate(face_text.splitlines(),1):
        if i>250000 or len(ln)>32768:raise ValueError("头像表超限")
        ln=ln.strip()
        if ln.startswith("["):
            m=re.fullmatch(r"\[Face([0-9]{1,6})\]",ln,re.I); section=m[1] if m else ""
            if section:seen_sections[section]+=1
        elif section and ln.lower().startswith("frame0="):faces[section].append(ln[7:].replace("\\","/"))
    out=[]; counts=collections.Counter(); pricing=collections.Counter()
    for egg, rr in listings.items():
        row={"egg":egg,"name":None,"listed_price":None,"item_price":None,"type_id":None,"look":None,"face_header":False,"reasons":[]}; why=row["reasons"]
        c=one(rr); p=one(items[egg]); bridge=one(by_egg[egg]); br="none"; price="unverified"
        if c is None or len(c)!=3 or not PRICE.fullmatch(c[2]):why.append("listing_not_unique_or_malformed")
        else:row.update(name=c[0],listed_price=int(c[2]))
        if p is None or None in p or any(p[k] is None for k in ITEM):why.append("item_not_unique_or_malformed")
        else:
            if p["szName"]!=str(row["name"])+"蛋" or p["strTypeDesc"]!="宠物蛋":why.append("item_name_or_class_differs")
            if PRICE.fullmatch(p["uEmoneyPrice"] or ""):row["item_price"]=int(p["uEmoneyPrice"])
            else:why.append("noninteger_item_price")
            if any(p[k]!="0" for k in ["uPrice","uGodBillPrice","uIDAction"]):why.append("nonzero_other_price_or_action")
        if row["item_price"] is not None and row["listed_price"] is not None:
            price="different" if row["item_price"]!=row["listed_price"] else ("both_zero" if row["listed_price"]==0 else "same_positive")
            if price!="same_positive":why.append(price+"_price")
        if not by_egg[egg]:why.append("no_explicit_egg_species_link")
        elif not bridge or len(bridge)!=4 or not ID.fullmatch(bridge[0]) or not ID.fullmatch(bridge[1]) or not ID.fullmatch(bridge[2]) or by_type[bridge[0]]!=1:
            why.append("duplicate_or_malformed_explicit_link");br="ambiguous"
        else:
            sid=bridge[0];br="explicit";row["type_id"]=sid; t=one(types[sid])
            if t is None or len(t)<81 or t[1]!=row["name"] or not ID.fullmatch(t[79]) or t[79]!=t[80]:why.append("species_or_looks_differ")
            else:
                row["look"]=t[79]
                valid=all(all(PRICE.fullmatch(v) for v in t[col:col+2]) and int(t[col])<=int(t[col+1]) for col in STATS)
                if not valid or all(int(t[col+1])==0 for col in STATS):why.append("invalid_or_placeholder_initial_ranges")
                rel=one(faces[t[79]])
                if seen_sections[t[79]]!=1 or not rel or not FACE.fullmatch(rel):why.append("portrait_path_missing_or_ambiguous")
                elif not portrait(rel):why.append("portrait_header_missing_or_invalid")
                else:row["face_header"]=True
        row["explicit_bridge"]=br; row["price_evidence"]=price
        row["source_candidate"]=not why
        counts[br]+=1;pricing[price]+=1;out.append(row)
    return {"schema":"kx.direct-egg-price-audit/1","ok":True,"read_only":True,
            "note":"候选仅代表价格、显式工坊桥、原物种和头像头部互证；不是已上架、可孵或可出战。没有显式桥不通过名称或ID尾数猜测。零价不解释成免费。",
            "totals":{"listings":len(listings),"unkeyed_listing_rows":malformed,"unkeyed_bridge_rows":unkeyed_bridge,
                      "explicit_links":counts["explicit"],"without_explicit_link":counts["none"],"invalid_links":counts["ambiguous"],
                      "price_evidence":dict(pricing),"source_candidates":sum(r["source_candidate"] for r in out)},"rows":out}
def audit(root):
    if load(root,"version.dat",256).decode("ascii").strip()!="5670":raise ValueError("该核对器只支持已确认的5670源格式")
    files=(("ini/BuyEggType.ini",1<<20),("ini/SynPetEgg.ini",1<<20),("ini/sdb_tsv/ItemType.tsv",24<<20),("ini/EudemonType.ini",8<<20),("ani/EudemonFace.ani",4<<20))
    def portrait(rel):
        try:b=load(root,rel,2<<20)
        except (ValueError,OSError):return False
        return len(b)>128 and b[:4]==b"DDS " and struct.unpack_from("<I",b,4)[0]==124 and all(0<n<=2048 for n in struct.unpack_from("<II",b,12))
    return catalog(*(decode(load(root,path,cap)) for path,cap in files),portrait)
def main():
    a=argparse.ArgumentParser(); a.add_argument("--asset-root",required=True);a.add_argument("--summary",action="store_true");args=a.parse_args()
    try:
        out=audit(args.asset_root)
        if args.summary:out.pop("rows")
        print(json.dumps(out,ensure_ascii=False));return 0
    except (OSError,ValueError,UnicodeError,csv.Error) as e:
        print(json.dumps({"ok":False,"error":str(e)},ensure_ascii=False));return 2
if __name__=="__main__":sys.exit(main())
