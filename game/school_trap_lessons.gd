extends "res://game/martial_ranks.gd"
## Only source-matched ground spell IDs, not the old direct-target commands.
const ICE="501224"
const FIRE="501225"
const IDS=[ICE,FIRE]
const CONFIG="res://rules/school_traps_policy.json"
const LOCAL_TRAPS="user://school_traps.local.json"
const FACT={
 ICE:{"name":"冰冻陷阱","pre":"501001","pos":"36","levels":[22,32,42,52,62,72,82,92,102],"mp":[15,21,29,35,43,50,69,77,102],"duration":[2,2,2,3,3,4,4,5,5],"chance":[50,55,60,65,70,75,80,85,90]},
 FIRE:{"name":"阳炎陷阱","pre":"501224","pos":"34","levels":[106,116,126,136,146,156,166,171,176],"mp":[70,82,93,102,111,121,131,133,140],"percent":[10,11,12,12,13,14,14,15,16],"cap":[250,500,1000,1500,2000,2500,3000,4000,5000],"ticks":[3,3,3,4,4,4,5,5,5]}
}
const MAGIC={"uTarget":"14","bHasIntone":"1","uIntoneAction":"901","strIntoneEffect":"conjure-moon","uHitCount":"0","strHitEffect":"monster_beattack","dwCostGp":"0","dwCostHp":"0","strUsrOrPet":"U","nUsingType":"1","uBatTypeLimit":"1"}
var gap={}
var paths=[]
var stamps=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.get("schema")!="kx.school-traps/1":return {}
	var B=preload("res://game/school_training.gd")
	if FileAccess.file_exists(LOCAL_TRAPS):
		var f=FileAccess.open(LOCAL_TRAPS,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k in ["fees","upgrade"] and o[k] is Dictionary:
				for id in o[k]:
					if id not in IDS:return {}
					p[k][id]=o[k][id]
			elif k in ["enabled","burn_duration_mode","max_active_per_owner"]:p[k]=o[k]
			else:return {}
	if not p.get("enabled") is bool or p.get("burn_duration_mode") not in ["client_table","guide_text"] or not B.uint(p.get("max_active_per_owner"),12) or int(p.max_active_per_owner)<1:return {}
	if not p.get("fees") is Dictionary or not p.get("upgrade") is Dictionary or p.fees.size()!=2 or p.upgrade.size()!=2:return {}
	for id in IDS:
		if not B.uint(p.fees.get(id),1000000) or not p.upgrade.get(id) is Array or p.upgrade[id].size()!=2:return {}
		for n in p.upgrade[id]:
			if not B.uint(n,50000):return {}
	return p
func unchanged(m)->bool:
	if paths.size()!=2 or stamps.size()!=2:return false
	for j in 2:
		if m.db._safe_file(["ini","trapeffect.ini"] if j==0 else ["ini","sdb_tsv","SkillStatus.tsv"])!=paths[j] or m.stamp(paths[j])!=stamps[j]:return false
	return true
func parse_traps(m)->Array:
	levels={};limit={};price={};gap={};paths=[];stamps=[]
	if m.sid!=5:return []
	var p=settings()
	if p.is_empty() or not p.enabled:return []
	var groups={}
	for rel in [["ini","trapeffect.ini"],["ini","sdb_tsv","SkillStatus.tsv"]]:
		var path=m.db._safe_file(rel)
		if path=="":return []
		paths.append(path);stamps.append(m.stamp(path))
	var f=FileAccess.open(paths[0],FileAccess.READ)
	if not f or f.get_length()>131072:return []
	for line in f.get_as_text().split("\n",false):
		var a=line.strip_edges().split(" ",false)
		if a.size()<1 or a[0] not in IDS:continue
		if a.size()!=6:return []
		var k=a[0]+"/"+a[1]
		groups[k]=a.slice(2) if not groups.has(k) else []
	f=FileAccess.open(paths[1],FileAccess.READ)
	if not f or f.get_length()>4194304:return []
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var fields=["dwSkillID","strNameEffect","strAddEffect","strStatusEffect","strEventEffect","eIsGoodStatus","bShow","dwTurnAmount","strStatusName","strStatusDesc","dwScreen","dwCard"]
	if not fields.all(func(k):return h.count(k)==1):return []
	var states={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return []
		var a=line.split("\t")
		if a.size()<=h.find("dwSkillID"):continue
		var k=a[h.find("dwSkillID")]
		if k.left(6) not in IDS:continue
		if a.size()!=h.size() or states.has(k):states[k]={};continue
		var row={}
		for col in fields:row[col]=a[h.find(col)]
		states[k]=row
	var desc=m.sections(m.text(m.files[0]),IDS)
	var keys=[]
	for id in IDS:
		for r in range(1,10):keys.append(id+"%02d"%r)
	var trees=m.sections(m.text(m.files[1]),keys)
	f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for k in MAGIC.keys()+["idType","uLevel","dwCostMp","bHasAtk"]:
		if cols.count(k)!=1:return []
	var spell={}
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768:return []
		if ln.get_slice("\t",0) not in IDS:continue
		var a=ln.split("\t")
		if a.size()<=cols.find("uLevel"):continue
		var key=a[cols.find("idType")]+"/"+a[cols.find("uLevel")]
		spell[key]=a if not spell.has(key) and a.size()==cols.size() else []
	var result=[]
	for id in IDS:
		var d=FACT[id];var ice=id==ICE
		levels[id]={};limit[id]=0;gap[id]="原陷阱源未齐或存在冲突。"
		if desc.get(id,{}).get("Name")!=d.name or not (m.rows.has(d.pre) or result.any(func(r):return r.id==d.pre)):continue
		var base=spell.get(id+"/1",[])
		if base.size()!=cols.size() or not MAGIC.keys().all(func(k):return base[cols.find(k)]==MAGIC[k]) or base[cols.find("bHasAtk")]!=("0" if ice else "1"):continue
		price[id]=p.upgrade[id]
		for rank in range(1,10):
			var t=rank-1;var key=id+"%02d"%rank;var nd=trees.get(key,{})
			var expected="消耗%d点法力，在战场上放置一个冰冻陷阱，%d回合后消失，踩上去的敌人有%d%%的几率被冰冻1回合。"%[d.mp[t],d.duration[t],d.chance[t]] if ice else "消耗%d点法力，快速放置一个爆炸陷阱，2回合后消失，踩上去的敌人会受到总生命%d%%（上限%d点）的伤害，并在后面的%d回合持续受到此伤害。"%[d.mp[t],d.percent[t],d.cap[t],d.ticks[t]]
			var exact_groups=["magic_501224","magic_501225_%d"%(1+floori(float(t)/3.)),"magic_501225_beat","NULL"] if ice else ["magic_501225","buff225","trample_mine1","NULL"]
			if desc[id].get("Explain"+str(rank))!=expected or Array(groups.get(id+"/"+str(rank),[]))!=exact_groups:break
			var st=states.get(key,{})
			var want={"strNameEffect":"NULL","strAddEffect":"NULL" if ice else "trample_mine1","strStatusEffect":"buff504" if ice else "magic_406_ground","strEventEffect":"NULL" if ice else "trample_mine1","eIsGoodStatus":"0","bShow":"1","dwTurnAmount":"1" if ice else "3","strStatusName":"冰冻陷阱" if ice else "爆炸陷阱","strStatusDesc":"摆放一个冰冻陷阱" if ice else "摆放一个爆炸陷阱","dwScreen":"0","dwCard":"0"}
			if not want.keys().all(func(k):return st.get(k)==want[k]):break
			var row=spell.get(id+"/"+str(rank),[])
			if row.size()!=base.size():break
			var ok=true;var pres=[]
			for j in 6:
				var val=nd.get("Precondition"+str(j))
				if val==null:ok=false
				elif val!="0":pres.append(val)
			var expected_pre=[d.pre+"01"];if rank>1:expected_pre.append(id+"%02d"%(rank-1))
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
				if nd.get(k)!="0":ok=false
			var fees=[]
			for k in ["Money","EMoney","NeedExp"]:
				var v=str(nd.get(k,""))
				if not v.is_valid_int() or int(v)<0:ok=false;break
				fees.append(int(v))
			for j in cols.size():
				var val=base[j]
				if cols[j]=="uLevel":val=str(rank)
				elif cols[j]=="dwCostMp":val=str(d.mp[t])
				if row[j]!=val:ok=false;break
			var proof=provenance(cols,row)
			if not ok or proof.is_empty() or pres!=expected_pre or nd.get("ClanType")!="5" or nd.get("Level")!=str(d.levels[t]) or nd.get("Pos")!=d.pos or nd.get("Page")!="1":break
			var r={"id":id,"rank":rank,"name":d.name,"prerequisite":d.pre,"requires":expected_pre,"level":d.levels[t],"cost":d.mp[t],"page":1,"pos":int(d.pos),"target_kind":"ground","targets":0,"hits":0,"route_proof":proof,"trap_groups":exact_groups,"status_group":st.strStatusEffect,"tick_group":st.strEventEffect,"source_costs":fees,"branch_fee":int(p.fees[id]),"duration":d.duration[t] if ice else 2,"max_active":int(p.max_active_per_owner),"description":expected+" 本机选空地格，只有实际近身普通攻击路线踩中对方陷阱才触发一次；非点敌直击。"}
			if ice:r.chance=d.chance[t];r.freeze=1
			else:
				r.percent=d.percent[t];r.cap=d.cap[t];r.ticks=3 if p.burn_duration_mode=="client_table" else d.ticks[t];r.duration_mode=p.burn_duration_mode;r.description+=" 原状态表固定3后续轮；说明高阶4/5。本机当前%d。"%r.ticks
			if rank==1:result.append(r)
			else:levels[id][rank]=r
			limit[id]=rank
		if limit[id]==9:gap[id]=""
	return result
