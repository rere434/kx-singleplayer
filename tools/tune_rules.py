#!/usr/bin/env python3
"""List live project defaults and export one non-destructive, editable override. No network."""
import argparse, json, math, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "rules"

def load(p):
    def object_(pairs):
        obj={}
        for k,v in pairs:
            if k in obj: raise ValueError(f"重复键: {k}")
            obj[k]=v
        return obj
    if not p.is_file() or p.stat().st_size>256*1024: raise ValueError(f"缺失或过大: {p.name}")
    return json.loads(p.read_text(encoding="utf-8-sig"),object_pairs_hook=object_,parse_constant=lambda s:(_ for _ in ()).throw(ValueError(s)))

def get(d,k):
    for a in k.split("."):d=d[a]
    return d

def put(d,k,v):
    p=k.split(".")
    for a in p[:-1]:d=d.setdefault(a,{})
    d[p[-1]]=v

def groups():
    all_=load(ROOT/"tuning_sections.json")["groups"]
    for key,g in all_.items():
        base=load(ROOT/g["base"]) if "base" in g else {}
        if "schema" in g:
            specs=load(ROOT/g["schema"])
            g["fields"]={}
            for k,m in specs.items():
                v=base[k]
                t="enum" if "choices" in m else {bool:"bool",int:"int",float:"float"}.get(type(v))
                if not t:raise ValueError(f"{key}.{k} 类型未支持")
                g["fields"][k]={**m,"type":t,"default":v}
        for k,m in g["fields"].items():
            if "default" not in m:m["default"]=get(base,k)
            m.setdefault("source","单机设计；不作为原始客户端事实")
    return all_

def val(m,v):
    t=m["type"]
    if t=="bool":ok=type(v) is bool
    elif t=="int_pair":ok=type(v) is list and len(v)==2 and all(type(x) is int and m["min"]<=x<=m["max"] for x in v)
    elif t=="int_list":ok=type(v) is list and len(v)==m["length"] and all(type(x) is int and m["min"]<=x<=m["max"] for x in v)
    elif t=="species_ids":
        ok=type(v) is list and len(v)<=128 and all(type(x) is str and 0<len(x)<=8 and x.isascii() and x.isdecimal() and x==str(int(x)) for x in v) and len(v)==len(set(v))
    elif t=="enum":ok=type(v) is str and v in m["choices"]
    else:ok=(type(v) is int if t=="int" else type(v) in (int,float)) and math.isfinite(v) and m["min"]<=v<=m["max"]
    if not ok:raise ValueError("数值或类型无效："+str(m["label"]))
    return v

def make(group,changes):
    f=group["fields"];d={};already=set()
    for s in changes:
        k,sep,raw=s.partition("=")
        if not sep or k not in f or k in already:raise ValueError("未知或重复的键："+k)
        already.add(k);v=raw if f[k]["type"]=="enum" else json.loads(raw)
        put(d,k,val(f[k],v))
    for prefix in group.get("complete_nested",[]):
        if prefix in d:
            for k,m in f.items():
                if k.startswith(prefix+".") and k not in already:put(d,k,m["default"])
    if "hp_wave_min" in f:
        if d.get("hp_wave_min",f["hp_wave_min"]["default"])>d.get("hp_wave_max",f["hp_wave_max"]["default"]):raise ValueError("剑气伤害下限不能大于上限")
    for constraint in group.get("sum_bounds",[]):
        # Unset fields use their actual base file defaults, as in the runtime overlay.
        total=sum(get(d,k) if k in already else f[k]["default"] for k in constraint["keys"])
        if not constraint["min"]<=total<=constraint["max"]:
            raise ValueError(f'{constraint["label"]}须为{constraint["min"]}–{constraint["max"]}，当前{total}')
    for constraint in group.get("scaled_bounds",[]):
        value=sum((get(d,k) if k in already else f[k]["default"])*coeff for k,coeff in constraint["terms"])
        if not constraint["min"]<=value<=constraint["max"]:raise ValueError(constraint["label"])
    for constraint in group.get("ordered_bounds",[]):
        lo,hi=constraint["lower"],constraint["upper"]
        if (get(d,lo) if lo in already else f[lo]["default"]) > (get(d,hi) if hi in already else f[hi]["default"]):
            raise ValueError(constraint["label"])
    if not already:raise ValueError("至少一个 --set")
    return d

def main(argv=None):
    ap=argparse.ArgumentParser(description="列出规则及来源，或导出独立覆盖表。绝不改存档/原素材。")
    ap.add_argument("action",choices=["list","preview","export"]);ap.add_argument("--section");ap.add_argument("--set",dest="changes",action="append",default=[]);ap.add_argument("--out-dir",type=Path)
    a=ap.parse_args(argv);g=groups()
    if a.section and a.section not in g:raise ValueError("未知分组："+a.section)
    if a.action=="list":
        if a.changes or a.out_dir:raise ValueError("list 不能带写入选项")
        return {"schema":"kx.tuning-list/1","sections":{k:{"file":v["file"],"fields":v["fields"],**({"sum_bounds":v["sum_bounds"]} if v.get("sum_bounds") else {}),**({"ordered_bounds":v["ordered_bounds"]} if v.get("ordered_bounds") else {}),**({"scaled_bounds":v["scaled_bounds"]} if v.get("scaled_bounds") else {})} for k,v in g.items() if not a.section or k==a.section}}
    if not a.section:raise ValueError("指定 --section")
    group=g[a.section];overlay=make(group,a.changes)
    if a.action=="preview" and a.out_dir:raise ValueError("preview 不写文件")
    if a.action=="export":
        if a.out_dir is None or not a.out_dir.is_dir():raise ValueError("请指定已有输出目录；推荐一个空目录")
        if a.out_dir.is_symlink():raise ValueError("不写入符号链接目录")
        p=a.out_dir/group["file"]
        # Exclusive create, never overwrite or merge someone else's existing overrides.
        with p.open("x",encoding="utf-8",newline="\n") as fp:json.dump(overlay,fp,ensure_ascii=False,indent=2);fp.write("\n")
    return {"action":a.action,"file":group["file"],"overlay":overlay}

if __name__=="__main__":
    try:
        payload=main();print(json.dumps(payload,ensure_ascii=False,indent=2))
    except (ValueError,KeyError,OSError,OverflowError) as e:
        print(json.dumps({"ok":False,"error":str(e)},ensure_ascii=False),file=sys.stderr);sys.exit(2)
