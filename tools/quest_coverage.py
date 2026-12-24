#!/usr/bin/env python3
"""Read-only all-row audit of the user's loose KX task tables. No game execution.
Optional actual Godot map probe uses only the project's native-image reader.
Output contains source-derived private metadata; don't publish to a repository."""
import argparse, collections, csv, hashlib, json, os, re, subprocess, tempfile
from pathlib import Path
import plain_config
CAP=8*1024*1024
BOOKS=("ini/Questinfo.dat","ini/QuestInfo2.dat")
ROOT=Path(__file__).resolve().parents[1]
PAID={"3548":"耳环三段·本机有奖","3549":"耳环三段·本机有奖","3550":"耳环三段·本机有奖","3556":"结晶循环","3557":"鱼鳞循环","3560":"桃木梳循环","3600":"原双NPC传话（独立本机实玩）","3603":"原同NPC对话","3606":"洞窟巡查①","3607":"洞窟巡查②"}
REHEARSAL={"3553":"独立无奖传话","3600":"独立无奖传话"}
CONDITIONAL={"3551":"已实取瓶，跨图交付需源图","3552":"原衣交接需原沙漠与有效前序","3553":"续段交谈需原3552实际结清","3558":"两个独立真实目标20，需原洞外仙受领/交付","3559":"原鲶鱼精23849目标20，需原洞外仙受领/交付","3561":"原空桶→满桶，需原西栖潭目标格及洞外仙受领/交付","3601":"云头皂脚靴交接需原仙隐城及真实前序","3602":"杂志交接需原仙隐城及真实前序","3604":"原强盗续段需原沙漠及真实3603","3605":"原对话需原沙漠及真实3604"}
BEGINNER={"3752","3753","3754","3755","3756","3757","3758","3759","3760","3761","3762","3763","3764","3765","5531","3806","3807"}
class Loose:
    def __init__(self, root):
        self.root=Path(root).resolve(strict=True);self.cache={}
        if not self.root.is_dir():raise ValueError("源根不是目录")
    def locate(self, rel):
        parts=rel.replace("\\","/").split("/")
        if any(p in ("",".","..") or ":" in p for p in parts):return None
        if parts[0].casefold()=="ini":
            try:return plain_config.choose(self.root,"/".join(parts))
            except (ValueError,OSError):return None
        p=self.root
        for part in parts:
            if p not in self.cache:
                names=collections.defaultdict(list)
                try:
                    for n in p.iterdir():names[n.name.casefold()].append(n)
                except OSError:return None
                self.cache[p]=names
            matches=self.cache[p].get(part.casefold(),[])
            if len(matches)!=1 or plain_config.linkish(matches[0].lstat()):return None
            p=matches[0]
        return p if p.is_file() else None
    def read(self, rel, limit=CAP):
        p=self.locate(rel)
        if not p or not 0<p.stat().st_size<=limit:raise ValueError("缺唯一可读文件或超限 "+rel)
        with p.open("rb") as f:b=f.read(limit+1)
        if not b or len(b)>limit or b"\0" in b:raise ValueError("非明文或超限 "+rel)
        try:text=b.decode("utf-8-sig")
        except UnicodeDecodeError:text=b.decode("gb18030",errors="strict")
        return text,hashlib.sha256(b).hexdigest()
def sections(text, quest):
    out=[];row=None;pat=re.compile(r"^\["+(r"quest_id:" if quest else "")+r"(\d{1,9})\]$",re.I)
    for lineno,line in enumerate(text.splitlines(),1):
        s=line.strip()
        if not s or s.startswith((";","//")):continue
        if s.startswith("["):
            m=pat.fullmatch(s);row=None
            if m:
                row={"id":str(int(m[1])),"line":lineno,"fields":{},"duplicates":[],"unparsed_lines":[]};out.append(row)
                if len(out)>20000:raise ValueError("记录数超限")
            continue
        if row is None:continue
        if "=" not in s:
            row["unparsed_lines"].append(lineno);continue
        k,v=(x.strip() for x in s.split("=",1));k=k.casefold()
        if k in row["fields"]:row["duplicates"].append(k)
        else:row["fields"][k]=v
    return out
