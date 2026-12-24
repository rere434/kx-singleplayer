"""Audit explicit optional local skill-policy admissions, without changing the
user's settings or the default FX admission manifest.

Each selected policy runs the same real read-only Godot coverage script in a
fresh, isolated HOME. Only the fixed reviewed override files below may be
written there, never an arbitrary user configuration. The default baseline
must be a freshly verified matching-commit strict selection; optional rows
are diff evidence, not a replacement selection.
"""
import argparse,csv,hashlib,json,os,re,subprocess,tempfile
from collections import Counter
from pathlib import Path
from audit_school_visual import route
from fx_group_cache import canonical,atomic_json,path_guard
from native_name_effect_audit import name_hash
from plain_config import choose
from refresh_fx_admitted import checked_snapshot

PASSIVE_TAIL={f"500011:{n}":True for n in range(10,13)}
RAINBOW={f"500056:{n}":False for n in range(1,13)}
DEMON={f"600004:{n}":False for n in range(1,13)}
DEMON_MODES=("actual_5670","current_explain","historical_guide")
LINGXIAO={f"100023:{n}":False for n in range(1,13)}
DEW={f"200083:{n}":False for n in range(6,13)}
HIDDEN_DEFEND={"400050:1":True} # explicit local passive; raw stale action fields never activate
POLICIES={
    "wangyue-client-star":({"wangyue_passive_ranks.local.json":{"target_mode":"client_star"}},PASSIVE_TAIL),
    "wangyue-historical-base3":({"wangyue_passive_ranks.local.json":{"target_mode":"historical_base3"}},PASSIVE_TAIL),
    "rainbow-official-direct":({"immortal_damage.local.json":{"rainbow_mode":"official_direct"}},RAINBOW),
    "rainbow-with-client-star":({"immortal_damage.local.json":{"rainbow_mode":"official_direct"},"wangyue_passive_ranks.local.json":{"target_mode":"client_star"}},PASSIVE_TAIL|RAINBOW),
    "rainbow-with-historical-base3":({"immortal_damage.local.json":{"rainbow_mode":"official_direct"},"wangyue_passive_ranks.local.json":{"target_mode":"historical_base3"}},PASSIVE_TAIL|RAINBOW),
}
# Three explicit Tianmo modes share exact native source rows, but not
# actual deity eligibility or effect duration. The joint probe can verify
# the older two independent optional families without redundant reruns.
POLICIES.update({
    "demon-"+mode.replace("_","-"):({"immortal_demon.local.json":{"source_mode":mode}},DEMON)
    for mode in DEMON_MODES
})
POLICIES["demon-actual-with-rainbow-client-star"]=(
    {"immortal_demon.local.json":{"source_mode":"actual_5670"},
     "immortal_damage.local.json":{"rainbow_mode":"official_direct"},
     "wangyue_passive_ranks.local.json":{"target_mode":"client_star"}},
    DEMON|RAINBOW|PASSIVE_TAIL)
# The three source-agree immortal arrays are ordinary strict-baseline
# admission. Only the original conflicting Lingxiao qualification is
# explicitly optional; identical original route IDs do not conflate gates.
POLICIES.update({
    "lingxiao-"+mode.replace("_","-"):({"immortal_arrays.local.json":{"lingxiao_mode":mode}},LINGXIAO)
    for mode in ("actual_5670","historical_guide")
})
POLICIES["lingxiao-actual-with-demon-rainbow-client-star"]=(
    {**POLICIES["demon-actual-with-rainbow-client-star"][0],
     "immortal_arrays.local.json":{"lingxiao_mode":"actual_5670"}},
    DEMON|RAINBOW|PASSIVE_TAIL|LINGXIAO)
