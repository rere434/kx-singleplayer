extends RefCounted
## Target-side battle-local layers. A real same-body receipt, not a seat/model
## alias, owns a state. Other existing skills retain their own pipelines.
const C=preload("res://game/pet_batch_art_contract.gd")
const Role=preload("res://game/role_creation.gd")
const J=preload("res://game/pet_journal.gd")
static func state(u:Dictionary,id:String)->Dictionary:
	var bag=u.get(C.STATUS,{});var s=bag.get(id,{}) if bag is Dictionary else {}
	if id not in C.STATUS_IDS or not s is Dictionary or s.get("skill")!=id or not Role._exact_int(s.get("rank"),1,9) or not C.policy_ok(s.get("policy")) or not C.runnable(id,int(s.rank),s.policy) or not Role._exact_int(s.get("turns"),1,C.duration(id,int(s.rank),s.policy)) or s.get("target")!=C.identity(u) or not s.get("source") is Dictionary:return {}
	if u.get("side")!=("ally" if id in C.POSITIVE else "enemy"):return {}
	var a=s.source;var sp=C.SPEC.get(a.get("type"),[])
	if sp.is_empty() or sp[0]!=id or a.get("body")!="monster_"+sp[2] or a.get("seat") not in ["pet1","pet2"] or not J.text_ok(a.get("uid")) or not J.text_ok(a.get("key")):return {}
	var q=C.row(id,int(s.rank));var pct=int(q.secondary_pct) if id in C.STRIKES else int(q.percent)
	if s.get("percent")!=pct or s.get("source_status_group")!=C.status_group(id) or s.get("source_event_group")!="NULL":return {}
	if id in C.STRIKES:
		if s.get("source_add_group")!=q.source_add_group or s.get("source_status_turns")!=q.source_status_turns or s.get("guide_turns")!=q.turns:return {}
		if id in C.DOT:
			if not Role._exact_int(s.get("basis"),1,1000000000) or s.get("basis_kind")!=("actual_initial_loss" if id==C.BITE else s.policy.dot_hp_basis):return {}
	return s
static func remove(u:Dictionary,id:String)->bool:
	if state(u,id).is_empty():return false
	u[C.STATUS].erase(id)
	if u[C.STATUS].is_empty():u.erase(C.STATUS)
	return true
static func clear(u:Dictionary)->void:u.erase(C.STATUS)
static func age(u:Dictionary,fresh:String="")->void:
	if not u.get(C.STATUS) is Dictionary:return
	for id in C.STATUS_IDS:
		var s=state(u,id)
		if s.is_empty():u[C.STATUS].erase(id);continue
		if id in C.DOT:continue # these expire once per independently recorded actual periodic packet
		if id!=fresh:s.turns-=1
		if s.turns<=0:u[C.STATUS].erase(id)
	if u[C.STATUS].is_empty():u.erase(C.STATUS)
static func round_amount(raw:float,mode:String)->int:
	return roundi(raw) if mode=="nearest" else floori(raw)
static func scale(s:Dictionary,n:int)->int:
	if s.is_empty() or n<=0:return n
	return clampi(round_amount(float(n)*(1.-.01*int(s.percent)),str(s.policy.rounding)),0,n)
static func reduce(u:Dictionary,n:int,scope:String="direct")->int:
	var s=state(u,C.SHIELD)
	if s.is_empty() or scope not in ["direct","periodic"] or (scope=="periodic" and s.policy.damage_scope=="direct_only"):return n
	return scale(s,n)
static func heal(u:Dictionary,n:int,scope:String="skill")->int:
	if n<=0:return n
	var boost=state(u,C.HEAL_BOOST)
	if not boost.is_empty() and (scope in ["skill","regen"] or scope in ["drain","medicine"] and boost.policy.heal_boost_scope=="all_living_recovery"):
		n=maxi(0,round_amount(float(n)*(1.+.01*int(boost.percent)),str(boost.policy.rounding)))
	var s=state(u,C.WOUND)
	if s.is_empty() or scope not in ["skill","regen","drain","medicine"] or (scope in ["drain","medicine"] and s.policy.heal_scope!="all_living_recovery"):return n
	return scale(s,n)
static func crit_chance(u:Dictionary,base:float)->float:
	var s=state(u,C.CRIT_BOOST)
	return base if s.is_empty() else clampf(base+.01*int(s.percent),0.,1.)
static func outgoing(u:Dictionary,v:Dictionary,id:String,n:int)->Dictionary:
	var s=state(u,C.DAMAGE_BOOST)
	# Literal-current-HP heaven cut and same-side confusion are not amplified.
	# Run once in the existing direct landing pipeline; never invoke _apply or
	# read this boost from periodic/reflect/HP-cost or recovery consumers.
	if s.is_empty() or n<=0 or id=="100027" or u.get("side")==v.get("side") or (s.policy.direct_boost_scope=="basic_only" and id!="attack"):return {}
	return {"before":n,"after":maxi(1,round_amount(float(n)*(1.+.01*int(s.percent)),str(s.policy.rounding))),"rank":int(s.rank),"percent":int(s.percent),"source":s.source.duplicate(true)}
