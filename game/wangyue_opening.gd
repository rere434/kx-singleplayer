extends "res://game/trio_branch_lessons.gd"
## The official passive's one opening and per-enemy cap are source facts.
## Grid-cell table has no proven relation to this rank; target counts are
## honestly local, not an alleged original skill range.
const ID="500011"
const FACT={"name":"含沙射影","level":30,"mp":0,"page":1,"pos":6,"pre":"501001","t":"passive","targets":0,"percent":100,"uTarget":"0","area":"10101","hits":"0","interval":"0",
	"tokens":["在战斗开始时","同时攻击多个敌人","最多不超过60点","原生宠星级的提升"],
	"description":"开场自动发动一次；各敌最多60点伤害，不耗法，不占行动。以自己原生宠星级影响命中数（本机可配置近似，非原表）。"}
const LocalStar=preload("res://game/local_star_assessment.gd")
const Role=preload("res://game/role_creation.gd")
const CONFIG="res://rules/wangyue_opening_policy.json"
const LOCAL="user://wangyue_opening.local.json"
const THRESHOLDS=["0","10","20","40","60","80"]
var frozen_settings={}
func unchanged(m)->bool:return not frozen_settings.is_empty() and settings()==frozen_settings and super.unchanged(m)
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.get("schema")!="kx.wangyue-opening/1" or p.size()!=4 or not p.get("targets") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","fee","targets"]:return {}
			if k=="targets":
				if not o.targets is Dictionary:return {}
				for n in o.targets:
					if n not in THRESHOLDS:return {}
					p.targets[n]=o.targets[n]
			else:p[k]=o[k]
	if not p.get("enabled") is bool or not Base.uint(p.get("fee"),1000000) or p.targets.size()!=THRESHOLDS.size():return {}
	var prev=2
	for k in THRESHOLDS:
		var n=p.targets.get(k)
		if not Base.uint(n,10) or n<prev:return {}
		prev=int(n)
	return p
func load_opening(m)->Dictionary:
	error="";status_files=[];status_stamps=[];frozen_settings={}
	if m.sid!=5:return {}
	var p=settings()
	if p.is_empty() or not p.enabled:return fail("开场被动本机参数错误或关闭；其他原课程仍可使用。")
	if not m.rows.has(FACT.pre):return fail("含沙射影原前置尚未核验。")
	var row=load_entry(m,ID,FACT,{"fees":{ID:p.fee}})
	if row.is_empty():return row
	var proof=row.route_proof
	if not proof.groups.is_empty() or not proof.sounds.is_empty() or proof.actions.get("uAtkAction")!="0" or proof.actions.get("bHasHit")!="0":return fail("开场被动演出原表发生变化，须核验。")
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:return fail("缺真实原开场被动状态表")
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var expect={"dwSkillID":"50001101","strStatusName":"含沙射影","strStatusDesc":"被动技，进场阶段自动射击对方","dwTurnAmount":"0","eIsGoodStatus":"1","strStatusEffect":"NULL"}
	for k in expect:
		if cols.count(k)!=1:return fail("开场被动原状态列缺失。")
	var count=0
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:return fail("开场被动原状态行异常。")
		if line.get_slice("\t",0)!="50001101":continue
		var a=line.split("\t")
		if a.size()!=cols.size():return fail("开场被动原状态行不齐。")
		for k in expect:
			if a[cols.find(k)]!=expect[k]:return fail("开场被动原状态定义不符。")
		count+=1
	if count!=1:return fail("开场被动状态行不唯一。")
	status_files.append(path);status_stamps.append(m.stamp(path))
	frozen_settings=p.duplicate(true)
	row.erase("route_proof");row.merge({"passive":true,"opening_cap":60,"opening_targets":p.targets.duplicate(),"source_target_count_unresolved":true})
	return row

static func starter_stars(p:Dictionary)->int:
	# Only the actual original starter in the owner's saved roster. Other
	# deployed/captured pets, lookalikes or score derived from combat stats
	# cannot substitute. Original text does not require deployment.
	var role=Role.get_role(p);var pets=p.get("pets")
	if role.is_empty() or int(role.school_id)!=5 or not pets is Dictionary:return -1
	var native=pets.get("starter")
	if not native is Dictionary or Role.unit_pet(native).is_empty() or native.get("type_id")!=role.starter_type:return -1
	return LocalStar.effective(native)
static func target_count(t:Dictionary,stars:int,mode:String="client_star")->int:
	if stars<0:return 0
	var n=0
	for k in THRESHOLDS:
		if stars>=int(k):n=int(t.get(k,0))
	if mode=="historical_base3":
		var base=int(t.get("0",0))
		return mini(10,maxi(3,base)+maxi(0,n-base))
	return n
static func apply(sim,p:Dictionary,row:Dictionary,events:Array)->Dictionary:
	if not row.get("passive",false) or not Role._exact_int(row.get("rank"),1,12) or not sim.units.has("hero1"):return {}
	var stars=starter_stars(p)
	if stars<0:return {"stars":stars,"targets":0,"hits":[],"message":"含沙射影：原生宠记录未核实，本次不触发"}
	var mode=str(row.get("opening_mode","client_star"))
	if int(row.rank)>=10 and (not row.has("opening_mode") or mode not in ["client_star","historical_base3"]):return {}
	var n=target_count(row.opening_targets,stars,mode)
	var u=sim.units.hero1
	if n<2 or u.hp<=0:return {}
	# Deterministic stable roster/grid order, not speed order; this is the
	# chosen local target selection within existing enemy slots.
	var picks=[]
	for id in sim.units:
		var v=sim.units[id]
		if v.side=="enemy" and v.hp>0 and picks.size()<n:picks.append(id)
	if picks.is_empty():return {}
	sim._ev(events,"opening_passive",u.id,u.id,ID,0)
	events[-1].stars=stars;events[-1].target_count=picks.size();events[-1].rank=int(row.rank);events[-1].opening_mode=mode;events[-1].opening_cap=int(row.opening_cap);events[-1].source_body=str(u.source_appearance);events[-1].opening_targets=picks.duplicate()
	var hits=[]
	for id in picks:
		var v=sim.units[id];var old=int(v.hp)
		var first=events.size()
		sim._apply(events,u,v,ID,mini(int(row.opening_cap),sim._damage(u,v,1.)))
		for i in range(first,events.size()):
			if events[i].get("skill")==ID and events[i].get("actor")==u.id and events[i].get("target")==v.id and events[i].get("kind") in ["damage","defeat","evade"]:
				events[i].rank=int(row.rank);events[i].opening_mode=mode;events[i].source_body=str(u.source_appearance);events[i].target_body=str(v.source_appearance)
		hits.append({"id":id,"hp_loss":old-int(v.hp)})
	return {"rank":int(row.rank),"stars":stars,"targets":picks.size(),"mode":mode,"cap":int(row.opening_cap),"hits":hits,"message":"含沙射影 %d阶 · 原生宠%d星 · 开场%d名敌人，总损血%d（本机）"%[int(row.rank),stars,hits.size(),hits.reduce(func(total,x):return total+int(x.hp_loss),0)]}
