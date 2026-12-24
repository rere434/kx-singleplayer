extends "res://game/trio_branch_lessons.gd"
## The two Shura negative statuses depend on the actually struck body and
## persist for the recipient's own turns, independent of the original caster.
const Support=preload("res://game/school_support.gd")
const Aid=preload("res://game/school_assistance.gd")
const Family=preload("res://game/school_family_passives.gd")
const GROUP="300072"
const BLOOD="300042"
const POISON_IDS=[GROUP,BLOOD]
const FACT={
	GROUP:{"name":"群魔袭","level":34,"mp":16,"page":1,"pos":5,"pre":"300054","t":"enemy","targets":1,"percent":55,"uTarget":"4","hits":"2","interval":"1500","tokens":["召唤幻兽或婴儿协助自己","攻击力只有原来的55%","初始伤害5%的伤害","持续3回合","20星可以攻击3个"],"description":"当前本机真实出征主将协同，实际普通伤害55%，受击者后3次个人回合再损失首次实际HP损失的5%。10星2个、20星3个；低于10星可配，默认1。原画面2拍不重复结算。"},
	BLOOD:{"name":"血毒术","level":44,"mp":32,"page":1,"pos":4,"pre":GROUP,"t":"enemy","targets":1,"percent":10,"uTarget":"1","hits":"1","interval":"500","tokens":["总生命10%的伤害（上限7000）","后面的3回合持续受到此伤害"],"description":"选一名活敌，按其施法时最大HP的10%立即攻击（上限7000），并在其后3次个人回合各受同一基础伤害；本机减伤独立一次。死亡或祛邪解除；重施刷新。"}
}
const EXPECT={
	GROUP:{"strStatusName":"群魔袭","strStatusDesc":"每回合造成初始伤害5%的伤害，持续3回合。","dwTurnAmount":"3","eIsGoodStatus":"0","strStatusEffect":"Eud_Skill_sy_2","strEventEffect":"NULL"},
	BLOOD:{"strStatusName":"血毒术","strStatusDesc":"令单个对手中毒，持续损失HP","dwTurnAmount":"3","eIsGoodStatus":"0","strStatusEffect":"buff_542","strEventEffect":"NULL"}
}
const CONFIG="res://rules/school_poison_policy.json"
const LOCAL="user://school_poison.local.json"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=7 or p.get("schema")!="kx.school-poison/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k=="fees" and o.fees is Dictionary:
				for id in o.fees:
					if id not in POISON_IDS:return {}
					p.fees[id]=o.fees[id]
			elif k in ["enabled","base_targets","refresh","rounding","blood_basis"]:p[k]=o[k]
			else:return {}
	if p.fees.size()!=POISON_IDS.size() or not p.get("enabled") is bool or not p.get("refresh") is bool or p.get("rounding") not in ["nearest","floor","ceil"] or p.get("blood_basis") not in ["cast_max_hp","actual_loss"] or not Base.uint(p.get("base_targets"),2) or int(p.base_targets)<1:return {}
	for id in POISON_IDS:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_poison(m)->Array:
	error="";status_files=[];status_stamps=[]
	if m.sid!=3:return []
	var p=settings()
	if p.is_empty() or not p.enabled:fail("本机群魔/血毒关闭或规则无效。");return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:fail("缺原群魔/血毒状态表。");return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var rs={}
	if cols.count("dwSkillID")!=1:fail("缺原状态表ID。");return []
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:fail("原状态表行过长。");return []
		var a=line.split("\t");if a.size()<=cols.find("dwSkillID"):continue
		var id=a[cols.find("dwSkillID")]
		if id in ["30007201","30004201"]:rs[id]=a if not rs.has(id) and a.size()==cols.size() else []
	var out=[];var problems=[]
	for id in POISON_IDS:
		var d=FACT[id]
		if not m.rows.has(d.pre) and not out.any(func(x):return x.id==d.pre):problems.append(id+" 前置原课未证");continue
		var row=rs.get(id+"01",[]);var ok=row.size()==cols.size()
		if ok:
			for k in EXPECT[id]:
				if cols.count(k)!=1 or row[cols.find(k)]!=EXPECT[id][k]:ok=false
		if not ok:problems.append(id+" 原状态不符");continue
		var r=load_entry(m,id,d,p)
		if r.is_empty():problems.append(id+" "+error);continue
		r.merge({"turns":3,"cap":7000 if id==BLOOD else 0,"secondary_pct":5 if id==GROUP else 10,"base_targets":int(p.base_targets),"refresh":p.refresh,"rounding":p.rounding,"blood_basis":p.blood_basis,"status_group":EXPECT[id].strStatusEffect,"tick_group":"NULL"})
		out.append(r)
	if not out.is_empty():status_files.append(path);status_stamps.append(m.stamp(path))
	error="；".join(problems);return out
static func target_count(stars:int,base_:int)->int:
	if stars<0:return 0
	return 3 if stars>=20 else 2 if stars>=10 else base_
static func variant(sim,row:Dictionary)->Dictionary:
	var r=row.duplicate(true);var pet=Aid.main_pet(sim)
	r.targets=target_count(int(pet.assist_stars),int(r.base_targets)) if not pet.is_empty() else 0
	r.description+=" 当前主将%s。"%("无可核在场活体" if pet.is_empty() else "%s · %d本机星 · 最多%d目标"%[pet.name,pet.assist_stars,r.targets])
	return r
static func rounded(n:float,mode:String)->int:
	return floori(n) if mode=="floor" else ceili(n) if mode=="ceil" else roundi(n)
static func clear(u:Dictionary)->void:
	var states=u.get(Support.SKEY,{})
	if not states is Dictionary:return
	for id in POISON_IDS:states.erase(id)
	if states.is_empty():u.erase(Support.SKEY)
