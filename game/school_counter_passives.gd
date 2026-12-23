extends "res://game/martial_ranks.gd"
## Verified passive roots. Raw legacy presentation stubs are NOT cast.
const Policy="res://rules/school_counter_policy.json"
const Local="user://school_counter.local.json"
const GUARD="400033"
const IMMUNE_ZEN="400039"
const IMMUNE_RAKSHA="400043"
const IDS=[GUARD,IMMUNE_ZEN,IMMUNE_RAKSHA]
const FACT={
 GUARD:{"name":"金刚护体","pre":"400028","sid":4,"pos":"06","target":"10","levels":[30,45,60,75,90,105,120,135,150,160,170,180],"percent":[10,20,30,40,50,60,70,80,90,92,94,95]},
 IMMUNE_ZEN:{"name":"佛光护体","pre":"","sid":4,"pos":"36","target":"10","levels":[77],"threshold":200,"text":"被动技能，当战斗力达到200以后，禅宗佛性大长，周身如有佛光笼罩，近身攻击敌方时不会被反击。"},
 IMMUNE_RAKSHA:{"name":"战意屏障","pre":"","sid":6,"pos":"33","target":"0","levels":[70],"threshold":150,"text":"被动技能，罗刹天生对战意的感知，使其在战斗力达到150时，近身攻击不会被反击。"}
}
const REQUIRED={"strUsrOrPet":"U","uArea":"0","dwCostHp":"0","dwCostMp":"0","dwCostGp":"0","nUsingType":"2","uBatTypeLimit":"1","uUseLimit":"0","uUseAmount":"0"}
var gap={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(Policy))
	if not p is Dictionary or p.get("schema")!="kx.school-counter/1":return {}
	var ranges={"damage_pct":[1,200],"per_round":[1,3],"level_points":[0,5],"gear_level_divisor":[1,1000],"quality_points":[0,50],"addition_points":[0,50],"pet_star_points":[0,10]}
	if FileAccess.file_exists(Local):
		var f=FileAccess.open(Local,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k=="fees" and o[k] is Dictionary:
				for id in o.fees:
					if id not in IDS:return {}
					p.fees[id]=o.fees[id]
			elif k in ranges or k in ["enabled","upgrade","unarmed_melee","native_monster_melee"]:p[k]=o[k]
			else:return {}
	var B=preload("res://game/school_training.gd")
	for field in ["enabled","unarmed_melee","native_monster_melee"]:
		if not p.get(field) is bool:return {}
	for field in ranges:
		if not B.uint(p.get(field),ranges[field][1]) or p[field]<ranges[field][0]:return {}
	if not p.get("fees") is Dictionary or p.fees.size()!=IDS.size() or not p.get("upgrade") is Array or p.upgrade.size()!=2:return {}
	for id in IDS:
		if not B.uint(p.fees.get(id),1000000):return {}
	for n in p.upgrade:
		if not B.uint(n,50000):return {}
	return p
func unchanged(m)->bool:
	return m.sid!=4 or (status_path!="" and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp)
func parse_passives(m)->Array:
	levels={};limit={};price={};gap={};status_path="";status_stamp=[]
	var ids=IDS.filter(func(id):return FACT[id].sid==m.sid)
	if ids.is_empty():return []
	var p=settings()
	if p.is_empty() or not p.enabled:return []
	var desc=m.sections(m.text(m.files[0]),ids)
	var keys=[]
	for id in ids:
		for k in range(1,FACT[id].levels.size()+1):keys.append(id+"%02d"%k)
	var trees=m.sections(m.text(m.files[1]),keys)
	var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for k in REQUIRED.keys()+["idType","uLevel","uTarget"]:
		if cols.count(k)!=1:return []
	var raw={}
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768:return []
		if ln.get_slice("\t",0) not in ids:continue
		var a=ln.split("\t")
		if a.size()<=cols.find("uLevel"):continue
		var key=a[cols.find("idType")]+"/"+a[cols.find("uLevel")]
		raw[key]=a if not raw.has(key) and a.size()==cols.size() else []
	var status={}
	if GUARD in ids:
		status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
		var st=FileAccess.open(status_path,FileAccess.READ) if status_path!="" else null
		if st and st.get_length()<4194304:
			status_stamp=m.stamp(status_path)
			var h=st.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
			var want={"strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":"NULL","strEventEffect":"NULL","dwScreen":"0","dwCard":"0","eIsGoodStatus":"1","bShow":"1","dwTurnAmount":"0","strStatusName":"金刚护体","strStatusDesc":"极大抵抗所有的不良状态"}
			if h.count("dwSkillID")==1 and want.keys().all(func(k):return h.count(k)==1):
				while st.get_position()<st.get_length():
					var line=st.get_line()
					if line.length()>32768:status={};break
					var a=line.split("\t")
					if a.size()<=h.find("dwSkillID"):continue
					var key=a[h.find("dwSkillID")]
					if not key.begins_with(GUARD):continue
					status[key]=not status.has(key) and a.size()==h.size() and want.keys().all(func(k):return a[h.find(k)]==want[k])
	var result=[]
	for id in ids:
		var d=FACT[id];levels[id]={};limit[id]=0;gap[id]="原被动数据未完整匹配。"
		if desc.get(id,{}).get("Name")!=d.name or (d.pre!="" and not m.rows.has(d.pre)):continue
		if id==GUARD:price[id]=p.upgrade
		var base=raw.get(id+"/1",[])
		if base.size()!=cols.size():continue
		if not REQUIRED.keys().all(func(k):return base[cols.find(k)]==REQUIRED[k]) or base[cols.find("uTarget")]!=d.target:continue
		for tier in range(1,d.levels.size()+1):
			var key=id+"%02d"%tier;var row=raw.get(id+"/"+str(tier),[]);var nd=trees.get(key,{})
			var expected=d.text if id!=GUARD else "被动技能，如同得到金刚之力加护，不良状态的抵抗几率增加%d%%。"%d.percent[tier-1]
			if desc[id].get("Explain"+str(tier))!=expected or row.size()!=base.size() or (id==GUARD and not status.get(key,false)):break
			var pres=[];var ok=true
			for i in 6:
				var pr=nd.get("Precondition"+str(i))
				if pr==null:ok=false
				elif pr!="0":pres.append(pr)
			var required=[];if d.pre!="":required.append(d.pre+"01")
			if tier>1:required.append(id+"%02d"%(tier-1))
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
				if nd.get(k)!="0":ok=false
			var fees=[]
			for k in ["Money","EMoney","NeedExp"]:
				var v=str(nd.get(k,""))
				if not v.is_valid_int() or int(v)<0:ok=false;break
				fees.append(int(v))
			for j in cols.size():
				if row[j]!=(str(tier) if cols[j]=="uLevel" else base[j]):ok=false;break
			if not ok or pres!=required or nd.get("ClanType")!=str(d.sid) or nd.get("Level")!=str(d.levels[tier-1]) or nd.get("Pos")!=d.pos or nd.get("Page")!="1":break
			var r={"id":id,"name":d.name,"level":d.levels[tier-1],"cost":0,"page":1,"pos":int(d.pos),"prerequisite":d.pre,"requires":required,"rank":tier,"passive":true,"target_kind":"passive","targets":0,"source_costs":fees,"branch_fee":int(p.fees[id]),"description":expected}
			if id==GUARD:
				r.percent=d.percent[tier-1];r.description+=" 本机：本人新增负面状态与原内丹/抗性丹同一次抵抗；不移除已有状态，不阻止直接伤害。"
			else:
				r.threshold=d.threshold;r.description+=" 本机战斗力是可见配置公式，非原服；仅满足近身普攻反击条件时免反，未核远近类别不猜。"
			if tier==1:result.append(r)
			else:levels[id][tier]=r
			limit[id]=tier
		if limit[id]==d.levels.size():gap[id]=""
	return result
