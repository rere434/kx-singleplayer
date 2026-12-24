extends RefCounted
## Four exact original attack/hit groups and one original attack WAV.
## Original status/tick groups are absent; never substitute other poison art.
const V=preload("res://game/pet_venom_art.gd")
const R=preload("res://game/role_creation.gd")
const GROUPS={"strAtkEffect":["attack","caster","qingm_airb"],"strGroundEffect":["hit","ground","magic_300043"],"strGScreenEffect":["hit","screen","magic_300093_role"],"strHitEffect":["hit","target","magic_300_2_5"]}
const ACTIONS={"bHasIntone":"0","uIntoneAction":"401","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"901","uAtkDelay":"1000","bHasFly":"0","uFlyIndex":"0","bHasHit":"1","uHitAction":"401","uHitCount":"1","uHitInterval":"500","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"}
const CAMERA={"0":"Camera22","1":"NULL","2":"Camera5","3":"EnterBattle"}
static func route_ok(r:Dictionary)->bool:
	if r.get("actions")!=ACTIONS or r.get("sounds")!={"attack":"sound/skill-xds.wav"} or not r.get("groups") is Array or r.groups.size()!=4:return false
	var seen={}
	for g in r.groups:
		if not g is Dictionary or not GROUPS.has(g.get("field")) or seen.has(g.field) or [g.get("phase"),g.get("anchor"),g.get("name")]!=GROUPS[g.field]:return false
		seen[g.field]=true
	return true
static func owned_context(snap:Dictionary,who:String)->bool:
	for u in snap.get("units",[]):
		if u.get("id")==who:return u.get("side")=="ally" and u.get("auto_template")=="hatched_catalog" and V.SPEC.has(u.get("source_type"))
	return false
static func plan(snap:Dictionary,appearances:Dictionary,events:Array,start:int,route:Dictionary)->Dictionary:
	if start<0 or start>=events.size() or not route_ok(route):return {}
	var c:Dictionary=events[start];var who=c.get("actor");var n=c.get("rank");var typ=c.get("source_type");var opt=c.get("policy")
	if c.get("kind")!="cast" or c.get("skill")!=V.ID or c.get("art_scope")!="owned_divine_venom" or c.get("source_id")!=who or not R._exact_int(n,1,9) or not V.SPEC.has(typ) or c.get("source_body")!="monster_"+V.SPEC[typ][1] or appearances.get(who)!=c.get("source_body") or c.get("source_route")!=route or c.get("source_camera")!=CAMERA or not V.policy_ok(opt):return {}
	var idx=int(n)-1
	if c.get("mp_cost")!=V.MP[idx] or c.get("amount")!=V.MP[idx] or c.get("mp_after")!=int(c.get("mp_before",0))-V.MP[idx] or int(c.get("mp_after",-1))<0 or c.get("percent")!=V.PCT[idx] or c.get("chance_pct")!=50 or c.get("source_visual_beats")!=1 or c.get("source_status_group")!="NULL" or c.get("source_event_group")!="NULL":return {}
	var lookup={}
	for u in snap.get("units",[]):
		if not u is Dictionary or lookup.has(u.get("id")):return {}
		lookup[u.id]=u
	var owner:Dictionary=lookup.get(who,{})
	var stamp=owner.get(V.KEY,{})
	if who not in ["pet1","pet2"] or owner.get("auto_template")!="hatched_catalog" or owner.get("side")!="ally" or int(owner.get("hp",0))<=0 or owner.get("source_type")!=typ or owner.get("source_appearance")!=c.source_body or owner.get("birth_source_uid")!=c.get("source_pet_uid") or owner.get("source_pet_id")!=c.get("source_pet_key") or owner.get("mp")!=c.mp_before or not stamp is Dictionary or stamp.get("rank")!=n or stamp.get("uid")!=c.source_pet_uid or stamp.get("key")!=c.source_pet_key or stamp.get("type")!=typ or stamp.get("body")!=c.source_body or stamp.get("policy")!=opt or stamp.get("source_route")!=route:return {}
	var others=lookup.keys().filter(func(k):return lookup[k].hp>0 and lookup[k].side!=owner.side)
	var selected=c.get("target")
	if not selected in others or appearances.get(selected)!=c.get("target_body"):return {}
	others.erase(selected)
	if opt.target_order=="lowest_hp_ratio":
		others.sort_custom(func(a,b):
			var x=lookup[a];var y=lookup[b];var l=int(x.hp)*int(y.max_hp);var q=int(y.hp)*int(x.max_hp)
			return l<q if l!=q else V.seat_less(a,b))
	else:others.sort_custom(V.seat_less)
	var choices=[selected]+others.slice(0,mini(others.size(),V.CAP[idx]-1))
	if c.get("poison_targets")!=choices or c.get("target_count")!=choices.size():return {}
	var ids=[];var results=[];var hits=[];var shared=-1
	for i in range(start+1,events.size()):
		var e:Dictionary=events[i]
		if e.get("kind")=="cast":break
		if e.get("skill")!=V.ID or e.get("phase")=="venom_tick":continue
		if e.get("actor")!=who or e.get("art_scope")!=c.art_scope or e.get("attempt_rank")!=n or not R._exact_int(e.get("proc_roll"),1,100):return {}
		if opt.chance_scope=="shared":
			if shared<0:shared=int(e.proc_roll)
			elif int(e.proc_roll)!=shared:return {}
		var dst=e.get("target")
		if not dst in choices or dst in ids or appearances.get(dst)!=e.get("target_body"):return {}
		var q=V.target_proof(lookup[dst])
		if not q.keys().all(func(k):return q[k]==e.get(k)):return {}
		var outcome=e.get("application_result")
		if outcome=="proc_failed":
			if e.get("kind")!="resist" or int(e.proc_roll)<=50 or e.get("rank")!=n or e.get("amount")!=0 or e.get("source_pet_uid")!=c.source_pet_uid:return {}
			results.append({"target":dst,"label":"概率未中","hit":false})
		elif outcome=="poison_resisted":
			if e.get("kind")!="resist" or int(e.proc_roll)>50 or e.get("rank")!=n or e.get("amount")!=0 or e.get("source_pet_uid")!=c.source_pet_uid or maxi(int(e.get("poison_resist_pct",0)),int(e.get("combined_resist_pct",0)))<=0:return {}
			results.append({"target":dst,"label":"抗毒抵抗","hit":false})
		elif outcome=="applied":
			if e.get("kind")!="debuff" or int(e.proc_roll)>50 or e.get("rank")!=n or e.get("source_id")!=who or e.get("source_pet_uid")!=c.source_pet_uid or e.get("source_body")!=c.source_body or e.get("percent")!=c.percent or e.get("policy")!=opt or e.get("refreshed")!=true or e.get("amount")!=2 or e.get("source_status_group")!="NULL" or e.get("source_event_group")!="NULL":return {}
			results.append({"target":dst,"label":"中毒2回合","hit":true});hits.append(dst)
		elif outcome=="kept_existing":
			var prior=V.state(lookup[dst])
			if e.get("kind")!="debuff" or int(e.proc_roll)>50 or e.get("attempt_source_id")!=who or e.get("attempt_source_body")!=c.source_body or e.get("attempt_source_pet_uid")!=c.source_pet_uid or e.get("refreshed")!=false or prior.is_empty() or not ["rank","source_id","source_body","source_pet_uid","turns"].all(func(k):return e.get(k)==prior.get(k)):return {}
			results.append({"target":dst,"label":"保留旧毒","hit":false})
		else:return {}
		ids.append(dst)
	return {"actor":who,"rank":int(n),"results":results,"hits":hits,"motion":901,"target_motion":401,"hit_at":1.0,"camera_source":CAMERA.duplicate(),"beats":1} if ids==choices else {}
static func tick_ok(snap:Dictionary,appearances:Dictionary,e:Dictionary)->bool:
	if e.get("kind")!="damage" or e.get("skill")!=V.ID or e.get("phase")!="venom_tick" or e.get("art_scope")!="owned_divine_venom" or e.get("source_status_group")!="NULL" or e.get("source_event_group")!="NULL" or not R._exact_int(e.get("rank"),1,9) or e.get("percent")!=V.PCT[int(e.rank)-1] or not V.policy_ok(e.get("policy")) or e.get("tick_timing") not in ["personal_turn","immediate"]:return false
	var dst=e.get("target");var n=e.get("amount");var typ=e.get("source_type")
	if not V.SPEC.has(typ) or e.get("source_body")!="monster_"+V.SPEC[typ][1] or e.get("actor")!=e.get("source_id") or not R._exact_int(n,0,100000000) or not R._exact_int(e.get("hp_before"),1,100000000) or e.get("hp_after")!=int(e.hp_before)-int(n) or int(e.hp_after)<0 or not R._exact_int(e.get("requested_damage"),0,100000000) or int(n)>int(e.requested_damage) or appearances.get(dst)!=e.get("target_body"):return false
	for u in snap.get("units",[]):
		if u.get("id")!=dst:continue
		var q=V.target_proof(u)
		return q.keys().all(func(k):return q[k]==e.get(k))
	return false
static func group_ready(fx,ref:Dictionary)->bool:
	var meta:Dictionary=fx.groups.get(str(ref.name),{})
	return meta.get("status") in ["ready","partial"] and not meta.get("extra",{}).get("inferMaterialLayers") and fx._material_texture(str(ref.name))!=null
static func exact_group(fx,ref:Dictionary,pos:Vector2)->bool:
	return group_ready(fx,ref) and fx._push_layer(V.ID,ref,pos)
static func present(a,events:Array,start:int)->void:
	var c:Dictionary=events[start];var r=a.sk_fx.describe(V.ID,int(c.get("rank",0)));var p=plan(a.source_state,a.actor_sources,events,start,r)
	if p.is_empty():
		a.toast="万毒攻心 · 原本阶/个体/真实中毒收据未核";a.title_time=1.5;return
	var who:String=p.actor;var body_ok=a.actors.has(who) and a.loaded.get(who,false);var notes=[]
	if not body_ok:notes.append("缺原身体绘制，仅真实数值")
	else:
		a.flags[who].last_order=int(a.flags[who].get("last_order",0))+1
		if not a._secondary_motion(who,[{"at":0.,"code":901}],int(a.flags[who].last_order)).is_empty():notes.append("缺原901")
		for g in r.groups:
			if g.phase=="attack" and not exact_group(a.sk_fx,g,a._chest(who)):notes.append("缺原组 "+str(g.name))
		# One actual own-source request only. No substituted or generated sound.
		if a.sk_fx.audio.play("sound/skill-xds.wav"):
			a.sk_fx.issued_sounds+=1
			if a._present_build:
				a._present_media=true;a._present_motion_span=maxf(a._present_motion_span,maxf(0.,a.sk_fx.audio.source_length("sound/skill-xds.wav")))
		else:notes.append("缺原Skill-xds.wav")
		if not p.hits.is_empty():
			var hit_groups=r.groups.filter(func(g):return g.phase=="hit")
			var generations={}
			for dst in p.hits:
				if not a.actors.has(dst):continue
				generations[dst]=int(a._seat_generation.get(dst,0))
				if a.loaded.get(dst,false) and a.actors[dst].has_source_action(401) and a._present_build:
					a._present_media=true;a._present_motion_span=maxf(a._present_motion_span,1.+a.actors[dst].source_duration(401))
				a._after(1.,func():
					if a.flags[dst].has("ko"):return
					if a.loaded.get(dst,false) and a.actors[dst].has_source_action(401):a._source_cast(dst,401)
					for g in hit_groups:
						if g.anchor=="target":exact_group(a.sk_fx,g,a._chest(dst)),[who,dst])
			# Common ground/screen layer once for the actual successful recipients
			# still occupying their original seats; a swapped body isn't a hit.
			a._after(1.,func():
				var mid=Vector2.ZERO;var count=0
				for dst in generations:
					if int(a._seat_generation.get(dst,0))!=generations[dst] or not a.actors.has(dst) or a.flags[dst].has("ko"):continue
					mid+=a._foot(dst);count+=1
				if count==0:return
				mid/=float(count)
				for g in hit_groups:
					if g.anchor=="ground":exact_group(a.sk_fx,g,mid)
					if g.anchor=="screen":exact_group(a.sk_fx,g,a.sk_fx.get_global_transform_with_canvas().affine_inverse()*a.sk_fx.get_viewport_rect().get_center()),[who])
			for g in hit_groups:
				if not group_ready(a.sk_fx,g):notes.append("缺原组 "+str(g.name))
				elif a._present_build:
					a._present_media=true;a._present_motion_span=maxf(a._present_motion_span,1.+clampf(float(a.sk_fx.groups[g.name].get("duration",0.)),0.,20.))

	for item in p.results:
		var dst:String=item.target;var text:String=item.label
		if not a.actors.has(dst):continue
		a._after(1.01,func():a._pop(dst,text,Color("#ded0ff")),[who,dst])
	a.toast="万毒攻心 %d阶"%int(p.rank)+(" · "+", ".join(notes) if not notes.is_empty() else "");a.title_time=1.8
