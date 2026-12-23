extends "res://game/martial_ranks.gd"
## Extend previously admitted roots only; exact independent grades and
## verified old reward/periodic interfaces. No new fake action for a passive.
const POLICY="res://rules/school_reward_tiger_ranks_policy.json"
const OVERRIDE="user://school_reward_tiger_ranks.local.json"
const XP_SWORD="100708"
const XP_PENGLAI="200082"
const MONEY="600001"
const HIT="400027"
const TIGER="400001"
const PASSIVES=[XP_SWORD,XP_PENGLAI,MONEY]
const IDS=[XP_SWORD,XP_PENGLAI,MONEY,HIT,TIGER]
const FACT={
 XP_SWORD:{"sid":1,"level":[25,35,45,55,65,75,85,95,105,115,125,135],"percent":[2,3,4,5,6,7,8,9,10,11,12,13],"mp":[0,0,0,0,0,0,0,0,0,0,0,0]},
 XP_PENGLAI:{"sid":2,"level":[34,39,44,49,54,59,64,69,74,79,84,89],"percent":[2,3,4,5,6,7,8,9,10,11,12,13],"mp":[0,0,0,0,0,0,0,0,0,0,0,0]},
 MONEY:{"sid":6,"level":[25,35,45,55,65,75,85,95,105,115,125,135],"percent":[5,7,9,12,15,18,21,24,27,30,33,36],"mp":[0,0,0,0,0,0,0,0,0,0,0,0]},
 HIT:{"sid":4,"level":[15,25,35,45,55,65,75,85,95,105,115,125],"percent":[110,115,120,125,130,135,140,145,150,152,154,155],"mp":[7,11,16,21,26,30,43,48,65,78,90,105]},
 TIGER:{"sid":4,"level":[75,85,95,105,115,125,135,145,155,163,173,180],"percent":[110,115,120,125,130,135,140,145,145,145,145,145],"mp":[43,48,65,70,82,93,102,111,121,135,150,170],"dot":[5,5,5,5,5,5,6,8,10,12,14,16],"cap":[50,75,100,150,200,250,300,500,800,1000,1200,1500]}
}
const Base=preload("res://game/school_training.gd")
var gap={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.school-reward-tiger-ranks/1" or not p.get("pricing") is Dictionary:return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for key in q:
			if key=="enabled":p.enabled=q.enabled
			elif key=="pricing" and q.pricing is Dictionary:
				for id in q.pricing:
					if id not in IDS:return {}
					p.pricing[id]=q.pricing[id]
			else:return {}
	if not p.get("enabled") is bool or p.pricing.size()!=IDS.size():return {}
	for id in IDS:
		var a=p.pricing.get(id)
		if not a is Array or a.size()!=2 or not a.all(func(n):return Base.uint(n,50000)):return {}
	return p
static func source_text(id:String,rk:int)->String:
	var f=FACT[id];var i=rk-1;var pct=int(f.percent[i]);var mp=int(f.mp[i])
	match id:
		XP_SWORD:return "被动技能，蜀山独门心法，使用任意剑阵，都可在战斗结束时额外获得%d%%的经验。"%pct
		XP_PENGLAI:return "被动技能，使全队成员在本场战斗结束后，可以额外获得%d%%经验。任命的回春将军10星后额外获得的经验可以再加成50%%，20星可以再加成75%%，40星可以再加成100%%。"%pct
		MONEY:return "被动技能，在罗刹面前，敌人什么也藏不住，战斗结束时将额外获得%d%%的金币。"%pct
		HIT:return "消耗%d点法力，如猛虎般的强力一击，攻击单个敌人，造成%d%%%s伤害。"%[mp,pct,"" if rk<=6 else "的"]
		TIGER:return "消耗%d点法力，攻击使单个敌人内伤，造成%d%%%s伤害，并每回合造成初始伤害%d%%（最多%d点）的伤害，持续3回合。"%[mp,pct,"" if rk<=6 else "的",f.dot[i],f.cap[i]]
	return ""
func unchanged(m)->bool:
	return status_path!="" and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp
func read_status(m,ids:Array)->Dictionary:
	var result={}
	for id in ids:result[id]={}
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var f=FileAccess.open(status_path,FileAccess.READ) if status_path!="" else null
	if not f or f.get_length()>4194304:return {}
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var keys=["dwSkillID","strNameEffect","strAddEffect","strStatusEffect","strEventEffect","dwScreen","dwCard","eIsGoodStatus","bShow","dwTurnAmount","strStatusName","strStatusDesc"]
	if not keys.all(func(k):return h.count(k)==1):return {}
	var entries={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return {}
		var key=line.get_slice("\t",0)
		if not key.left(6) in ids:continue
		var a=line.split("\t")
		if a.size()!=h.size():return {}
		key=a[h.find("dwSkillID")]
		entries[key]=a if not entries.has(key) else []
	status_stamp=m.stamp(status_path)
	for id in ids:
		if id not in [TIGER,XP_PENGLAI]:
			if not entries.keys().any(func(k):return k.begins_with(id)):
				for tier in range(1,13):result[id][tier]=true
			continue
		for tier in range(1,13):
			var a=entries.get(id+"%02d"%tier,[])
			if a.size()!=h.size():break
			var want={"strStatusName":m.rows[id].name,"strEventEffect":"beat_300" if id==TIGER else "NULL","strStatusEffect":"buff_542" if id==TIGER else "NULL","dwTurnAmount":"3" if id==TIGER else "0","eIsGoodStatus":"0" if id==TIGER else "1"}
			want.strStatusDesc="攻击单体，并附加持续伤害" if id==TIGER else "本场战斗结束后，可以额外获得%d%%经验。出征幻兽10星后额外获得的经验可以再加成50%%，20星可以再加成75%%，40星可以再加成100%%"%FACT[id].percent[tier-1]
			if not want.keys().all(func(k):return a[h.find(k)]==want[k]):break
			result[id][tier]=true
	return result
func parse_ranks(m)->void:
	levels={};limit={};gap={};price={};status_path="";status_stamp=[]
	var ids=IDS.filter(func(k):return FACT[k].sid==m.sid and m.rows.has(k))
	if ids.is_empty():return
	var p=settings()
	if p.is_empty() or not p.enabled:return
	var desc=m.sections(m.text(m.files[0]),ids);var keys=[]
	for id in ids:
		for tier in range(1,13):keys.append(id+"%02d"%tier)
	var tree=preload("res://game/penglai_upper.gd").tracked_sections(m.text(m.files[1]),keys)
	var statuses=read_status(m,ids)
	var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:return
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for key in ["idType","uLevel","dwCostMp","dwCostHp","dwCostGp","strUsrOrPet","strAtkEffect","strGScreenEffect","strHitEffect"]:
		if cols.count(key)!=1:return
	var raw={}
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768:return
		if ln.get_slice("\t",0) not in ids:continue
		var a=ln.split("\t")
		if a.size()!=cols.size():return
		var key=a[cols.find("idType")]+"/"+a[cols.find("uLevel")]
		raw[key]=a if not raw.has(key) else []
	for id in ids:
		var old=m.rows[id];var d=FACT[id];levels[id]={};limit[id]=1;gap[id]="未核实原等级、说明或状态。";price[id]=p.pricing[id]
		var base=raw.get(id+"/1",[])
		if not desc.has(id) or base.size()!=cols.size() or desc[id].get("Name")!=old.name or desc[id].get("Explain1")!=source_text(id,1) or not statuses.get(id,{}).get(1,false):continue
		if old.level!=d.level[0] or old.cost!=d.mp[0] or old.percent!=d.percent[0]:continue
		if id not in PASSIVES and old.route_proof!=provenance(cols,base):continue
		var pres=[str(old.prerequisite)+"01"]
		for tier in range(2,13):
			var i=tier-1;var rn=id+"%02d"%tier;var row=raw.get(id+"/"+str(tier),[]);var nd=tree.get(rn,{})
			var line=source_text(id,tier);var req=pres+[id+"%02d"%(tier-1)]
			if row.size()!=cols.size() or not statuses.get(id,{}).get(tier,false) or desc[id].get("Explain"+str(tier))!=line:break
			var pre=[];var ok=true
			for j in 6:
				var v=nd.get("Precondition"+str(j))
				if v==null:ok=false
				elif v!="0":pre.append(v)
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
				if nd.get(k)!="0":ok=false
			var fees=[]
			for k in ["Money","EMoney","NeedExp"]:
				var n=str(nd.get(k,""))
				if not n.is_valid_int() or int(n)<0:ok=false;break
				fees.append(int(n))
			if not ok or pre!=req or nd.get("ClanType")!=str(m.sid) or int(nd.get("Level",-1))!=int(d.level[i]) or int(nd.get("Page",-1))!=old.page or int(nd.get("Pos",-1))!=old.pos:break
			var suffix="" if tier<=2 else "_"+str(mini(5,ceili(float(tier)/2.)))
			for j in cols.size():
				var field=cols[j];var w=base[j]
				if field=="uLevel":w=str(tier)
				elif field=="dwCostMp":w=str(d.mp[i])
				elif id==XP_PENGLAI and field in ["strAtkEffect","strGScreenEffect"]:w+=suffix
				elif id==TIGER and field=="strHitEffect":w+=suffix
				elif id==HIT and field=="strHitEffect":w="beat_300_"+str(mini(5,ceili(float(tier)/2.)))
				if row[j]!=w:ok=false;break
			var proof=provenance(cols,row)
			if not ok or proof.is_empty():break
			var r=old.duplicate(true)
			r.merge({"rank":tier,"level":d.level[i],"cost":d.mp[i],"percent":d.percent[i],"description":line,"source_costs":fees,"requires":req},true)
			if id in PASSIVES:
				r.passive=true;r.erase("route_proof");r.description+=" 本机只在同一实际普通有效胜奖票按原比例计入基础奖池一次，非任务/演武/重复领。"
				if id==XP_PENGLAI:r.description+=" 未接入有效任命回春将军时不发原武官附加。"
			else:
				r.route_proof=proof;r.presentation_rank=tier
				if id==TIGER:
					r.secondary_pct=d.dot[i];r.cap=d.cap[i];r.description+=" 本机按实际首次HP损失计算，每名实际受害体自身三个周期，不能重复首伤。"
			levels[id][tier]=r;limit[id]=tier
		gap[id]="" if limit[id]==12 else "仅实际核实连续%d阶。"%limit[id]
