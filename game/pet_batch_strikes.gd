extends RefCounted
## Shared controlled strike algorithms. All use the actual current bodies and
## one source/cost transaction; original visual hit count is not damage count.
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const F=preload("res://game/local_battle_formation.gd")
const FB=preload("res://game/frontback.gd")
const Resist=preload("res://game/control_resistance_bridge.gd")
static func proof(u:Dictionary,v:Dictionary,r:Dictionary)->Dictionary:
	return {"art_scope":"owned_divine_batch","rank":r.rank,"source_id":u.id,"source_body":u.source_appearance,"source_type":u.source_type,"source_pet_uid":u.birth_source_uid,"source_pet_key":u.source_pet_id,"target_id":v.id,"target_body":v.source_appearance,"target_type":v.source_type,"target_pet_uid":str(v.get("birth_source_uid","")),"target_pet_key":str(v.get("source_pet_id","")),"percent":r.percent}
static func slot_index(slot:String)->int:
	return int(slot.trim_prefix("enemy")) if slot.begins_with("enemy") and slot.trim_prefix("enemy").is_valid_int() else 10000
static func rows(sim)->Dictionary:
	var count=sim.units.keys().filter(func(k):return str(k).begins_with("enemy")).size()
	var sizes=F.row_sizes(count) if count>=6 else []
	# Existing two diagonal local seats are genuinely different depth, and the
	# optional third is further forward. Use this explicit local layout rather
	# than making the unknown source uArea10103 an inferred original grid.
	if count==1:sizes=[1]
	elif count==2:sizes=[1,1]
	elif count==3:sizes=[2,1]
	elif sizes.is_empty():
		var left=count
		while left>0:sizes.append(mini(2,left));left-=2
	var out={};var n=1
	for j in sizes.size():
		for col in sizes[j]:
			out["enemy"+str(n)]={"row":j,"column":col*2-(int(sizes[j])-1),"front":j==sizes.size()-1};n+=1
	return out
static func front_eligible(sim,uid:String)->bool:
	var v=sim.units.get(uid,{});var row=rows(sim).get(FB.slot(v),{})
	return v.get("side")=="enemy" and v.get("hp",0)>0 and row.get("front",false)
static func breath_targets(sim,target:String,pool:Array)->Array:
	var pos=rows(sim);var center=pos.get(FB.slot(sim.units[target]),{})
	if not center.get("front",false):return []
	var rear=[]
	for k in pool:
		if k==target:continue
		var slot=FB.slot(sim.units[k]);var q=pos.get(slot,{})
		if q.get("row",-2)==int(center.row)-1:rear.append(k)
	rear.sort_custom(func(a,b):
		var aa=pos[FB.slot(sim.units[a])];var bb=pos[FB.slot(sim.units[b])]
		var da=absi(int(aa.column)-int(center.column));var db=absi(int(bb.column)-int(center.column))
		return da<db if da!=db else slot_index(FB.slot(sim.units[a]))<slot_index(FB.slot(sim.units[b])))
	return [target]+rear.slice(0,1)
static func strike(sim,e:Array,u:Dictionary,v:Dictionary,r:Dictionary,pct:float,step:int,phase:String,ignored:int=0)->Dictionary:
	if u.hp<=0 or v.hp<=0 or u.side==v.side:return {"landed":false,"loss":0,"defeated":false}
	var before=int(v.hp);var defense=E.defense(v,ignored,str(r.policy.rounding))
	var raw=int(sim._damage(u,v,1.,{},ignored,str(r.policy.rounding)))
	var wanted=maxi(1,E.round_amount(float(raw)*pct*.01,str(r.policy.rounding)))
	var first=e.size()
	var landed=sim._apply(e,u,v,str(r.id),wanted,1)
	var mark=proof(u,v,r);var loss=0;var died=false
	mark.merge({"strike_index":step,"strike_phase":phase,"nominal_percent":pct,"normal_hit_baseline":raw,"requested_damage":wanted,"hp_before":before,"defense_before":v.get("def",0),"effective_defense":defense,"ignore_defense_pct":ignored,"source_visual_beats":1},true)
	for event in e.slice(first):
		if event.get("actor")!=u.id or event.get("target")!=v.id:continue
		if event.get("skill")==r.id and event.get("kind") in ["damage","defeat"] or event.get("kind")=="evade" and event.get("incoming_skill")==r.id:
			if event.kind=="damage":loss+=int(event.amount)
			if event.kind=="defeat":died=true
			event.merge(mark,true)
			event.hp_after=0 if event.kind=="defeat" else before if event.kind=="evade" else maxi(0,before-loss)
	return {"landed":landed,"loss":loss,"defeated":died}
