"""Strict original 3DEffectList.ini decode, with separate child-source preparation.

No arbitrary path, recursive fallback, texture-only animation, inferred phase
or sound. Parent definitions preserve ordered original relative delays.
"""
from __future__ import annotations
from pathlib import Path
import re,os
from plain_config import choose
from fx_group_cache import filehash,path_guard,linked

SCHEMA="kx.native-effect-lists/1"
LOGICAL="ini/3deffectlist.ini"
NAME=r"[A-Za-z0-9_-]{1,96}"
SECTION=re.compile(r"\[("+NAME+r")\]\Z")
COUNT=re.compile(r"Amount=([1-9][0-9]?)\Z",re.ASCII)
ENTRY=re.compile(r"("+NAME+r")[ \t]+(0|[1-9][0-9]{0,4})\Z",re.ASCII)
MAX_TABLE=131072
MAX_SECTIONS=256
MAX_DIRECT=64
MAX_DEPTH=8
MAX_LEAVES=512
MAX_DELAY=60000

def parse(text:str)->dict:
    if not text.isascii() or len(text)>MAX_TABLE:raise ValueError("invalid compound definition text")
    out={};name=None;want=0;nodes=None
    def finish():
        if nodes is not None and (want!=len(nodes) or len({x["group"] for x in nodes})!=len(nodes)):raise ValueError("wrong count or duplicate compound child: "+name)
    for raw in text.splitlines():
        if len(raw)>1024:raise ValueError("oversized compound source line")
        row=raw.strip()
        if not row or row.startswith(("#",";")):continue
        h=SECTION.fullmatch(row)
        if h:
            finish();name=h[1].lower();want=0
            if name in out or len(out)>=MAX_SECTIONS:raise ValueError("duplicate/oversized composite source")
            nodes=[];out[name]=nodes;continue
        if nodes is None:raise ValueError("compound data before header")
        if not want:
            n=COUNT.fullmatch(row)
            if not n or int(n[1])>MAX_DIRECT:raise ValueError("invalid original Amount")
            want=int(n[1]);continue
        n=ENTRY.fullmatch(row)
        if not n or len(nodes)>=want or int(n[2])>MAX_DELAY:raise ValueError("invalid original compound item")
        nodes.append({"group":n[1].lower(),"delay_ms":int(n[2])})
    finish()
    if not out:raise ValueError("empty compound definition")
    # Every source parent must be well-defined, even if current selection
    # never draws it. Recursion is bounded and repeated leaves are rejected.
    for name in out:expand(out,name)
    return out

def expand(defs:dict,name:str)->list:
    rows=[];seen=set()
    def visit(key,delay,chain):
        if delay>MAX_DELAY or len(chain)>MAX_DEPTH:raise ValueError("compound source exceeds timing/depth budget")
        if key in chain:raise ValueError("recursive composite source: "+key)
        if key in defs:
            for item in defs[key]:
                visit(item["group"],delay+item["delay_ms"],chain+[key])
        else:
            if key in seen or len(rows)>=MAX_LEAVES:raise ValueError("repeated/excessive compound leaf: "+key)
            seen.add(key);rows.append({"group":key,"delay_ms":delay})
    if name not in defs:return []
    visit(name,0,[])
    return rows

def load(root:Path)->dict:
    path=choose(root,LOGICAL)
    if path is None:return {"schema":SCHEMA,"logical_path":LOGICAL,"status":"source_missing","definitions":{}}
    meta={"schema":SCHEMA,"logical_path":LOGICAL,"actual_path":path.relative_to(root).as_posix(),"sha256":filehash(path,MAX_TABLE),"definitions":{}}
    try:
        definitions=parse(path.read_text(encoding="utf-8-sig"))
    except (UnicodeError,ValueError) as exc:
        meta.update(status="invalid_original_definition",error=str(exc));return meta
    if filehash(path,MAX_TABLE)!=meta["sha256"]:raise ValueError("compound source changed during read")
    meta.update(status="read",definitions=definitions)
    return meta

def prepare(meta,requested,dirs,only_full=False):
    """Keep all 19 real definitions visible, expand only selected parents
    (all parents for ordinary full-table preparation). Parent-versus-direct
    C3 collisions never choose a winner. No source geometry is fabricated."""
    defs=meta.get("definitions",{});wanted=set(requested)
    blocked=set(k for k in defs if dirs.get(k))
    selected=set(defs) if only_full else wanted & defs.keys()
    plans={}
    for key in sorted(selected):
        leaves=expand(defs,key)
        involved=set()
        def parents(k):
            if k not in defs or k in involved:return
            involved.add(k)
            for x in defs[k]:parents(x["group"])
        parents(key)
        conflicts=sorted(involved & blocked)
        if conflicts:plans[key]={"status":"ambiguous_direct_and_composite_source","conflicting_groups":conflicts,"leaves":leaves};continue
        plans[key]={"status":"source_composite_definition","leaves":leaves}
        wanted.update(x["group"] for x in leaves)
    # A definition is not a renderable independent C3 directory.
    wanted.difference_update(defs)
    return plans,wanted

def texture_only_dirs(sources,leaf_keys,dirs):
    """Classify actual DDS-only child directories, not as dynamic source."""
    candidates=set(leaf_keys)-dirs.keys();out={}
    if not candidates:return out
    for si,source in enumerate(sources):
        for base,_,files in os.walk(source,followlinks=False):
            p=Path(base);key=p.name.lower()
            if key not in candidates:continue
            path_guard(p)
            real=[x for x in files if Path(x).suffix.lower()==".dds"]
            if not real:continue
            if any(linked(p/x) for x in real):raise ValueError("linked composite child DDS")
            out.setdefault(key,[]).append([si,p.relative_to(source).as_posix(),len(real)])
    return out

def finalize(meta,plans,groups,verified,sources,strict,staging):
    """Record exact child proof separately from ordinary atlas metadata.
    Only direct real root source children with exact material policy are
    eligible to play after runtime source/atlas hash checks. Extra-FX can be
    audited/previewed locally, but runtime knows only the selected root."""
    child_proof={}
    keys=sorted({x["group"] for p in plans.values() if p["status"]=="source_composite_definition" for x in p["leaves"]})
    for key in keys:
        g=groups.get(key,{})
        r={"status":g.get("status","source_group_missing"),"source_bound":False}
        proof=verified.get(key)
        if not proof or not g.get("src"):
            child_proof[key]=r;continue
        si,folder,files=proof
        r.update(source_scope="root" if si==0 else "extra_fx",source_group_path=folder.relative_to(sources[si]).as_posix(),source_files=files)
        # Matching source texture layers and at least one actual C3 are
        # required. Exact partial layers are allowed; unbound/inferred art
        # does not become a replacement geometry or an invented child.
        if si==0 and strict and not g.get("extra",{}).get("inferMaterialLayers") and any(x[0].lower().endswith(".c3") for x in files):
            r["atlas_sha256"]=filehash(staging/g["src"])
            r["source_bound"]=True
        child_proof[key]=r
    return {**meta,"plans":plans,"children":child_proof,"runtime_contract":"explicit_magic_phase_only"}
