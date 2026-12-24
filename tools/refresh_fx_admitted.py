"""Refresh the exact admitted-rank selection from the actual current Godot code.
Writes ID/grade, policy scope, passive bit, original recipe and independent name-field hashes.
Requires a source checkout with the read-only native_school_visual_coverage test.
"""
import argparse, csv, json, os, re, subprocess, tempfile
from pathlib import Path
from plain_config import choose
from audit_school_visual import route
from fx_group_cache import canonical,atomic_json
from native_name_effect_audit import name_hash

def checked_snapshot(source,report,commit):
    lines=[x[len("ADMITTED_SCHOOL_VISUAL "):] for x in report.splitlines() if x.startswith("ADMITTED_SCHOOL_VISUAL ")]
    if len(lines)!=1:raise ValueError("expected exactly one successful native_school_visual_coverage receipt")
    result=json.loads(lines[0]);roots=result.get("rows")
    if not isinstance(roots,list) or result.get("roots")!=len(roots) or not 1<=len(roots)<=1000:raise ValueError("invalid actual admission receipt")
    magic=choose(source,"ini/sdb_tsv/MagicType.tsv")
    if magic is None:raise ValueError("actual previously prepared MagicType.tsv is missing")
    raw={}
    with magic.open(encoding="utf-8-sig",newline="") as f:
        for r in csv.DictReader(f,delimiter="\t"):
            k=r["idType"]+":"+r["uLevel"]
            if k in raw:raise ValueError("ambiguous original MagicType "+k)
            raw[k]=(route(r),name_hash(r["strNameEffect"]) if isinstance(r.get("strNameEffect"),str) else None)
    rows={};seen=set()
    for q in roots:
        id_=q.get("id");grades=q.get("ranks");proofs=q.get("route_proofs")
        if not isinstance(id_,str) or not re.fullmatch("[0-9]{1,10}",id_) or id_ in seen or not isinstance(q.get("passive"),bool) or type(q.get("school"))!=int or not 1<=q["school"]<=6:
            raise ValueError("invalid/duplicate admitted root")
        seen.add(id_)
        if not isinstance(grades,list) or not 1<=len(grades)<=12 or grades!=list(range(1,len(grades)+1)):raise ValueError("non-contiguous admitted ranks "+id_)
        if id_=="300078" and (q["school"]!=3 or len(grades)!=9):raise ValueError("independent Shura training inconsistent")
        if not isinstance(proofs,list):raise ValueError("invalid route proofs")
        by_grade={}
        for proof in proofs:
            g=proof.get("rank")
            if g in by_grade or g not in grades:raise ValueError("invalid/duplicate proof "+id_)
            by_grade[g]=proof.get("route")
        for g in grades:
            key=id_+":"+str(g)
            if key not in raw or (g in by_grade and by_grade[g]!=raw[key][0]):raise ValueError("original exact route proof mismatch "+key)
            rows[key]={"scope":"independent_training" if id_=="300078" else "ordinary_school","passive":q["passive"],"source_route_sha256":canonical(raw[key][0])}
            if raw[key][1] is not None:rows[key]["source_name_effect_sha256"]=raw[key][1]
    version=source/"version.dat"
    v=version.read_bytes().decode("ascii",errors="strict").strip("\0\r\n \t") if version.is_file() and version.stat().st_size<=64 else "unverified"
    return {"schema":"kx.fx-admitted-selection/1","source_version":v,"verified_commit":commit,"rows":dict(sorted(rows.items()))}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot",required=True,type=Path)
    p.add_argument("--root",required=True,type=Path,help="Already extracted original resource directory")
    p.add_argument("--project",type=Path,default=Path(__file__).resolve().parents[1])
    p.add_argument("--output",type=Path,default=Path(__file__).with_name("fx_admitted_rows.json"))
    a=p.parse_args()
    try:
        root=a.root.resolve(strict=True);project=a.project.resolve(strict=True);out=a.output.resolve()
        if root==out or root in out.parents:raise ValueError("output must not be in original source root")
        if not (project/"tests/native_school_visual_coverage.gd").is_file():raise ValueError("source checkout is missing the read-only runtime admission test")
        commit=subprocess.check_output(["git","-C",str(project),"rev-parse","HEAD"],encoding="utf-8",timeout=10).strip()
        if not re.fullmatch("[0-9a-f]{40}",commit):raise ValueError("cannot identify tested source commit")
        with tempfile.TemporaryDirectory(prefix="kx-fx-refresh-") as d:
            env=dict(os.environ,HOME=d,XDG_DATA_HOME=d+"/data",XDG_CONFIG_HOME=d+"/config",XDG_CACHE_HOME=d+"/cache",APPDATA=d+"/data",LOCALAPPDATA=d+"/data")
            proc=subprocess.run([str(a.godot.resolve(strict=True)),"--headless","--log-file",d+"/audit.log","--path",str(project),"--script","res://tests/native_school_visual_coverage.gd","--","--asset-root="+str(root)],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,encoding="utf-8",errors="strict",timeout=240,env=env,check=False)
            if proc.returncode:raise ValueError("live Godot admission did not pass: "+proc.stdout[-400:])
            selection=checked_snapshot(root,proc.stdout,commit)
        out.parent.mkdir(parents=True,exist_ok=True);atomic_json(out,selection)
        from collections import Counter
        counts=Counter(v["scope"] for v in selection["rows"].values())
        print(json.dumps({"verified_commit":commit,"roots":len({x.partition(":")[0] for x in selection["rows"]}),"ranks":len(selection["rows"]),"active":sum(not v["passive"] for v in selection["rows"].values()),"scopes":dict(counts),"source_version":selection["source_version"]},ensure_ascii=False))
        return 0
    except (subprocess.SubprocessError,OSError,ValueError,KeyError,TypeError) as e:
        p.error(str(e))
if __name__=="__main__":raise SystemExit(main())
