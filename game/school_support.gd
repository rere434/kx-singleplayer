extends "res://game/trio_branch_lessons.gd"
## First source-confirmed healing/defensive/curse branches. New local
## state duration is per recipient action, independent of old source states.
const PENGLAI=["200020","200007"]
const SHURA=["300067"]
const FACT={
	"200020":{"name":"灵血心诀","level":27,"mp":18,"page":2,"pos":25,"pre":"200022","t":"ally","targets":1,"percent":35,"uTarget":"2","using":"2","hits":"1","interval":"0","tokens":["恢复单体目标35%的生命","上限7000","75星时"],"description":"指定一名存活队友，恢复最大生命35%，上限7000、不溢出。原75星武官满血概率目前未核实，不额外触发。"},
	"200007":{"name":"天风护体","level":33,"mp":23,"page":1,"pos":15,"pre":"200005","t":"allies","targets":2,"percent":10,"uTarget":"2","using":"2","hits":"1","interval":"800","tokens":["2名队友受到的伤害减少10%","持续2回合"],"description":"以选定队友为中心，至多两名存活队友直接伤害减少10%，持续各自2次行动。自伤、原持续流血不改。"},
	"300067":{"name":"魔血化骨","level":33,"mp":15,"page":2,"pos":15,"pre":"300005","t":"enemy","targets":2,"percent":10,"uTarget":"4","using":"2","hits":"1","interval":"500","tokens":["2个目标所受到的伤害增加10%","持续2回合"],"description":"至多两名敌人受到符合条件的直接伤害增加10%，持续各自2次行动。原状态表限定物理，官网文字较宽；本机选项可切换。"}
}
const OfficeGen=preload("res://game/pet_office_civil_effects.gd")
const SKEY="school_support_status"
const CONFIG="res://rules/school_support_policy.json"
const LOCAL="user://school_support.local.json"
const PHYSICAL=["attack","900003","400032","500021","400028","400027","501001","501003","500006","600008","600005","100007","600007","400001","600003","500052"]
const CHECK={
	"200020":{"strStatusName":"灵血心诀","strStatusDesc":"恢复单体的HP","dwTurnAmount":"0","strAddEffect":"magic_200020","eIsGoodStatus":"1"},
	"200007":{"strStatusName":"天风护体","strStatusDesc":"范围受到的伤害降低","dwTurnAmount":"2","strStatusEffect":"buff_607","strNameEffect":"bufftip_607","eIsGoodStatus":"1"},
	"300067":{"strStatusName":"魔血化骨","strStatusDesc":"范围提高目标受到物理攻击的伤害","dwTurnAmount":"2","strStatusEffect":"buff507","strNameEffect":"bufftip_507","eIsGoodStatus":"0"}
}
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=5 or p.get("schema")!="kx.school-support/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var add=JSON.parse_string(f.get_as_text())
		if not add is Dictionary:return {}
		for k in add:
			if k=="fees" and add.fees is Dictionary:
				for id in add.fees:
					if not FACT.has(id):return {}
					p.fees[id]=add.fees[id]
			elif k in ["enabled","refresh","curse_scope"]:p[k]=add[k]
			else:return {}
	if not p.get("enabled") is bool or not p.get("refresh") is bool or p.get("curse_scope") not in ["physical","all_direct"] or p.fees.size()!=FACT.size():return {}
	for id in FACT:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_support(m)->Array:
	error="";status_files=[];status_stamps=[]
	var ids=PENGLAI if m.sid==2 else SHURA if m.sid==3 else []
	if ids.is_empty():return []
	var cfg=settings()
	if cfg.is_empty() or not cfg.enabled:fail("辅助分支本机参数关闭/错误，保持旧术。");return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:fail("缺原辅助状态表。");return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var rows={}
	if cols.count("dwSkillID")!=1:fail("缺原状态ID");return []
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:fail("原状态行异常。");return []
		var a=line.split("\t");if a.size()<=cols.find("dwSkillID"):continue
		var key=a[cols.find("dwSkillID")]
		if not key.ends_with("01") or key.trim_suffix("01") not in ids:continue
		rows[key]=a if not rows.has(key) and a.size()==cols.size() else []
	var ok_rows=[];var errors=[]
	for id in ids:
		var d=FACT[id]
		if not m.rows.has(d.pre):errors.append(id+" 原前置缺失");continue
		var a=rows.get(id+"01",[]);var ok=a.size()==cols.size()
		if not ok:errors.append(id+" 原状态行缺失");continue
		for k in CHECK[id]:
			if cols.count(k)!=1 or a[cols.find(k)]!=CHECK[id][k]:ok=false
		if not ok:errors.append(id+" 原状态未符");continue
		var r=load_entry(m,id,d,cfg)
		if r.is_empty():errors.append(id+" "+error);continue
		r.merge({"turns":0 if id=="200020" else 2,"heal_cap":7000 if id=="200020" else 0,"scope":cfg.curse_scope,"refresh":cfg.refresh})
		ok_rows.append(r)
	if not ok_rows.is_empty():status_files.append(path);status_stamps.append(m.stamp(path))
	error="；".join(errors)
	return ok_rows
static func state(u:Dictionary,id:String)->Dictionary:
	var ss=u.get(SKEY,{})
	var r=ss.get(id,{}) if ss is Dictionary else {}
	return r if r is Dictionary and int(r.get("turns",0))>0 else {}
