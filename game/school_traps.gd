extends RefCounted
const L=preload("res://game/school_trap_lessons.gd")
const Grid=preload("res://game/trap_grid.gd")
const Counter=preload("res://game/school_counter.gd")
const Resist=preload("res://game/control_resistance_bridge.gd")
const Family=preload("res://game/school_family_passives.gd")
const FROZEN="trap_frozen"
const BURN="trap_burning"
const IDS=[L.ICE,L.FIRE]
static func targets(sim,u:Dictionary,sk:Dictionary)->Array:
	var count_=sim.traps.values().filter(func(r):return r.owner==u.id and r.source_body==u.source_appearance).size()
	return [] if count_>=int(sk.max_active) or u.get("id")!="hero1" or u.get("source_type")=="yuan" else Grid.available(sim.units,sim.traps)
static func source_owner(u:Dictionary)->Dictionary:
	return {"id":str(u.id),"side":str(u.side),"source_appearance":str(u.source_appearance),"source_type":str(u.get("source_type","")),"hp":1}
static func metadata(r:Dictionary)->Dictionary:
	return {"cell":str(r.cell),"rank":int(r.rank),"source_body":str(r.source_body),"trap_groups":r.trap_groups.duplicate(),"status_group":str(r.status_group),"tick_group":str(r.tick_group),"owner":str(r.owner)}
static func place(sim,e:Array,u:Dictionary,tile:String,sk:Dictionary)->bool:
	if not tile in targets(sim,u,sk) or int(u.mp)<int(sk.cost):return false
	var r={"owner":str(u.id),"source_body":str(u.source_appearance),"owner_body":source_owner(u),"side":str(u.side),"skill":str(sk.id),"rank":int(sk.rank),"cell":tile,"ends_round":sim.round_no+int(sk.duration),"trap_groups":sk.trap_groups.duplicate(),"status_group":str(sk.status_group),"tick_group":str(sk.tick_group)}
	if sk.id==L.ICE:r.chance=int(sk.chance);r.freeze=int(sk.freeze)
	else:r.percent=int(sk.percent);r.cap=int(sk.cap);r.ticks=int(sk.ticks);r.duration_mode=str(sk.duration_mode)
	# Ground placement consumes MP and action once; no target hit.
	u.mp-=int(sk.cost);sim.traps[tile]=r
	sim._ev(e,"trap_place",u.id,tile,sk.id,int(sk.cost));e[-1].merge(metadata(r));e[-1].ends_round=r.ends_round;e[-1].source_route=sk.route_proof.duplicate(true)
	return true
static func clear(u:Dictionary)->void:
	u.erase(FROZEN);u.erase(BURN)
static func expire(sim,e:Array)->void:
	for tile in sim.traps.keys():
		var r=sim.traps[tile]
		if int(r.ends_round)>sim.round_no:continue
		sim._ev(e,"trap_expire",str(r.owner),tile,str(r.skill),0);e[-1].merge(metadata(r));sim.traps.erase(tile)
static func thaw(sim,e:Array,u:Dictionary)->void:
	var r=u.get(FROZEN,{})
	if not r is Dictionary or r.is_empty():return
	u.erase(FROZEN)
	sim._ev(e,"trap_thaw",str(u.id),str(u.id),L.ICE,0);e[-1].merge(metadata(r))
static func ice_resists(sim,e:Array,r:Dictionary,v:Dictionary)->bool:
	# M50 may supply the dedicated verified ice medicine. Its one combined
	# post-hit check replaces (never doubles) this current school check.
	var path=Resist.DRAUGHT
	if ResourceLoader.exists(path):
		var helper=load(path)
		if helper!=null and helper.get_script_method_list().any(func(m):return m.name=="resists_ice" and m.args.size()>=5):
			var school=Resist.school_pct(v);var officer=Resist.office_pct(v)
			var stop=helper.resists_ice(sim,e,r.owner_body,v,L.ICE,clampi(school+officer,0,100))
			if stop and officer>0:Resist.school_mark(e[-1],school,0,clampi(school+officer+int(e[-1].get("ice_draught_pct",0)),0,100),officer)
			return stop
	return Resist.school_negative(sim,e,r.owner_body,v,L.ICE)
