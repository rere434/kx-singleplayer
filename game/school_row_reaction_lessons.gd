extends "res://game/martial_ranks.gd"
## Exact original grade chains; the local interpretation of rows, approach
## and the two contradictory source descriptions is never a server claim.
const HURRICANE="400032"
const INITIATIVE="500021"
const FLAME="200640"
const IDS=[HURRICANE,INITIATIVE,FLAME]
const CONFIG="res://rules/school_row_reaction_policy.json"
const OVERRIDE="user://school_row_reaction.local.json"
const FACT={
 HURRICANE:{"name":"飓风狂袭","sid":4,"page":"1","pos":"05","pre":"400033","target":"15","area":"10301","hits":"3","interval":"2500","level":[34,49,64,79,94,109,124,139,154,160,170,180],"mp":[18,25,39,51,64,72,92,104,120,140,160,180],"percent":[20,21,22,23,24,25,26,27,30,32,34,35],"status":[5,5,6,6,7,7,8,9,10,10,11,11]},
 INITIATIVE:{"name":"先发制人","sid":5,"page":"1","pos":"03","pre":"500052","target":"10","area":"0","hits":"1","interval":"0","level":[93,103,113,123,133,143,153,163,173,175,177,185],"mp":[0,0,0,0,0,0,0,0,0,0,0,0],"percent":[2,3,4,5,6,7,8,9,10,10,10,10],"chance":[10,13,16,19,22,25,28,31,34,36,38,40]},
 FLAME:{"name":"星焰焚魔","sid":2,"page":"2","pos":"06","pre":"200022","target":"1","area":"0","hits":"1","interval":"0","level":[3,13,23,33,43,53,63,73,83,93,103,113],"mp":[1,3,6,9,11,14,17,25,27,33,42,55],"percent":[45,46,47,48,49,50,51,52,55,57,59,60],"targets":[2,2,2,3,3,3,3,3,3,3,3,3],"ghost":[5,6,7,7,8,9,9,10,12,13,14,15]}
}
const Base=preload("res://game/school_training.gd")
var gap={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.get("schema")!="kx.school-row-reaction/1" or p.size()!=6:return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for key in q:
			if key in ["fees","upgrade"] and q[key] is Dictionary:
				for id in q[key]:
					if id not in IDS:return {}
					p[key][id]=q[key][id]
			elif key in ["enabled","under10_targets","initiative_round_cap"]:p[key]=q[key]
			else:return {}
	if not p.get("enabled") is bool or not p.get("fees") is Dictionary or not p.get("upgrade") is Dictionary or p.fees.size()!=3 or p.upgrade.size()!=3:return {}
	if not Base.uint(p.get("under10_targets"),2) or p.under10_targets<1 or not Base.uint(p.get("initiative_round_cap"),10):return {}
	for id in IDS:
		if not Base.uint(p.fees.get(id),1000000):return {}
		var a=p.upgrade.get(id)
		if not a is Array or a.size()!=2 or not a.all(func(n):return Base.uint(n,50000)):return {}
	return p
static func description(id:String,tier:int)->String:
	var d=FACT[id];var n=tier-1
	match id:
		HURRICANE:return "消耗%d点法力，由爱宠协助横扫一排敌人，但攻击力只有原来的%d%%,出征幻兽或婴儿20星3个，40星4个，60星5个。"%[d.mp[n],d.percent[n]]
		INITIATIVE:return "被动技能，眼明手快，有%d%%的几率先行攻击近身的敌人，但伤害只有原来的%d%%。"%[d.chance[n],d.percent[n]]
		FLAME:return "消耗%d点法力，召唤星焰攻击%d个地面敌人，但伤害只有原来的%d%%，对野鬼系幻兽或婴儿造成额外%d%%的伤害。"%[d.mp[n],d.targets[n],d.percent[n],d.ghost[n]]
	return ""
func unchanged(m)->bool:
	return status_path!="" and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp
func read_status(m,id:String)->Dictionary:
	var result={}
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var f=FileAccess.open(status_path,FileAccess.READ) if status_path!="" else null
	if not f or f.get_length()>4194304:return result
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var keys=["dwSkillID","strNameEffect","strAddEffect","strStatusEffect","strEventEffect","dwScreen","dwCard","eIsGoodStatus","bShow","dwTurnAmount","strStatusName","strStatusDesc"]
	if not keys.all(func(k):return h.count(k)==1):return result
	var entries={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return {}
		if not line.get_slice("\t",0).begins_with(id):continue
		var a=line.split("\t")
		if a.size()!=h.size():return {}
		var key=a[h.find("dwSkillID")]
		if entries.has(key):entries[key]=[]
		else:entries[key]=a
	status_stamp=m.stamp(status_path)
	if id==FLAME:
		if entries.is_empty():
			for tier in range(1,13):result[tier]=true
		return result
	for tier in range(1,13):
		var a=entries.get(id+"%02d"%tier,[])
		if a.size()!=h.size():break
		var want=["NULL","NULL","Eud_Skill_sy_2" if id==HURRICANE else "NULL","NULL","0","0","0" if id==HURRICANE else "1","1","2" if id==HURRICANE else "0",FACT[id].name,
			"每回合收到的伤害提高%d%%，持续2回合。"%FACT[id].status[tier-1] if id==HURRICANE else "被动技，一定几率先行射击近身攻击的单位"]
		var ok=true
		for j in want.size():
			if a[h.find(keys[j+1])]!=want[j]:ok=false;break
		if not ok:break
		result[tier]=true
	return result
func parse_all(m,flame_base:Dictionary={})->Array:
	levels={};limit={};price={};gap={};status_path="";status_stamp=[]
	var id=""
	for k in IDS:
		if FACT[k].sid==m.sid:id=k;break
	if id=="":return []
	var d=FACT[id];var p=settings()
	if p.is_empty() or not p.enabled:return []
	levels[id]={};limit[id]=0;gap[id]="缺原书、状态或等级记录。"
	if not m.rows.has(d.pre) or (id==FLAME and flame_base.is_empty()):return []
	var desc=m.sections(m.text(m.files[0]),[id]);var ks=[]
	for n in range(1,13):ks.append(id+"%02d"%n)
	var trees=m.sections(m.text(m.files[1]),ks)
	if desc.get(id,{}).get("Name")!=d.name:return []
	var statuses=read_status(m,id)
	var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var required={"idType":id,"strUsrOrPet":"U","uTarget":d.target,"uArea":d.area,"uBatTypeLimit":"1","uUseLimit":"0","uUseAmount":"0","dwCostHp":"0","dwCostGp":"0","nUsingType":"1","uHitCount":d.hits,"uHitInterval":d.interval}
	var exact_cols=required.keys()+["uLevel","dwCostMp","strAtkEffect","strGroundEffect","strHitEffect"]
	if not exact_cols.all(func(k):return cols.count(k)==1):return []
	var raw={}
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768:return []
		if ln.get_slice("\t",0)!=id:continue
		var a=ln.split("\t")
		if a.size()!=cols.size():return []
		var grade=a[cols.find("uLevel")]
		if raw.has(grade):raw[grade]=[]
		else:raw[grade]=a
	var base=raw.get("1",[])
	if base.size()!=cols.size() or not required.keys().all(func(k):return base[cols.find(k)]==required[k]):return []
	if id==FLAME and flame_base.get("route_proof")!=provenance(cols,base):return []
	var outputs=[]
	price[id]=p.upgrade[id]
	for tier in range(1,13):
		var j=tier-1;var key=id+"%02d"%tier;var row=raw.get(str(tier),[]);var nd=trees.get(key,{})
		var line=description(id,tier)
		if row.size()!=cols.size() or not statuses.get(tier,false) or desc[id].get("Explain"+str(tier))!=line:break
		var pre=[];var expect=[d.pre+"01"];var ok=true
		if tier>1:expect.append(id+"%02d"%(tier-1))
		for n in 6:
			var v=nd.get("Precondition"+str(n))
			if v==null:ok=false
			elif v!="0":pre.append(v)
		for field in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
			if nd.get(field)!="0":ok=false
		var fees=[]
		for field in ["Money","EMoney","NeedExp"]:
			var v=str(nd.get(field,""))
			if not v.is_valid_int() or int(v)<0:ok=false;break
			fees.append(int(v))
		if not ok or pre!=expect or nd.get("Level")!=str(d.level[j]) or nd.get("ClanType")!=str(d.sid) or nd.get("Page")!=d.page or nd.get("Pos")!=d.pos:break
		var suffix="" if tier<=2 else "_"+str(mini(5,ceili(float(tier)/2.)))
		for n in cols.size():
			var field=cols[n];var wanted=base[n]
			if field=="uLevel":wanted=str(tier)
			elif field=="dwCostMp":wanted=str(d.mp[j])
			elif id==FLAME and field in ["strAtkEffect","strGroundEffect","strHitEffect"]:wanted+=suffix
			if row[n]!=wanted:ok=false;break
		var proof=provenance(cols,row)
		if not ok or proof.is_empty():break
		var r=flame_base.duplicate(true) if id==FLAME else {}
		r.merge({"id":id,"name":d.name,"rank":tier,"level":d.level[j],"cost":d.mp[j],"percent":d.percent[j],"description":line,"page":int(d.page),"pos":int(d.pos),"prerequisite":d.pre,"requires":expect,"source_costs":fees,"branch_fee":int(p.fees[id]) if id!=FLAME else int(flame_base.branch_fee),"target_kind":"passive" if id==INITIATIVE else "enemy","hits":1,"targets":0 if id==INITIATIVE else 1,"route_proof":proof,"presentation_rank":tier},true)
		if id==HURRICANE:
			r.under10_targets=int(p.under10_targets);r.source_unapplied_status_pct=d.status[j]
			r.description+=" 本机按真实在场主将星级与选定同排，低于10星可配置；原状态表另载2轮易伤，文字未证，未自动附加。"
		elif id==INITIATIVE:
			r.erase("route_proof");r.passive=true;r.chance_pct=d.chance[j];r.per_round=int(p.initiative_round_cap)
			r.description+=" 仅本人对真正近身普攻意图、实际路线可达时先行射击；不算本人新回合，无额外MP，不反复触发。"
		else:
			r.targets=d.targets[j] if int(flame_base.targets)>1 else 1;r.ghost_pct=d.ghost[j]
			r.description+=" 本机当前%d目标；仅真实已复核野鬼源族按可配置方式额外%d%%，不猜未知种族。"%[r.targets,r.ghost_pct]
		if tier==1:outputs.append(r)
		else:levels[id][tier]=r
		limit[id]=tier
	gap[id]="" if limit[id]==12 else "仅核实连续%d阶，后续原表/状态不符。"%limit[id]
	return outputs
