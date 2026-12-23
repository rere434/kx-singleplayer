"""Read-only ordinary-school visual coverage. Input comes from the actual
admission test, not from counting every MagicType row. No private media export."""
import argparse,csv,json,re
from collections import Counter
from pathlib import Path
from fx_prepare import array_dependencies,trap_dependencies
G={"strIntoneEffect":("intone","caster"),"strIntoneScreenEffect":("intone","screen"),"strAtkEffect":("attack","caster"),"strAtkScreenEffect":("attack","screen"),"strGroundEffect":("hit","ground"),"strGScreenEffect":("hit","screen"),"strDirEffect":("hit","target"),"strHitEffect":("hit","target"),"strHitScreenEffect":("hit","screen"),"strBackEffect":("back","caster"),"strBackScreenEffect":("back","screen")}
S={"strIntoneSound":"intone","strAtkSound":"attack","strHitSound":"hit","strBackSound":"back"}
A=["bHasIntone","uIntoneAction","uIntoneDelay","bHasAtk","uAtkAction","uAtkDelay","bHasFly","uFlyIndex","bHasHit","uHitAction","uHitCount","uHitInterval","bHasBack","uBackAction","uTimeDelayBeforeStart","uNextDelay"]
GATE={"intone":"bHasIntone","attack":"bHasAtk","hit":"bHasHit","back":"bHasBack"}
SCHOOL={1:"蜀山",2:"蓬莱",3:"修罗",4:"禅宗",5:"望月",6:"罗刹"}
STATE={"300026":("Magic300526_StatusLast","NULL","2"),"300075":("magic_300028_sta","NULL","3"),"300076":("NULL","NULL","3"),"200009":("magic609_2","NULL","2"),"200010":("magic610_2","NULL","2"),"200011":("magic611_2","NULL","2"),"300009":("magic509_2","NULL","2"),"300010":("magic510_2","NULL","2"),"300011":("magic511_2","NULL","2"),"200007":("buff_607","NULL","2"),"200083":("buff_624","magic_200024","2"),"200000":("magic600_2","NULL","2"),"200001":("magic601_2","NULL","2"),"300000":("magic500_2","NULL","2"),"300001":("magic501_2","NULL","2"),"200024":("buff_624","magic_200024","2"),"400001":("buff_542","beat_300","3"),"300027":("magic_300027_sta","NULL","2"),"300028":("magic_300028_sta","NULL","2"),"300072":("eud_skill_sy_2","NULL","3"),"300042":("buff_542","NULL","3"),"300043":("magic_300043_sta","NULL","2"),"500006":("magic_406_ground","NULL","2"),"501224":("buff504","NULL","1"),"501225":("magic_406_ground","trample_mine1","3")}
GRADED_STATE={"200007","200024","200083","200009","200010","200011","300009","300010","300011","300043","500006","400001"}
GRADE_TURNS=(2,2,2,3,3,4,4,5,5,5,5,5)
TRAP_IDS={"501224","501225"}
def route(r):
    return {"groups":[{"phase":ph,"anchor":at,"name":r[k].casefold(),"field":k} for k,(ph,at) in G.items() if r[k] not in ("","NULL","0")],
            "sounds":{ph:r[k].replace("\\","/").lower() for k,ph in S.items() if r[k] not in ("","NULL","0")},
            "actions":{k:r[k] for k in A}}
def enabled(r,trap=False):
    def enabled_phase(ph):return r["actions"][GATE[ph]]=="1" and not (trap and ph=="hit" and r["actions"]["uHitCount"]=="0")
    g=list(dict.fromkeys(x["name"] for x in r["groups"] if enabled_phase(x["phase"])))
    s=list(dict.fromkeys(k for ph,k in r["sounds"].items() if enabled_phase(ph)))
    return g,s
def tsv(path,key):
    out={}
    with path.open(encoding="utf-8-sig",newline="") as f:
        for r in csv.DictReader(f,delimiter="\t"):
            k=key(r)
            if k in out:raise ValueError("duplicate source row "+str(k))
            out[k]=r
    return out
def safe_member(root,rel):
    p=(root/rel).resolve()
    return p.is_relative_to(root) and p.is_file()
