extends RefCounted
## The actual support action uses already validated same-individual rows.
## All consumers observe applied source identity, and resource effects never
## manufacture an HP event or a new action or use the caster as its own target.
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const Dispel=preload("res://game/pet_batch_dispel.gd")
const Strikes=preload("res://game/pet_batch_strikes.gd")
const Role=preload("res://game/role_creation.gd")
static func actual_monster(sim,v:Dictionary)->bool:
	var sid=str(v.get("source_type",""))
	return v.get("side")=="enemy" and v.get("original_monster_target",false)==true and v.get("original_monster_type","")==sid and not sid.is_empty() and str(v.get("source_pet_id","")).is_empty() and sim.book.pet_arts.monster_types.has(sid)
static func stat(id:String)->String:
	return {C.HEAL_BOOST:"received_healing_increase",C.DEF_BOOST:"defense_increase",C.CRIT_BOOST:"critical_probability_points",C.DAMAGE_BOOST:"outgoing_direct_damage_increase"}.get(id,"")
static func cast(sim,e:Array,u:Dictionary,target:String,r:Dictionary,picks:Array)->String:
	var id:String=r.id;var act=e[-1];var n=int(r.rank);var fresh=""
	act.merge({"support_targets":picks.duplicate(),"effective_target_cap":C.target_cap(r,r.policy),"source_status_group":r.source_status_group,"source_event_group":"NULL","source_status_turns":C.source_duration(id,n),"source_visual_beats":1},true)
	if id==C.PURIFY:
		act.merge({"source_mode":r.policy.purify_mode,"guide_targets":r.guide_targets,"client_targets":r.targets,"monster_pct":r.monster_pct,"chance_mode":r.policy.purify_chance},true)
	if id==C.MANA_DRAIN:
		act.merge({"source_mode":r.policy.mana_drain_mode,"guide_mp_amount":r.guide_mp_amount,"source_mp_amount":r.source_mp_amount,"effective_mp_amount":C.mana_amount(r,r.policy)},true)
	if id==C.MANA_RESTORE:act.merge({"effective_mp_amount":int(r.percent),"source_camera":r.source_camera.duplicate(true),"exclude_caster":true},true)
	var shared=sim.rng.randi_range(1,100) if id==C.PURIFY and r.policy.purify_chance=="shared" else 0
	for key in picks:
		var v=sim.units[key]
		if u.hp<=0 or v.hp<=0:continue
		var mark=Strikes.proof(u,v,r)
		if id==C.PURIFY:
			var monster=actual_monster(sim,v)
			var chance=int(r.monster_pct if monster else r.percent)
			var roll=shared if shared>0 else int(sim.rng.randi_range(1,100))
			var ok=roll<=chance;var before=Dispel.removable(v);var removed=Dispel.remove_known(v) if ok else []
			sim._ev(e,"dispel" if ok else "resist",u.id,v.id,id,removed.size())
			e[-1].merge(mark,true);e[-1].merge({"chance_pct":chance,"roll":roll,"success":ok,"source_mode":r.policy.purify_mode,"target_is_original_monster":monster,"original_monster_type":str(v.source_type) if monster else "","available_positive":before,"removed":removed},true)
			continue
		if id in [C.MANA_RESTORE,C.MANA_DRAIN]:
			var gain=id==C.MANA_RESTORE
			if gain and v.id==u.id:continue
			var before=int(v.mp);var maximum=int(v.max_mp);var nominal=C.mana_amount(r,r.policy)
			var amount=clampi(nominal,0,maxi(0,maximum-before) if gain else before)
			v.mp=before+amount if gain else before-amount
			sim._ev(e,"restore_mp" if gain else "drain_mp",u.id,v.id,id,amount)
			e[-1].merge(mark,true);e[-1].merge({"before_mp":before,"after_mp":int(v.mp),"max_mp":maximum,"requested_mp_amount":nominal,"source_mode":str(r.policy.mana_drain_mode) if not gain else "source_agree","source_status_turns":0,"source_status_group":"NULL","source_event_group":"NULL"},true)
			continue
		if id not in C.BOOST:continue
		var old=E.state(v,id);var changed=old.is_empty() or r.policy.refresh=="replace" or int(r.percent)>int(old.percent)
		if changed:
			if not v.get(C.STATUS) is Dictionary:v[C.STATUS]={}
			v[C.STATUS][id]={"skill":id,"rank":n,"percent":int(r.percent),"turns":2,"source":C.identity(u),"target":C.identity(v),"source_status_group":C.status_group(id),"source_event_group":"NULL","policy":r.policy.duplicate(true)}
			if key==u.id:fresh=id
		var stored=E.state(v,id)
		if stored.is_empty():continue
		sim._ev(e,"buff",u.id,v.id,id,int(stored.turns))
		e[-1].merge(mark,true);e[-1].merge({"attempt_rank":n,"rank":int(stored.rank),"percent":int(stored.percent),"refreshed":changed,"stat":stat(id),"status_source":stored.source.duplicate(true),"source_status_group":stored.source_status_group,"source_event_group":"NULL"},true)
	return fresh
