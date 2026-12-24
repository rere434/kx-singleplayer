extends RefCounted
const Lessons=preload("res://game/school_advanced_dot_lessons.gd")
const Support=preload("res://game/school_support.gd")
const Family=preload("res://game/school_family_passives.gd")
const Resist=preload("res://game/control_resistance_bridge.gd")
const IDS=[Lessons.POISON,Lessons.ARROW]
static func remove(u:Dictionary,id:String)->void:
	var a=u.get(Support.SKEY,{})
	if not a is Dictionary:return
	a.erase(id)
	if a.is_empty():u.erase(Support.SKEY)
static func clear(u:Dictionary)->void:
	for id in IDS:remove(u,id)
static func cast(sim,e:Array,u:Dictionary,id:String,target:String,legal:Array,sk:Dictionary)->void:
	var poison=id==Lessons.POISON;var picks=[target]
	for uid in legal:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	for uid in picks:
		var v=sim.units[uid]
		if v.hp<=0:continue
		var raw=mini(int(sk.cap),maxi(1,roundi(int(v.max_hp)*int(sk.percent)*.01))) if poison else maxi(1,roundi(sim._damage(u,v,1.)*.01*int(sk.percent)))
		var first=e.size()
		sim._apply(e,u,v,id,raw)
		var actual=0;var died=false
		for z in e.slice(first):
			if z.get("target")!=v.id or z.get("skill")!=id:continue
			if z.kind=="defeat":died=true
			if z.kind=="damage" and z.actor==u.id:
				actual+=int(z.amount);z.merge(Support.actor_proof(u,int(sk.rank)));z.phase="initial";z.target_body=str(v.source_appearance)
		if died or v.hp<=0 or not is_same(sim.units.get(uid,{}),v) or actual<=0:continue
		# The original poison contact deals real damage before a separate
		# resistance check; verified anti-poison and Golden Body share one.
		if poison:
			if Resist.resists_poison(sim,e,u,v,id):
				e[-1].merge(Support.actor_proof(u,int(sk.rank)));continue
		else:
			if int(sk.burn_chance)<=0 or (int(sk.burn_chance)<100 and sim.rng.randf()>=int(sk.burn_chance)*.01):
				sim._ev(e,"resist",u.id,v.id,id,0);e[-1].merge(Support.actor_proof(u,int(sk.rank)));e[-1].reason="本机灼烧施加未成功";continue
			if Resist.school_negative(sim,e,u,v,id):
				e[-1].merge(Support.actor_proof(u,int(sk.rank)));continue
		var replaced=not Support.state(v,id).is_empty()
		var value=raw if poison and sk.basis=="cast_max_hp" else actual if poison else mini(int(sk.cap),roundi(actual*.01*int(sk.burn_pct)))
		if value<=0:continue
		if not v.get(Support.SKEY,{}) is Dictionary:continue
		if poison and sk.overlap=="replace":
			replaced=replaced or not Support.state(v,"300042").is_empty();remove(v,"300042")
		if not poison and sk.overlap=="replace":
			replaced=replaced or v.has("trap_burning");v.erase("trap_burning")
		if not v.has(Support.SKEY):v[Support.SKEY]={}
		var r={"turns":int(sk.turns),"percent":int(sk.percent if poison else sk.burn_pct),"scope":"personal_turn","power":value,"cap":int(sk.cap),"initial_damage":actual,"status_group":str(sk.status_group),"tick_group":str(sk.tick_group)}
		r.merge(Support.actor_proof(u,int(sk.rank)))
		v[Support.SKEY][id]=r
		sim._ev(e,"debuff",u.id,v.id,id,int(r.turns));e[-1].merge(Support.stored_proof(r));e[-1].merge({"stat":"area_poison" if poison else "arrow_burn","damage_per_turn":value,"initial_damage":actual,"refreshed":replaced,"source_status_group":r.status_group,"source_event_group":r.tick_group,"target_body":str(v.source_appearance)})
static func tick(sim,e:Array,v:Dictionary)->bool:
	if v.hp<=0:return false
	for id in IDS:
		var r=Support.state(v,id)
		if r.is_empty():continue
		var amount=Family.incoming(v,int(r.power))
		if sim.has_method("core_reduce_damage"):amount=sim.core_reduce_damage(v,amount)
		var actual=mini(int(v.hp),maxi(0,load("res://game/pet_batch_art_effects.gd").reduce(v,amount,"periodic")));v.hp-=actual
		sim._ev(e,"damage",str(r.source_id),str(v.id),id,actual);e[-1].merge(Support.stored_proof(r));e[-1].merge({"phase":"tick","source_status_group":r.status_group,"source_event_group":r.tick_group,"target_body":str(v.source_appearance)})
		r.turns=int(r.turns)-1
		if v.hp<=0:
			clear(v)
			var first=e.size()
			if sim.has_method("_defeat"):sim._defeat(e,str(r.source_id),v,id)
			else:
				preload("res://game/school_recovery.gd").clear_on_revive(v);sim._ev(e,"defeat",str(r.source_id),str(v.id),id,0)
			for z in e.slice(first):
				if z.kind=="defeat" and z.target==v.id and z.skill==id:z.merge(Support.stored_proof(r));z.phase="tick"
			return true
		if int(r.turns)<=0:remove(v,id)
	return false
static func money_bonus(base:int,permille:int,mode:String)->int:
	var a=float(base)*permille*.001
	return floori(a) if mode=="floor" else ceili(a) if mode=="ceil" else roundi(a)