static func _remove(v:Dictionary,id:String)->void:
	var states=v.get(Support.SKEY,{})
	if states is Dictionary:
		states.erase(id)
		if states.is_empty():v.erase(Support.SKEY)
static func cast(sim,e:Array,u:Dictionary,id:String,target:String,legal:Array,sk:Dictionary)->void:
	var who=u;var picks=[target];var rank_=int(sk.get("rank",1))
	if id==GROUP:
		who=Aid.main_pet(sim)
		if who.is_empty():return
		for uid in legal:
			if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
		e[-1].merge({"main_pet_id":who.id,"main_pet_key":who.source_pet_id,"main_pet_uid":str(who.get("assist_uid","")),"main_pet_appearance":str(who.source_appearance),"main_pet_stars":int(who.assist_stars),"target_count":picks.size(),"assist_actor":who.id})
	e[-1].merge(Support.actor_proof(u,rank_),true)
	e[-1].merge({"poison_targets":picks.duplicate(),"target_count":picks.size(),"target_body":str(sim.units[target].get("source_appearance",""))},true)
	for uid in picks:
		var v:Dictionary=sim.units[uid]
		var raw=maxi(1,rounded(sim._damage(who,v,1.)*.01*int(sk.percent),sk.rounding)) if id==GROUP else clampi(rounded(float(v.max_hp)*.01*int(sk.percent),sk.rounding),1,int(sk.cap))
		var first=e.size();sim._apply(e,who,v,id,raw)
		var actual=0;var died=false
		var proof=Support.actor_proof(who,rank_)
		proof.merge({"target_body":str(v.get("source_appearance","")),"phase":"initial"},true)
		for evt in e.slice(first):
			if evt.get("target")!=uid or evt.get("actor")!=who.id:continue
			if evt.get("skill")!=id and evt.get("incoming_skill")!=id:continue
			if evt.kind in ["damage","defeat","evade"]:evt.merge(proof,true)
			if evt.kind=="damage" and evt.get("skill")==id:actual+=int(evt.amount)
			if evt.kind=="defeat" and evt.get("skill")==id:died=true
		# No status survives a defeat/automatic revival or a different replacement.
		if died or v.hp<=0 or not is_same(v,sim.units.get(uid,{})):_remove(v,id);continue
		if actual<=0:continue
		var prev=Support.state(v,id);var updated=prev.is_empty() or sk.refresh
		if updated and ((preload("res://game/control_resistance_bridge.gd").resists_poison(sim,e,who,v,id)) if id==BLOOD else preload("res://game/control_resistance_bridge.gd").school_negative(sim,e,who,v,id)):
			e[-1].merge(proof,true);e[-1].attempt_rank=rank_
			continue
		var power=rounded(float(actual)*.01*int(sk.secondary_pct),sk.rounding) if id==GROUP else raw if sk.blood_basis=="cast_max_hp" else actual
		if updated:
			if id==BLOOD and sim.advanced_dot_config.get("poison_overlap")=="replace":_remove(v,"300043")
			if not v.has(Support.SKEY):v[Support.SKEY]={}
			v[Support.SKEY][id]={"turns":int(sk.turns),"percent":int(sk.secondary_pct),"scope":"personal_turn","cap":int(sk.cap),"power":power,"initial_damage":actual,"status_group":str(sk.get("status_group",EXPECT[id].strStatusEffect)).to_lower(),"tick_group":"NULL","target_body":str(v.get("source_appearance","")),"target_seat":uid}
			v[Support.SKEY][id].merge(Support.actor_proof(who,rank_),true)
		var state=Support.state(v,id)
		sim._ev(e,"debuff",str(who.id),uid,id,int(state.turns));e[-1].stat="group_injury" if id==GROUP else "blood_poison";e[-1].damage_per_turn=int(state.power);e[-1].refreshed=updated
		e[-1].merge(Support.stored_proof(state),true)
		e[-1].merge({"target_body":str(state.get("target_body",v.get("source_appearance",""))),"attempt_rank":rank_,"source_status_group":str(state.get("status_group",EXPECT[id].strStatusEffect)).to_lower(),"source_event_group":"NULL"},true)
static func tick(sim,e:Array,v:Dictionary)->bool:
	if v.hp<=0:return false
	for id in POISON_IDS:
		var r=Support.state(v,id)
		if r.is_empty():continue
		if r.has("rank") and (r.get("target_body")!=str(v.get("source_appearance","")) or r.get("target_seat")!=v.id):
			_remove(v,id);continue
		var raw=int(r.power)
		# One centralized personal mitigation applies both family and Dao. Never
		# multiply the already-derived outgoing wound or apply sea reduction twice.
		var after=sim.core_reduce_damage(v,raw)
		var loss=mini(int(v.hp),load("res://game/pet_batch_art_effects.gd").reduce(v,after,"periodic"));v.hp-=loss
		sim._ev(e,"damage",str(r.source_id),str(v.id),id,loss)
		var meta={"phase":"tick","source_body":str(r.source_body),"source_pet_key":str(r.source_pet_key),"source_pet_uid":str(r.source_pet_uid)}
		if r.has("rank"):
			meta.merge(Support.stored_proof(r),true)
			meta.merge({"target_body":str(r.target_body),"source_status_group":str(r.status_group),"source_event_group":str(r.tick_group)},true)
		e[-1].merge(meta)
		r.turns=int(r.turns)-1
		if v.hp<=0:
			clear(v)
			var at=e.size()
			sim._defeat(e,str(r.source_id),v,id)
			for event in e.slice(at):
				if event.kind=="defeat" and event.target==v.id and event.skill==id:event.merge(meta)
			return true # Same body may have auto-revived; both toxins already cleared.
		if r.turns<=0:_remove(v,id)
	return false
