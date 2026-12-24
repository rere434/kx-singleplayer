"""Audit original world type-19 records versus a user's loose scene art and optional target-tree manifest.
Read-only; never runs client code, downloads files, edits source assets, or renders inferred bindings.
"""
import argparse, collections, csv, gzip, json, os, re, struct, sys
from pathlib import Path

KEY = re.compile(r"[a-z_][a-z0-9_]{0,63}\Z", re.ASCII)
SCENE = "c3/effect/scene/"
KINDS = {".c3", ".dds"}

def json_report(path):
    if path.stat().st_size > 32 << 20:
        raise ValueError("object report exceeds 32 MiB")
    raw = path.read_text(encoding="utf-8-sig")
    found = [s[12:] for s in raw.splitlines() if s.startswith("MAP_OBJECTS ")]
    report = json.loads(found[0] if len(found) == 1 else raw)
    if not isinstance(report, dict) or len(report) > 4096: raise ValueError("bad map report")
    keys = collections.Counter()
    for row in report.values():
        if not isinstance(row, dict) or row.get("ready") is not True: continue
        groups = row.get("type19_keys", {})
        if not isinstance(groups, dict): raise ValueError("bad effect keys")
        for k, n in groups.items():
            if not KEY.fullmatch(k) or type(n) != int or not 1 <= n <= 30000: raise ValueError("invalid key or count")
            keys[k] += n
    return keys

def folders(root):
    """Walk only the scene directory, do not follow symlinks or case-collisions, bound work."""
    out=[]; seen=0; stack=[root]; rejects=0
    while stack:
        d=stack.pop()
        children=collections.defaultdict(list)
        for child in d.iterdir():
            seen += 1
            if seen > 250000: raise ValueError("scene tree exceeds scan limit")
            children[child.name.casefold()].append(child)
        for names in children.values():
            if len(names)!=1 or names[0].is_symlink(): rejects+=1;continue
            p=names[0]
            if p.is_dir():stack.append(p)
            elif p.is_file() and p.suffix.casefold() in KINDS:out.append(p)
    return out,rejects

def child(d,name):
    found=[p for p in d.iterdir() if p.name.casefold()==name] if d.is_dir() else []
    if not found:return None
    if len(found)!=1 or found[0].is_symlink():raise ValueError("ambiguous/linked source component: "+name)
    return found[0]

def mrows(path,keys):
    out=collections.defaultdict(set);count=0
    if path is None:return out
    if path.is_symlink() or path.stat().st_size>32<<20:raise ValueError("invalid source manifest")
    with gzip.open(path,"rt",encoding="utf-8-sig",newline="") as f:
        def lines():
            nonlocal count
            while True:
                s=f.readline(8193)
                if not s:return
                count+=len(s)
                if len(s)>8192 or count>100<<20:raise ValueError("manifest exceeds scan limits")
                yield s
        for row in csv.DictReader(lines(),delimiter="\t"):
            rel=row["path"].replace("\\","/").casefold();parts=rel.split("/")
            if len(parts)<5 or not rel.startswith(SCENE) or any(x in ("",".","..") or ":" in x for x in parts):continue
            if parts[-2] in keys and Path(parts[-1]).suffix in KINDS:
                out[parts[-2]].add(rel)
    return out

def inspect(root,keys):
    root=root.absolute()
    if not root.is_dir() or any(p.is_symlink() for p in (root,*root.parents)):raise ValueError("invalid/linked source root")
    d=root
    for component in ("c3","effect","scene"):
        d=child(d,component) if d else None
    files,reject=folders(d) if d else ([],0)
    mdir=child(root,"_manifest"); md=child(mdir,'manifest_full.tsv.gz') if mdir else None
    target=mrows(md,keys)
    here=collections.defaultdict(set)
    for p in files:
        if p.parent.name.casefold() in keys:here[p.parent.name.casefold()].add(p.relative_to(root).as_posix().casefold())
    rows=[]
    for k in sorted(keys):
        actual=here[k];wanted=target[k];dirs=sorted({s.rsplit("/",1)[0] for s in wanted|actual})
        models=sum(s.endswith(".c3") for s in actual);dds=sum(s.endswith(".dds") for s in actual)
        status=("ambiguous_scene_groups" if len(dirs)>1 else "local_group_candidate" if models and dds else "incomplete_local_group" if actual else "listed_files_absent" if wanted else "no_known_group")
        rows.append({"effect":k,"placements":keys[k],"state":status,"directories":dirs,"manifest_count":len(wanted),"local_models":models,"local_textures":dds,"missing_listed":sorted(wanted-actual),"additional_local_files":sorted(actual-wanted),"runtime_binding":"unproven"})
    return {"schema":1,"placements":sum(keys.values()),"unique_keys":len(keys),"manifest_present":md is not None,"ambiguous_or_linked_entries_skipped":reject,"matching_manifest_files":sum(map(len,target.values())),"matching_local_files":sum(map(len,here.values())),"rows":rows,"note":"DMAP keys are source evidence. Matching scene folder names and numbered C3/DDS files are candidates, not an exact key-to-effect or C3-to-material binding. Nothing is rendered by this audit."}
def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument("--source",type=Path,required=True);ap.add_argument("--object-report",type=Path,required=True);a=ap.parse_args()
    try:r=inspect(a.source,json_report(a.object_report))
    except (ValueError,OSError,EOFError,KeyError,UnicodeError) as e:print(json.dumps({"error":str(e)},ensure_ascii=False),file=sys.stderr);return 2
    print(json.dumps(r,ensure_ascii=False));return 0
if __name__=="__main__":sys.exit(main())