def unique(rows):
    by=collections.defaultdict(list)
    for r in rows:by[r["id"]].append(r)
    return {k:rs[0]["fields"] for k,rs in by.items() if len(rs)==1 and not rs[0]["duplicates"] and not rs[0]["unparsed_lines"]},by
def endpoint(raw):
    if not raw:return {"raw":raw,"valid":False}
    m=re.fullmatch(r"\[([^\[\] ]+) (\d{1,9}) (\d{1,9}) (\d{1,4}) (\d{1,4})\]",raw)
    if not m or int(m[2])<1 or int(m[3])<1 or int(m[4])>8191 or int(m[5])>8191:return {"raw":raw,"valid":False}
    return {"raw":raw,"valid":True,"name":m[1],"npc":str(int(m[2])),"domain":str(int(m[3])),"cell":[int(m[4]),int(m[5])]}
def physical(v):
    p=v.replace("\\","/").casefold()
    return p[8:-5] if re.fullmatch(r"map/map/[a-z0-9_-]{1,100}\.dmap",p) else ""
def file_sha(p):
    h=hashlib.sha256()
    with p.open("rb") as f:
        for chunk in iter(lambda:f.read(1024*1024),b""):h.update(chunk)
    return h.hexdigest()
def parse_items(src, wanted):
    p=src.locate("ini/sdb_tsv/ItemType.tsv")
    if not p or not 0<p.stat().st_size<=128*1024*1024:return {},["ItemType.tsv缺失或超限"],""
    stamp=file_sha(p);found=collections.defaultdict(list)
    with p.open(encoding="utf-8-sig",newline="",errors="strict") as f:
        r=csv.DictReader(f,delimiter="\t",quoting=csv.QUOTE_NONE)
        if not r.fieldnames or r.fieldnames.count("uID")!=1 or r.fieldnames.count("szName")!=1:return {},["物品表字段不能唯一验证"],""
        for row in r:
            if row.get("uID") in wanted:found[row["uID"]].append({"id":row["uID"],"name":row.get("szName",""),"type":row.get("strTypeDesc","")})
    if file_sha(p)!=stamp:return {},["物品表在核对期间发生变化"],""
    return {k:v[0] for k,v in found.items() if len(v)==1 and v[0]["name"]},[],stamp
def tokens(field,raw):
    result=[]
    for tok in re.findall(r"\[([^\[\]]+)\]",raw):
        p=tok.split();kind=p[0] if p else ""
        if kind=="npc" and len(p)==6:
            n=endpoint("["+" ".join(p[1:])+"]");result.append({"field":field,"kind":"npc","raw":tok,"endpoint":n})
        elif kind=="map" and len(p)==5 and all(x.isdigit() for x in p[2:]):
            result.append({"field":field,"kind":"map","raw":tok,"target":p[1],"domain":str(int(p[2])),"cell":[int(p[3]),int(p[4])]})
        elif kind=="chk_item" and len(p)==4 and all(x.isdigit() for x in p[1:]):
            result.append({"field":field,"kind":"item_condition","raw":tok,"item":str(int(p[2])),"quantity":int(p[3]),"opaque_mode":p[1]})
        elif kind=="item" and len(p)>=2 and p[1].isdigit():
            result.append({"field":field,"kind":"item_reward_reference","raw":tok,"item":str(int(p[1]))})
        else:result.append({"field":field,"kind":"opaque_not_executed","raw":tok})
    return result
def map_probes(godot, src, supplement, req, limit):
    if not godot:return {},{"mode":"not_requested","count":0,"reason":"未运行真实图块解码；仅物理文件存在检查"}
    request=dict(sorted(req.items())[:limit])
    with tempfile.TemporaryDirectory(prefix="kx-quest-map-probe-") as folder:
        p=Path(folder)/"request.json";p.write_text(json.dumps(request,ensure_ascii=False),encoding="utf8")
        cmd=[str(godot),"--headless","--audio-driver","Dummy","--path",str(ROOT),"-s","res://tools/quest_map_probe.gd","--",f"--source={src.root}",f"--supplement={supplement or ''}",f"--request={p}"]
        version=subprocess.run([str(godot),"--version"],capture_output=True,text=True,timeout=10,check=True).stdout.strip()
        if not version.startswith("4.6."):raise ValueError("实际图块证据请采用 Godot 4.6 Standard")
        home=Path(folder)/"home";home.mkdir()
        env={**os.environ,"HOME":str(home),"XDG_DATA_HOME":str(home/"data"),"XDG_CACHE_HOME":str(home/"cache"),"XDG_CONFIG_HOME":str(home/"config")}
        r=subprocess.run(cmd,capture_output=True,text=True,timeout=300,check=False,env=env)
        lines=[s.removeprefix("QUEST_MAP_PROBE ") for s in r.stdout.splitlines() if s.startswith("QUEST_MAP_PROBE ")]
        if r.returncode or len(lines)!=1:raise RuntimeError(f"Godot map probe failed ({r.returncode}); no successful map proof")
        return json.loads(lines[0]),{"mode":"godot_source_terrain_reader","engine_version":version,"count":len(request),"requested":len(req),"unprobed":sorted(set(req)-set(request))}
