extends RefCounted
## Separate from the old rank-I sample PartyCast. Verify each exact earned
## source body, route, actual MP and healing contact before displaying it.
const H=preload("res://game/pet_spring_heal_art.gd")
const Role=preload("res://game/role_creation.gd")
const G={"strAtkEffect":["attack","caster","cuttr_godtr"],"strGScreenEffect":["hit","screen","qingm_zh"],"strHitEffect":["hit","target","cuttr_goddis"]}
static func route_ok(r:Dictionary)->bool:
	var a=r.get("actions",{})
	var want={"bHasIntone":"0","uIntoneAction":"401","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"950","uAtkDelay":"0","bHasFly":"0","uFlyIndex":"0","bHasHit":"1","uHitAction":"0","uHitCount":"1","uHitInterval":"0","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"}
	if a!=want or r.get("sounds")!={} or not r.get("groups") is Array or r.groups.size()!=3:return false
	var seen={}
	for g in r.groups:
		if not g is Dictionary or not G.has(g.get("field")) or seen.has(g.field) or [g.get("phase"),g.get("anchor"),g.get("name")]!=G[g.field]:return false
		seen[g.field]=true
	return true
static func plan(snap:Dictionary,appearances:Dictionary,events:Array,start:int,route:Dictionary)->Dictionary:
	if start<0 or start>=events.size() or not route_ok(route):return {}
	var c:Dictionary=events[start];var who=c.get("actor");var rank_=c.get("rank");var unit=c.get("source_type");var hp_policy=c.get("policy")
	if c.get("kind")!="cast" or c.get("skill")!=H.ID or c.get("art_scope")!="owned_spring_heal" or c.get("source_id")!=who or not Role._exact_int(rank_,1,9) or not H.SPEC.has(unit) or c.get("source_body")!="monster_"+H.SPEC[unit][1] or appearances.get(who)!=c.get("source_body") or c.get("source_route")!=route or not hp_policy is Dictionary or hp_policy.size()!=5 or hp_policy.get("schema")!=H.V or hp_policy.get("hp_basis") not in ["maximum","current","missing"] or not hp_policy.get("include_caster") is bool or hp_policy.get("second_target") not in ["lowest_hp_ratio","seat_order"] or hp_policy.get("rounding") not in ["nearest","floor"]:return {}
	var n=int(rank_)-1
	if c.get("mp_cost")!=H.MP[n] or c.get("amount")!=H.MP[n] or c.get("mp_after")!=int(c.get("mp_before",0))-H.MP[n] or int(c.get("mp_after",-1))<0 or c.get("percent")!=H.PCT[n] or c.get("source_visual_beats")!=1:return {}
	var lookup={}
	for u in snap.get("units",[]):
		if u is Dictionary and not lookup.has(u.get("id")):lookup[u.id]=u
		else:return {}
	var owner:Dictionary=lookup.get(who,{})
	var proof=owner.get(H.KEY,{})
	if who not in ["pet1","pet2"] or owner.get("auto_template")!="hatched_catalog" or owner.get("side")!="ally" or int(owner.get("hp",0))<=0 or owner.get("source_type")!=unit or owner.get("source_appearance")!=c.source_body or owner.get("birth_source_uid")!=c.get("source_pet_uid") or owner.get("source_pet_id")!=c.get("source_pet_key") or owner.get("mp")!=c.mp_before or not proof is Dictionary or proof.get("rank")!=rank_ or proof.get("uid")!=c.source_pet_uid or proof.get("key")!=c.source_pet_key or proof.get("type")!=unit or proof.get("body")!=c.source_body or proof.get("policy")!=hp_policy or proof.get("source_route")!=route:return {}
	var candidates=lookup.keys().filter(func(k):return lookup[k].side==owner.side and lookup[k].hp>0 and (k!=who or hp_policy.include_caster))
	var selected=c.get("target")
	if not selected in candidates or appearances.get(selected)!=c.get("target_body"):return {}
	candidates.erase(selected)
	if hp_policy.second_target=="lowest_hp_ratio":
		candidates.sort_custom(func(a,b):
			var x=lookup[a];var y=lookup[b];var l=int(x.hp)*int(y.max_hp);var r=int(y.hp)*int(x.max_hp)
			return l<r if l!=r else str(a)<str(b))
	else:candidates.sort()
	var expected=[selected]
	if not candidates.is_empty():expected.append(candidates[0])
	if c.get("heal_targets")!=expected or c.get("target_count")!=expected.size():return {}
	var receipts=[];var ids=[]
	for i in range(start+1,events.size()):
		var e:Dictionary=events[i]
		if e.get("kind")=="cast":break
		if e.get("skill")!=H.ID or e.get("actor")!=who:continue
		if e.get("kind")!="heal" or e.get("art_scope")!=c.art_scope or e.get("rank")!=rank_ or e.get("source_id")!=who or e.get("source_body")!=c.source_body or e.get("source_type")!=unit or e.get("source_pet_uid")!=c.source_pet_uid or e.get("source_pet_key")!=c.source_pet_key or e.get("heal_targets")!=expected or e.get("target_count")!=expected.size() or e.get("percent")!=c.percent or e.get("policy")!=hp_policy or e.get("source_visual_beats")!=1:return {}
		var dst=e.get("target")
		if not dst in expected or dst in ids or e.get("target_id")!=dst or appearances.get(dst)!=e.get("target_body") or lookup[dst].source_appearance!=e.target_body:return {}
		var v:Dictionary=lookup[dst];var max_=int(v.max_hp);var before=int(v.hp);var missing=maxi(0,max_-before)
		var base=max_ if hp_policy.hp_basis=="maximum" else before if hp_policy.hp_basis=="current" else missing
		var raw=float(base)*int(c.percent)/100.;var requested=roundi(raw) if hp_policy.rounding=="nearest" else floori(raw);var got=clampi(requested,0,missing)
		if e.get("hp_before")!=before or e.get("max_hp")!=max_ or e.get("hp_basis")!=base or e.get("requested_heal")!=requested or e.get("amount")!=got or e.get("hp_after")!=before+got:return {}
		ids.append(dst);receipts.append({"target":dst,"amount":got,"full":before==max_,"index":i})
	return {"actor":who,"rank":rank_,"receipts":receipts,"motion":950,"beat_count":1} if ids==expected else {}

static func owned_context(snap:Dictionary,who:String)->bool:
	for u in snap.get("units",[]):
		if u.get("id")==who:return u.get("side")=="ally" and u.get("auto_template")=="hatched_catalog" and H.SPEC.has(u.get("source_type"))
	return false

static func present(a,events:Array,start:int)->void:
	var c:Dictionary=events[start];var rank_=int(c.get("rank",0));var r=a.sk_fx.describe(H.ID,rank_);var p=plan(a.source_state,a.actor_sources,events,start,r)
	if p.is_empty():
		a.toast="春风拂体 · 原阶/真实个体/治疗收据未核，不播原演出";a.title_time=1.5;return
	var who:String=p.actor
	var notes=[]
	if not a.actors.has(who) or not a.loaded.get(who,false):notes.append("缺原身体绘制，仅真实数值")
	else:
		a.flags[who].last_order=int(a.flags[who].get("last_order",0))+1
		var absent=a._secondary_motion(who,[{"at":0.,"code":950}],int(a.flags[who].last_order))
		if not absent.is_empty():notes.append("缺自身950动作")
		for ref in r.groups:
			var group:String=ref.name;var meta:Dictionary=a.sk_fx.groups.get(group,{})
			# Never reuse inferred texture layers. Accurate partial original art may
			# render with explicit missing-source notes; no fallback geometry.
			if meta.get("status") not in ["ready","partial"] or meta.get("extra",{}).get("inferMaterialLayers"):
				notes.append("缺原组 "+group);continue
			if meta.get("status")=="partial":notes.append("原组部分 "+group)
			if ref.anchor=="target":
				for hit in p.receipts:
					if a.actors.has(hit.target):a.sk_fx._push_layer(H.ID,ref,a._chest(hit.target))
			else:
				var pos=a._chest(who) if ref.anchor=="caster" else a.sk_fx.get_global_transform_with_canvas().affine_inverse()*a.sk_fx.get_viewport_rect().get_center()
				a.sk_fx._push_layer(H.ID,ref,pos)
	for hit in p.receipts:
		var dst:String=hit.target
		if not a.actors.has(dst):continue
		var text="+%d"%int(hit.amount) if hit.amount>0 else "生命已满" if hit.full else "治疗 +0"
		a._after(.01,func():a._pop(dst,text,Color("#dbbaff")),[who,dst])
	a.toast="春风拂体 %d阶"%rank_+(" · "+", ".join(notes) if not notes.is_empty() else " · 原950及原组");a.title_time=1.5