static func harm(sim,e:Array,r:Dictionary,v:Dictionary,raw:int,phase:String)->int:
	if v.hp<=0:return 0
	var amount=Family.incoming(v,raw)
	# One actual trap HP loss per contact/tick, not attacker crit/outgoing
	# multipliers, normal missile hit rolls or a second original spell.
	if sim.has_method("core_reduce_damage"):amount=sim.core_reduce_damage(v,amount)
	var loss=mini(int(v.hp),maxi(0,load("res://game/pet_batch_art_effects.gd").reduce(v,amount,"periodic" if phase=="tick" else "direct")));v.hp-=loss
	sim._ev(e,"damage",str(r.owner),str(v.id),L.FIRE,loss);e[-1].merge(metadata(r));e[-1].phase=phase;e[-1].target_body=str(v.source_appearance)
	if v.hp<=0:
		clear(v)
		var first=e.size()
		if sim.has_method("_defeat"):sim._defeat(e,str(r.owner),v,L.FIRE)
		else:
			preload("res://game/school_recovery.gd").clear_on_revive(v)
			sim._ev(e,"defeat",str(r.owner),str(v.id),L.FIRE,0)
		# A same-body automatic revive still cancels this attack's move.
		for x in e.slice(first):
			if x.get("kind")=="defeat" and x.get("target")==v.id and x.get("skill")==L.FIRE:x.merge(metadata(r));x.phase=phase
	return loss
static func tick(sim,e:Array,v:Dictionary)->bool:
	var r=v.get(BURN,{})
	if not r is Dictionary or int(r.get("turns",0))<=0 or v.hp<=0:return false
	r.turns=int(r.turns)-1
	var at=e.size();harm(sim,e,r,v,int(r.power),"tick")
	if v.hp<=0 or int(r.turns)<=0:v.erase(BURN)
	return v.hp<=0 or e.slice(at).any(func(x):return x.kind=="defeat" and x.target==v.id)
static func trigger(sim,e:Array,r:Dictionary,v:Dictionary)->bool:
	sim._ev(e,"trap_trigger",str(r.owner),str(v.id),str(r.skill),0);e[-1].merge(metadata(r));e[-1].target_body=str(v.source_appearance)
	if r.skill==L.ICE:
		if sim.rng.randf()>=int(r.chance)*.01:
			sim._ev(e,"resist",str(r.owner),str(v.id),L.ICE,0);e[-1].merge(metadata(r));e[-1].reason="冰冻陷阱命中未成功";e[-1].chance_pct=int(r.chance);return false
		if ice_resists(sim,e,r,v):
			e[-1].merge(metadata(r));e[-1].chance_pct=int(r.chance);return false
		var freeze=r.duplicate(true);freeze.turns=1
		v[FROZEN]=freeze
		sim._ev(e,"freeze",str(r.owner),str(v.id),L.ICE,1);e[-1].merge(metadata(r));e[-1].chance_pct=int(r.chance);e[-1].current_attack_cancelled=true;e[-1].target_body=str(v.source_appearance)
		return true
	var raw=mini(int(r.cap),maxi(1,roundi(int(v.max_hp)*.01*int(r.percent))))
	var at=e.size();var loss=harm(sim,e,r,v,raw,"trap_trigger")
	if e.slice(at).any(func(x):return x.kind=="defeat" and x.target==v.id) or v.hp<=0 or not is_same(sim.units.get(v.id,{}),v):return true
	if loss<=0:return false
	# Only new burning state is resistible; original initial damage remains.
	if Resist.school_negative(sim,e,r.owner_body,v,L.FIRE):
		e[-1].merge(metadata(r));return false
	var previous=v.has(BURN)
	if sim.advanced_dot_config.get("burn_overlap")=="replace":
		var status=v.get("school_support_status",{})
		if status is Dictionary and status.has("500006"):
			previous=true;status.erase("500006")
			if status.is_empty():v.erase("school_support_status")
	var burn=r.duplicate(true);burn.turns=int(r.ticks);burn.power=raw
	v[BURN]=burn
	sim._ev(e,"debuff",str(r.owner),str(v.id),L.FIRE,int(burn.turns));e[-1].merge(metadata(r));e[-1].stat="trap_burn";e[-1].damage_per_turn=raw;e[-1].refreshed=previous;e[-1].target_body=str(v.source_appearance)
	return false
static func approach(sim,e:Array,u:Dictionary,target:Dictionary)->bool:
	if sim.traps.is_empty() or u.get(Counter.MELEE)!=true or u.get("side")==target.get("side"):return false
	var route=Grid.path(sim.units,str(u.id),str(target.id))
	if route.is_empty():return false
	var index=e.size()
	sim._ev(e,"trap_move",str(u.id),str(target.id),"attack",0)
	e[-1].source_body=str(u.source_appearance);e[-1].cells=[]
	for cell in route:
		e[index].cells.append(cell)
		var r=sim.traps.get(cell,{})
		if r.is_empty() or r.side==u.side:continue
		sim.traps.erase(cell)
		sim._ev(e,"trap_step",str(u.id),cell,str(r.skill),0);e[-1].merge(metadata(r));e[-1].stepping_body=str(u.source_appearance)
		if trigger(sim,e,r,u):
			e[index].cancelled=true;return true
	e[index].cancelled=false
	return false
