extends "res://game/trio_branch_lessons.gd"
## Source-bound actual hit -> per-recipient injury or actual HP-loss drain.
const Support=preload("res://game/school_support.gd")
const TIGER="400001"
const DRAIN="600003"
const COURSES={4:[TIGER],6:[DRAIN]}
const FACT={
	TIGER:{"name":"虎煞袭","level":75,"mp":43,"page":1,"pos":24,"pre":"400027","t":"enemy","targets":1,"percent":110,"uTarget":"1","hits":"1","interval":"300","tokens":["单个敌人内伤","110%伤害","初始伤害5%（最多50点）","持续3回合"],"description":"单敌实际普通伤害110%，之后其自身三个回合各再受首次实际HP损失的5%（最高50）。死亡或被祛邪时结束；单机重施只刷新，不叠加。"},
	DRAIN:{"name":"饮血之刃","level":76,"mp":85,"page":1,"pos":31,"pre":"600007","t":"enemy","targets":1,"percent":100,"uTarget":"1","hits":"1","interval":"0","tokens":["单个敌人造成100%的伤害","恢复所造成伤害5%的生命"],"description":"单敌实际普通伤害100%，按目标实际失去的HP恢复自身5%生命，不溢出、不从过杀/未实际造成的伤害重复吸取。"}
}
const CONFIG="res://rules/school_injury_policy.json"
const LOCAL="user://school_injury.local.json"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=5 or p.get("schema")!="kx.school-injury/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var a=JSON.parse_string(f.get_as_text())
		if not a is Dictionary:return {}
		for k in a:
			if k=="fees" and a.fees is Dictionary:
				for id in a.fees:
					if id not in FACT:return {}
					p.fees[id]=a.fees[id]
			elif k in ["enabled","refresh","rounding"]:p[k]=a[k]
			else:return {}
	if p.fees.size()!=FACT.size() or not p.get("enabled") is bool or not p.get("refresh") is bool or p.get("rounding") not in ["nearest","floor","ceil"]:return {}
	for id in FACT:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_injury(m)->Array:
	error="";status_files=[];status_stamps=[]
	var choices=COURSES.get(m.sid,[])
	if choices.is_empty():return []
	var p=settings()
	if p.is_empty() or not p.enabled:fail("本机内伤/饮血规则关闭或无效。");return []
	var id=choices[0];var d=FACT[id]
	if not m.rows.has(d.pre):fail("本机前置原课缺失。");return []
	if id==TIGER:
		var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
		var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if not f or f.get_length()>4*1024*1024:fail("缺原内伤状态表。");return []
		var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
		var required={"dwSkillID":"40000101","strStatusName":"虎煞袭","strStatusDesc":"攻击单体，并附加持续伤害","dwTurnAmount":"3","eIsGoodStatus":"0","strStatusEffect":"buff_542","strEventEffect":"beat_300"}
		for k in required:
			if cols.count(k)!=1:fail("原内伤状态字段缺失："+k);return []
		var n=0
		while f.get_position()<f.get_length():
			var line=f.get_line()
			if line.length()>32768:fail("原内伤状态行超长。");return []
			var a=line.split("\t")
			if a.size()<=cols.find("dwSkillID") or a[cols.find("dwSkillID")]!="40000101":continue
			n+=1
			if a.size()!=cols.size():fail("原内伤状态行不齐。");return []
			for k in required:
				if a[cols.find(k)]!=required[k]:fail("原内伤状态证据不符："+k);return []
		if n!=1:fail("原内伤状态行不唯一。");return []
		status_files.append(path);status_stamps.append(m.stamp(path))
	var r=load_entry(m,id,d,p)
	if r.is_empty():return []
	r.merge({"rounding":p.rounding,"refresh":p.refresh,"secondary_pct":5,"turns":3 if id==TIGER else 0,"cap":50 if id==TIGER else 0})
	if id==TIGER:r.status_group="buff_542";r.tick_group="beat_300"
	return [r]
static func percent_loss(loss:int,pct:int,mode:String)->int:
	var n=loss*pct*.01
	return floori(n) if mode=="floor" else ceili(n) if mode=="ceil" else roundi(n)