# Original sixth-grade Dew cost and upper late-rank heal caps conflict.
# Explicit client_table is the reviewed current-source choice for the
# joint highest-coverage probe. Keep historical separately selectable.
POLICIES.update({
    "dew-"+mode.replace("_","-"):({"school_healing_ranks.local.json":{"dew_conflict_mode":mode}},DEW)
    for mode in ("client_table","historical_guide")
})
POLICIES["reviewed-client-modes-with-dew"]=(
    {**POLICIES["lingxiao-actual-with-demon-rainbow-client-star"][0],
     "school_healing_ranks.local.json":{"dew_conflict_mode":"client_table"}},
    DEMON|RAINBOW|PASSIVE_TAIL|LINGXIAO|DEW)
# The hidden original row has an unquantified description. Its local
# authored basic-defense-only policy stays off by default. One optional
# passive source row, not an original active or an assertion of native rules.
POLICIES["hidden-defend-local-basic"]=(
    {"local_hidden_defend.local.json":{"mode":"local_basic_defend"}},HIDDEN_DEFEND)
POLICIES["reviewed-client-modes-with-dew-and-hidden-defend"]=(
    {**POLICIES["reviewed-client-modes-with-dew"][0],
     "local_hidden_defend.local.json":{"mode":"local_basic_defend"}},
    DEMON|RAINBOW|PASSIVE_TAIL|LINGXIAO|DEW|HIDDEN_DEFEND)
SCHEMA="kx.fx-admitted-optional-policy-audit/2"

def counts(rows):
    return {"roots":len({k.partition(":")[0] for k in rows}),"ranks":len(rows),"active":sum(not v["passive"] for v in rows.values()),"passive":sum(v["passive"] for v in rows.values()),"scopes":dict(Counter(v["scope"] for v in rows.values()))}

def diff_rows(base,optional,expected):
    a,b=base["rows"],optional["rows"]
    added={k:b[k] for k in sorted(b.keys()-a.keys())}
    removed={k:a[k] for k in sorted(a.keys()-b.keys())}
    changed={k:{"before":a[k],"after":b[k]} for k in sorted(a.keys()&b.keys()) if a[k]!=b[k]}
    passed=(not removed and not changed and set(added)==set(expected) and all(added[k].get("passive")==v for k,v in expected.items()))
    return {"counts":counts(b),"added":added,"removed":removed,"changed":changed,"expected_additions":expected,"expected_difference_passed":passed}

def current_source(root):
    p=choose(root,"ini/sdb_tsv/MagicType.tsv")
    if p is None:raise ValueError("actual original MagicType.tsv is missing")
    rows={}
    with p.open(encoding="utf-8-sig",newline="") as f:
        for r in csv.DictReader(f,delimiter="\t"):
            key=r["idType"]+":"+r["uLevel"]
            if key in rows:raise ValueError("ambiguous original route "+key)
            rows[key]=r
    return rows

def validate_default(base,commit,raw):
    if base.get("schema")!="kx.fx-admitted-selection/1" or base.get("verified_commit")!=commit or not isinstance(base.get("rows"),dict) or not base["rows"]:raise ValueError("default selection must be freshly verified by this exact source commit")
    for k,v in base["rows"].items():
        if not isinstance(v,dict) or not isinstance(v.get("passive"),bool) or v.get("scope") not in ("ordinary_school","independent_training") or k not in raw:raise ValueError("invalid baseline row "+k)
        source=raw[k]
        if canonical(route(source))!=v.get("source_route_sha256"):raise ValueError("baseline original route changed: "+k)
        if isinstance(source.get("strNameEffect"),str) and name_hash(source["strNameEffect"])!=v.get("source_name_effect_sha256"):raise ValueError("baseline original name source changed: "+k)
    if set(base["rows"])&(PASSIVE_TAIL.keys()|RAINBOW.keys()|DEMON.keys()|LINGXIAO.keys()|DEW.keys()|HIDDEN_DEFEND.keys()):raise ValueError("default selection contains currently strict-locked rows; recheck policy definitions and baseline, do not treat as default")

def original_evidence(raw,keys):
    out={}
    for k in sorted(keys):
        if k not in raw:continue
        v=raw[k];r=route(v)
        out[k]={"raw_mp":v.get("dwCostMp"),"raw_gp":v.get("dwCostGp"),"raw_actions":r["actions"],"raw_groups":r["groups"],"raw_sounds":r["sounds"],"raw_name_effect":v.get("strNameEffect")}
    return out