def direct_flights(path):
    rows={};seen=set();current=None
    if not path.is_file():return {}
    for l in path.read_text(encoding="utf-8-sig").splitlines():
        l=l.strip()
        if not l or l.startswith(("#",";")):continue
        if l.startswith("[") and l.endswith("]"):
            k=l[1:-1];current=None
            if k in seen:rows.pop(k,None);continue
            if not k.isdecimal() or not 1<=int(k)<=999:continue
            seen.add(k);rows[k]=[];current=k
        elif current is not None:rows[current].append(l)
    out={}
    for k,seq in rows.items():
        if not seq or not re.fullmatch(r"Amount=[1-9][0-9]{0,2}",seq[0]) or int(seq[0][7:])!=len(seq)-1 or len(seq)>129:continue
        vals=[x.split() for x in seq[1:]]
        if all(len(x)==9 and re.fullmatch(r"[A-Za-z0-9_-]{1,96}",x[0]) and x[6]=="Abdication" and all(re.fullmatch(r"-?[0-9]{1,8}",x[i]) for i in (1,2,3,4,5,7,8)) for x in vals):
            out[k]=list(dict.fromkeys(x[0].lower() for x in vals))
    return out
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--admitted",type=Path,required=True);p.add_argument("--asset-root",type=Path,required=True);p.add_argument("--fx-cache",type=Path,required=True);p.add_argument("--extra-fx",type=Path);p.add_argument("--stage",required=True);p.add_argument("--output",type=Path,required=True)
    a=p.parse_args();root=a.asset_root.resolve();cache=a.fx_cache.resolve();out=a.output.resolve()
    if out.is_relative_to(root) or out.is_relative_to(cache) or (a.extra_fx and out.is_relative_to(a.extra_fx.resolve())):p.error("report must be outside source and cache")
    receipt=next(json.loads(l.split(" ",1)[1]) for l in a.admitted.read_text().splitlines() if l.startswith("ADMITTED_SCHOOL_VISUAL "))
    entries=receipt["rows"];assert receipt["roots"]==len(entries)==len({x["id"] for x in entries})
    db=tsv(root/"ini/sdb_tsv/MagicType.tsv",lambda r:(r["idType"],r["uLevel"]))
    status=tsv(root/"ini/sdb_tsv/SkillStatus.tsv",lambda r:r["dwSkillID"])
    flight=direct_flights(root/"ini/flyeffect.ini")
    arrays=array_dependencies(root,set());traps=trap_dependencies(root,TRAP_IDS)
    manifest=json.loads((cache/"effects.json").read_text())
    source_groups=set()
    for d in [root/"c3/effect"]+([a.extra_fx.resolve()] if a.extra_fx else []):
        source_groups.update(x.parent.name.lower() for x in d.rglob("*") if x.is_file() and x.suffix.lower()==".c3")
    def gstate(name):
        z=manifest["groups"].get(name,{})
        if z.get("src") and safe_member(cache,z["src"]):
            return "完整" if z.get("status")=="ready" and not z.get("missing") and not z.get("sourceErrors") else "部分"
        if z.get("status")=="no_renderable_material" and name in source_groups:return "有源缺可绘材质"
        return "有源未绘" if name in source_groups else "缺源"
    def sstate(ref):
        path=manifest.get("audio",{}).get(ref)
        if path and safe_member(root,path):return "有原音"
        return "缺原音"
    total=Counter();group_union={};sound_union={};lines=[];passives=[];state_rows=[];flight_rows={};array_rows={};trap_rows={}
    def detail(labels):return "、".join(f"{k}({v})" for k,v in labels.items()) or "原表空"
    def groupblock(values):
        # Group equal contiguous gradations without confusing missing/complete.
        blocks=[]
        for r,g,s in values:
            sig=(tuple(g.items()),tuple(s.items()))
            if blocks and blocks[-1][2]==sig and blocks[-1][1]+1==r:blocks[-1][1]=r
            else:blocks.append([r,r,sig])
        return "；".join((str(l) if l==h else f"{l}–{h}")+"阶："+detail(dict(g))+" / "+detail(dict(s)) for l,h,(g,s) in blocks)
    for q in sorted(entries,key=lambda x:(x["school"],x["id"])):
        id=q["id"];rs=q["ranks"];proof={x["rank"]:x["route"] for x in q["route_proofs"]};values=[]
        assert rs==list(range(1,len(rs)+1))
        for r in rs:
            raw=route(db[id,str(r)])
            if r in proof and proof[r]!=raw:raise AssertionError("admitted source provenance mismatch "+id+"/"+str(r))
            if manifest.get("routes",{}).get(id+":"+str(r))!=raw:raise AssertionError("prepared original route differs "+id+"/"+str(r))
            groups,sounds=enabled(raw,id in TRAP_IDS);gd={g:gstate(g) for g in groups};sd={s:sstate(s) for s in sounds}
            values.append((r,gd,sd))
            if q["passive"]:continue
            total["active_rows"]+=1
            if gd:
                if all(v=="完整" for v in gd.values()):total["all_groups_complete"]+=1
                if any(v in ("完整","部分") for v in gd.values()):total["any_group_renderable"]+=1
                else:total["no_requested_group_renderable"]+=1
            else:total["no_group_reference"]+=1
            if sd:
                total["sound_rows"]+=1
                if all(v=="有原音" for v in sd.values()):total["all_sounds_present"]+=1
            else:total["no_sound_reference"]+=1
            group_union.update(gd);sound_union.update(sd)
            idx=raw["actions"]["uFlyIndex"]
            if raw["actions"]["bHasFly"]=="1":flight_rows[idx]=flight.get(idx,[])
            if id+":"+str(r) in arrays:array_rows[id+":"+str(r)]=arrays[id+":"+str(r)]
            if id+":"+str(r) in traps:trap_rows[id+":"+str(r)]=traps[id+":"+str(r)]
        row=f'| {SCHOOL[q["school"]]} | {q["name"]} {id} | 1–{rs[-1]} | {groupblock(values)} |'
        if q["passive"]:passives.append(row)
        else:lines.append(row)
        if id in STATE and not q["passive"]:
            spec=STATE[id];expected=rs if id in GRADED_STATE or id in TRAP_IDS else [1]
            proved=[];unproved=[]
            for rnk in expected:
                r=status.get(id+f"{rnk:02d}",{})
                turns="3" if id=="400001" else str(((2,2,2,2,2,2,3,3,3,3,3,3) if id=="500006" else GRADE_TURNS)[rnk-1]) if id in GRADED_STATE else spec[2]
                found=(r.get("strStatusEffect","").lower(),r.get("strEventEffect","").lower(),r.get("dwTurnAmount"))
                if found==(spec[0].lower(),spec[1].lower(),turns):proved.append(rnk)
                else:unproved.append(rnk)
            verified=("、".join(map(str,proved))+"阶" if proved else "无")+(("；未证"+ "、".join(map(str,unproved))+"阶") if unproved else "")
            state_rows.append((id,q["name"],verified,spec[0],gstate(spec[0]) if spec[0]!="NULL" else "原表空",spec[1],gstate(spec[1]) if spec[1]!="NULL" else "原表空"))
    future=[]
    for id in ["100007","600007","600003"]:
        actual=next((q for q in entries if q["id"]==id),None)
        seq=[route(db[id,str(i)]) for i in range(1,13)]
        if not all(x==seq[0] for x in seq):raise AssertionError("future route not source-identical "+id)
        gg,ss=enabled(seq[0])
        future.append(f'| {actual["name"] if actual else id} {id} | {actual["ranks"][-1] if actual else 0} | 原 I–XII 逐阶路线完全相同 | {detail({g:gstate(g) for g in gg})} / {detail({s:sstate(s) for s in ss})} |')
    active=len(lines);passive=len(passives);grade=sum(len(q["ranks"]) for q in entries)
    text=[f"# 普通门派原生施法视觉资源实盘点（{a.stage}）","",f"实际规则载入允许的 {active+passive} 个普通门派根（主动 {active}、被动 {passive}），合法 {grade} 阶（主动 {total['active_rows']}、被动 {grade-total['active_rows']}）。不是原始全表中的所有ID，也不包含宠技能、宝物、训练特例及未经开放的原变量。","",f"- 主动合法阶：全原组完整 {total['all_groups_complete']}；至少一组有可绘图集 {total['any_group_renderable']}（包含前者）；有原组引用但全不可绘 {total['no_requested_group_renderable']}；原表无启用组 {total['no_group_reference']}。",f"- 实际启用音频引用的主动阶 {total['sound_rows']}，全部原文件存在 {total['all_sounds_present']}；原表无启用音 {total['no_sound_reference']}（不是缺件）。",f"- 去重原组 {len(group_union)}：{detail(dict(Counter(group_union.values())))}；去重原音 {len(sound_union)}：{detail(dict(Counter(sound_union.values())))}。","- 每个已准入的源路线均重新从原MagicType解析，严格与缓存对应GRADE一致；实际规则存有route_proof时也逐行一致。“完整”仅表示当前本机烘焙器有图集且没有报告缺层/解析错；不意味着全部纹理绑定已证明同名原件，也不等于恢复所有原生骨骼、相机、轨迹、受击节奏或人耳播放。原音“有”只指真实原文件存在，实际技能演出特例由真宿主测试另证。","", "## 主动（合法等级相同路线范围已合并）","| 门派 | 术式 | 已准入阶 | 按阶实际源组 / 原音 |","|---|---|---|---|",*lines,"","## 被动：原始未启用主动stub不计入上表、不播放","| 门派 | 术式 | 已准入阶 | 原始stub字段（仅供辨认） |","|---|---|---|---|",*passives,"","## 独立状态源（仅实际已证、已准入术式）","| 术式 | 实际独立原证阶 | 持续原组 | 周期事件原组 |","|---|---|---|---|"]
    text.extend(f"| {name} {i} | {grades} | {g}({gs}) | {s}({ss}) |" for i,name,grades,g,gs,s,ss in state_rows)
    unavailable=[(g,len(manifest["groups"].get(g,{}).get("missing",[]))) for g,t in group_union.items() if t=="有源缺可绘材质"]
    if unavailable:text.extend(["","实际有原C3且无可绘材质："+ "、".join(f"{g}（原缓存缺材质层 {n}）" for g,n in unavailable)+"；不能拿其它同名近似贴图填补冒称原生。"])

    text.extend(["","## 缓存可发现的原技能飞行索引（轨迹尚未恢复）"])
    text.extend("- "+idx+" → "+(detail({g:gstate(g) for g in refs}) if refs else "原直接组未证") for idx,refs in sorted(flight_rows.items()))
    raw_arrays={g for refs in arrays.values() for g in refs}
    selected_arrays={g for refs in array_rows.values() for g in refs}
    text.extend(["","## 原阵面独立依赖（不计 MagicType 施法组）",f"原整表 {len(arrays)} 个源阵面阶，{len(raw_arrays)} 个唯一原组：{detail(dict(Counter(gstate(g) for g in raw_arrays)))}。这里只发现媒体依赖，不声称恢复摆位、生命周期或开放其所有技能。",f"当前实际准入相关阵面 {len(array_rows)} 阶，{len(selected_arrays)} 组：{detail(dict(Counter(gstate(g) for g in selected_arrays)))}。"])
    for id in sorted({key.partition(":")[0] for key in array_rows}):
        seq=[(int(k.partition(":")[2]),dict.fromkeys(v)) for k,v in array_rows.items() if k.partition(":")[0]==id]
        lines_array=[(r,{g:gstate(g) for g in refs},{}) for r,refs in sorted(seq)]
        text.append("- "+id+"："+groupblock(lines_array))
    trap_groups={g for refs in trap_rows.values() for g in refs if g!="NULL"}
    if trap_rows:
        text.extend(["","## 地格陷阱独立原列（实际布置/接触，不冒称原时序）",f"实际准入并核对 {len(trap_rows)} 阶、{len(trap_groups)} 个唯一非空原组：{detail(dict(Counter(gstate(g) for g in trap_groups)))}。原普通MagicType零命中次数的旧命中stub不计主动施法；独立原地格列于真正布置与接触时按已注明的本机映射调用；原持续/周期另列上表。"])
        for id in sorted(TRAP_IDS):
            seq=[(int(k.partition(":")[2]),{g:gstate(g) for g in v if g!="NULL"},{}) for k,v in sorted(trap_rows.items()) if k.partition(":")[0]==id]
            text.append("- "+id+"："+groupblock(seq))
    text.extend(["","## 三术真实原 I–XII 路线核验（同时列出当前准入最高阶）","| 术式 | 当前合法最高阶 | 原高阶字段 | 原真实资源 |","|---|---|---|---|",*future,"","由真实本机已解包样本/原补充在本地分析，不附原材质、音频、用户存档或网络资源。"])
    out.parent.mkdir(parents=True,exist_ok=True);out.write_text("\n".join(text)+"\n",encoding="utf-8")
    print(json.dumps({"stage":a.stage,"roots":active+passive,"active_roots":active,"passive_roots":passive,"legal_grades":grade,"grade_counts":dict(total),"groups":dict(Counter(group_union.values())),"sounds":dict(Counter(sound_union.values())),"array_source_rows":len(arrays),"array_source_groups":len(raw_arrays),"array_admitted_rows":len(array_rows),"array_groups":dict(Counter(gstate(g) for g in selected_arrays)),"trap_admitted_rows":len(trap_rows),"trap_unique_groups":len(trap_groups),"trap_groups":dict(Counter(gstate(g) for g in trap_groups))},ensure_ascii=False))
if __name__=="__main__":main()