def audit(src, extra=None, godot=None, limit=64, focus=None):
    sha={};warnings=[];rows=[]
    for book in BOOKS:
        try:text,digest=src.read(book);sha[book]=digest
        except (UnicodeError,ValueError) as e:warnings.append(str(e));continue
        for r in sections(text,True):r["book"]=book;rows.append(r)
    if not rows:raise ValueError("两份原任务表均不可读")
    mapped={}
    for rel in ("ini/GameMap.dat","ini/MapFlagNPC.ini","ini/NpcID.dat"):
        try:text,digest=src.read(rel);sha[rel]=digest;mapped[rel]=unique(sections(text,False))[0]
        except (UnicodeError,ValueError) as e:warnings.append(str(e));mapped[rel]={}
    maps=mapped["ini/GameMap.dat"];flags=mapped["ini/MapFlagNPC.ini"];nick=mapped["ini/NpcID.dat"]
    by=collections.defaultdict(list)
    for r in rows:by[r["id"]].append(r)
    successors=collections.defaultdict(list);needed=set();req={}
    physical_path={k:physical(v.get("file","")) for k,v in maps.items()}
    focus=list(dict.fromkeys(focus or []))
    if len(focus)>limit or any(not x or x not in physical_path.values() for x in focus):raise ValueError("指定地图必须是GameMap.dat中实际物理ID，且不超过探测上限")
    def locate_map(stem):
        rel=f"map/map/{stem}.dmap"
        return (src.locate(rel) or (extra.locate(rel) if extra else None)) if stem else None
    # Actual original loose .dmap files only; map aliases do not create additional maps.
    for dom,stem in physical_path.items():
        if locate_map(stem):req.setdefault(stem,[])
    def describe_point(n):
        if not n.get("valid"):return n
        stem=physical_path.get(n["domain"],"");flag=flags.get(n["npc"],{})
        coord=",".join(map(str,n["cell"]))
        # Original task names and functional map tips differ for the known
        # clothing merchant. Exact ID/domain/coordinate plus two explicit
        # original fields are required; no fuzzy name matching.
        alias=(n["npc"]=="3" and n["domain"]=="1000" and n["cell"]==[334,279] and n["name"]=="服装店老板" and flag.get("tips")=="可购买服装" and nick.get("3",{}).get("nickname")=="林天衣")
        match=flag.get("mapid")==n["domain"] and (flag.get("tips")==n["name"] or alias) and flag.get("pos","").replace(" ","")==coord
        n.update(physical=stem,physical_exists=bool(locate_map(stem)),npc_flag_match=match,npc_label_evidence="exact_reviewed_alias" if match and alias else ("exact_flag" if match else "not_verified"))
        if n["physical_exists"] and n["cell"] not in req[stem]:req[stem].append(n["cell"])
        return n
    for r in rows:
        b=r["fields"];r["start"]=describe_point(endpoint(b.get("beginnpcid","")));r["end"]=describe_point(endpoint(b.get("finishnpcid","")))
        pre=b.get("prequest","")
        if pre.isdigit() and int(pre)>0:successors[str(int(pre))].append(r["id"])
        r["objectives"]=[{"field":k,"text":v,"tokens":tokens(k,v)} for k,v in sorted(b.items()) if re.fullmatch(r"intention\d+",k)]
        t=[t for obj in r["objectives"] for t in obj["tokens"]]+tokens("prize",b.get("prize",""))
        if b.get("useitem","").isdigit():t.append({"field":"useitem","kind":"use_item_reference","item":str(int(b["useitem"])),"raw":b["useitem"]})
        r["tokens"]=t
        for token in t:
            if "item" in token:needed.add(token["item"])
            if token["kind"]=="npc":describe_point(token["endpoint"])
            if token["kind"]=="map":
                s=physical_path.get(token["domain"],"");token["physical"]=s;token["physical_exists"]=bool(locate_map(s))
                if s in req and token["cell"] not in req[s] and min(token["cell"])>=0 and max(token["cell"])<=8191:req[s].append(token["cell"])
    try:
        items,iw,stamp=parse_items(src,needed);warnings+=iw
        if stamp:sha["ini/sdb_tsv/ItemType.tsv"]=stamp
    except UnicodeError:warnings.append("ItemType.tsv编码无法可靠解析");items={}
    # A named missing original map can be diagnosed even when the normal
    # all-map probe list skips missing files. Limit actual focus points to
    # reviewed, implemented quest adapters, and preserve exact raw domains.
    focused={stem:{"points":{},"quest_ids":set(),"mapped_domains":sorted((dom for dom,v in physical_path.items() if v==stem),key=int)} for stem in focus}
    def add_focus(qid,n,kind):
        stem=n.get("physical","")
        cell=n.get("cell",[])
        if stem not in focused or len(cell)!=2 or not all(isinstance(v,int) and 0<=v<=8191 for v in cell):return
        fp=focused[stem];fp["quest_ids"].add(qid)
        k=tuple(cell);old=fp["points"].setdefault(k,[])
        evidence={"quest":qid,"kind":kind,"domain":n.get("domain",""),"name":n.get("name",n.get("target",""))}
        if evidence not in old:old.append(evidence)
    for r in rows:
        qid=r["id"]
        if qid not in PAID and qid not in CONDITIONAL and qid not in BEGINNER:continue
        for k in ("start","end"):add_focus(qid,r[k],k)
        for token in r["tokens"]:
            if token["kind"]=="map":add_focus(qid,token,"objective_map")
            elif token["kind"]=="npc":add_focus(qid,token["endpoint"],"objective_npc")
    request={stem:[list(x) for x in sorted(focused[stem]["points"])] for stem in focus} if focus else req
    focused_stamps={stem:file_sha(p) if (p:=locate_map(stem)) else None for stem in focus}
    probe,probe_meta=map_probes(godot,src,extra.root if extra else None,request,limit)
    def point_proof(n):
        if not n.get("valid"):return
        t=probe.get(n.get("physical"),{})
        n["terrain"]=t.get("phase","unprobed") if n.get("physical_exists") else "missing"
        n["reachable_from_probe_spawn"]=t.get("point_checks",{}).get(",".join(map(str,n["cell"])),None)
    summary=collections.Counter();types=collections.Counter();blocking=collections.Counter();near=[]
    for r in rows:
        b=r.pop("fields");id=r["id"];a=r["start"];z=r["end"];point_proof(a);point_proof(z)
        count=sum(bool(x.get("physical_exists")) for x in (a,z));summary[("two_endpoints_with_dmap" if count==2 else ("one_endpoint_with_dmap" if count==1 else "neither_endpoint_with_dmap"))]+=1
        pre=b.get("prequest","");pre_id=str(int(pre)) if pre.isdigit() else ""
        r["predecessor_evidence"]={"listed_id":pre_id,"source_present": bool(pre_id in by and len(by[pre_id])==1),"shipped_paid_adapter":pre_id in PAID,"conditional_paid_adapter":pre_id in CONDITIONAL}
        r.update(name=b.get("name",""),type=b.get("type",""),level=[b.get("lv_min",""),b.get("lv_max","")],predecessor=b.get("prequest",""),successors=sorted(set(successors[id]),key=int),original_reward=b.get("prize",""),objective_count=b.get("intentamount",""),goal=b.get("intentiondesp",""))
        # Preserve every non-story, non-objective field as raw reference (no execution).
        # Full original dialogue and synopsis stay in the user's own source file.
        r["other_source_fields"]={k:v for k,v in b.items() if k not in {"content","synopsis","name","type","lv_min","lv_max","prequest","beginnpcid","finishnpcid","prize","intentamount","intentiondesp"} and not re.fullmatch(r"intention\d+",k)}
        r["item_references"]={i:items.get(i) for i in sorted({t["item"] for t in r["tokens"] if "item" in t},key=int)}
        for t in r["tokens"]:
            if t["kind"]=="npc":point_proof(t["endpoint"])
            if t["kind"]=="map":
                s=probe.get(t["physical"],{})
                t["terrain"]=s.get("phase","unprobed") if t["physical_exists"] else "missing"
                t["reachable_from_probe_spawn"]=s.get("point_checks",{}).get(",".join(map(str,t["cell"])),None)
        types[r["type"]]+=1
        gaps=[]
        if len(by[id])>1 or r["duplicates"] or r["unparsed_lines"]:gaps.append("ambiguous_source")
        for label,n in (("start",a),("end",z)):
            if not n.get("valid"):gaps.append(label+"_endpoint_not_explicit")
            else:
                if not n["physical_exists"]:gaps.append(label+"_missing_original_map")
                if not n["npc_flag_match"]:gaps.append(label+"_npc_flag_unverified")
                if n["physical_exists"] and (n["terrain"]!="ready" or n["reachable_from_probe_spawn"] is not True):gaps.append(label+"_terrain_or_reachability_unproved")
        if any(t["kind"]=="map" and not t.get("physical_exists",False) for t in r["tokens"]):gaps.append("objective_missing_original_map")
        if any(t["kind"]=="npc" and (not t["endpoint"].get("valid") or not t["endpoint"].get("npc_flag_match")) for t in r["tokens"]):gaps.append("objective_npc_flag_unverified")
        if pre_id not in ["","0"] and pre_id not in by:gaps.append("original_predecessor_source_absent")
        if any(v is None for v in r["item_references"].values()):gaps.append("item_reference_missing_or_ambiguous")
        r["has_no_reward_rehearsal"]=id in REHEARSAL
        if id in PAID:r["implementation"]="shipped_local_reward_adapter";r["implementation_detail"]=PAID[id]
        elif id in CONDITIONAL:r["implementation"]="conditional_local_reward_adapter";r["implementation_detail"]=CONDITIONAL[id];gaps.append("conditional_needs_live_map_and_predecessor_proof")
        elif id in REHEARSAL:r["implementation"]="shipped_no_reward_route";r["implementation_detail"]=REHEARSAL[id]
        elif id in BEGINNER:r["implementation"]="beginner_reference_or_no_reward";r["implementation_detail"]="仅原接引等已有专门门槛；不是整段可领取"
        else:r["implementation"]="unimplemented";r["implementation_detail"]="只读原表；没有已验奖励/行为绑定"
        if id not in PAID and id not in CONDITIONAL and id not in REHEARSAL:gaps.append("no_verified_paid_or_no_reward_contract")
        if any(t["kind"]=="opaque_not_executed" for t in r["tokens"]):gaps.append("opaque_tokens_not_executed")
        r["gaps"]=gaps;summary[r["implementation"]]+=1;blocking.update(gaps)
        if count:near.append({"id":id,"name":r["name"],"book":r["book"],"start":a,"end":z,"predecessor":r["predecessor"],"successors":r["successors"],"implementation":r["implementation"],"gaps":gaps})
    domains={dom:stem for dom,stem in physical_path.items() if stem in req}
    focus_report={}
    for stem,f in focused.items():
        p=locate_map(stem);t=probe.get(stem,{})
        points=[]
        for xy,e in sorted(f["points"].items()):
            reachable=t.get("point_checks",{}).get(",".join(map(str,xy)),None)
            points.append({"cell":list(xy),"requirements":e,"reachable_from_probe_spawn":reachable if t.get("phase")=="ready" else None})
        now_sha=file_sha(p) if p else None
        if now_sha!=focused_stamps[stem]:
            status="source_changed_during_probe"
            for x in points:x["reachable_from_probe_spawn"]=None
        elif not p:status="missing_original_dmap"
        elif not t:status="terrain_not_requested"
        elif t["phase"]=="ready" and not points:status="terrain_ready_no_reviewed_points"
        elif t["phase"]=="ready" and all(x["reachable_from_probe_spawn"] is True for x in points):status="terrain_and_reviewed_cells_verified"
        else:status="terrain_or_reviewed_cells_unverified"
        focus_report[stem]={"status":status,"relative_original_map_path":"map/map/"+stem+".dmap","physical_exists":bool(p),"sha256":now_sha,"mapped_domains":f["mapped_domains"],"logical_domain_ambiguous":len(f["mapped_domains"])!=1,"reviewed_quest_ids":sorted(f["quest_ids"],key=int),"required_points":points,"terrain":t.get("phase","unprobed"),"terrain_reason":t.get("reason",""),"references":t.get("references"),"present":t.get("present"),"formal_entry":"not_proved_by_readonly_map_test","quest_completion":False}
    return {"schema":"kx.quest-coverage/1","read_only":True,"source_table_sha256":sha,"source_table_origins":{n:src.locate(n).relative_to(src.root).as_posix() for n in sha if src.locate(n)},"warnings":warnings,"book_counts":dict(collections.Counter(r["book"] for r in rows)),"rows":len(rows),"unique_ids":len(by),"duplicate_ids":sorted(k for k,v in by.items() if len(v)>1),"summary":dict(summary),"task_types":dict(types),"blocker_counts_nonexclusive":dict(blocking),"physical_dmaps_with_mapping":sorted(req),"logical_domains_with_dmap":domains,"physical_dmap_sha256":{stem:file_sha(locate_map(stem)) for stem in req if not focus or stem in focus},"physical_hash_scope":"focused_maps" if focus else "all_present_maps","terrain_probe":probe_meta,"terrain":probe,"focused_story_maps":focus_report,"near_existing_maps":near,"records":rows,"caution":"实现分类是源码已有入口，非当前人物可接/通过率；原表奖励/命令只读；地图逻辑域不可用同物理图替代，探测路径不证明正式跨图入口。"}
