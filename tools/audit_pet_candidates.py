#!/usr/bin/env python3
"""Read-only candidate comparison between the official codex and 5670 type rows.

This is deliberately NOT an importer/bridge generator. Identical names, looks,
ranges or ID suffixes never appoint an authoritative birth-data binding.
"""
from __future__ import annotations
import argparse
import collections
import hashlib
import json
import re
import sys
from pathlib import Path
from compare_resource_tree import local
from check_battle_slots import load

STATS = {"hp":2,"mp":5,"attack":8,"defense":11,"agility":17,"luck":14}
LOCAL_ID = re.compile(r"[1-9][0-9]{0,11}\Z")
MAX_CATALOG = 24 << 20
MAX_TYPES = 8 << 20

def catalog(path):
    p=local(path,False)
    if p.stat().st_size > MAX_CATALOG:raise ValueError("宝典索引过大。")
    with p.open("rb") as f:b=f.read(MAX_CATALOG+1)
    if len(b)>MAX_CATALOG or len(b)!=p.stat().st_size:raise ValueError("宝典索引读取不完整。")
    def unique_pairs(pairs):
        out={}
        for k,v in pairs:
            if k in out:raise ValueError("宝典索引存在重复字段。")
            out[k]=v
        return out
    def bad_constant(_):
        raise ValueError("宝典索引不接受非有限数值。")
    c=json.loads(b.decode("utf-8-sig"),object_pairs_hook=unique_pairs,parse_constant=bad_constant)
    if not isinstance(c,dict) or c.get("schema")!="kx.codex/1" or not isinstance(c.get("pets"),list) or type(c.get("pet_count")) is not int or c["pet_count"]!=len(c["pets"]) or not 0<c["pet_count"]<=10000:raise ValueError("需要通过原本机宝典导入器生成的有效catalog.json。")
    seen=set();rows=[]
    for pet in c["pets"]:
        if not isinstance(pet,dict) or type(pid:=pet.get("pid")) is not int or pid<=0 or pid>100000 or pid in seen:raise ValueError("宝典PID无效或重复。")
        seen.add(pid)
        name=pet.get("name")
        if not isinstance(name,str) or not name or len(name)>256 or any(ord(ch)<32 for ch in name):raise ValueError("宝典名称无效。")
        attrs=pet.get("initial")
        if not isinstance(attrs,dict):raise ValueError("宝典初始区间字段无效。")
        pairs={}
        for k in STATS:
            f=attrs.get(k,{})
            if not isinstance(f,dict):raise ValueError("宝典初始区间字段无效。")
            v=[f.get("min"),f.get("max")]
            if any(x is not None and (type(x) is not int or not 0<=x<=100000) for x in v) or (None not in v and v[0]>v[1]):raise ValueError("宝典初始区间非整数或越界。")
            pairs[k]=v
        rows.append({"pid":pid,"name":name,"bounds":pairs})
    return rows,hashlib.sha256(b).hexdigest()

def type_rows(raw, encoding="gb18030"):
    rows={};dup=set();seen_ids=set();invalid=0;whitespace=0
    # Keep CR exactly as in the runtime birth-row SHA; split only on LF.
    for i,b in enumerate(raw.split(b"\n"),1):
        if i>100000 or len(b)>65536:raise ValueError("物种表行数或单行长度超限。")
        if not b.strip():continue
        vals=b.decode(encoding).rstrip("\r\n").split("\t")
        if len(vals)<81 or not LOCAL_ID.fullmatch(vals[0]):invalid+=1;continue
        ident=vals[0]
        if ident in seen_ids:
            rows.pop(ident,None);dup.add(ident);continue
        seen_ids.add(ident)
        bounds={};trimmed=False
        try:
            for k,j in STATS.items():
                low,high=vals[j].strip(" "),vals[j+1].strip(" ")
                trimmed|=(low!=vals[j] or high!=vals[j+1])
                if not low.isascii() or not high.isascii() or not low.isdecimal() or not high.isdecimal():raise ValueError
                lo,hi=int(low),int(high)
                if not 0<=lo<=hi<=100000:raise ValueError
                bounds[k]=[lo,hi]
        except ValueError:invalid+=1;continue
        name=vals[1]
        if not name or len(name)>256 or any(ord(ch)<32 for ch in name):invalid+=1;continue
        looks=[vals[79],vals[80]]
        look=looks[0] if looks[0]==looks[1] and looks[0].isascii() and looks[0].isdecimal() and 1<=len(looks[0])<=4 else None
        whitespace+=int(trimmed)
        rows[ident]={"type_id":ident,"name":name,"look":look,"bounds":bounds,"all_zero":all(v==[0,0] for v in bounds.values()),"row_sha256":hashlib.sha256(b).hexdigest()}
    byname=collections.defaultdict(list)
    for row in rows.values():byname[row["name"]].append(row)
    return byname,{"eligible_rows":len(rows),"duplicate_type_ids":len(dup),"invalid_rows":invalid,"numeric_whitespace_rows":whitespace}

def audit(pets,byname):
    summary=collections.Counter();details=[]
    for pet in pets:
        o=pet["bounds"]
        known=sum(x is not None for v in o.values() for x in v)
        candidates=[]
        for row in byname.get(pet["name"],[]):
            c=dict(row)
            differences={k:{"official":list(o[k]),"client":list(row["bounds"][k])} for k in STATS if any(x is not None and x!=y for x,y in zip(o[k],row["bounds"][k]))}
            c["differing_known_bounds"]=differences
            c["exact_six_ranges"]=known==12 and not differences
            candidates.append(c)
        exact=sum(c["exact_six_ranges"] for c in candidates)
        if candidates:
            summary["same_name"]+=1
            if len(candidates)==1:summary["single_same_name"]+=1
        if not candidates:state="no_same_name"
        elif known<12:state="official_incomplete"
        elif exact==1:state="one_exact_candidate"
        elif exact>1:state="ambiguous_exact_candidates"
        else:state="different_or_placeholder"
        summary[state]+=1
        details.append({"pid":pet["pid"],"name":pet["name"],"official_bounds":o,"state":state,"candidates":candidates,"identity_proven":False})
    return dict(summary),details

def run(root,index,detail=False):
    root=local(root,True)
    version=load(root,"version.dat",256).decode("ascii").strip()
    if version!="5670":raise ValueError("当前工具仅支持已核字段语义的5670物种表。")
    raw=load(root,"ini/EudemonType.ini",MAX_TYPES)
    # Strict source decoding: preserve the exact original row bytes for the digest.
    try: raw.decode("utf-8-sig")
    except UnicodeDecodeError: rows,local_counts=type_rows(raw)
    else: rows,local_counts=type_rows(raw,"utf-8-sig")
    pets,codex_hash=catalog(index)
    summary,records=audit(pets,rows)
    result={"schema":"kx.pet-candidate-audit/1","version":version,"codex_count":len(pets),"codex_sha256":codex_hash,"client_sha256":hashlib.sha256(raw).hexdigest(),"summary":summary,"client":local_counts,"proven_bridges":0,"writes":False}
    if detail:result["candidates"]=records
    return result

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--asset-root",required=True,type=Path);p.add_argument("--catalog",required=True,type=Path);p.add_argument("--details",action="store_true")
    a=p.parse_args()
    try:print(json.dumps(run(a.asset_root,a.catalog,a.details),ensure_ascii=False));return 0
    except (ValueError,OSError,UnicodeError,KeyError) as e:print(json.dumps({"error":str(e)},ensure_ascii=False),file=sys.stderr);return 2
if __name__=="__main__":sys.exit(main())