def output_guard(path,baseline,project,root):
    # Never overwrite any recognized default source, even under another
    # explicit path. Optional output must live outside original source.
    path_guard(path)
    p=path.resolve();b=baseline.resolve();d=(project/"tools/fx_admitted_rows.json").resolve()
    if p in (b,d) or p.name=="fx_admitted_rows.json" or p==root or root in p.parents:raise ValueError("optional audit path cannot replace default/source")
    if p.exists():
        if not p.is_file() or p.stat().st_size>16<<20:raise ValueError("unrecognized existing optional audit output")
        old=json.loads(p.read_text(encoding="utf-8"))
        if not isinstance(old,dict) or old.get("schema")!=SCHEMA or old.get("scope")!="audit-only-not-default":raise ValueError("refusing to overwrite an unrelated or baseline file")
    return p

def run_policy(godot,project,root,commit,override):
    if override not in [v[0] for v in POLICIES.values()]:raise ValueError("unreviewed local override")
    with tempfile.TemporaryDirectory(prefix="kx-fx-optional-audit-") as d:
        h=Path(d);user=h/"data"/"KXOfflineRPG";user.mkdir(parents=True)
        for name,body in override.items():
            # Known fixed filenames; no copied configuration, no arbitrary paths.
            assert re.fullmatch("[a-z_]+[.]local[.]json",name)
            atomic_json(user/name,body)
        env=dict(os.environ,HOME=d,XDG_DATA_HOME=d+"/data",XDG_CONFIG_HOME=d+"/config",XDG_CACHE_HOME=d+"/cache",APPDATA=d+"/data",LOCALAPPDATA=d+"/data")
        proc=subprocess.run([str(godot),"--headless","--log-file",d+"/audit.log","--path",str(project),"--script","res://tests/native_school_visual_coverage.gd","--","--asset-root="+str(root)],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,encoding="utf-8",errors="strict",timeout=240,env=env,check=False)
        if proc.returncode:raise ValueError("optional Godot admission failed: "+proc.stdout[-400:])
        return checked_snapshot(root,proc.stdout,commit)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot",required=True,type=Path)
    p.add_argument("--root",required=True,type=Path)
    p.add_argument("--project",type=Path,default=Path(__file__).resolve().parents[1])
    p.add_argument("--default-selection",required=True,type=Path,help="Private matching-commit strict result from refresh_fx_admitted.py")
    p.add_argument("--policy",required=True,nargs="+",choices=sorted(POLICIES))
    p.add_argument("--output",required=True,type=Path,help="Independent optional audit JSON, never the default selection")
    a=p.parse_args()
    try:
        if len(set(a.policy))!=len(a.policy):raise ValueError("duplicate policy")
        root=a.root.resolve(strict=True);project=a.project.resolve(strict=True);godot=a.godot.resolve(strict=True);baseline=a.default_selection.resolve(strict=True)
        output=output_guard(a.output,baseline,project,root)
        if not (project/"tests/native_school_visual_coverage.gd").is_file():raise ValueError("missing actual runtime admission test")
        commit=subprocess.check_output(["git","-C",str(project),"rev-parse","HEAD"],encoding="utf-8",timeout=10).strip()
        if not re.fullmatch("[a-f0-9]{40}",commit):raise ValueError("invalid actual source commit")
        if subprocess.check_output(["git","-C",str(project),"status","--porcelain","--untracked-files=no"],encoding="utf-8",timeout=20).strip():raise ValueError("tracked runtime checkout is dirty; audit a frozen source commit")
        path_guard(baseline)
        if baseline.stat().st_size>16<<20:raise ValueError("baseline selection too large")
        base_bytes=baseline.read_bytes();base=json.loads(base_bytes.decode("utf-8"))
        if not isinstance(base,dict):raise ValueError("invalid baseline selection")
        raw=current_source(root);validate_default(base,commit,raw)
        result={"schema":SCHEMA,"scope":"audit-only-not-default","verified_commit":commit,"source_version":base.get("source_version"),"default_strict":counts(base["rows"]),"default_selection_sha256":hashlib.sha256(base_bytes).hexdigest(),"requested_policies":a.policy,"complete":False,"pending_policies":list(a.policy),"all_expected_differences_passed":False,"policies":{}}
        output.parent.mkdir(parents=True,exist_ok=True)
        for name in a.policy:
            override,expected=POLICIES[name]
            try:
                opt=run_policy(godot,project,root,commit,override)
                if opt.get("source_version")!=base.get("source_version"):raise ValueError("source version differs from baseline")
            except (subprocess.SubprocessError,OSError,ValueError,KeyError,TypeError) as e:
                # Preserve completed, independently generated policy receipts
                # if a later runtime probe fails; never mark this audit done.
                result["failed_policy"]=name;result["failure"]=str(e)
                path_guard(output);atomic_json(output,result);raise
            d=diff_rows(base,opt,expected)
            d.update({"isolated_override":override,"original_added_rows":original_evidence(raw,d["added"].keys())})
            if "immortal_demon.local.json" in override:
                mode=override["immortal_demon.local.json"]["source_mode"]
                d["demon_policy_scope"]={"mode":mode,"expected_local_god_rank":11 if mode=="historical_guide" else 18,
                    "expected_local_duration_by_ordinary_grade":[4]*12 if mode=="actual_5670" else [2,2,2,3,3,3,4,4,4,5,5,5],
                    "note":"Admission coverage verifies exact source rows, not player qualification or duration mechanics; those are separately tested by gameplay receipts."}
            if "immortal_arrays.local.json" in override:
                mode=override["immortal_arrays.local.json"]["lingxiao_mode"]
                d["lingxiao_policy_scope"]={"mode":mode,"expected_local_god_rank":16 if mode=="actual_5670" else 19,
                    "original_guard_minimum_stars":12,"note":"Admission coverage proves exact original ordinary grades, not a particular player's guard, deity qualification or actual cast."}
            if "school_healing_ranks.local.json" in override:
                mode=override["school_healing_ranks.local.json"]["dew_conflict_mode"]
                d["dew_policy_scope"]={"mode":mode,"expected_ordinary_grade_VI_MP":253 if mode=="client_table" else 235,
                    "expected_ordinary_grade_X_XII_heal_cap":None if mode=="client_table" else 3000,
                    "note":"Source explanation lacks late-rank cap in client_table. Admission coverage verifies exact source rank rows, not the real chosen heal amount."}
            if "local_hidden_defend.local.json" in override:
                d["hidden_defend_policy_scope"]={"mode":"local_basic_defend","original_root":"400050","passive":True,
                    "note":"Only the explicitly authored local ordinary basic-attack guard multiplier policy. Native effect size is unknown; dormant original action groups are source evidence only, not a playable active or FX dependency. Actual fee and guard interaction are independently tested."}
            result["policies"][name]=d
            result["pending_policies"].remove(name)
            path_guard(output);atomic_json(output,result)
            print(json.dumps({"policy":name,"counts":d["counts"],"added":list(d["added"]),"removed":list(d["removed"]),"changed":list(d["changed"]),"expected_difference_passed":d["expected_difference_passed"]},ensure_ascii=False),flush=True)
        result["complete"]=not result["pending_policies"]
        result["all_expected_differences_passed"]=result["complete"] and all(x["expected_difference_passed"] for x in result["policies"].values())
        # An unexpected actual result is still auditable, but never silently
        # reported as an approved policy delta or made a default manifest.
        output.parent.mkdir(parents=True,exist_ok=True);path_guard(output);atomic_json(output,result)
        return 0 if result["all_expected_differences_passed"] else 1
    except (subprocess.SubprocessError,OSError,ValueError,KeyError,TypeError) as e:
        p.error(str(e))
if __name__=="__main__":raise SystemExit(main())