def plain(x):
    if isinstance(x,(dict,list)):return json.dumps(x,ensure_ascii=False,separators=(",",":"))
    x=str(x or "");return "'"+x if x.startswith(("=","+","-","@","\t","\r")) else x
def main(argv=None):
    cli=argparse.ArgumentParser(description=__doc__);cli.add_argument("--asset-root",required=True);cli.add_argument("--supplement-root");cli.add_argument("--out-dir",required=True,type=Path);cli.add_argument("--godot",type=Path);cli.add_argument("--max-map-probes",type=int,default=64);cli.add_argument("--focus-map",action="append",help="仅解码指定原物理图及当前已接剧情目标格（可重复）");a=cli.parse_args(argv)
    if not 1<=a.max_map_probes<=128:cli.error("max-map-probes需1–128")
    src=Loose(a.asset_root);extra=Loose(a.supplement_root) if a.supplement_root else None
    dest=a.out_dir.resolve()
    for root in [src.root,extra.root if extra else src.root]:
        if dest==root or root in dest.parents:cli.error("输出必须在原资源目录外")
    if dest.exists() and (not dest.is_dir() or any(dest.iterdir())):cli.error("仅写新建/空输出目录，不覆盖")
    if a.godot:a.godot=a.godot.resolve(strict=True)
    result=audit(src,extra,a.godot,a.max_map_probes,a.focus_map)
    dest.mkdir(parents=True,exist_ok=True)
    (dest/"quest-coverage.json").write_text(json.dumps(result,ensure_ascii=False,indent=2)+"\n",encoding="utf8")
    cols=["id","book","line","name","type","level","predecessor","predecessor_evidence","successors","start","end","objective_count","objectives","other_source_fields","item_references","original_reward","implementation","implementation_detail","has_no_reward_rehearsal","gaps","duplicates","unparsed_lines"]
    with (dest/"quest-coverage.csv").open("w",encoding="utf-8-sig",newline="") as f:
        w=csv.DictWriter(f,fieldnames=cols);w.writeheader()
        for row in result["records"]:w.writerow({k:plain(row.get(k,"")) for k in cols})
    overview={k:v for k,v in result.items() if k not in ["records","near_existing_maps","terrain"]}
    print(json.dumps(overview,ensure_ascii=False,sort_keys=True))
    return 0
if __name__=="__main__":raise SystemExit(main())