static func age(u:Dictionary):
	var ss=u.get(SKEY,{})
	if not ss is Dictionary:return
	for id in ss.keys():
		if id in ["200024","200083","400001","400041","300072","300042","300043","500006","200000","200001","300000","300001","200115","200009","200010","200011","300009","300010","300011","300101","300102","300103","200113","200114","600004","6101363"]:continue # Per-recipient tick modules own these durations.
		ss[id].turns=int(ss[id].turns)-1
		if ss[id].turns<=0:ss.erase(id)
	if ss.is_empty():u.erase(SKEY)
static func actor_proof(u:Dictionary,rank_:int)->Dictionary:
	return {"rank":rank_,"source_id":str(u.id),"source_body":str(u.get("source_appearance","")),"source_appearance":str(u.get("source_appearance","")),"source_pet_key":str(u.get("source_pet_id","")),"source_pet_uid":str(u.get("assist_uid",""))}
static func stored_proof(r:Dictionary)->Dictionary:
	return {"rank":int(r.get("rank",1)),"source_id":str(r.get("source_id","")),"source_body":str(r.get("source_body","")),"source_appearance":str(r.get("source_appearance",r.get("source_body",""))),"source_pet_key":str(r.get("source_pet_key","")),"source_pet_uid":str(r.get("source_pet_uid",""))}
static func cast(sim,e:Array,u:Dictionary,id:String,target:String,legal:Array,sk:Dictionary)->bool:
	if id=="200020":
		var v=sim.units[target]
		var raw=mini(int(sk.heal_cap),roundi(v.max_hp*.01*int(sk.percent)))
		var n=OfficeGen.heal_amount(u,v,raw,int(sk.heal_cap));var added=maxi(0,n-mini(v.max_hp-v.hp,raw))
		v.hp+=n;sim._ev(e,"heal",u.id,target,id,n);e[-1].merge(actor_proof(u,int(sk.get("rank",1))))
		if added>0:e[-1].office_heal_bonus=added;e[-1].office_role="112"
		return false
	var picks=[target];var ordered=legal.duplicate()
	if id=="200007":
		var lineup=["hero1","hero2","pet1","pet2"];var center=lineup.find(target)
		ordered.sort_custom(func(a,b):
			var ia=lineup.find(a);var ib=lineup.find(b)
			return absi(ia-center)<absi(ib-center) if absi(ia-center)!=absi(ib-center) else ia<ib)
	for uid in ordered:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	var rank_=int(sk.get("rank",1))
	if id=="300067":
		e[-1].merge(actor_proof(u,rank_),true)
		e[-1].merge({"curse_targets":picks.duplicate(),"target_count":picks.size(),"target_body":str(sim.units[target].get("source_appearance",""))},true)
	var fresh_self=false
	for uid in picks:
		var v=sim.units[uid]
		var old=state(v,id);var changed=old.is_empty() or sk.refresh
		if id=="300067" and changed and preload("res://game/control_resistance_bridge.gd").school_negative(sim,e,u,v,id):
			e[-1].merge(actor_proof(u,rank_),true);e[-1].target_body=str(v.get("source_appearance",""));e[-1].attempt_rank=rank_
			continue
		if changed:
			if not v.has(SKEY):v[SKEY]={}
			v[SKEY][id]={"turns":int(sk.turns),"percent":int(sk.percent),"scope":sk.scope}
			v[SKEY][id].merge(actor_proof(u,rank_))
			if id=="300067":v[SKEY][id].merge({"target_body":str(v.get("source_appearance","")),"target_seat":uid,"status_group":"buff507","tick_group":"NULL","source_turns":int(sk.get("source_turns",2)),"guide_turns":int(sk.get("guide_turns",2))},true)
			if uid==u.id:fresh_self=true
		var r=state(v,id);sim._ev(e,"buff" if id=="200007" else "debuff",u.id,uid,id,int(r.turns))
		e[-1].stat="incoming_reduction" if id=="200007" else "incoming_damage";e[-1].percent=int(r.percent);e[-1].refreshed=changed;e[-1].scope=str(r.scope);e[-1].merge(stored_proof(r))
		if id=="300067":e[-1].merge({"attempt_rank":rank_,"target_body":str(r.get("target_body",v.get("source_appearance",""))),"source_status_group":str(r.get("status_group","buff507")),"source_event_group":"NULL"},true)
	return fresh_self
static func incoming(v:Dictionary,id:String,n:int,conditional_physical:bool=true,ghost_pct:int=0,ghost_stack:String="strongest")->int:
	# Existing independent original Firecloud vulnerability and new Shura
	# status share only the strongest applicable incoming modifier.
	var old=int(v.get("hg_pct",10)) if int(v.get("hg_turns",0))>0 else 0
	var r=state(v,"300067");var curse=0
	if not r.is_empty() and (r.scope=="all_direct" or id in PHYSICAL or (conditional_physical and id in ["400306","400304"])):curse=int(r.percent)
	var rate=maxi(old,curse)
	if ghost_stack=="strongest":rate=maxi(rate,ghost_pct)
	var value=roundi(float(n)*(1.+.01*rate)) if rate>0 else n
	if ghost_stack=="multiplicative" and ghost_pct>0:value=roundi(float(value)*(1.+.01*ghost_pct))
	var cover=state(v,"200007")
	if value>0 and not cover.is_empty():value=maxi(1,roundi(float(value)*(1.-.01*int(cover.percent))))
	return value
