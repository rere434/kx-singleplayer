extends RefCounted
## Independent exact self-buff route. A real source 950 cannot be substituted
## with the unused intone 401 or another pet's animation.
const H=preload("res://game/pet_fortitude_art.gd")
const C=preload("res://game/pet_fortitude_contract.gd")
const Layer=preload("res://game/school_vital_layers.gd")
const Role=preload("res://game/role_creation.gd")
static func plan(snap:Dictionary,appearances:Dictionary,events:Array,start:int,route:Dictionary)->Dictionary:
	if start<0 or start>=events.size() or not C.route_ok(route):return {}
	var c:Dictionary=events[start];var who=c.get("actor");var rank_=c.get("rank");var sid=c.get("source_type");var policy=c.get("policy")
	if c.get("kind")!="cast" or c.get("skill")!=C.ID or c.get("art_scope")!="owned_divine_fortitude" or c.get("target")!=who or c.get("fortitude_targets")!=[who] or c.get("target_count")!=1 or not Role._exact_int(rank_,1,9) or not C.SPEC.has(sid) or not C.policy_ok(policy) or c.get("source_route")!=route or appearances.get(who)!="monster_"+C.SPEC[sid][1]:return {}
	var i=int(rank_)-1
	if c.get("source_mode")!=policy.duration_mode or c.get("hp_relation")!=policy.current_hp or c.get("turns")!=C.duration(i+1,policy.duration_mode) or int(c.turns)<=0 or c.get("percent")!=C.PCT[i] or c.get("mp_cost")!=C.MP[i] or c.get("amount")!=C.MP[i] or c.get("mp_after")!=int(c.get("mp_before",0))-C.MP[i] or int(c.get("mp_after",-1))<0 or c.get("source_visual_beats")!=1:return {}
	var owners=[]
	for u in snap.get("units",[]):
		if u is Dictionary and u.get("id")==who:owners.append(u)
	if owners.size()!=1:return {}
	var owner:Dictionary=owners[0]
	if not C.owner(owner,c) or owner.get("mp")!=c.mp_before or int(owner.get("hp",0))<=0:return {}
	var row={"id":C.ID,"kind":"owned_divine_fortitude","rank":rank_,"appearance":c.source_body,"species_id":sid,"source_pet_uid":c.source_pet_uid,"source_pet_key":c.source_pet_key,"route_proof":route,"policy":policy,"cost":c.mp_cost,"percent":c.percent,"targets":1,"target_kind":"self","source_mode":c.source_mode,"turns":c.turns,"guide_duration":c.get("guide_duration"),"source_duration":c.get("source_duration"),"source_status_good":c.get("source_status_good"),"source_status_show":c.get("source_status_show"),"status_group":c.get("status_group"),"tick_group":c.get("tick_group")}
	if not H.stamp_ok(owner,row):return {}
	var duplicate=owner.duplicate(true)
	var expected=Layer.set_status(duplicate,C.ID,int(row.turns),int(row.percent),policy.refresh=="replace",H.identity_proof(owner,row))
	if not expected.get("ok",false):return {}
	var result={}
	for j in range(start+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if e.get("skill")!=C.ID:continue
		if not result.is_empty() or e.get("kind")!="buff" or e.get("actor")!=who or e.get("target")!=who or e.get("art_scope")!=c.art_scope or e.get("attempt_rank")!=rank_ or e.get("refreshed")!=expected.refreshed or not C.owner(owner,e) or not C.state_ok(owner,e) or not expected.state.keys().all(func(k):return e.get(k)==expected.state[k]) or e.get("source_status_group")!=C.STATUS or e.get("source_event_group")!="NULL" or e.get("stat")!="max_hp":return {}
		var p=expected.plan
		if e.get("amount")!=expected.state.turns or e.get("base_max")!=p.base or e.get("absolute_max")!=p.absolute or e.get("skill_delta")!=p.delta or e.get("before_max")!=p.before_max or e.get("after_max")!=p.after_max or e.get("before_current")!=p.before_current or e.get("after_current")!=p.after_current:return {}
		result={"actor":who,"rank":rank_,"index":j,"motion":950,"beat_count":1,"refreshed":expected.refreshed,"old_max":p.before_max,"new_max":p.after_max,"old_hp":p.before_current,"new_hp":p.after_current}
	return result
static func real_body(a,who:String)->bool:
	return a.actors.has(who) and a.loaded.get(who,false) and not a.starter_faces.has(who) and not a.hunt_faces.has(who) and a.actors[who].has_source_action(950)
static func status_ref(a,u:Dictionary)->Dictionary:
	var who=str(u.get("id",""))
	if H.status(u).is_empty() or int(u.get("hp",0))<=0 or not real_body(a,who) or a.actor_sources.get(who)!=u.source_appearance:return {}
	var g:Dictionary=a.sk_fx.groups.get(C.STATUS,{})
	if g.get("status")!="ready" or g.get("extra",{}).get("inferMaterialLayers"):return {}
	return {"name":C.STATUS,"field":"SkillStatus.strStatusEffect","anchor":"target"}
static func present(a,events:Array,start:int)->void:
	var event:Dictionary=events[start];var rank_=int(event.get("rank",0))
	var route=a.sk_fx.describe(C.ID,rank_)
	var p=plan(a.source_state,a.actor_sources,events,start,route)
	if p.is_empty():
		a.toast="刚毅之躯 · 原阶、实际个体或上限收据未核";a.title_time=1.5;return
	var who:String=p.actor
	var notes=[]
	if not real_body(a,who):notes.append("缺原身体或自身950，不播放替代")
	else:
		a.flags[who].last_order=int(a.flags[who].get("last_order",0))+1
		a._secondary_motion(who,[{"at":0.,"code":950}],int(a.flags[who].last_order))
		for ref in route.groups:
			if ref.phase=="hit" and not p.refreshed:continue
			var g:Dictionary=a.sk_fx.groups.get(ref.name,{})
			if g.get("status") not in ["ready","partial"] or g.get("extra",{}).get("inferMaterialLayers"):
				notes.append("缺原组 "+str(ref.name));continue
			if g.get("status")=="partial":notes.append("原组部分 "+str(ref.name))
			a.sk_fx._push_layer(C.ID,ref,a._chest(who))
	if a.actors.has(who):
		var tip="生命上限 +%d"%(p.new_max-p.old_max) if p.new_max>p.old_max else "刚毅刷新" if p.refreshed else "刚毅保留"
		a._after(.01,func():a._pop(who,tip,Color("#dbbaff")),[who])
	a.toast="刚毅之躯 %d阶"%rank_+(" · "+", ".join(notes) if not notes.is_empty() else " · 原950及原组")
	a.title_time=1.5