static func defense(u:Dictionary,ignore:int=0,rounding:String="nearest")->float:
	var raw=float(u.get("def",0));var base=maxi(0,int(raw));var active=[]
	for id in C.DEFENSE:
		var s=state(u,id)
		if not s.is_empty():active.append(s)
	var boost=state(u,C.DEF_BOOST)
	if active.is_empty() and ignore==0 and boost.is_empty():return raw
	if not boost.is_empty():base=maxi(0,round_amount(raw*(1.+.01*int(boost.percent)),str(boost.policy.rounding)))
	if not active.is_empty():
		active.sort_custom(func(a,b):return int(a.percent)>int(b.percent))
		if active.all(func(q):return q.policy.defense_stack=="multiplicative"):
			for s in active:base=scale(s,base)
		else:base=scale(active[0],base)
	return maxi(0,round_amount(float(base)*(1.-.01*clampi(ignore,0,100)),rounding))
static func basis_now(u:Dictionary,s:Dictionary)->int:
	return int(u.max_hp) if s.get("basis_kind")=="current_maximum" else int(s.get("basis",0))
static func dot_request(u:Dictionary,s:Dictionary)->int:
	return maxi(0,round_amount(float(basis_now(u,s))*int(s.percent)*.01,str(s.policy.rounding)))
static func apply_strike(u:Dictionary,v:Dictionary,r:Dictionary,initial_loss:int)->Dictionary:
	var id=str(r.get("id",""))
	if id not in C.DEFENSE+C.DOT or initial_loss<=0 or u.hp<=0 or v.hp<=0 or v.side==u.side or not C.actor_ok(u,r) or not C.row_ok(r):return {}
	var n=int(r.rank);var old=state(v,id)
	var new_state={"skill":id,"rank":n,"percent":int(r.secondary_pct),"turns":C.duration(id,n,r.policy),"source":C.identity(u),"target":C.identity(v),"source_status_group":C.status_group(id),"source_event_group":"NULL","source_add_group":str(r.source_add_group),"source_status_turns":int(r.source_status_turns),"guide_turns":int(r.turns),"policy":r.policy.duplicate(true)}
	if id in C.DOT:
		new_state.basis=initial_loss if id==C.BITE else int(v.max_hp)
		new_state.basis_kind="actual_initial_loss" if id==C.BITE else str(r.policy.dot_hp_basis)
	var refreshed=old.is_empty() or r.policy.refresh=="replace"
	if not refreshed:
		refreshed=dot_request(v,new_state)>dot_request(v,old) if id in C.DOT else int(new_state.percent)>int(old.percent)
	if refreshed:
		if not v.get(C.STATUS) is Dictionary:v[C.STATUS]={}
		v[C.STATUS][id]=new_state
	var stored=state(v,id)
	return {"state":stored,"refreshed":refreshed} if not stored.is_empty() else {}
static func tick(sim,e:Array,u:Dictionary)->bool:
	if int(u.hp)<=0:return false
	for id in C.DOT:
		var s=state(u,id)
		if s.is_empty():continue
		var basis=basis_now(u,s);var request=dot_request(u,s);var hp=int(u.hp)
		var reduced=reduce(u,sim.core_reduce_damage(u,request),"periodic")
		var actual=clampi(reduced,0,hp);u.hp-=actual;s.turns-=1
		var proof={"art_scope":"owned_divine_batch","rank":int(s.rank),"phase":"batch_dot_tick","source_id":s.source.seat,"source_type":s.source.type,"source_body":s.source.body,"source_pet_uid":s.source.uid,"source_pet_key":s.source.key,"target_id":u.id,"target_body":s.target.body,"target_type":s.target.type,"target_pet_uid":s.target.uid,"target_pet_key":s.target.key,"percent":int(s.percent),"basis_kind":s.basis_kind,"hp_basis":basis,"requested_damage":request,"hp_before":hp,"hp_after":int(u.hp),"remaining_after":int(s.turns),"source_status_group":s.source_status_group,"source_event_group":"NULL"}
		sim._ev(e,"damage",str(s.source.seat),str(u.id),id,actual);e[-1].merge(proof,true)
		if int(u.hp)<=0:
			clear(u);sim._defeat(e,str(s.source.seat),u,id,proof)
			return true # even a same-body automatic revival does not grant another turn
		if s.turns<=0:
			u[C.STATUS].erase(id)
			if u[C.STATUS].is_empty():u.erase(C.STATUS)
	return false
static func label(u:Dictionary)->String:
	var out=PackedStringArray()
	for id in C.STATUS_IDS:
		var s=state(u,id)
		if not s.is_empty():
			var kind="减伤" if id==C.SHIELD else "减疗" if id==C.WOUND else "减防" if id in C.DEFENSE else "增疗" if id==C.HEAL_BOOST else "增防" if id==C.DEF_BOOST else "暴击" if id==C.CRIT_BOOST else "增伤" if id==C.DAMAGE_BOOST else "周期伤"
			out.append("%s %s%d%%/%d回合"%[C.FACT[id].name,kind,int(s.percent),int(s.turns)])
	return " · ".join(out)