static func clear(u:Dictionary):
	var state=u.get(Support.SKEY,{})
	if state is Dictionary:
		state.erase(TIGER)
		if state.is_empty():u.erase(Support.SKEY)
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,id:String,sk:Dictionary):
	var first=e.size()
	sim._apply(e,u,v,id,maxi(1,roundi(sim._damage(u,v,1.)*.01*int(sk.percent))))
	# Real target-damage receipts, not final HP (may include automatic revive).
	# Guardian-diverted damage to an entirely different body never enters this amount.
	var actual=0;var defeated=false
	var provenance={"rank":int(sk.get("rank",1)),"source_id":str(u.id),"source_body":str(u.get("source_appearance","")),"source_appearance":str(u.get("source_appearance","")),"source_pet_key":str(u.get("source_pet_id","")),"source_pet_uid":str(u.get("assist_uid",""))}
	for event in e.slice(first):
		if event.skill!=id or event.target!=v.id:continue
		if event.kind=="damage" and event.actor==u.id:
			actual+=int(event.amount)
			if id==TIGER:event.merge(provenance,true);event.target_body=str(v.get("source_appearance",""));event.phase="initial"
		if event.kind=="defeat":defeated=true
	if id==DRAIN:
		var gain=mini(u.max_hp-u.hp,load("res://game/pet_batch_art_effects.gd").heal(u,percent_loss(actual,int(sk.secondary_pct),sk.rounding),"drain"))
		u.hp+=gain;sim._ev(e,"heal",u.id,u.id,id,gain);e[-1].phase="drain";e[-1].actual_initial_loss=actual
		return
	if v.hp<=0 or defeated:clear(v);return
	if actual<=0:return
	var prev=Support.state(v,TIGER);var added=prev.is_empty() or sk.refresh
	if added and preload("res://game/control_resistance_bridge.gd").school_negative(sim,e,u,v,id):return
	if added:
		if not v.has(Support.SKEY):v[Support.SKEY]={}
		v[Support.SKEY][TIGER]={"turns":int(sk.turns),"percent":int(sk.secondary_pct),"scope":"personal_turn","cap":int(sk.cap),"power":mini(int(sk.cap),percent_loss(actual,int(sk.secondary_pct),sk.rounding)),"initial_damage":actual,"status_group":str(sk.status_group),"tick_group":str(sk.tick_group)}
		v[Support.SKEY][TIGER].merge(provenance,true)
	var now=Support.state(v,TIGER)
	sim._ev(e,"debuff",u.id,v.id,TIGER,int(now.turns));e[-1].stat="internal_injury";e[-1].damage_per_turn=int(now.power);e[-1].refreshed=added
	for key in provenance:e[-1][key]=now.get(key,provenance[key])
	e[-1].target_body=str(v.get("source_appearance",""));e[-1].source_status_group=str(now.get("status_group","buff_542"));e[-1].source_event_group=str(now.get("tick_group","beat_300"))
static func tick(sim,e:Array,v:Dictionary)->bool:
	# Stored source rank percentage/cap of actual first HP loss. Each later real
	# loss applies only the victim's independent Dao and family damage reductions.
	# No repeated outgoing, physical, gem, guard or vulnerability calculation.
	if int(v.hp)<=0:return false
	var r=Support.state(v,TIGER)
	if r.is_empty():return false
	var source_id=str(r.source_id);var source_body=str(r.source_body)
	var loss=mini(int(v.hp),load("res://game/pet_batch_art_effects.gd").reduce(v,sim.core_reduce_damage(v,int(r.power)),"periodic"));v.hp-=loss
	sim._ev(e,"damage",source_id,v.id,TIGER,loss);e[-1].phase="tick";e[-1].source_body=source_body
	for key in ["rank","source_id","source_body","source_appearance","source_pet_key","source_pet_uid"]:e[-1][key]=r.get(key,1 if key=="rank" else str(r.get("source_body","")) if key=="source_appearance" else "")
	e[-1].target_body=str(v.get("source_appearance",""));e[-1].source_status_group=str(r.get("status_group","buff_542"));e[-1].source_event_group=str(r.get("tick_group","beat_300"))
	r.turns=int(r.turns)-1
	if v.hp<=0:
		sim._defeat(e,source_id,v,TIGER,{"phase":"tick","source_body":source_body})
		return true
	elif r.turns<=0:clear(v)
	return false