static func status(sim,e:Array,u:Dictionary,v:Dictionary,r:Dictionary,result:Dictionary)->void:
	if int(result.loss)<=0 or result.defeated or u.hp<=0 or v.hp<=0:return
	var mark=proof(u,v,r)
	if Resist.school_negative(sim,e,u,v,str(r.id)):
		e[-1].merge(mark,true)
		e[-1].attempt_rank=r.rank
		return
	var updated=E.apply_strike(u,v,r,int(result.loss))
	if updated.is_empty():return
	var st=updated.state
	sim._ev(e,"debuff",u.id,v.id,str(r.id),int(st.turns))
	e[-1].merge(mark,true)
	e[-1].merge({"attempt_rank":r.rank,"rank":int(st.rank),"percent":int(st.percent),"refreshed":updated.refreshed,"stat":"defense_reduction" if r.id in C.DEFENSE else "divine_periodic_damage","status_source":st.source.duplicate(true),"source_status_group":st.source_status_group,"source_event_group":"NULL","source_add_group":st.source_add_group,"source_status_turns":st.source_status_turns,"guide_turns":st.guide_turns,"basis_kind":str(st.get("basis_kind","")),"basis":int(st.get("basis",0)),"initial_damage":int(result.loss)},true)
static func proc(sim,e:Array,u:Dictionary,v:Dictionary,r:Dictionary,chance:int,roll:int,phase:String,step:int)->void:
	sim._ev(e,"divine_proc",u.id,v.id,str(r.id),1 if roll<=chance else 0)
	e[-1].merge(proof(u,v,r),true);e[-1].merge({"strike_phase":phase,"strike_index":step,"chance_pct":chance,"roll":roll,"success":roll<=chance},true)
static func cast(sim,e:Array,u:Dictionary,target:String,r:Dictionary,picks:Array)->void:
	var cast_event=e[-1] # stable reference; subsequent appended events never overwrite the actual source cast receipt
	cast_event.merge({"secondary_pct":r.secondary_pct,"source_status_turns":r.source_status_turns,"guide_turns":r.turns,"source_add_group":r.source_add_group,"attack_attempts":0,"source_target_cap":r.targets},true)
	var id:String=r.id;var v:Dictionary=sim.units[target]
	if id==C.TRIPLE:
		var draw=sim.rng.randi_range(1,100);var chance=int(r.secondary_pct);var success=draw<=chance
		proc(sim,e,u,v,r,chance,draw,"triple_proc",0)
		cast_event.merge({"proc_roll":draw,"proc_chance":chance,"proc_success":success,"planned_hits":3 if success else 1 if r.policy.triple_failure=="ordinary_single" else 0},true)
		for i in range(1,int(cast_event.planned_hits)+1):
			if u.hp<=0 or v.hp<=0:break
			cast_event.attack_attempts+=1
			var result=strike(sim,e,u,v,r,float(r.percent) if success else 100.0,i,"triple")
			if result.defeated:break
		return
	if id==C.LIGHTNING:
		var cap=int(r.targets)+(1 if r.policy.chain_cap=="additional" else 0)
		var active=picks.duplicate();var pct=float(r.percent)
		cast_event.merge({"batch_targets":active,"target_count":active.size(),"chain_cap":cap,"chain_attenuation_pct":r.secondary_pct,"chain_success_pct":50},true)
		for i in range(1,cap+1):
			if int(u.hp)<=0 or int(v.hp)<=0:break
			cast_event.attack_attempts+=1
			var result=strike(sim,e,u,v,r,pct,i,"lightning")
			if i>=cap or u.hp<=0 or (r.policy.chain_requires_hit and int(result.loss)<=0):break
			var remaining=sim.units.keys().filter(func(k):return sim.units[k].side!=u.side and sim.units[k].hp>0 and k not in active)
			if remaining.is_empty():break
			var draw=sim.rng.randi_range(1,100)
			proc(sim,e,u,v,r,50,draw,"chain_proc",i)
			if draw>50:break
			remaining.sort_custom(func(a,b):return slot_index(FB.slot(sim.units[a]))<slot_index(FB.slot(sim.units[b])))
			var key=remaining[sim.rng.randi_range(0,remaining.size()-1)]
			active.append(key);cast_event.target_count=active.size();v=sim.units[key];pct*=1.-.01*int(r.secondary_pct)
		return
	if id==C.BREATH:
		cast_event.merge({"rear_pct":r.rear_pct,"guide_rear_count":r.guide_rear_count,"rear_mode":r.policy.breath_mode},true)
		for i in picks.size():
			if u.hp<=0:break
			var victim=sim.units[picks[i]]
			if victim.hp<=0:continue
			cast_event.attack_attempts+=1
			var result=strike(sim,e,u,victim,r,float(r.percent if i==0 else r.rear_pct),i+1,"front" if i==0 else "rear")
			status(sim,e,u,victim,r,result)
		return
	cast_event.attack_attempts=1
	var outcome=strike(sim,e,u,v,r,float(r.policy.puncture_damage_pct if id==C.PUNCTURE else r.percent),1,"initial",int(r.percent) if id==C.PUNCTURE else 0)
	status(sim,e,u,v,r,outcome)
